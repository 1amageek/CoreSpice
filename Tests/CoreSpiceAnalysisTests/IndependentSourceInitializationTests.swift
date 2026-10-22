import CoreSpiceCompile
import CoreSpiceDevices
import CoreSpiceEvent
import CoreSpiceIR
@testable import CoreSpiceAnalysis
import Testing

@Suite("Independent source initial operating-point mode", .timeLimit(.minutes(1)))
struct IndependentSourceInitializationTests {
    private func limits() -> TransientExecutionLimits {
        .init(maximumAcceptedSteps: 100, maximumSolveAttempts: 1000, maximumNewtonIterations: 10000,
            maximumSavedScalars: 10000, maximumMatrixDimension: 8, maximumWorkUnits: 1000000, maximumBreakpoints: 16)
    }
    @Test(arguments: [true, false])
    func transientInitializationUsesWaveAtZeroAndLeavesOrdinaryBiasUnchanged(voltage: Bool) async throws {
        var netlist = Netlist()
        let output = netlist.node("out")
        if voltage { _ = netlist.branch() }
        try netlist.addInstance(name: "S", typeName: voltage ? "vsource" : "isource", nodes: ["out", "0"],
            parameters: [voltage ? "v" : "i": .real(2), voltage ? "vo" : "io": .real(0),
                voltage ? "va" : "ia": .real(1), "freq": .real(1), "td": .real(1), "phase": .real(90)])
        try netlist.addInstance(name: "R", typeName: "resistor", nodes: ["out", "0"], parameters: ["r": .real(1)])
        let (plan, devices) = try CircuitFactory.compile(netlist)
        let sign = voltage ? 1.0 : -1.0
        for precision in [DCPrecisionMode.binary64, .automatic] {
            let ordinary = try await DCAnalysis(config: .init(gmin: 0), precisionMode: precision).run(
                plan: plan, devices: devices, solver: SparseLUSolver(), observer: nil, cancellation: .init())
            #expect(abs(try ordinary.voltage(at: output) - sign * 2) < 1e-10)
            var initial = DCAnalysis(config: .init(gmin: 0), precisionMode: precision)
            initial.independentSourceMode = .transientInitialization
            let selected = try await initial.run(plan: plan, devices: devices, solver: SparseLUSolver(), observer: nil, cancellation: .init())
            #expect(abs(try selected.voltage(at: output) - sign) < 1e-10)
        }
        let config = TransientConfig(stopTime: 0.1, executionLimits: limits(), maxTimeStep: 0.05,
            initialTimeStep: 0.05, preferredMethod: .backwardEuler)
        let result = try await TransientAnalysis(config: config, convergenceConfig: .init(gmin: 0)).run(
            plan: plan, devices: devices, solver: SparseLUSolver(), observer: nil, cancellation: .init())
        #expect(abs(try #require(result.operatingPoint).voltage(at: output) - sign) < 1e-10)
        let index = try #require(plan.topology.variableMap[.nodeVoltage(output)])
        #expect(abs(result.solutionTrace.rowMajorValues[index] - sign) < 1e-10)
        let cancelled = CancellationToken()
        cancelled.cancel()
        do {
            _ = try await TransientAnalysis(config: config).run(plan: plan, devices: devices,
                solver: SparseLUSolver(), observer: nil, cancellation: cancelled)
            Issue.record("Expected cancellation before initial operating-point execution")
        } catch AnalysisError.cancelled {}
        var scarce = config
        var ceilings = limits()
        ceilings.maximumSavedScalars = 1
        scarce.executionLimits = ceilings
        do {
            _ = try await TransientAnalysis(config: scarce).run(plan: plan, devices: devices,
                solver: SparseLUSolver(), observer: nil, cancellation: .init())
            Issue.record("Expected initial saved-state admission refusal")
        } catch TransientExecutionError.limitExceeded(let resource, _, _) {
            #expect(resource == "savedScalars")
        }
        let fresh = try await DCAnalysis(config: .init(gmin: 0)).run(plan: plan, devices: devices,
            solver: SparseLUSolver(), observer: nil, cancellation: .init())
        #expect(abs(try fresh.voltage(at: output) - sign * 2) < 1e-10)
        if !voltage {
            var uic = config; uic.useInitialConditions = true; uic.initialNodeVoltages = [output: 0.25]
            let explicit = try await TransientAnalysis(config: uic, convergenceConfig: .init(gmin: 0)).run(
                plan: plan, devices: devices, solver: SparseLUSolver(), observer: nil, cancellation: .init())
            #expect(explicit.operatingPoint == nil)
            #expect(explicit.solutionTrace.rowMajorValues[index] == 0.25)
        }
    }
}
