import CoreSpiceCompile
import CoreSpiceDevices
import CoreSpiceEvent
import CoreSpiceIR

/// One additional substitution per selected AC point. The ordinary solution stays intact.
struct ACVoltageRefinement {
    private let positive: Int?
    private let reference: Int?
    private var refinement: ACSolutionRefinement

    init(positive: Node, reference: Node, plan: ExecutionPlan, storage: (any AnalysisResultStorageAccounting)?) throws {
        func index(_ node: Node) throws -> Int? {
            if node == plan.ir.groundNode { return nil }
            guard let value = plan.topology.variableMap[.nodeVoltage(node)] else {
                throw ACResultError.missingNodeVoltage(nodeID: node.id)
            }
            return value
        }
        self.positive = try index(positive)
        self.reference = try index(reference)
        refinement = try ACSolutionRefinement(dimension: plan.topology.dimension, storage: storage)
    }

    mutating func selectedCorrection(
        matrix: ComplexSparseMatrix, rhs: [ComplexPair], solution: [ComplexPair],
        solver: inout ComplexSparseLUSolver, budget: TransientExecutionBudget?, cancellation: CancellationToken
    ) throws -> ComplexPair {
        try refinement.compute(matrix: matrix, rhs: rhs, solution: solution, solver: &solver,
            budget: budget, cancellation: cancellation, projectionWork: 512)
        let a = positive.map { solution[$0] } ?? .zero
        let b = reference.map { solution[$0] } ?? .zero
        let da = positive.map { refinement.correction[$0] } ?? .zero
        let db = reference.map { refinement.correction[$0] } ?? .zero
        func offset(_ x: Double, _ y: Double, _ dx: Double, _ dy: Double) throws -> Double {
            let original = try CompensatedValue(high: x).subtracting(.init(high: y))
            let change = try CompensatedValue(high: dx).subtracting(.init(high: dy))
            let adjusted = try change.adding(.init(high: original.low))
            return adjusted.high + adjusted.low
        }
        let real = try offset(a.real, b.real, da.real, db.real)
        let imag = try offset(a.imag, b.imag, da.imag, db.imag)
        return ComplexPair(real: real, imag: imag)
    }
}
