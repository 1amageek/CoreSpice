import CoreSpiceCompile
import Synchronization

/// Distinguish factorization-backed solves from extra solves using the same factors.
struct RefinementCountingSolver: LinearSolver {
    final class Counts: Sendable {
        struct State: Sendable { var solves = 0; var factors = 0 }
        let value = Mutex(State())
        var snapshot: State { value.withLock { $0 } }
    }

    private var inner: SparseLUSolver
    let counts: Counts

    var corrections: Int {
        let state = counts.snapshot
        return state.solves - state.factors
    }

    init(inner: SparseLUSolver = SparseLUSolver(), counts: Counts = Counts()) {
        self.inner = inner
        self.counts = counts
    }

    mutating func configureExecution(_ control: (any LinearSolverExecutionControlling)?) throws {
        try inner.configureExecution(control)
    }

    mutating func factorize(matrix: SparseMatrix) throws {
        counts.value.withLock { $0.factors += 1 }
        try inner.factorize(matrix: matrix)
    }

    func solve(rhs: [Double]) throws -> [Double] {
        counts.value.withLock { $0.solves += 1 }
        return try inner.solve(rhs: rhs)
    }

    mutating func solve(rhs: [Double], into result: inout [Double]) throws {
        counts.value.withLock { $0.solves += 1 }
        try inner.solve(rhs: rhs, into: &result)
    }
}
