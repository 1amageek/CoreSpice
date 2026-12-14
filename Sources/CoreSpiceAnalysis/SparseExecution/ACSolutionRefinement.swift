import CoreSpiceCompile
import CoreSpiceEvent

/// Run-local scratch for one additional substitution per selected AC frequency.
struct ACSolutionRefinement {
    private let lease: (any Sendable)?
    private var residual: [ComplexPair]
    private(set) var correction: [ComplexPair]

    init(dimension: Int, storage: (any AnalysisResultStorageAccounting)?) throws {
        let bytes = try TransientExecutionBudget.multiply(dimension, 2 * MemoryLayout<ComplexPair>.stride,
            "AC correction scratch")
        lease = try storage?.reserveTemporaryBytes(UInt64(bytes))
        residual = Array(repeating: .zero, count: dimension)
        correction = Array(repeating: .zero, count: dimension)
    }

    mutating func compute(
        matrix: ComplexSparseMatrix, rhs: [ComplexPair], solution: [ComplexPair],
        solver: inout ComplexSparseLUSolver, budget: TransientExecutionBudget?,
        cancellation: CancellationToken, projectionWork: Int
    ) throws {
        if cancellation.isCancelled || Task.isCancelled { throw AnalysisError.cancelled }
        try budget?.beginRefinementSolve(complex: true)
        // The solve admission includes the vector update. Differential projection is separate.
        let work = try TransientExecutionBudget.multiply(matrix.structure.nonZeroCount, 256, "AC compensated residual")
        let total = try TransientExecutionBudget.add(work, projectionWork, "AC correction work")
        try budget?.chargeWork(total)
        try CompensatedComplexResidual.evaluate(matrix: matrix, rhs: rhs, solution: solution,
            into: &residual, cancellation: cancellation)
        if cancellation.isCancelled || Task.isCancelled { throw AnalysisError.cancelled }
        try solver.solve(rhs: residual, into: &correction)
    }

    mutating func apply(
        matrix: ComplexSparseMatrix, rhs: [ComplexPair], solution: inout [ComplexPair],
        solver: inout ComplexSparseLUSolver, budget: TransientExecutionBudget?, cancellation: CancellationToken
    ) throws {
        try compute(matrix: matrix, rhs: rhs, solution: solution, solver: &solver,
            budget: budget, cancellation: cancellation, projectionWork: 0)
        for index in solution.indices {
            if cancellation.isCancelled || Task.isCancelled { throw AnalysisError.cancelled }
            let adjusted = solution[index] + correction[index]
            guard adjusted.real.isFinite, adjusted.imag.isFinite else {
                throw AnalysisError.nonFiniteSolution(iteration: 2, variableIndex: index,
                    value: adjusted.real.isFinite ? adjusted.imag : adjusted.real)
            }
            solution[index] = adjusted
        }
    }
}
