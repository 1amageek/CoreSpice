import CoreSpiceDevices
import CoreSpiceIR

/// Binds one trial's original equations to its immutable accepted history.
internal struct TransientStepPhysicalResidualEvaluator: NonlinearPhysicalResidualEvaluating {
    let evaluator: any TransientPhysicalResidualEvaluating
    let acceptedState: SolutionState
    let variableMap: [MNAVariable: Int]
    let integration: IntegrationState

    var combinesAdjacentResiduals: Bool {
        guard integration.method == .trapezoidal,
              let coupling = evaluator as? any TrapezoidalResidualCoupling else { return false }
        return coupling.combinesAdjacentResiduals
    }

    func accumulateResidual(state: SolutionState, add: (Int, Double) -> Void) throws {
        try evaluator.accumulateResidual(state:
            TransientHistoryState.compose(trial: state, accepted: acceptedState, variableMap: variableMap),
            integration: integration, add: add)
    }
}
