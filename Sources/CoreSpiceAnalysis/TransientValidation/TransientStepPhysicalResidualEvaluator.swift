import CoreSpiceDevices
import CoreSpiceIR

/// Binds one trial's original equations to its immutable accepted history.
internal struct TransientStepPhysicalResidualEvaluator: NonlinearPhysicalResidualEvaluating {
    let evaluator: any TransientPhysicalResidualEvaluating
    let acceptedState: SolutionState
    let variableMap: [MNAVariable: Int]
    let integration: IntegrationState

    func accumulateResidual(state: SolutionState, add: (Int, Double) -> Void) throws {
        try evaluator.accumulateResidual(state:
            TransientHistoryState.compose(trial: state, accepted: acceptedState, variableMap: variableMap),
            integration: integration, add: add)
    }
}
