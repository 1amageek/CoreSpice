import Testing
import Synchronization
@testable import CoreSpiceAnalysis
@testable import CoreSpiceCompile
import CoreSpiceDevices
import CoreSpiceIR
import CoreSpiceEvent

@Suite("Newton simultaneous voltage limiting", .timeLimit(.minutes(1)))
struct NewtonVoltageLimitingTests {
    @Test("Shared diode terminals retain every limiter constraint independent of device order")
    func coupledDiodeTerminals() throws {
        var netlist = Netlist()
        let input = netlist.node("in")
        let n1 = netlist.node("n1"), n2 = netlist.node("n2"), n3 = netlist.node("n3")
        _ = netlist.branch()
        try netlist.addInstance(name: "V1", typeName: "vsource", nodes: ["in", "0"], parameters: ["v": .real(3)])
        try netlist.addInstance(name: "R1", typeName: "resistor", nodes: ["in", "n1"], parameters: ["r": .real(1000)])
        for (name, positive, negative) in [("D1", "n1", "n2"), ("D2", "n2", "n3"), ("D3", "n3", "0")] {
            try netlist.addInstance(name: name, typeName: "diode", nodes: [positive, negative], parameters: [:])
        }
        let (plan, devices) = try CircuitFactory.compile(netlist)
        let map = plan.topology.variableMap, count = plan.topology.dimension
        var previous = [Double](repeating: 0, count: count)
        var raw = previous
        for (node, old, proposed) in [(input, 3.0, 3.0), (n1, 3.3, 3.3),
            (n2, 3.49463, 3.020436292659e12), (n3, 0.297511, 3.020436292656e12)] {
            let index = try #require(map[.nodeVoltage(node)])
            previous[index] = old; raw[index] = proposed
        }
        let diodeDevices = devices.filter { $0 is any VoltageLimitingDevice }
        var sequential = raw
        for device in diodeDevices {
            (device as? any VoltageLimitingDevice)?.limitVoltages(solution: &sequential, previousSolution: previous)
        }
        let sequentialState = SolutionState(variables: sequential, variableMap: map)
        var stamper = MatrixStamper(variableMap: map, stampMatrix: { _, _, _ in }, stampRHS: { _, _ in })
        #expect(throws: DiodeNumericalFailure.nonfiniteEvaluation) {
            for device in diodeDevices { try device.stampDC(into: &stamper, state: sequentialState) }
        }
        var expected: [Double]?
        for ordered in [diodeDevices, Array(diodeDevices.reversed())] {
            var candidate = previous, scratch = previous
            let alpha = try #require(NewtonVoltageLimiting.apply(raw: raw, previous: previous,
                candidate: &candidate, scratch: &scratch, devices: ordered, firstIteration: false,
                damping: 0.1, maxProbes: 100, executionBudget: nil, cancellation: CancellationToken()))
            #expect(alpha > 0 && alpha < 0.1)
            for device in ordered {
                scratch = candidate
                (device as? any VoltageLimitingDevice)?.limitVoltages(solution: &scratch, previousSolution: previous)
                #expect(scratch == candidate)
                try device.stampDC(into: &stamper, state: SolutionState(variables: candidate, variableMap: map))
            }
            if let expected { #expect(candidate == expected) }
            expected = candidate
        }
    }

    @Test("First-iteration eligibility and adaptive damping are retained")
    func firstIterationEligibility() throws {
        let device = ProbeDevice(first: false)
        var candidate = [0.0], scratch = candidate
        let first = try NewtonVoltageLimiting.apply(raw: [100], previous: [0], candidate: &candidate,
            scratch: &scratch, devices: [device], firstIteration: true, damping: 0.5,
            maxProbes: 100, executionBudget: nil, cancellation: CancellationToken())
        #expect(first == 0.5 && candidate == [50])
        let later = try #require(NewtonVoltageLimiting.apply(raw: [100], previous: [0], candidate: &candidate,
            scratch: &scratch, devices: [device], firstIteration: false, damping: 0.5,
            maxProbes: 100, executionBudget: nil, cancellation: CancellationToken()))
        #expect(later <= 0.01 && candidate[0] <= 1)
    }

    @Test("Probe exhaustion restores the previous point")
    func exhaustion() throws {
        var candidate = [7.0], scratch = candidate
        let alpha = try NewtonVoltageLimiting.apply(raw: [100], previous: [0], candidate: &candidate,
            scratch: &scratch, devices: [ProbeDevice()], firstIteration: false, damping: 1,
            maxProbes: 1, executionBudget: nil, cancellation: CancellationToken())
        #expect(alpha == nil && candidate == [0])
    }

    @Test("Nonfinite raw and device output fail explicitly", arguments: [false, true])
    func nonfinite(_ deviceOutput: Bool) throws {
        var candidate = [0.0], scratch = candidate
        do {
            _ = try NewtonVoltageLimiting.apply(raw: [deviceOutput ? 0.5 : .infinity], previous: [0],
                candidate: &candidate, scratch: &scratch, devices: [ProbeDevice(nonfinite: deviceOutput)],
                firstIteration: false, damping: 1, maxProbes: 100, executionBudget: nil,
                cancellation: CancellationToken(), iteration: 7)
            Issue.record("Expected nonfinite limiting failure")
        } catch AnalysisError.nonFiniteSolution(let iteration, let index, let value) {
            #expect(iteration == 7 && index == 0 && value.isInfinite)
        }
    }

    @Test("Cancellation before and during a limiter propagates", arguments: [false, true])
    func cancellation(_ during: Bool) throws {
        let token = CancellationToken()
        if !during { token.cancel() }
        var candidate = [0.0], scratch = candidate
        do {
            _ = try NewtonVoltageLimiting.apply(raw: [0.5], previous: [0], candidate: &candidate,
                scratch: &scratch, devices: [ProbeDevice(cancellation: during ? token : nil)],
                firstIteration: false, damping: 1, maxProbes: 100, executionBudget: nil, cancellation: token)
            Issue.record("Expected cancellation")
        } catch AnalysisError.cancelled {}
    }

    @Test("Every probe charges work before invoking the device")
    func workAdmission() throws {
        let limits = TransientExecutionLimits(maximumAcceptedSteps: 10, maximumSolveAttempts: 10,
            maximumNewtonIterations: 10, maximumSavedScalars: 100, maximumMatrixDimension: 10,
            maximumWorkUnits: 1000, maximumBreakpoints: 10)
        let baseline = try TransientExecutionBudget(limits: limits, dimension: 1, nonZeroCount: 1, deviceCount: 1)
        var candidate = [0.0], scratch = candidate
        _ = try NewtonVoltageLimiting.apply(raw: [0.5], previous: [0], candidate: &candidate,
            scratch: &scratch, devices: [ProbeDevice()], firstIteration: false, damping: 1,
            maxProbes: 100, executionBudget: baseline, cancellation: CancellationToken())
        let work = baseline.statistics.workUnits
        #expect(work > 0 && baseline.statistics.solveAttempts == 0 && baseline.statistics.newtonIterations == 0)
        let budget = try TransientExecutionBudget(limits: limits, dimension: 1, nonZeroCount: 1, deviceCount: 1)
        try budget.chargeWork(limits.maximumWorkUnits - work + 1)
        let calls = Calls()
        do {
            _ = try NewtonVoltageLimiting.apply(raw: [0.5], previous: [0], candidate: &candidate,
                scratch: &scratch, devices: [ProbeDevice(calls: calls)], firstIteration: false,
                damping: 1, maxProbes: 100, executionBudget: budget, cancellation: CancellationToken())
            Issue.record("Expected work quota failure before device invocation")
        } catch TransientExecutionError.limitExceeded(let resource, _, _) {
            #expect(resource == "workUnits" && calls.count.withLock { $0 } == 0)
        }
    }

    private final class Calls: Sendable {
        let count = Mutex(0)
    }

    private struct ProbeDevice: VoltageLimitingDevice {
        var first = true
        var nonfinite = false
        var cancellation: CancellationToken?
        var calls: Calls?
        var instance: Instance { Instance(name: "limiter", typeName: "test", nodes: [], parameters: [:]) }
        var limitsFirstIteration: Bool { first }
        func limitVoltages(solution: inout [Double], previousSolution: [Double]) {
            calls?.count.withLock { $0 += 1 }
            cancellation?.cancel()
            solution[0] = nonfinite ? .infinity : min(previousSolution[0] + 1, solution[0])
        }
        func stampDC(into stamper: inout MatrixStamper, state: SolutionState) throws {}
        func stampAC(into stamper: inout ComplexMatrixStamper, state: SolutionState, omega: Double) throws {}
        func stampTransient(into stamper: inout MatrixStamper, state: SolutionState, integration: IntegrationState) throws {}
        func checkConvergence(state: SolutionState, previousState: SolutionState) -> ConvergenceResult { .converged }
    }
}
