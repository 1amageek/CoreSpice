import CoreSpiceAnalysis
import CoreSpiceDevices
import CoreSpiceEvent
import CoreSpiceIO
import CoreSpiceIR
import CoreSpiceParsedIR
import Foundation
import Testing
@testable import CoreSpice

@Suite("Original zero resistor native composition", .timeLimit(.minutes(1)))
struct IdealShortNativeExecutionTests {
    private let limits = SPICENativeExecutionLimits(maximumDeviceCount: 32, maximumMatrixDimension: 32,
        maximumAllocationBytes: 16 * 1024 * 1024)
    private func input(_ tail: String = ".op", resources: SourceBoundaryTestResources = .init()) async throws -> PreparedSPICESimulation {
        try await PreparedNativeExecutionTests().input("Original short\nV1 in 0 dc 1 ac 1\nRshort in out -0\nRload out 0 1k\nCload out 0 1u\n" + tail + "\n.end\n", resources: resources)
    }
    private func row(_ output: SPICENativeSimulationOutput, _ name: String) throws -> Int {
        try #require(output.waveform.variables.firstIndex { $0.name.lowercased() == name })
    }

    @Test func actualOPAndACRetainSourceScalarAndReactionCurrent() async throws {
        for analysis in [".op", ".ac lin 1 1k 1k"] {
            let source = try await input(analysis)
            let original = try #require(source.circuit.instances.first { $0.name.lowercased() == "rshort" })
            guard case .real(let zero) = original.parameters["r"] else { Issue.record("Lost source zero"); return }
            #expect(zero.bitPattern == (-0.0).bitPattern && original.typeName == "resistor")
            let owner = try SPICENativeSimulation().prepare(source, limits: limits)
            let compiled = try #require(owner.plan.ir.instances.first { $0.name == original.name })
            #expect(compiled.nodes == original.nodes && compiled.ownedBranches == original.ownedBranches)
            let output = try await SPICENativeSimulation().execute(owner, cancellation: .init())
            #expect(output.sourceInputIdentity == source.sourceInputIdentity)
            #expect(output.executedModels.contains { $0.instanceName == original.name && $0.deviceType == "resistor" })
            let out = try row(output, "v(out)"), branch = try row(output, "i(rshort)")
            if analysis == ".op" {
                #expect(abs(try #require(output.waveform.realValue(variable: out, point: 0)) - 1) < 1e-12)
                #expect(abs(try #require(output.waveform.realValue(variable: branch, point: 0)) - 0.001) < 1e-12)
                let stored = try #require(output.storedDCResult)
                let cold = try JSONDecoder().decode(SPICENativeStoredDCResult.self, from: JSONEncoder().encode(stored))
                #expect(cold == stored)
            } else {
                let voltage = try #require(output.waveform.complexValue(variable: out, point: 0))
                let current = try #require(output.waveform.complexValue(variable: branch, point: 0))
                #expect(abs(voltage.real - 1) < 1e-12 && abs(voltage.imag) < 1e-12)
                #expect(abs(current.real - 0.001) < 1e-12)
                #expect(abs(current.imag - 2 * Double.pi * 1000 * 1e-6) < 1e-12)
            }
        }
    }

    @Test func actualTransientKeepsConstraintAcrossChangingAcceptedStates() async throws {
        let source = try await PreparedNativeExecutionTests().input("Short transient\nV1 in 0 PWL(0 0 1m 1 2m 0)\nRshort in tap 0\nRload tap out 1k\nCload out 0 1u\n.tran 100u 2m\n.end\n")
        let output = try await SPICENativeSimulation().execute(SPICENativeSimulation().prepare(source, limits: limits), cancellation: .init())
        let positive = try row(output, "v(in)"), negative = try row(output, "v(tap)")
        let out = try row(output, "v(out)"), reaction = try row(output, "i(rshort)")
        #expect(output.waveform.pointCount > 3 && output.waveform.sweepValues.last == 0.002)
        for point in 0..<output.waveform.pointCount {
            let a = try #require(output.waveform.realValue(variable: positive, point: point))
            let b = try #require(output.waveform.realValue(variable: negative, point: point))
            let v = try #require(output.waveform.realValue(variable: out, point: point))
            let i = try #require(output.waveform.realValue(variable: reaction, point: point))
            #expect(abs(a - b) < 1e-12 && abs(i - (b - v) / 1000) < 1e-12)
        }
        #expect(try #require(output.waveform.realValue(variable: out, point: output.waveform.pointCount - 1)) > 0.1)
    }

    @Test func concreteConstitutiveJoinDoesNotCreateIndependentVoltageSourceAuthority() async throws {
        let source = try await input()
        let owner = try NativeCircuitPreparer().prepare(ir: source.circuit, registry: .standard(),
            operatingConditions: source.configuration.options.operatingConditions(), limits: limits,
            numericalLimits: source.configuration.numericalLimits, resources: source.resources)
        #expect(try owner.withIndependentVoltageSources(cancellation: .init()) { view in
            view.sources.count == 1 && view.sources[0].instance.typeName == "vsource"
        })
        let (record, devices) = owner.takeState()
        #expect(devices.contains { $0 is BoundIdealShortResistor })
        try NativeConstitutiveInspection.validate(record: record, devices: devices, cancellation: .init())
        let cancelled = CancellationToken(); cancelled.cancel()
        do {
            try NativeConstitutiveInspection.validate(record: record, devices: devices, cancellation: cancelled)
            Issue.record("Cancelled constitutive scan succeeded")
        } catch NativeConstitutiveInspection.Failure.cancelled {}
        let controlled = try NativeCircuitPreparer().prepareNativeConstitutive(ir: source.circuit, registry: .standard(),
            operatingConditions: source.configuration.options.operatingConditions(), limits: limits,
            numericalLimits: source.configuration.numericalLimits, resources: source.resources, cancellation: .init())
        let dimension = controlled.plan.topology.dimension
        let shortIndex = try #require(controlled.plan.ir.instances.firstIndex { $0.name.lowercased() == "rshort" })
        let domain = try NativeGlobalChargeDomain(lower: (0..<dimension).map { _ in try .init(high: -2) },
            upper: (0..<dimension).map { _ in try .init(high: 2) },
            lowerContext: .init(mode: .transient, timeHigh: 0, timeLow: 0),
            upperContext: .init(mode: .transient, timeHigh: 1, timeLow: 0))
        do {
            _ = try await controlled.enclosePrescribedVoltageValues(originalDomain: domain,
                sources: [.init(deviceIndex: shortIndex, zeroVoltage: 0, oneVoltage: 1, timeOrigin: 0,
                    timeScale: 1, normalized: 0...1, leftSlope: 0...0, rightSlope: 0...0)],
                reducedCoordinates: [], capture: nil,
                limits: .init(maximumNativeTerms: 128, maximumRetainedBytes: 131072, maximumWorkspaceBytes: 131072,
                    precisionBits: 192, reductionLimits: .init(maximumAxes: 32, maximumSources: 4,
                        maximumWorkspaceBytes: 131072, maximumResultBytes: 131072)), cancellation: .init())
            Issue.record("Passive ideal short was accepted as prescribed input")
        } catch NativePrescribedVoltageFailure.invalidBinding {}
    }

    @Test func matrixLimitCancellationAndSameOwnerRetryReleaseAllNativeStorage() async throws {
        let source = try await input()
        let resources = SourceBoundaryTestResources()
        let preparer = NativeCircuitPreparer()
        do {
            _ = try preparer.prepare(ir: source.circuit, registry: .standard(),
                operatingConditions: source.configuration.options.operatingConditions(),
                limits: .init(maximumDeviceCount: 32, maximumMatrixDimension: 3, maximumAllocationBytes: 16 * 1024 * 1024),
                numericalLimits: source.configuration.numericalLimits, resources: resources)
            Issue.record("New branch escaped matrix dimension admission")
        } catch SPICENativePreparationError.capacityExceeded {}
        #expect(resources.used(.liveOwnedBytes) == 0 && resources.used(.temporaryBytes) == 0)
        resources.setCancelled(true)
        #expect(throws: SPICENativePreparationError.self) {
            _ = try preparer.prepare(ir: source.circuit, registry: .standard(),
                operatingConditions: source.configuration.options.operatingConditions(), limits: limits,
                numericalLimits: source.configuration.numericalLimits, resources: resources)
        }
        resources.setCancelled(false)
        do {
            let owner = try preparer.prepare(ir: source.circuit, registry: .standard(),
                operatingConditions: source.configuration.options.operatingConditions(), limits: limits,
                numericalLimits: source.configuration.numericalLimits, resources: resources)
            #expect(owner.plan.topology.dimension == 4)
            #expect(try owner.withIndependentVoltageSources(cancellation: .init()) { $0.sources.count } == 1)
            withExtendedLifetime(owner.record) {}
        }
        #expect(resources.used(.liveOwnedBytes) == 0 && resources.used(.temporaryBytes) == 0)
        #expect(resources.reservationCount == resources.releaseCount)
        let cancelled = CancellationToken(); cancelled.cancel()
        await #expect(throws: SPICENativeExecutionError.self) {
            _ = try await SPICENativeSimulation().execute(SPICENativeSimulation().prepare(source, limits: limits), cancellation: cancelled)
        }
    }

    @Test func directIRCannotBorrowAnUnownedOrUnmappedBranch() async throws {
        let source = try await input()
        let original = source.circuit
        let short = try #require(original.instances.first { $0.name.lowercased() == "rshort" })
        for missing in [true, false] {
            let changed = Instance(name: short.name, typeName: short.typeName, nodes: short.nodes, parameters: short.parameters,
                ownedBranches: missing ? [] : [Branch(id: 999)])
            let ir = CircuitIR(nodes: original.nodes, branches: original.branches,
                instances: original.instances.map { $0.name == short.name ? changed : $0 },
                nodeNames: original.nodeNames, branchNames: original.branchNames, evaluationEnvironment: original.evaluationEnvironment)
            do {
                _ = try NativeCircuitPreparer().prepare(ir: ir, registry: .standard(),
                    operatingConditions: source.configuration.options.operatingConditions(), limits: limits,
                    numericalLimits: source.configuration.numericalLimits, resources: SourceBoundaryTestResources())
                Issue.record("Direct IR missing explicit short topology was repaired")
            } catch SPICENativePreparationError.binding(let cause) {
                #expect(cause is DeviceBindingError)
            }
        }
    }

    @Test func redundantZeroLoopRefusesNumericalSuccess() async throws {
        let source = try await PreparedNativeExecutionTests().input("Singular zero loop\nV1 a 0 1\nR1 a b 0\nR2 b c 0\nR3 c a 0\nRload c 0 1k\n.op\n.end\n")
        do {
            _ = try await SPICENativeSimulation().execute(SPICENativeSimulation().prepare(source, limits: limits), cancellation: .init())
            Issue.record("Redundant ideal constraints returned successful waveforms")
        } catch SPICENativeExecutionError.numerical(let cause) {
            guard let numerical = cause as? AnalysisError else { throw cause }
            switch numerical {
            case .singularMatrix, .convergenceFailure: break
            default: throw numerical
            }
        }
    }
}
