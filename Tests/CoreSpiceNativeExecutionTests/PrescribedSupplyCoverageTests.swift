import CoreSpice
import CoreSpiceIO
import CoreSpiceDevices
import CoreSpiceIR
import Foundation
import Testing

@Suite("Exact prescribed supply time coverage", .timeLimit(.minutes(1)))
struct PrescribedSupplyCoverageTests {
    private let binding = SPICESupplyBinding(sourceName: "vdd", positiveNode: .init(id: 1), negativeNode: .ground)
    private func deck(_ law: String, analysis: String = ".tran 100n 3u") -> String {
        "coverage\nVDD out 0 \(law)\nR1 out 0 1k\n\(analysis)\n.end\n"
    }

    @Test func actualPWLExecutionRetainsFullLawAndRejectsGapsOrIdentityMismatch() async throws {
        let input = try await PreparedNativeExecutionTests().input(deck("PWL(0 1 1u 2 2u 1)"), supply: [binding])
        let coverage = try #require(input.configuration.prescribedSupplyCoverage.first)
        #expect(coverage.timeDomain == 0...3e-6)
        #expect(input.configuration.prescribedSupplies == [[]])
        #expect(try coverage.value(at: 0.5e-6) == 1.5)
        #expect(try coverage.value(at: 3e-6) == 1)
        try coverage.validate(binding: binding, sourceInputIdentity: input.sourceInputIdentity,
            conditionIdentity: input.configuration.identity, covering: 0...3e-6)
        #expect(throws: SPICEPrescribedSupplyCoverage.Failure.missingTimeCoverage) {
            try coverage.value(at: 3.1e-6)
        }
        #expect(throws: SPICEPrescribedSupplyCoverage.Failure.missingTimeCoverage) {
            try coverage.validate(binding: binding, sourceInputIdentity: input.sourceInputIdentity,
                conditionIdentity: input.configuration.identity, covering: 0...4e-6)
        }
        let changed = try await PreparedNativeExecutionTests().input(deck("PWL(0 1 1u 3 2u 1)"), supply: [binding])
        #expect(input.sourceInputIdentity != changed.sourceInputIdentity)
        #expect(input.configuration.identity != changed.configuration.identity)
        #expect(throws: SPICEPrescribedSupplyCoverage.Failure.sourceMismatch) {
            try coverage.validate(binding: binding, sourceInputIdentity: changed.sourceInputIdentity,
                conditionIdentity: input.configuration.identity, covering: 0...3e-6)
        }
        #expect(throws: SPICEPrescribedSupplyCoverage.Failure.conditionMismatch) {
            try coverage.validate(binding: binding, sourceInputIdentity: input.sourceInputIdentity,
                conditionIdentity: changed.configuration.identity, covering: 0...3e-6)
        }
        let native = SPICENativeSimulation()
        let prepared = try native.prepare(input, limits: .init(maximumDeviceCount: 32,
            maximumMatrixDimension: 32, maximumAllocationBytes: 16 * 1024 * 1024))
        let output = try await native.execute(prepared, cancellation: .init())
        let voltage = try #require(output.waveform.variables.firstIndex { $0.name.lowercased() == "v(out)" })
        for (point, time) in output.waveform.sweepValues.enumerated() {
            #expect(abs(try #require(output.waveform.realValue(variable: voltage, point: point)) - coverage.value(at: time)) < 1e-8)
        }
        #expect(output.waveform.sweepValues.last == coverage.timeDomain.upperBound)
    }

    @Test func exactReferenceRequiresEveryCanonicalSegmentAndPreservesDCSweep() async throws {
        let fixture = PreparedNativeExecutionTests()
        for law in ["PWL(0 2 1u 2 2u 2)", "PULSE(2 2 0 1n 1n 1u 2u)", "SIN(2 0 1meg)", "PULSE(2 3 4u 1n 1n 1u 2u)"] {
            let input = try await fixture.input(deck(law), supply: [binding],
                policy: .requireExactReference(temperatureCelsius: 27, supplyVoltage: 2))
            #expect(input.configuration.prescribedSupplyCoverage.count == 1)
        }
        // Endpoints alone would miss the interior PWL and sinusoidal excursions.
        for law in ["PWL(0 2 1u 3 2u 2)", "PULSE(2 3 1u 1n 1n 1u 2u)", "SIN(2 1 1meg)"] {
            do {
                _ = try await fixture.input(deck(law), supply: [binding],
                    policy: .requireExactReference(temperatureCelsius: 27, supplyVoltage: 2))
                Issue.record("A varying law passed exact reference equality")
            } catch SPICESimulationPreparationError.conditionMismatch {}
        }
        let dc = try await fixture.input(deck("2", analysis: ".dc VDD 1 3 1"), supply: [binding])
        #expect(dc.configuration.prescribedSupplies == [[1, 2, 3]])
        #expect(dc.configuration.prescribedSupplyCoverage.isEmpty)
        do {
            _ = try await fixture.input(deck("2", analysis: ".dc VDD 1 3 1"), supply: [binding],
                policy: .requireExactReference(temperatureCelsius: 27, supplyVoltage: 2))
            Issue.record("DC override schedule was reduced to its original source value")
        } catch SPICESimulationPreparationError.conditionMismatch {}
    }

    @Test func canonicalConstantChecksRespectPulseBoundariesAndCompleteTimeArithmetic() async throws {
        let highPlateau = Waveform.pulse(v1: 1, v2: 2, delay: 0, rise: 0, fall: 1, width: 2, period: 4)
        #expect(try highPlateau.constantValue(through: 2) == 2)
        #expect(try highPlateau.constantValue(through: 2.1) == nil)
        let highCycle = Waveform.pulse(v1: 1, v2: 2, delay: 0, rise: 0, fall: 0, width: 2, period: 2)
        #expect(try highCycle.constantValue(through: 10) == 2)
        let jump = Waveform.pulse(v1: 1, v2: 2, delay: 1, rise: 0, fall: 0, width: 1, period: 2)
        #expect(try jump.constantValue(through: 1) == nil)
        let ramp = Waveform.pulse(v1: 1, v2: 2, delay: 1, rise: 1, fall: 0, width: 1, period: 2)
        #expect(try ramp.constantValue(through: 1) == 1)
        #expect(try ramp.constantValue(through: 1.1) == nil)
        let fixture = PreparedNativeExecutionTests()
        let uic = try await fixture.input(deck("PWL(0 2 1u 2)", analysis: ".tran 100n 3u UIC"), supply: [binding])
        #expect(uic.configuration.prescribedSupplyCoverage.first?.timeDomain == 0...3e-6)
        let fourier = try await fixture.input(deck("PWL(0 2 1u 2)", analysis: ".tran 100n 3u\n.four 1meg V(out)"), supply: [binding], index: 1)
        #expect(fourier.configuration.prescribedSupplyCoverage.first?.timeDomain == 0...3e-6)
        do {
            _ = try await fixture.input(deck("SIN(2 0 1e200)", analysis: ".tran 1 1e200"), supply: [binding])
            Issue.record("An overflowing source argument was admitted as full time coverage")
        } catch SPICESimulationPreparationError.lowering(let error) {
            #expect(error as? WaveformError == .invalidDomain)
        }
    }

    @Test func waveformAdmissionChecksCancellationWithinTheRetainedPointTraversal() throws {
        enum Stop: Error { case cancelled }
        let source = Instance(name: "vdd", typeName: "vsource", nodes: [.init(id: 1), .ground],
            parameters: ["pwl": .realVector([0, 1, 1, 2, 2, 3])])
        var checks = 0
        #expect(throws: Stop.self) {
            try VoltageSourceDescriptor().prescribedWaveform(for: source) {
                checks += 1
                if checks == 3 { throw Stop.cancelled }
            }
        }
        #expect(checks == 3)
    }

    @Test func nontransientCanonicalSourcesUseTheActualTimeZeroBias() async throws {
        let fixture = PreparedNativeExecutionTests()
        for analysis in [".op", ".ac lin 2 1k 2k"] {
            for law in ["PWL(0 2 1u 3)", "SIN(2 1 1meg)", "PULSE(2 3 1u 1n 1n 1u 2u)"] {
                let input = try await fixture.input(deck(law, analysis: analysis), supply: [binding],
                    policy: .requireExactReference(temperatureCelsius: 27, supplyVoltage: 2))
                let coverage = try #require(input.configuration.prescribedSupplyCoverage.first)
                #expect(coverage.timeDomain == 0...0)
                #expect(input.configuration.prescribedSupplies == [[2]])
                #expect(try coverage.value(at: 0) == 2)
                #expect(throws: SPICEPrescribedSupplyCoverage.Failure.missingTimeCoverage) {
                    try coverage.value(at: 1e-6)
                }
                let native = SPICENativeSimulation()
                let output = try await native.execute(native.prepare(input, limits: .init(maximumDeviceCount: 32,
                    maximumMatrixDimension: 32, maximumAllocationBytes: 16 * 1024 * 1024)), cancellation: .init())
                #expect(abs(try #require(output.operatingPoint).voltage(at: binding.positiveNode) - 2) < 1e-8)
                do {
                    _ = try await fixture.input(deck(law, analysis: analysis), supply: [binding],
                        policy: .requireExactReference(temperatureCelsius: 27, supplyVoltage: 3))
                    Issue.record("A time-zero supply bias passed a different exact reference")
                } catch SPICESimulationPreparationError.conditionMismatch {}
            }
        }
    }

    @Test func DCSweptBindingCannotShiftTheOtherCanonicalSupplyLaw() async throws {
        let secondary = SPICESupplyBinding(sourceName: "vbias", positiveNode: .init(id: 2), negativeNode: .ground)
        let text = "two supplies\nVDD out 0 2\nVBIAS bias 0 PWL(0 2 1u 3)\nR1 out bias 1k\n.dc VDD 1 2 1\n.end\n"
        let fixture = PreparedNativeExecutionTests()
        let input = try await fixture.input(text, supply: [binding, secondary])
        #expect(input.configuration.prescribedSupplies == [[1, 2], [2]])
        let coverage = try #require(input.configuration.prescribedSupplyCoverage.first)
        #expect(input.configuration.prescribedSupplyCoverage.count == 1)
        #expect(coverage.binding == secondary && coverage.timeDomain == 0...0)
        #expect(try coverage.value(at: 0) == 2)
        try coverage.validate(binding: secondary, sourceInputIdentity: input.sourceInputIdentity,
            conditionIdentity: input.configuration.identity, covering: 0...0)
        #expect(throws: SPICEPrescribedSupplyCoverage.Failure.sourceMismatch) {
            try coverage.validate(binding: binding, sourceInputIdentity: input.sourceInputIdentity,
                conditionIdentity: input.configuration.identity, covering: 0...0)
        }
        let native = SPICENativeSimulation()
        let output = try await native.execute(native.prepare(input, limits: .init(maximumDeviceCount: 32,
            maximumMatrixDimension: 32, maximumAllocationBytes: 16 * 1024 * 1024)), cancellation: .init())
        let bias = try #require(output.waveform.variables.firstIndex { $0.name.lowercased() == "v(bias)" })
        for point in 0..<output.waveform.pointCount {
            #expect(abs(try #require(output.waveform.realValue(variable: bias, point: point)) - 2) < 1e-8)
        }
        let constantSweep = try await fixture.input(text.replacingOccurrences(of: ".dc VDD 1 2 1", with: ".dc VDD 2 2 1"),
            supply: [binding, secondary], policy: .requireExactReference(temperatureCelsius: 27, supplyVoltage: 2))
        #expect(constantSweep.configuration.prescribedSupplies == [[2], [2]])
        do {
            _ = try await fixture.input(text, supply: [binding, secondary],
                policy: .requireExactReference(temperatureCelsius: 27, supplyVoltage: 2))
            Issue.record("Named DC source overrides were omitted from exact reference comparison")
        } catch SPICESimulationPreparationError.conditionMismatch {}
    }

    @Test func coverageLeaseSurvivesLastInputAndResourceFailuresReleaseEverything() async throws {
        let resources = SourceBoundaryTestResources()
        var input: PreparedSPICESimulation? = try await PreparedNativeExecutionTests().input(deck("PWL(0 1 1u 2)"),
            resources: resources, supply: [binding])
        var retained = input?.configuration.prescribedSupplyCoverage.first
        input = nil
        #expect(resources.used(.liveOwnedBytes) > 0)
        #expect(try retained?.value(at: 0.5e-6) == 1.5)
        withExtendedLifetime(retained) {}
        retained = nil
        #expect(resources.used(.liveOwnedBytes) == 0)
        for failed in [SourceBoundaryTestResources(liveLimit: 1000), SourceBoundaryTestResources(workLimit: 20)] {
            await #expect(throws: (any Error).self) {
                _ = try await PreparedNativeExecutionTests().input(deck("PWL(0 1 1u 2)"), resources: failed, supply: [binding])
            }
            #expect(failed.used(.liveOwnedBytes) == 0 && failed.used(.temporaryBytes) == 0)
        }
        let cancelled = SourceBoundaryTestResources(); cancelled.setCancelled(true)
        await #expect(throws: (any Error).self) {
            _ = try await PreparedNativeExecutionTests().input(deck("PWL(0 1 1u 2)"), resources: cancelled, supply: [binding])
        }
        #expect(cancelled.used(.liveOwnedBytes) == 0)
        let pairs = (0..<260).map { "\($0)u 1" }.joined(separator: " ")
        do {
            _ = try await PreparedNativeExecutionTests().input(deck("PWL(\(pairs))"), supply: [binding])
            Issue.record("PWL condition coverage exceeded its element admission")
        } catch SPICESimulationPreparationError.resource(let error) {
            guard let capacity = error as? SPICESimulationCapacityError,
                  case .elements(boundary: .prescribedSupplyPoints, limit: 512, requested: 520) = capacity else {
                Issue.record("Unexpected capacity cause: \(error)"); return
            }
        }
    }
}
