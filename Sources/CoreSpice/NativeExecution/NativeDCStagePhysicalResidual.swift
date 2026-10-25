import CoreSpiceAnalysis
import CoreSpiceDevices
import CoreSpiceEvent
import CoreSpiceIR

/// One stage over the original immutable contributor backing and model owners.
internal struct NativeDCStagePhysicalResidual: NonlinearPhysicalResidualEvaluating {
    enum Failure: Error { case invalidStage, missingAdmission, contributionLimitExceeded(Int) }
    let contributors: [NativeOSDIPhysicalValidator.Entry]
    let sourceScale: Double
    let sourceMode: IndependentSourceDCMode
    let maximumContributions: Int
    let workUnits: Int
    let budget: TransientExecutionBudget
    let cancellation: CancellationToken
    let lease: any Sendable

    static var metadataByteCount: Int {
        MemoryLayout<Self>.stride + 2 * MemoryLayout<UInt>.stride
    }

    func accumulateResidual(state: SolutionState, add: (Int, Double) -> Void) throws {
        try NativeCircuitExecution.check(cancellation)
        try budget.chargeWork(workUnits)
        var count = 0, exceeded = false
        for contributor in contributors {
            try NativeCircuitExecution.check(cancellation)
            try contributor.accumulate(state: state, sourceScale: sourceScale, mode: sourceMode) { row, value in
                guard count < maximumContributions else { exceeded = true; return }
                count += 1; add(row, value)
            }
            guard !exceeded else { throw Failure.contributionLimitExceeded(maximumContributions) }
        }
        try NativeCircuitExecution.check(cancellation)
    }
}
