import Testing
import CoreSpiceCompile
import CoreSpiceDevices
import CoreSpiceEvent
import CoreSpiceIR
@testable import CoreSpiceAnalysis

@Suite(.timeLimit(.minutes(1)))
struct TrapezoidalResidualTests {
    // One Newton step from 1 to 1 - d leaves exactly d squared.
    private struct Quadratic: TrapezoidalResidualCoupling {
        let combinesAdjacentResiduals: Bool

        func accumulateResidual(state: SolutionState, integration: IntegrationState,
                                add: (Int, Double) -> Void) throws {
            let x = state.variables[0]
            add(0, x * x - (1 - 2 * 0x1p-20))
        }

        func validate(state: SolutionState, integration: IntegrationState) throws {
            try accumulateResidual(state: state, integration: integration) { _, residual in
                #expect(abs(residual + 0x1p-40) <= 1e-12)
            }
        }
    }

    private func solve(method: IntegrationMethod = .trapezoidal, coupled: Bool = true,
                       limit: Int = 4, tolerance: Double = 1e-12,
                       budget: TransientExecutionBudget? = nil) async throws
        -> (solution: [Double], iterations: Int) {
        let structure = try SparseStructure(dimension: 1, rowPointers: [0, 1], columnIndices: [0])
        var matrix = SparseMatrix(structure: structure)
        var rhs = [0.0]
        var solver: any LinearSolver = SparseLUSolver()
        let map = [MNAVariable.nodeVoltage(Node(id: 1)): 0]
        let policy = try DCEquationPolicy(rows: [
            .init(kind: .electricalPotential, variableAbsoluteTolerance: 1e-6, equationAbsoluteTolerance: tolerance)
        ])
        let evaluator = TransientStepPhysicalResidualEvaluator(
            evaluator: Quadratic(combinesAdjacentResiduals: coupled),
            acceptedState: SolutionState(variables: [1], variableMap: map), variableMap: map,
            integration: .init(method: method, timeStep: 1, currentTime: 2, previousTimeStep: 1))
        var newton = NewtonRaphsonSolver(config: .init(maxIterations: limit, gmin: 0),
            equationPolicy: policy, physicalResidualEvaluator: evaluator)
        newton.executionBudget = budget
        return try await newton.solve(initialGuess: [1],
                matrix: &matrix, rhs: &rhs, devices: [], variableMap: map, solver: &solver,
                stampFunction: { stamper, state in
                    stamper.stampMatrix(0, 0, 2 * state.variables[0])
                }, observer: nil, analysisID: .init(), cancellation: .init())
    }

    @Test func reducesNewlyAdmittedErrorBeforeAdjacentBalance() async throws {
        let result = try await solve()
        #expect(result.iterations == 2)
        let validator = Quadratic(combinesAdjacentResiduals: true)
        try validator.validate(state: SolutionState(variables: result.solution,
            variableMap: [.nodeVoltage(Node(id: 1)): 0]),
            integration: .init(method: .trapezoidal, timeStep: 1, currentTime: 2, previousTimeStep: 1))
    }

    @Test func additionalCorrectionChargesTheInvocationBudget() async throws {
        let limits = TransientExecutionLimits(maximumAcceptedSteps: 1, maximumSolveAttempts: 1,
            maximumNewtonIterations: 1, maximumSavedScalars: 4, maximumMatrixDimension: 1,
            maximumWorkUnits: 100_000, maximumBreakpoints: 1)
        let budget = try TransientExecutionBudget(limits: limits, dimension: 1, nonZeroCount: 1, deviceCount: 0)
        do {
            _ = try await solve(budget: budget)
            Issue.record("Expected the second iteration to exceed the total limit")
        } catch let error as TransientExecutionError {
            #expect(error == .limitExceeded(resource: "newtonIterations", limit: 1, requested: 2))
        }
        #expect(budget.statistics.newtonIterations == 1)
    }

    @Test func preservesMethodSelectionBudgetAndHalfToleranceBoundary() async throws {
        let euler = try await solve(method: .backwardEuler)
        let single = try await solve(coupled: false)
        let last = try await solve(limit: 1)
        let boundary = try await solve(tolerance: 0x1p-39)
        for result in [euler, single, last, boundary] {
            #expect(result.iterations == 1)
            #expect(result.solution == [1 - 0x1p-20])
        }
    }
}
