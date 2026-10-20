import CoreSpiceEvent

/// Run-owned work, cancellation and managed-storage admission for a linear solver.
public protocol LinearSolverExecutionControlling: Sendable {
    /// Admit work before its execution and check cancellation, including for zero work.
    func checkpoint(workUnits: Int) throws

    /// Admit payload before allocation; retain the returned lease while it is live.
    func reserveStorage(byteCount: Int) throws -> any Sendable

    /// Supplement the run token and check both tokens across every accounting callback.
    func checkpoint(workUnits: Int, cancellation: CancellationToken) throws

    /// Honor the additional token inside admission, retaining the original storage owner.
    func reserveStorage(byteCount: Int, cancellation: CancellationToken) throws -> any Sendable
}

public extension LinearSolverExecutionControlling {
    // Refuse the stronger capability rather than delegate to an unqualified legacy witness.
    func checkpoint(workUnits: Int, cancellation: CancellationToken) throws {
        throw SparseSolverError.executionControlUnsupported
    }

    func reserveStorage(byteCount: Int, cancellation: CancellationToken) throws -> any Sendable {
        throw SparseSolverError.executionControlUnsupported
    }
}
