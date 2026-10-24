import CoreSpiceDevices
import CoreSpiceIR

/// Attaches immutable accepted paired history to one Newton trial.
internal struct TransientStepPhysicalResidualEncloser: NonlinearPhysicalResidualEnclosing {
    let evaluator: any TransientPhysicalResidualEnclosing
    let acceptedState: SolutionState
    let variableMap: [MNAVariable: Int]
    let integration: IntegrationState

    func accumulateResidualEnclosure(state: SolutionState, add: (Int, CompensatedValue, Double) -> Void) throws {
        try evaluator.accumulateResidualEnclosure(state:
            TransientHistoryState.compose(trial: state, accepted: acceptedState, variableMap: variableMap),
            integration: integration, add: add)
    }
}
