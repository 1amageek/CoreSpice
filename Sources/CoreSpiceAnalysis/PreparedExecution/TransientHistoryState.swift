import CoreSpiceDevices
import CoreSpiceIR

/// Composes accepted history without discarding a validated frame's private owner.
internal enum TransientHistoryState {
    static func compose(trial: SolutionState, accepted: SolutionState,
        variableMap: [MNAVariable: Int]) throws -> SolutionState {
        if let current = trial.validatedCurrentFrame, let previous = accepted.validatedCurrentFrame {
            return try SolutionState(current: current, previous: previous,
                twoPrevious: accepted.validatedPreviousFrame)
        }
        return SolutionState(variables: trial.variables, previousVariables: accepted.variables,
            twoPreviousVariables: accepted.previousVariables, variableMap: variableMap,
            variableLowComponents: trial.variableLowComponents,
            previousVariableLowComponents: accepted.variableLowComponents,
            twoPreviousVariableLowComponents: accepted.previousVariableLowComponents)
    }
}
