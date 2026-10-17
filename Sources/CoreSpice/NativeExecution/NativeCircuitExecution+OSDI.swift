import CoreSpiceAnalysis
import CoreSpiceDevices
import CoreSpiceEvent
import CoreSpiceIR
import CoreSpiceOSDI

extension NativeCircuitExecution {
    /// State LTE excludes only reaction currents proven unread by the admitted device profile.
    static func errorControlVariables(devices: [any BoundDevice], variableMap: [MNAVariable: Int]) -> Set<MNAVariable>? {
        var hasStorage = false
        var sources = Set<MNAVariable>()
        for (index, device) in devices.enumerated() {
            if let osdi = device as? any OSDIReactiveResidualProviding {
                guard device.instance.osdi != nil else { return nil }
                hasStorage = hasStorage || osdi.hasReactiveResidual
            } else if device is BoundCapacitor || device is BoundInductor {
                hasStorage = true
            } else if device is BoundVoltageSource {
                guard device.instance.ownedBranches.count == 1, let branch = device.instance.ownedBranches.first,
                      variableMap[.branchCurrent(branch)] != nil else { return nil }
                for (otherIndex, other) in devices.enumerated() where otherIndex != index {
                    guard !other.instance.ownedBranches.contains(branch),
                          !other.instance.referencedBranches.contains(branch) else { return nil }
                }
                guard sources.insert(.branchCurrent(branch)).inserted else { return nil }
            } else if !(device is BoundResistor || device is BoundCurrentSource) {
                return nil
            }
        }
        if !hasStorage { return [] }
        guard !sources.isEmpty else { return nil }
        var controlled = Set(variableMap.keys)
        controlled.subtract(sources)
        return controlled
    }

    static func physicalValidationCapacity(_ record: NativeCircuitPreparationRecord) throws -> UInt64 {
        guard record.osdiLifetime != nil else { return 0 }
        // Four new logical set roles: source IDs, selected variables, explicit-full comparison,
        // and generic excluded indices. Two entry planes per role cover construction/COW
        // coexistence. This admits logical capacity; it does not model Swift Set buckets or RSS.
        let rows = try capacityProduct(UInt64(record.plan.topology.dimension),
            UInt64(MemoryLayout<DCEquationRowPolicy?>.stride + MemoryLayout<DCEquationRowPolicy>.stride + 2 * MemoryLayout<Double>.stride
                + 8 * (MemoryLayout<MNAVariable>.stride + MemoryLayout<Int>.stride)))
        // Both DC and transient contributor existential arrays coexist for transient.
        let transientStride = record.osdiRuntimeInputs?.transientPrecision == nil
            ? MemoryLayout<any TransientPhysicalResidualContributing>.stride
            : MemoryLayout<any TransientPhysicalResidualEnclosureContributing>.stride
        let devices = try capacityProduct(UInt64(record.plan.ir.instances.count),
            UInt64(MemoryLayout<any DCPhysicalResidualContributing>.stride + transientStride))
        return try capacitySum(rows, devices)
    }

    static func physicalValidator(record: NativeCircuitPreparationRecord, devices: [any BoundDevice],
                                  config: ConvergenceConfig, cancellation: CancellationToken,
                                  prior: (any DCPhysicalResidualValidating)? = nil) throws -> NativeOSDIPhysicalValidator {
        let policy = try NativeOSDIPhysicalValidator.policy(record: record, config: config)
        let contributors = try devices.map { device -> any DCPhysicalResidualContributing in
            guard let contributor = device as? any DCPhysicalResidualContributing else {
                throw SPICENativeExecutionError.unsupportedCapability("Missing original physical DC equation")
            }
            return contributor
        }
        return .init(contributors: contributors, rows: policy.rows, cancellation: cancellation, prior: prior)
    }

    static func phases(record: NativeCircuitPreparationRecord, operatingPoint: DCResult?,
                       analysis: String, points: Int, reservation: NativeExecutionStorage,
                       equationPolicy: DCEquationPolicy? = nil) -> [NativeCircuitExecutionFacts] {
        var phases: [NativeCircuitExecutionFacts] = []
        if operatingPoint != nil { phases.append(.init(record: record, instances: record.plan.ir.instances,
            analysis: "op", completedPointCount: 1, reservation: reservation, equationPolicy: equationPolicy)) }
        phases.append(.init(record: record, instances: record.plan.ir.instances, analysis: analysis,
            completedPointCount: points, reservation: reservation, equationPolicy: equationPolicy))
        return phases
    }
}
