import CoreSpiceDevices

/// Supplies each raw physical residual contribution without reconstructing G*x - RHS.
public protocol OSDIPhysicalResidualContributing: Sendable {
    func accumulatePhysicalResidual(state: SolutionState, add: (Int, Double) -> Void) throws
}
