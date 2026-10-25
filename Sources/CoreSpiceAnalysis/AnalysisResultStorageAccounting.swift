/// Trusted native capacity admission, independent of numerical operation ceilings.
package protocol AnalysisResultStorageAccounting: Sendable {
    func reserveResultScalars(_ capacity: Int) throws
    func reserveTemporaryBytes(_ byteCount: UInt64) throws -> any Sendable
    /// Failure-only materialization must not poison a numerical owner on refusal.
    func reserveFailureDiagnosticBytes(_ byteCount: UInt64) -> FailureDiagnosticStorageAdmission
}

extension AnalysisResultStorageAccounting {
    package func reserveFailureDiagnosticBytes(_ byteCount: UInt64) -> FailureDiagnosticStorageAdmission {
        .unavailable(.unsupported)
    }
}
