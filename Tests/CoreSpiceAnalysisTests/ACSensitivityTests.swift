import Testing
@testable import CoreSpiceAnalysis
@testable import CoreSpiceCompile
@testable import CoreSpiceIR
@testable import CoreSpiceEvent

@Suite("AC Sensitivity Tests")
struct ACSensitivityTests {
    @Test(arguments: [1e-6, 1e-12, 1e-15])
    func scaledShuntCapacitanceUsesRelativeSteps(_ capacitance: Double) async throws {
        var netlist = Netlist()
        let _ = netlist.node("in")
        let output = netlist.node("out")
        let _ = netlist.branch(name: "V1")
        try netlist.addInstance(name: "V1", typeName: "vsource", nodes: ["in", "0"],
            parameters: ["v": .real(0), "ac": .real(1)])
        try netlist.addInstance(name: "R1", typeName: "resistor", nodes: ["in", "out"],
            parameters: ["r": .real(1000)])
        try netlist.addInstance(name: "C1", typeName: "capacitor", nodes: ["out", "0"],
            parameters: ["c": .real(capacitance)])
        let (plan, devices) = try CircuitFactory.compile(netlist)
        let frequency = 1e-4 / capacitance
        let automatic = ACSensitivityAnalysis(outputPositiveNode: output, sweep: .single(frequency))
        let result = try await automatic.run(plan: plan, devices: devices, solver: SparseLUSolver(),
            observer: nil, cancellation: .init())
        let zero = try #require(result.sensitivities.first { $0.deviceName == "V1" && $0.parameterName == "v" })
        #expect(zero.perturbedValue == 1e-12)
        let entry = try #require(result.sensitivities.first { $0.deviceName == "C1" })
        #expect(entry.perturbedValue == capacitance + capacitance * 1e-6)
        let observed = try #require(entry.sensitivities.first)
        let factor = 2 * Double.pi * frequency * 1000
        let denominator = ComplexPair(real: 1, imag: factor * capacitance)
        let expected = ComplexPair(imag: -factor) / (denominator * denominator)
        #expect(abs(observed.real - expected.real) < max(1e-10, abs(expected.real) * 1e-3))
        #expect(abs(observed.imag - expected.imag) < max(1e-10, abs(expected.imag) * 1e-3))

        let explicit = ACSensitivityAnalysis(outputPositiveNode: output, sweep: .single(frequency),
            minimumPerturbation: 1e-12)
        let prior = try await explicit.run(plan: plan, devices: devices, solver: SparseLUSolver(),
            observer: nil, cancellation: .init())
        let floored = try #require(prior.sensitivities.first { $0.deviceName == "C1" })
        #expect(floored.perturbedValue == capacitance + max(1e-12, capacitance * 1e-6))
    }

    @Test
    func relativeStepRefusesAnUnchangedReplacement() async throws {
        var netlist = Netlist()
        let output = netlist.node("out")
        try netlist.addInstance(name: "R1", typeName: "resistor", nodes: ["out", "0"],
            parameters: ["r": .real(1)])
        let (plan, devices) = try CircuitFactory.compile(netlist)
        let analysis = ACSensitivityAnalysis(outputPositiveNode: output, sweep: .single(10),
            perturbationFraction: Double.leastNonzeroMagnitude)
        do {
            _ = try await analysis.run(plan: plan, devices: devices, solver: SparseLUSolver(),
                observer: nil, cancellation: .init())
            Issue.record("Accepted an unrepresentable relative step")
        } catch AnalysisError.invalidConfiguration(let reason) {
            #expect(reason.contains("not representable"))
        }
    }

    @Test
    func feedForwardCapacitanceRetainsSmallInPhaseDerivative() async throws {
        var netlist = Netlist()
        let _ = netlist.node("in")
        let output = netlist.node("out")
        let _ = netlist.branch(name: "V1")
        try netlist.addInstance(name: "V1", typeName: "vsource", nodes: ["in", "0"],
            parameters: ["v": .real(1), "ac": .real(1)])
        try netlist.addInstance(name: "R1", typeName: "resistor", nodes: ["in", "out"],
            parameters: ["r": .real(1000)])
        try netlist.addInstance(name: "C1", typeName: "capacitor", nodes: ["in", "out"],
            parameters: ["c": .real(1e-6)])
        try netlist.addInstance(name: "R2", typeName: "resistor", nodes: ["out", "0"],
            parameters: ["r": .real(2000)])
        let (plan, devices) = try CircuitFactory.compile(netlist)
        let frequency = 1e6
        let result = try await ACSensitivityAnalysis(outputPositiveNode: output, sweep: .single(frequency))
            .run(plan: plan, devices: devices, solver: SparseLUSolver(), observer: nil, cancellation: .init())
        let entry = try #require(result.sensitivities.first { $0.deviceName == "C1" && $0.parameterName == "c" })
        let observed = try #require(entry.sensitivities.first)
        let omega = 2 * Double.pi * frequency
        let total = ComplexPair(real: 1.0 / 1000 + 1.0 / 2000, imag: omega * 1e-6)
        let expected = ComplexPair(imag: omega / 2000) / (total * total)
        #expect(abs(observed.real - expected.real) < max(1e-10, abs(expected.real) * 1e-3))
        #expect(abs(observed.imag - expected.imag) < max(1e-10, abs(expected.imag) * 1e-3))
    }

    @Test
    func rcLowPassResistanceSensitivityMatchesAnalyticDerivative() async throws {
        var netlist = Netlist()
        let _ = netlist.node("in")
        let output = netlist.node("out")
        let _ = netlist.branch(name: "V1")
        try netlist.addInstance(
            name: "V1",
            typeName: "vsource",
            nodes: ["in", "0"],
            parameters: ["v": .real(0.0), "ac": .real(1.0)]
        )
        try netlist.addInstance(
            name: "R1",
            typeName: "resistor",
            nodes: ["in", "out"],
            parameters: ["r": .real(1_000.0)]
        )
        try netlist.addInstance(
            name: "C1",
            typeName: "capacitor",
            nodes: ["out", "0"],
            parameters: ["c": .real(1e-6)]
        )
        let (plan, devices) = try CircuitFactory.compile(netlist)
        let frequency = 100.0
        let result = try await ACSensitivityAnalysis(
            outputPositiveNode: output,
            sweep: .single(frequency)
        ).run(
            plan: plan,
            devices: devices,
            solver: SparseLUSolver(),
            observer: nil,
            cancellation: CancellationToken()
        )

        let resistance = try #require(result.sensitivities.first {
            $0.deviceName == "R1" && $0.parameterName == "r"
        })
        let observed = try #require(resistance.sensitivities.first)
        let omegaC = 2.0 * Double.pi * frequency * 1e-6
        let denominator = ComplexPair(real: 1.0, imag: omegaC * 1_000.0)
        let expected = ComplexPair(real: 0.0, imag: -omegaC)
            / (denominator * denominator)

        #expect(abs(observed.real - expected.real) < max(abs(expected.real) * 1e-3, 1e-10))
        #expect(abs(observed.imag - expected.imag) < max(abs(expected.imag) * 1e-3, 1e-10))
        #expect(result.sensitivities.contains {
            $0.deviceName == "V1"
                && $0.parameterName == "v"
                && $0.nominalValue == 0.0
        })
    }

    @Test
    func differentialRefinementUsesTheExistingSolveBudget() async throws {
        var netlist = Netlist()
        let input = netlist.node("in")
        let output = netlist.node("out")
        let _ = netlist.branch(name: "V1")
        try netlist.addInstance(name: "V1", typeName: "vsource", nodes: ["in", "0"],
            parameters: ["v": .real(1), "ac": .real(1)])
        try netlist.addInstance(name: "R1", typeName: "resistor", nodes: ["in", "out"], parameters: ["r": .real(1000)])
        try netlist.addInstance(name: "R2", typeName: "resistor", nodes: ["out", "0"], parameters: ["r": .real(2000)])
        let (plan, devices) = try CircuitFactory.compile(netlist)
        func budget(_ attempts: Int) throws -> TransientExecutionBudget {
            let limits = TransientExecutionLimits(maximumAcceptedSteps: 100, maximumSolveAttempts: attempts,
                maximumNewtonIterations: 100, maximumSavedScalars: 1000, maximumMatrixDimension: 8,
                maximumWorkUnits: 10000000, maximumBreakpoints: 10)
            return try TransientExecutionBudget(limits: limits, dimension: plan.topology.dimension,
                nonZeroCount: plan.matrixStructure.nonZeroCount, deviceCount: devices.count)
        }
        var analysis = ACAnalysis(sweep: .single(100))
        let ordinary = try budget(100)
        analysis.executionBudget = ordinary
        let raw = try await analysis.run(plan: plan, devices: devices, solver: SparseLUSolver(),
            observer: nil, cancellation: .init())
        let attempts = ordinary.statistics.solveAttempts
        let selected = (positive: output, reference: input, retainedPerPoint: 4)
        analysis.executionBudget = try budget(attempts)
        do {
            _ = try await analysis.solve(plan: plan, devices: devices, solver: SparseLUSolver(),
                observer: nil, cancellation: .init(), selection: selected)
            Issue.record("Correction bypassed the solve ceiling")
        } catch TransientExecutionError.limitExceeded(let resource, let limit, let requested) {
            #expect(resource == "solveAttempts" && limit == attempts && requested == attempts + 1)
        }
        let admitted = try budget(attempts + 1)
        analysis.executionBudget = admitted
        let refined = try await analysis.solve(plan: plan, devices: devices, solver: SparseLUSolver(),
            observer: nil, cancellation: .init(), selection: selected)
        #expect(refined.result.solutions == raw.solutions)
        #expect(admitted.statistics.solveAttempts == attempts + 1)
        #expect(admitted.statistics.savedScalars == ordinary.statistics.savedScalars + 2)
        #expect(admitted.statistics.workUnits > ordinary.statistics.workUnits)
        let adjustment = try #require(refined.corrections.first)
        let positive = try raw.voltage(at: output, frequencyIndex: 0)
        let reference = try raw.voltage(at: input, frequencyIndex: 0)
        #expect(abs((positive.real - reference.real) + adjustment.real + 1.0 / 3.0) < 1e-15)
        #expect(adjustment.imag == 0)
    }

    @Test
    func resultRejectsMismatchedFrequencyData() {
        #expect(throws: AnalysisError.self) {
            _ = try ACSensitivityResult(
                outputVariable: "V(out)",
                frequencies: [1.0],
                baselineValues: [],
                sensitivities: []
            )
        }
    }
}
