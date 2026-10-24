/// Untrusted constructive source-family semantics, expressed in SI seconds.
/// Decoding or constructing this value grants no checked numerical authority.
public enum NativePrescribedVoltageInputFamily: Codable, Sendable, Equatable {
    /// All phases of plateaus and nonoverlapping complete linear transitions, including every constant in [0,1].
    case allPhaseLinearTransitions(riseDuration: ClosedRange<Double>, fallDuration: ClosedRange<Double>)
    /// The exact periodic waveform rooted at source.timeOrigin + riseStart.
    case rootRelativeClock(riseStart: Double, riseDuration: Double, highDuration: Double,
        fallDuration: Double, lowDuration: Double)

    private enum CodingKeys: String, CodingKey { case kind, scalarBits }
    public static func == (lhs: Self, rhs: Self) -> Bool {
        switch (lhs, rhs) {
        case let (.allPhaseLinearTransitions(ar, af), .allPhaseLinearTransitions(br, bf)):
            return ar.lowerBound.bitPattern == br.lowerBound.bitPattern && ar.upperBound.bitPattern == br.upperBound.bitPattern
                && af.lowerBound.bitPattern == bf.lowerBound.bitPattern && af.upperBound.bitPattern == bf.upperBound.bitPattern
        case let (.rootRelativeClock(a0, a1, a2, a3, a4), .rootRelativeClock(b0, b1, b2, b3, b4)):
            return a0.bitPattern == b0.bitPattern && a1.bitPattern == b1.bitPattern && a2.bitPattern == b2.bitPattern
                && a3.bitPattern == b3.bitPattern && a4.bitPattern == b4.bitPattern
        default: return false
        }
    }
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let kind = try container.decode(String.self, forKey: .kind)
        let bits = try container.decode([UInt64].self, forKey: .scalarBits)
        let values = bits.map(Double.init(bitPattern:))
        guard values.allSatisfy(\.isFinite) else {
            throw DecodingError.dataCorruptedError(forKey: .scalarBits, in: container, debugDescription: "Nonfinite source-family scalar")
        }
        switch kind {
        case "all-phase-linear-transitions" where values.count == 4 && values[0] <= values[1] && values[2] <= values[3]:
            self = .allPhaseLinearTransitions(riseDuration: values[0]...values[1], fallDuration: values[2]...values[3])
        case "root-relative-clock" where values.count == 5:
            self = .rootRelativeClock(riseStart: values[0], riseDuration: values[1], highDuration: values[2],
                fallDuration: values[3], lowDuration: values[4])
        default:
            throw DecodingError.dataCorruptedError(forKey: .kind, in: container, debugDescription: "Unknown or malformed source family")
        }
    }
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        let kind: String, values: [Double]
        switch self {
        case .allPhaseLinearTransitions(let rise, let fall):
            kind = "all-phase-linear-transitions"
            values = [rise.lowerBound, rise.upperBound, fall.lowerBound, fall.upperBound]
        case .rootRelativeClock(let origin, let rise, let high, let fall, let low):
            kind = "root-relative-clock"; values = [origin, rise, high, fall, low]
        }
        try container.encode(kind, forKey: .kind)
        try container.encode(values.map(\.bitPattern), forKey: .scalarBits)
    }
}
