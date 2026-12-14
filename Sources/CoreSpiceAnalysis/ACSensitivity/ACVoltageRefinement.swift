import CoreSpiceCompile
import CoreSpiceDevices
import CoreSpiceEvent
import CoreSpiceIR

/// One additional substitution per selected AC point. The ordinary solution stays intact.
struct ACVoltageRefinement {
    private let positive: Int?
    private let reference: Int?
    private let lease: (any Sendable)?
    private var residual: [ComplexPair]
    private var correction: [ComplexPair]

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
        let count = plan.topology.dimension
        let bytes = try TransientExecutionBudget.multiply(count, 2 * MemoryLayout<ComplexPair>.stride,
            "AC correction scratch")
        lease = try storage?.reserveTemporaryBytes(UInt64(bytes))
        residual = Array(repeating: .zero, count: count)
        correction = Array(repeating: .zero, count: count)
    }

    mutating func selectedCorrection(
        matrix: ComplexSparseMatrix, rhs: [ComplexPair], solution: [ComplexPair],
        solver: inout ComplexSparseLUSolver, budget: TransientExecutionBudget?, cancellation: CancellationToken
    ) throws -> ComplexPair {
        let structure = matrix.structure
        try budget?.beginRefinementSolve(complex: true)
        // Four compensated products and four compensated sums per original nonzero.
        let work = try TransientExecutionBudget.multiply(structure.nonZeroCount, 256, "AC compensated residual")
        try budget?.chargeWork(TransientExecutionBudget.add(work, 512, "AC voltage projection"))
        for row in rhs.indices {
            if cancellation.isCancelled || Task.isCancelled { throw AnalysisError.cancelled }
            var real = try CompensatedValue(high: rhs[row].real)
            var imag = try CompensatedValue(high: rhs[row].imag)
            for i in structure.rowPointers[row]..<structure.rowPointers[row + 1] {
                let a = matrix.values[i]
                let x = solution[structure.columnIndices[i]]
                let ar = try CompensatedValue(high: a.real)
                let ai = try CompensatedValue(high: a.imag)
                let xr = try CompensatedValue(high: x.real)
                let xi = try CompensatedValue(high: x.imag)
                real = try real.subtracting(ar.multiplied(by: xr)).adding(ai.multiplied(by: xi))
                imag = try imag.subtracting(ar.multiplied(by: xi)).subtracting(ai.multiplied(by: xr))
            }
            residual[row] = ComplexPair(real: real.high + real.low, imag: imag.high + imag.low)
        }
        try solver.solve(rhs: residual, into: &correction)
        let a = positive.map { solution[$0] } ?? .zero
        let b = reference.map { solution[$0] } ?? .zero
        let da = positive.map { correction[$0] } ?? .zero
        let db = reference.map { correction[$0] } ?? .zero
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
