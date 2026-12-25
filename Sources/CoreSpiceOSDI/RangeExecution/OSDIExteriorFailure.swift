/// Admission errors and unresolved model obligations have different consequences.
package enum OSDIExteriorFailure: Error, Equatable {
    case invalidBinding, capacityExceeded, stepLimit, modelStatus, unprovedGuard, unprovedDomain
}
