import Testing
import Synchronization
import CoreSpiceCompile
import CoreSpiceDevices
import CoreSpiceEvent
import CoreSpiceIR
@testable import CoreSpiceAnalysis

@Suite("Original-residual Newton corrections", .timeLimit(.minutes(1)))
struct NewtonPhysicalResidualTests {
    private func solve(evaluator: (any NonlinearPhysicalResidualEvaluating)?, gmin: Double = 0,
                       cancellation: CancellationToken = .init()) async throws -> [Double] {
        let structure = try SparseStructure(dimension: 2, rowPointers: [0, 2, 3], columnIndices: [0, 1, 0])
        var matrix = SparseMatrix(structure: structure)
        var rhs = [0.0, 0.0]
        var solver: any LinearSolver = SparseLUSolver()
        let policy = try DCEquationPolicy(rows: [
            .init(kind: .electricalPotential, variableAbsoluteTolerance: 1e-12, equationAbsoluteTolerance: 1e-12),
            .init(kind: .electricalFlow, variableAbsoluteTolerance: 1e-12, equationAbsoluteTolerance: 1e-12)
        ])
        let result = try await NewtonRaphsonSolver(config: .init(reltol: 1e-10, maxIterations: 8, gmin: gmin),
            equationPolicy: policy, physicalResidualEvaluator: evaluator).solve(initialGuess: [1, 0],
                matrix: &matrix, rhs: &rhs, devices: [],
                variableMap: [.nodeVoltage(Node(id: 1)): 0, .branchCurrent(Branch(id: 0)): 1], solver: &solver,
                stampFunction: { stamper, _ in
                    stamper.stampMatrix(0, 0, 1e12)
                    stamper.stampMatrix(0, 1, 1)
                    stamper.stampMatrix(1, 0, 1)
                    stamper.stampRHS(0, 1e12 + 1e-6)
                    stamper.stampRHS(1, 1)
                }, observer: nil, analysisID: .init(), cancellation: cancellation)
        return result.solution
    }

    @Test func directCorrectionRecoversCurrentLostInFullSolutionRHS() async throws {
        let rounded = try await solve(evaluator: nil)
        #expect(rounded == [1, 0])
        #expect(abs(rounded[1] - 1e-6) > 1e-12)
        let direct = try await solve(evaluator: CoupledPhysicalResidual())
        #expect(direct[0] == 1)
        #expect(abs(direct[1] - 1e-6) <= 1e-12)
    }

    @Test func directResidualIncludesOnlyEligibleRegularization() async throws {
        let direct = try await solve(evaluator: CoupledPhysicalResidual(), gmin: 1e-3)
        #expect(direct[0] == 1)
        #expect(abs(direct[1] - (1e-6 - 1e-3)) <= 1e-12)
    }

    @Test func nearSingularAbsoluteRHSDiscardsRepresentablePhysicalCorrection() async throws {
        #expect(2 + NearSingularDCFixture.epsilon - NearSingularDCFixture.force == 2 + NearSingularDCFixture.epsilon)
        let absolute = try await NearSingularDCFixture.solve(evaluator: nil)
        #expect(absolute.solution == [1, 1])
        let physical = try await NearSingularDCFixture.solve(evaluator: NearSingularDCResidual())
        #expect(physical.solution == NearSingularDCFixture.expected)
        #expect(physical.iterations == 2)
        #expect(abs(physical.solution[0] - absolute.solution[0]) > 1e-12)
    }

    @Test(arguments: [false, true])
    func dcAnalysisSelectsOriginalStageFactoryBeforeAbsoluteRHSCanLoseForce(transientInitialization: Bool) async throws {
        let (plan, device, nodes) = try NearSingularDCFixture.circuit()
        let provider = DCStageFactoryProbe(mode: .selected)
        var analysis = DCAnalysis(config: NearSingularDCFixture.config,
            nodeInitialGuess: [nodes[0]: 1, nodes[1]: 1], equationPolicy: try NearSingularDCFixture.policy(),
            physicalResidualValidator: provider, precisionMode: .binary64)
        analysis.independentSourceMode = transientInitialization ? .transientInitialization : .operatingPoint
        let result = try await analysis.run(plan: plan, devices: [device], solver: SparseLUSolver(),
            observer: nil, cancellation: .init())
        #expect(result.variables == NearSingularDCFixture.expected)
        #expect(provider.snapshot.factoryCalls == 1)
        #expect(provider.snapshot.validations == 1)
        #expect(provider.snapshot.sourceScale == 1)
        #expect(provider.snapshot.transientInitialization == transientInitialization)
    }

    @Test func explicitUnselectedStageCapabilityKeepsExistingAbsolutePath() async throws {
        let (plan, device, nodes) = try NearSingularDCFixture.circuit()
        let provider = DCStageFactoryProbe(mode: .unselected)
        let result = try await DCAnalysis(config: NearSingularDCFixture.config,
            nodeInitialGuess: [nodes[0]: 1, nodes[1]: 1], equationPolicy: try NearSingularDCFixture.policy(),
            physicalResidualValidator: provider, precisionMode: .binary64).run(
                plan: plan, devices: [device], solver: SparseLUSolver(), observer: nil, cancellation: .init())
        #expect(result.variables == [1, 1])
        #expect(provider.snapshot.factoryCalls == 1 && provider.snapshot.validations == 1)
    }

    @Test(arguments: [DCStageFactoryProbe.Mode.constructionFailure, .cancellation, .workRefusal])
    fileprivate func stageFactoryFailuresCannotFallBackToAbsoluteEquations(_ mode: DCStageFactoryProbe.Mode) async throws {
        let (plan, device, nodes) = try NearSingularDCFixture.circuit()
        let provider = DCStageFactoryProbe(mode: mode)
        do {
            _ = try await DCAnalysis(config: NearSingularDCFixture.config,
                nodeInitialGuess: [nodes[0]: 1, nodes[1]: 1], equationPolicy: try NearSingularDCFixture.policy(),
                physicalResidualValidator: provider, precisionMode: .binary64).run(
                    plan: plan, devices: [device], solver: SparseLUSolver(), observer: nil, cancellation: .init())
            Issue.record("Selected stage construction failure must propagate")
        } catch DCStageProbeFailure.construction {
            #expect(mode == .constructionFailure)
        } catch AnalysisError.cancelled {
            #expect(mode == .cancellation)
        } catch let error as TransientExecutionError {
            #expect(mode == .workRefusal)
            #expect(error == .limitExceeded(resource: "workUnits", limit: 0, requested: 1))
        }
        #expect(provider.snapshot.factoryCalls == 1)
        #expect(provider.snapshot.validations == 0)
    }

    @Test(arguments: BadPhysicalResidual.Mode.allCases)
    fileprivate func invalidOriginalResidualCannotConverge(_ mode: BadPhysicalResidual.Mode) async throws {
        let cancellation = CancellationToken()
        do {
            _ = try await solve(evaluator: BadPhysicalResidual(mode: mode, cancellation: cancellation), cancellation: cancellation)
            Issue.record("Invalid original residual must not converge")
        } catch let error as NonlinearPhysicalResidualError {
            switch (mode, error) {
            case (.invalidRow, .invalidRow(let row, let dimension)): #expect(row == 2 && dimension == 2)
            case (.nonfinite, .nonfiniteContribution(let row, let value)): #expect(row == 0 && value.isNaN)
            default: Issue.record("Unexpected physical residual failure: \(error)")
            }
        } catch let error as OriginalResidualFailure {
            #expect(mode == .callbackFailure && error == .callback)
        } catch let error as AnalysisError {
            #expect(mode == .cancellation)
            guard case .cancelled = error else { Issue.record("Unexpected failure: \(error)"); return }
        }
    }
}

private enum NearSingularDCFixture {
    static let epsilon = 0x1p-40
    static let force = 0x1p-53
    static let expected = [1 + 0x1p-13, 1 - 0x1p-13]
    static let config = ConvergenceConfig(abstol: 1e-20, reltol: 0, vntol: 1e-12, maxIterations: 4, gmin: 0)

    static func policy() throws -> DCEquationPolicy {
        try .init(rows: Array(repeating: .init(kind: .electricalPotential,
            variableAbsoluteTolerance: 1e-12, equationAbsoluteTolerance: 1e-20), count: 2))
    }

    static func stamp(_ stamper: inout MatrixStamper) {
        stamper.stampMatrix(0, 0, 1); stamper.stampMatrix(0, 1, 1)
        stamper.stampMatrix(1, 0, 1); stamper.stampMatrix(1, 1, 1 + epsilon)
        stamper.stampRHS(0, 2); stamper.stampRHS(1, 2 + epsilon - force)
    }

    static func solve(evaluator: (any NonlinearPhysicalResidualEvaluating)?) async throws -> (solution: [Double], iterations: Int) {
        let structure = try SparseStructure(dimension: 2, rowPointers: [0, 2, 4], columnIndices: [0, 1, 0, 1])
        var matrix = SparseMatrix(structure: structure), rhs = [0.0, 0.0]
        var solver: any LinearSolver = SparseLUSolver()
        return try await NewtonRaphsonSolver(config: config, equationPolicy: policy(), physicalResidualEvaluator: evaluator).solve(
            initialGuess: [1, 1], matrix: &matrix, rhs: &rhs, devices: [],
            variableMap: [.nodeVoltage(Node(id: 1)): 0, .nodeVoltage(Node(id: 2)): 1], solver: &solver,
            stampFunction: { stamper, _ in stamp(&stamper) }, observer: nil, analysisID: .init(), cancellation: .init())
    }

    static func circuit() throws -> (ExecutionPlan, NearSingularDCDevice, [Node]) {
        var netlist = Netlist()
        let left = netlist.node("left"), right = netlist.node("right")
        try netlist.addInstance(name: "affine", typeName: "resistor", nodes: ["left", "right"])
        let ir = try netlist.build(), topology = MatrixTopology(ir: ir)
        let plan = ExecutionPlan(ir: ir, topology: topology, matrixStructure: topology.structure,
            deviceNames: ir.instances.map(\.name))
        return (plan, NearSingularDCDevice(instance: try #require(ir.instances.first)), [left, right])
    }
}

private struct NearSingularDCResidual: NonlinearPhysicalResidualEvaluating {
    func accumulateResidual(state: SolutionState, add: (Int, Double) -> Void) throws {
        let left = try state.checkedValue(at: 0) - 1, right = try state.checkedValue(at: 1) - 1
        add(0, left); add(0, right)
        add(1, left); add(1, right); add(1, NearSingularDCFixture.epsilon * right); add(1, NearSingularDCFixture.force)
    }
}

private struct NearSingularDCDevice: BoundDevice {
    let instance: Instance
    func stampDC(into stamper: inout MatrixStamper, state: SolutionState) throws { NearSingularDCFixture.stamp(&stamper) }
    func stampAC(into stamper: inout ComplexMatrixStamper, state: SolutionState, omega: Double) throws { throw DCStageProbeFailure.unexpectedAnalysis }
    func stampTransient(into stamper: inout MatrixStamper, state: SolutionState, integration: IntegrationState) throws { throw DCStageProbeFailure.unexpectedAnalysis }
    func checkConvergence(state: SolutionState, previousState: SolutionState) -> ConvergenceResult { .converged }
}

private enum DCStageProbeFailure: Error { case construction, invalidFinalCandidate, unexpectedAnalysis }

private final class DCStageFactoryProbe: DCStagePhysicalResidualProviding {
    enum Mode: Sendable { case selected, unselected, constructionFailure, cancellation, workRefusal }
    struct State: Sendable {
        var factoryCalls = 0, validations = 0
        var sourceScale: Double?, transientInitialization: Bool?
    }
    private let state = Mutex(State())
    let mode: Mode
    init(mode: Mode) { self.mode = mode }
    var snapshot: State { state.withLock { $0 } }

    func makeDCStageResidual(sourceScale: Double, sourceMode: IndependentSourceDCMode,
        budget: TransientExecutionBudget?, storage: (any AnalysisResultStorageAccounting)?,
        cancellation: CancellationToken) throws -> (any NonlinearPhysicalResidualEvaluating)? {
        state.withLock { value in
            value.factoryCalls += 1; value.sourceScale = sourceScale
            switch sourceMode {
            case .operatingPoint: value.transientInitialization = false
            case .transientInitialization: value.transientInitialization = true
            }
        }
        switch mode {
        case .selected: return NearSingularDCResidual()
        case .unselected: return nil
        case .constructionFailure: throw DCStageProbeFailure.construction
        case .cancellation: cancellation.cancel(); throw AnalysisError.cancelled
        case .workRefusal: throw TransientExecutionError.limitExceeded(resource: "workUnits", limit: 0, requested: 1)
        }
    }

    func validate(state candidate: SolutionState) throws {
        state.withLock { $0.validations += 1 }
        let expected = mode == .unselected ? [1.0, 1.0] : NearSingularDCFixture.expected
        guard candidate.variables == expected else { throw DCStageProbeFailure.invalidFinalCandidate }
    }
}

private struct CoupledPhysicalResidual: NonlinearPhysicalResidualEvaluating {
    func accumulateResidual(state: SolutionState, add: (Int, Double) -> Void) throws {
        let voltage = try state.checkedValue(at: 0)
        let current = try state.checkedValue(at: 1)
        add(0, 1e12 * (voltage - 1))
        add(0, current - 1e-6)
        add(1, voltage - 1)
    }
}

private enum OriginalResidualFailure: Error { case callback }

private struct BadPhysicalResidual: NonlinearPhysicalResidualEvaluating {
    enum Mode: Sendable, CaseIterable { case invalidRow, nonfinite, callbackFailure, cancellation }
    let mode: Mode
    let cancellation: CancellationToken
    func accumulateResidual(state: SolutionState, add: (Int, Double) -> Void) throws {
        switch mode {
        case .invalidRow: add(2, 1)
        case .nonfinite: add(0, .nan)
        case .callbackFailure: throw OriginalResidualFailure.callback
        case .cancellation: cancellation.cancel()
        }
    }
}
