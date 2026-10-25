import CoreSpiceDevices
import CoreSpiceEvent

/// Package-owned stage binding on an already retained final physical validator.
package protocol DCStagePhysicalResidualProviding: DCPhysicalResidualValidating {
    /// Nil means this preparation did not select ordinary direct correction.
    /// Construction/evaluation failures propagate without numerical fallback.
    func makeDCStageResidual(sourceScale: Double, sourceMode: IndependentSourceDCMode,
        budget: TransientExecutionBudget?, storage: (any AnalysisResultStorageAccounting)?,
        cancellation: CancellationToken) throws -> (any NonlinearPhysicalResidualEvaluating)?
}
