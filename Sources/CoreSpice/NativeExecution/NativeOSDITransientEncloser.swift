import CoreSpiceAnalysis
import CoreSpiceDevices
import CoreSpiceEvent
import CoreSpiceOSDI

/// Supplies complete original device terms to Analysis's fresh enclosed physical gate.
internal struct NativeOSDITransientEncloser: TransientPhysicalResidualEnclosing {
    let contributors: [any TransientPhysicalResidualEnclosureContributing]
    let rowCount: Int
    let cancellation: CancellationToken
    let prior: (any TransientPhysicalResidualValidating)?

    func accumulateResidualEnclosure(state: SolutionState, integration: IntegrationState,
        add: (Int, CompensatedValue, Double) -> Void) throws {
        guard state.variables.count == rowCount, state.variableLowComponents?.count == rowCount else {
            throw OSDIAdapterFailure.invalidMatrixMapping
        }
        for contributor in contributors {
            try NativeCircuitExecution.check(cancellation)
            var invalid = false
            try contributor.accumulateTransientPhysicalResidualEnclosure(state: state, integration: integration) { row, center, radius in
                guard row >= 0, row < rowCount, radius.isFinite, radius >= 0 else { invalid = true; return }
                add(row, center, radius)
            }
            guard !invalid else { throw OSDIAdapterFailure.nonfiniteEvaluation }
        }
        try NativeCircuitExecution.check(cancellation)
    }

    func validate(state: SolutionState, integration: IntegrationState) throws {
        // Analysis has just certified freshly accumulated original equations under every row tolerance.
        // This hook applies only the caller's additional rejection constraint without another model run.
        try NativeCircuitExecution.check(cancellation)
        try prior?.validate(state: state, integration: integration)
        try NativeCircuitExecution.check(cancellation)
    }
}
