import CoreSpiceDevices
import CoreSpiceEvent

/// Shares the invocation's existing cancellation, work and storage owners.
package struct AnalysisNumericalStateControl: NumericalStateValidationControlling {
    private let control: AnalysisLinearSolverControl

    package init(budget: TransientExecutionBudget?, cancellation: CancellationToken,
                 storage: (any AnalysisResultStorageAccounting)?) {
        control = AnalysisLinearSolverControl(budget: budget, cancellation: cancellation, storage: storage)
    }

    package func checkpoint(workUnits: Int) throws {
        try control.checkpoint(workUnits: workUnits)
    }

    package func reserveStorage(byteCount: Int) throws -> any Sendable {
        try control.reserveStorage(byteCount: byteCount)
    }
}
