import CoreSpiceAnalysis
import CoreSpiceDevices
import CoreSpiceEvent
import CoreSpiceIO
import CoreSpiceOSDI

/// The only admission path for conditional and bounded-entire exterior evidence.
internal enum NativePrescribedVoltageExteriorExclusionAssembly {
    typealias A = NativePrescribedVoltageArithmetic
    typealias E = CompensatedEnclosure
    typealias V = CompensatedValue
    typealias Proof = NativePrescribedVoltageExteriorExclusion
    typealias Failure = NativePrescribedVoltageExteriorExclusionFailure
    typealias Rows = NativePrescribedVoltageAlgebraicRows

    static func check(record: NativeCircuitPreparationRecord, devices: [any BoundDevice],
        structure: NativePrescribedVoltageInitialStructure, lower: [V], upper: [V],
        method: Proof.Method, finiteCover: NativePrescribedVoltageInitialCover?,
        limits: NativePrescribedVoltageExteriorExclusionLimits, cancellation: CancellationToken
    ) throws(Failure) -> Proof.Payload {
        do {
            guard let control = record.constitutiveBacking?.control else { throw Failure.missingControlledPreparation }
            guard control === structure.preparation.constitutiveBacking?.control else { throw Failure.wrongOwner }
            func tick(_ units: Int = 1) throws {
                try control.checkpoint(workUnits: units, cancellation: cancellation)
            }
            try tick(0)
            let base = try structure.values.reconstructionPayload(record: record)
            let k = base.plan.reducedCount, n = base.plan.axisCount
            guard k > 0, lower.count == k, upper.count == k, limits.maximumAxes > 0,
                  limits.maximumRetainedBytes > 0, limits.maximumWorkspaceBytes > 0 else { throw Failure.invalidInput }
            guard n <= limits.maximumAxes else { throw Failure.capacityExceeded }
            for row in 0..<k {
                try tick()
                guard lower[row].bounds.lower.isFinite, upper[row].bounds.upper.isFinite,
                      A.ordered(lower[row], upper[row]) else { throw Failure.invalidInput }
            }
            if let finiteCover {
                guard finiteCover.isComplete, finiteCover.structure.values === structure.values,
                      finiteCover.structure.algebraic.count == structure.algebraic.count else { throw Failure.invalidBinding }
                for index in structure.algebraic.indices {
                    try tick()
                    guard finiteCover.structure.algebraic[index] == structure.algebraic[index] else { throw Failure.invalidBinding }
                }
                for row in 0..<k {
                    try tick()
                    guard try finiteCover.coordinateLower(at: row) == lower[row],
                          try finiteCover.coordinateUpper(at: row) == upper[row] else { throw Failure.invalidBinding }
                }
                switch method {
                case .boundedHistory, .coupledHistory, .diagonalHistory, .chargeHistory:
                    for index in base.sources.indices {
                        try tick()
                        guard try finiteCover.sourceRange(at: index) == 0...1 else { throw Failure.invalidBinding }
                    }
                default: break
                }
            }

            let targets = try A.multiply(A.multiply(k, 2), MemoryLayout<V>.stride)
            var retained = try A.add(MemoryLayout<Proof.Payload>.stride, targets)
            let scratch: Int
            var nested = 0
            switch method {
            case .affine:
                scratch = 0
            case .rowDominance(let coordinates):
                guard coordinates.count == structure.dynamic.count else { throw Failure.invalidInput }
                retained = try A.add(retained, A.multiply(coordinates.count, MemoryLayout<E>.stride))
                let bytes = try Rows.workspaceBytes(base: base)
                scratch = bytes.local
                nested = bytes.lift
            case .exteriorCells(let coordinates):
                guard coordinates.count == structure.dynamic.count else { throw Failure.invalidInput }
                retained = try A.add(retained, A.multiply(coordinates.count, MemoryLayout<E>.stride))
                let bytes = try NativePrescribedVoltageExteriorCells.workspaceBytes(base, tick: tick)
                scratch = bytes.local
                nested = bytes.lift
            case .chargeHistory(let left, let right):
                guard left.count == k, right.count == k else { throw Failure.invalidInput }
                for j in 0..<k {
                    try tick()
                    guard left[j].isFinite, right[j].isFinite, left[j] <= right[j],
                          lower[j].bounds.upper < left[j], upper[j].bounds.lower > right[j] else {
                        throw Failure.invalidInput
                    }
                }
                retained = try A.add(retained, A.multiply(k, 2 * MemoryLayout<Double>.stride))
                scratch = try NativePrescribedVoltageChargeHistory.workspaceBytes(base, tick: tick)
            case .algebraicHistory, .diagonalHistory:
                if case .algebraicHistory = method {
                    guard finiteCover != nil, structure.dynamic.isEmpty, base.sources.isEmpty, n == k
                        else { throw Failure.invalidBinding }
                }
                let bytes = try NativePrescribedVoltageExteriorCells.workspaceBytes(base, tick: tick)
                scratch = bytes.local
                nested = bytes.lift
            case .boundedHistory, .coupledHistory:
                scratch = try NativePrescribedVoltagePassiveHistory.workspaceBytes(axisCount: n)
            }
            guard retained <= limits.maximumRetainedBytes,
                  try A.add(scratch, nested) <= limits.maximumWorkspaceBytes else { throw Failure.capacityExceeded }
            let lease = try control.reserveNativeStorage(kind: .liveOwnedBytes, byteCount: UInt64(retained),
                cancellation: cancellation)
            let status: Proof.Status
            var radius: Double?
            do {
                let workspace = try control.reserveStorage(byteCount: scratch, cancellation: cancellation)
                defer { withExtendedLifetime(workspace) {} }
                // Values and structure already checked every producer, selector, coefficient and forest edge.
                // Exterior and charge separation checks replay the retained foreign program.
                // The affine, dominance and passive hypotheses remain native-only.
                let native = record.osdiPreparationRecords.isEmpty && base.captures.isEmpty
                switch method {
                case .affine(let root):
                    let proof = try root.initialPayload(record: record)
                    guard proof.values === structure.values, proof.algebraic.count == structure.algebraic.count,
                          proof.dynamic.count == structure.dynamic.count, proof.root.normUpperBound < 1 else {
                        throw Failure.invalidBinding
                    }
                    for slot in structure.algebraic.indices {
                        try tick()
                        guard structure.algebraic[slot] == proof.algebraic[slot] else { throw Failure.invalidBinding }
                    }
                    // For fixed d0,U the difference of two roots satisfies v=(I-YJ)v globally.
                    // The norm bound forces equality. The existing strict inclusion gives existence.
                    var inside = true
                    for row in 0..<k {
                        try tick()
                        if !A.ordered(lower[row], proof.checkedLower[row]) ||
                            !A.ordered(proof.checkedUpper[row], upper[row]) { inside = false }
                    }
                    if !native { status = .inconclusive(.missingExteriorLaw) }
                    else { status = inside ? .conditionallyExcluded : .inconclusive(.outsideTarget) }
                case .rowDominance(let coordinates):
                    if native {
                        (status, radius) = try Rows.check(structure: structure, base: base, dynamic: coordinates,
                            lower: lower, upper: upper, cancellation: cancellation, tick: tick)
                    } else { status = .inconclusive(.missingExteriorLaw) }
                case .chargeHistory(let left, let right):
                    status = try NativePrescribedVoltageChargeHistory.check(base, lower: lower, upper: upper,
                        left: left, right: right, tick: tick)
                case .algebraicHistory, .diagonalHistory, .exteriorCells:
                    let coordinates: [E], scope: NativePrescribedVoltageExteriorCells.Scope
                    if case .exteriorCells(let input) = method { coordinates = input; scope = .conditional }
                    else if case .diagonalHistory = method { coordinates = []; scope = .diagonal }
                    else { coordinates = []; scope = .algebraic }
                    do {
                        status = try NativePrescribedVoltageExteriorCells.check(structure: structure, base: base,
                            dynamic: coordinates, lower: lower, upper: upper, scope: scope,
                            cancellation: cancellation, tick: tick)
                    } catch OSDIExteriorFailure.unprovedGuard, OSDIExteriorFailure.unprovedDomain,
                            OSDIExteriorFailure.modelStatus {
                        status = .inconclusive(.missingExteriorLaw)
                    }
                case .boundedHistory, .coupledHistory:
                    if native {
                        let coupled: Bool
                        if case .coupledHistory = method { coupled = true } else { coupled = false }
                        status = try NativePrescribedVoltagePassiveHistory.check(devices: devices, structure: structure,
                            base: base, lower: lower, upper: upper, coupled: coupled, tick: tick)
                    } else { status = .inconclusive(.missingExteriorLaw) }
                }
            }
            // Release temporary storage before the last accounting checkpoint.
            let joined: NativePrescribedVoltageInitialCover?
            switch status {
            case .conditionallyExcluded, .uniformlyEnclosed: joined = finiteCover
            case .inconclusive, .provenNoncompact: joined = nil
            }
            try tick(0)
            return .init(structure: structure, lower: lower, upper: upper, method: method, finiteCover: joined,
                status: status, radiusUpperBound: radius, lease: lease)
        } catch let failure as Failure { throw failure }
        catch OSDIExteriorFailure.invalidBinding { throw .invalidBinding }
        catch OSDIExteriorFailure.capacityExceeded, OSDIExteriorFailure.stepLimit { throw .capacityExceeded }
        catch NativePrescribedVoltageChartFailure.wrongOwner { throw .wrongOwner }
        catch NativePrescribedVoltageFailure.capacityExceeded { throw .capacityExceeded }
        catch NativeConstitutivePreparationControl.Failure.capacityExceeded { throw .capacityExceeded }
        catch PrescribedVoltageReduction.Failure.workspaceLimit { throw .capacityExceeded }
        catch PrescribedVoltageReduction.Failure.resultLimit { throw .capacityExceeded }
        catch let failure as NumericalStateError { throw .numerical(failure) }
        catch AnalysisError.cancelled { throw .cancelled }
        catch NativeConstitutivePreparationControl.Failure.cancelled { throw .cancelled }
        catch SPICESimulationResources.ResourceError.cancelled { throw .cancelled }
        catch is CancellationError { throw .cancelled }
        catch { throw .resourceFailure(error) }
    }
}
