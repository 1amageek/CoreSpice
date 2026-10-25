/// Explicit terminal-failure inspection; callbacks never change numerical acceptance.
public protocol NativeDCFailureObserving: Sendable {
    /// The view and its spans are valid only during this synchronous callback.
    /// A writer records output errors in caller-owned status, checked after execution.
    func observe(_ observation: borrowing NativeDCFailureObservation)
}
