import CoreSpiceAnalysis
import CoreSpiceDevices

/// A solved Newton system failed the original physical equation at this compiled row.
public struct SPICEOSDIPhysicalResidualFailure: Error, Sendable {
    /// The rejecting check owns the trial context, even if no step has been accepted.
    public enum Gate: Sendable {
        case staticEquation
        case transientCompanion(IntegrationState)
        case transientCanonical(IntegrationState)
    }

    public let gate: Gate
    public let row: Int
    public let kind: DCEquationKind
    public let residual: Double
    public let absoluteTolerance: Double
}
