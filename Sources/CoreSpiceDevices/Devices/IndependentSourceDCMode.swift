/// Invocation-local DC source selection; bound devices never mutate their phase.
package enum IndependentSourceDCMode: Sendable {
    case operatingPoint
    case transientInitialization
}
