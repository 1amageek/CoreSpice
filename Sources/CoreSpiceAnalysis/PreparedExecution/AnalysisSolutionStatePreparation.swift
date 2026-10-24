import CoreSpiceDevices
import CoreSpiceIR

/// One binding identity shared by all trial and accepted frames of an invocation.
package struct AnalysisSolutionStatePreparation: Sendable {
    package let layout: ValidatedSolutionLayout
    package let control: any NumericalStateValidationControlling

    package init(variableMap: [MNAVariable: Int], dimension: Int,
                 control: any NumericalStateValidationControlling) throws {
        self.layout = try ValidatedSolutionLayout.validate(
            variableMap: variableMap, dimension: dimension, control: control)
        self.control = control
    }

    package func makeFrame(high: [Double], low: [Double]?) throws -> ValidatedSolutionFrame {
        try layout.validateFrame(high: high, low: low, control: control)
    }

    package func makeState(high: [Double], low: [Double]?) throws -> SolutionState {
        try SolutionState(current: makeFrame(high: high, low: low))
    }
}
