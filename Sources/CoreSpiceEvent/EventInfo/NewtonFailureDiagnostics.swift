/// Fixed-size observations of the last attempted Newton update and linear refinement.
/// These values explain a failure; they never change its numerical acceptance.
public final class NewtonFailureDiagnostics: Sendable, Equatable {
    public enum UpdateAvailability: String, Sendable {
        case measured, compensatedCoordinates, unfinishedUpdate, workLimit, cancelled, invalidTolerance
    }
    public struct Update: Sendable, Equatable {
        public let index: Int
        public let previousValue: Double
        public let candidateValue: Double
        public let absoluteChange: Double
        public let variableTolerance: Double
        public let normalizedChange: Double
        public init(index: Int, previousValue: Double, candidateValue: Double, absoluteChange: Double,
                    variableTolerance: Double, normalizedChange: Double) {
            self.index = index; self.previousValue = previousValue; self.candidateValue = candidateValue
            self.absoluteChange = absoluteChange; self.variableTolerance = variableTolerance
            self.normalizedChange = normalizedChange
        }
    }
    public struct Refinement: Sendable, Equatable {
        public enum StopReason: String, Sendable { case zeroResidual, unchanged, noImprovement, limit }
        public let qBefore: Double
        /// Nil when the last trial stopped before its residual quality was evaluated.
        public let qTrial: Double?
        public let qAccepted: Double
        public let rhsCount: Int
        public let stopReason: StopReason
        public init(qBefore: Double, qTrial: Double?, qAccepted: Double, rhsCount: Int, stopReason: StopReason) {
            self.qBefore = qBefore; self.qTrial = qTrial; self.qAccepted = qAccepted
            self.rhsCount = rhsCount; self.stopReason = stopReason
        }
    }
    private struct Values: Sendable, Equatable {
        let updateAvailability: UpdateAvailability
        let update: Update?
        let updateGatePassed: Bool?
        let refinement: Refinement?
    }
    private let values: Values
    private let retainedStorage: (any Sendable)?
    public var updateAvailability: UpdateAvailability { values.updateAvailability }
    public var update: Update? { values.update }
    public var updateGatePassed: Bool? { values.updateGatePassed }
    public var refinement: Refinement? { values.refinement }
    /// Scalar payload, retained lease, native object header and one event reference.
    public static var retainedByteCount: Int {
        MemoryLayout<Values>.stride + MemoryLayout<(any Sendable)?>.stride
            + 2 * MemoryLayout<UInt>.stride + MemoryLayout<NewtonFailureDiagnostics>.stride
    }
    /// Retains the supplied value as a lifetime anchor only; the producer owns admission and refund semantics.
    /// Copying this owner does not invoke or duplicate the anchor's release operation.
    public init(updateAvailability: UpdateAvailability, update: Update?, updateGatePassed: Bool?,
                refinement: Refinement?, retaining storage: (any Sendable)? = nil) {
        values = Values(updateAvailability: updateAvailability, update: update,
            updateGatePassed: updateGatePassed, refinement: refinement)
        retainedStorage = storage
    }
    public static func == (lhs: NewtonFailureDiagnostics, rhs: NewtonFailureDiagnostics) -> Bool {
        lhs.values == rhs.values
    }
}
