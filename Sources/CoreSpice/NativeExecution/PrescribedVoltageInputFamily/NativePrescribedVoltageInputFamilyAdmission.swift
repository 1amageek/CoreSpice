import CoreSpiceDevices

/// Nonempty source semantics for one actual source on one finite SI slab.
/// This owner establishes no infinite-history initial state or continuation.
public struct NativePrescribedVoltageInputFamilyAdmission: Sendable {
    public enum Witness: Sendable, Equatable { case constantZero, exactRootRelativeClock }
    public let family: NativePrescribedVoltageInputFamily
    public let fact: NativeVoltageSourceFact
    public let source: NativePrescribedVoltageFlowSource
    public let startTime: CompensatedValue
    public let duration: CompensatedValue
    public let witness: Witness
    public let initialNormalized: ClosedRange<Double>
    public let normalized: ClosedRange<Double>
    public let normalizedDerivativePerSecond: ClosedRange<Double>
    public let maximumExternalCorners: Int

    private init(family: NativePrescribedVoltageInputFamily, fact: NativeVoltageSourceFact,
        source: NativePrescribedVoltageFlowSource, startTime: CompensatedValue, duration: CompensatedValue,
        witness: Witness, derivative: ClosedRange<Double>, corners: Int) {
        self.family = family; self.fact = fact; self.source = source
        self.startTime = startTime; self.duration = duration; self.witness = witness
        initialNormalized = 0...1; normalized = 0...1
        normalizedDerivativePerSecond = derivative; maximumExternalCorners = corners
    }

    internal static func admit(family: NativePrescribedVoltageInputFamily, fact: NativeVoltageSourceFact,
        source: NativePrescribedVoltageFlowSource, startTime: CompensatedValue, duration: CompensatedValue,
        maximumCorners: Int, checkpoint: () throws -> Void) throws -> Self {
        typealias E = CompensatedEnclosure
        typealias A = NativePrescribedVoltageArithmetic
        try checkpoint()
        guard source.family == family else { throw NativePrescribedVoltageFlowFailure.invalidBinding }
        let rise: Double, fall: Double, witness: Witness
        func positive(_ value: Double) -> Bool { value.isFinite && value > 0 }
        switch family {
        case .allPhaseLinearTransitions(let r, let f):
            guard positive(r.lowerBound), r.upperBound.isFinite,
                  positive(f.lowerBound), f.upperBound.isFinite else { throw NativePrescribedVoltageFlowFailure.invalidInput }
            rise = r.lowerBound; fall = f.lowerBound; witness = .constantZero
        case .rootRelativeClock(let origin, let r, let high, let f, let low):
            guard origin.isFinite, positive(r), positive(f), high.isFinite, high >= 0,
                  low.isFinite, low >= 0 else { throw NativePrescribedVoltageFlowFailure.invalidInput }
            // The exact period/root are real sums; outward arithmetic refuses unrepresentable bounds.
            let period = try E(center: .init(high: r)).adding(E(center: .init(high: high)))
                .adding(E(center: .init(high: f))).adding(E(center: .init(high: low)))
            _ = try A.bounds(period)
            _ = try A.bounds(E(center: .init(high: source.timeOrigin)).adding(E(center: .init(high: origin))))
            rise = r; fall = f; witness = .exactRootRelativeClock
        }
        try checkpoint()
        guard A.ordered(.zero, duration), duration != .zero,
              source.initialNormalized.lowerBound <= 0, source.initialNormalized.upperBound >= 1,
              source.normalized.lowerBound <= 0, source.normalized.upperBound >= 1,
              source.zeroVoltage.isFinite, source.oneVoltage.isFinite,
              source.timeOrigin.isFinite, positive(source.timeScale) else { throw NativePrescribedVoltageFlowFailure.invalidInput }
        _ = try A.bounds(E(center: startTime).adding(E(center: duration)))
        let one = try E(center: .init(high: 1))
        let rising = try A.bounds(one.divided(by: E(center: .init(high: rise)))).1.bounds.upper
        let falling = try A.bounds(one.divided(by: E(center: .init(high: fall)))).1.bounds.upper
        guard rising.isFinite, falling.isFinite,
              source.normalizedDerivativePerSecond.lowerBound <= -falling,
              source.normalizedDerivativePerSecond.upperBound >= rising else { throw NativePrescribedVoltageFlowFailure.invalidInput }
        try checkpoint()
        let quotient = try A.bounds(E(center: duration).divided(by: E(center: .init(high: min(rise, fall))))).1.bounds.upper
        guard quotient.isFinite, quotient >= 0 else { throw NativePrescribedVoltageFlowFailure.capacityExceeded }
        // Int conversion is checked before conversion, including platforms with narrower integers.
        let count = quotient.rounded(.up)
        guard count < Double(Int.max), let integer = Int(exactly: count) else {
            throw NativePrescribedVoltageFlowFailure.capacityExceeded
        }
        let corners = try A.add(A.multiply(integer, 2), 4)
        guard maximumCorners >= 0, corners <= maximumCorners else { throw NativePrescribedVoltageFlowFailure.capacityExceeded }
        try checkpoint()
        return Self(family: family, fact: fact, source: source, startTime: startTime, duration: duration,
            witness: witness, derivative: -falling...rising, corners: corners)
    }
}
