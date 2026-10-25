/// Nonpoisoning admission for a rare failure observation; unknown errors remain observable.
package enum FailureDiagnosticStorageAdmission: Sendable {
    package enum Unavailability: Sendable { case unsupported, capacity, cancelled }
    case admitted(any Sendable)
    case unavailable(Unavailability)
    case unexpectedFailure(any Error)
}
