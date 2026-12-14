import CoreSpice

/// Distinguishes complete reports from the CLI failure envelope before decoding either schema.
enum ConvergenceRecoveryInput: Decodable {
    case report(CoreSpiceConvergenceDiagnosticReport)
    case failure(CoreSpiceConvergenceDiagnostic)

    private enum Key: String, CodingKey {
        case runID, analysisType, diagnostics
        case status, code, message, stage, suggestedActions, convergence, physicalResidual, missingEvent
    }

    init(from decoder: any Decoder) throws {
        let keys = try decoder.container(keyedBy: Key.self)
        let reportKeys: [Key] = [.runID, .analysisType, .diagnostics]
        let failureKeys: [Key] = [.status, .code, .message, .stage, .suggestedActions,
                                  .convergence, .physicalResidual, .missingEvent]
        if !failureKeys.contains(where: keys.contains) {
            self = .report(try CoreSpiceConvergenceDiagnosticReport(from: decoder))
            return
        }
        guard !reportKeys.contains(where: keys.contains) else {
            throw CLIError.invalidArguments("ambiguous diagnostic report and CLI failure")
        }
        let failure = try CoreSpiceCLIFailure(from: decoder)
        guard failure.status == "failed", failure.stage == "analysis",
              failure.code == "analysis.convergence-failure",
              failure.physicalResidual == nil, failure.missingEvent == nil,
              let detail = failure.convergence, detail.isValid else {
            throw CLIError.invalidArguments("expected a Newton failure with iteration count and residual norm")
        }
        var diagnostic = CoreSpiceConvergenceDiagnostic(
            severity: "error", code: failure.code, message: failure.message,
            iteration: detail.iterations, residualNorm: detail.residualNorm,
            suggestedActions: ["inspect-nonlinear-device-bias", "compare-convergence-result"])
        diagnostic.phase = detail.phase
        self = .failure(diagnostic)
    }

    func report(retryTarget: String) -> CoreSpiceConvergenceDiagnosticReport {
        switch self {
        case .report(let report): return report
        case .failure(let diagnostic):
            return CoreSpiceConvergenceDiagnosticReport(analysisType: retryTarget, diagnostics: [diagnostic])
        }
    }
}
