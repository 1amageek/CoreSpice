/// A sweep-ordered threshold event. A missing ordinal means the last matching entry.
public struct MeasurementCrossing: Sendable, Hashable {
    public enum Direction: String, Sendable, Hashable {
        case rise, fall, cross
    }

    public let direction: Direction
    public let ordinal: Int?

    /// Returns nil for a nonpositive ordinal.
    public init?(direction: Direction, ordinal: Int?) {
        if let ordinal, ordinal <= 0 { return nil }
        self.direction = direction
        self.ordinal = ordinal
    }
}
