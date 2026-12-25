import CoreSpiceDevices

/// A one-sided phase of an all-phase linear transition at an exact SI cut.
public enum NativePrescribedVoltagePhase: Sendable, Equatable {
    /// A globally constant normalized history.
    case constant(Double)
    /// A plateau on the high or low rail.
    case plateau(high: Bool)
    /// An entire transition, including its absolute origin and full duration.
    case ramp(rising: Bool, start: CompensatedValue, duration: Double)

    private enum Boundary: Equatable {
        case constant(Double)
        case rail(high: Bool)
        case interior(NativePrescribedVoltagePhase)
    }

    private func boundary(at cut: CompensatedValue, left: Bool, rise: ClosedRange<Double>,
        fall: ClosedRange<Double>) throws -> Boundary? {
        switch self {
        case .constant(let u):
            return (0...1).contains(u) ? .constant(u) : nil
        case .plateau(let high):
            return .rail(high: high)
        case let .ramp(rising, start, duration):
            guard (rising ? rise : fall).contains(duration) else { return nil }
            let lower = NativePrescribedVoltageTime.compare(start, .zero, cut)
            let upper = NativePrescribedVoltageTime.compare(start, try .init(high: duration), cut)
            if lower < 0 && upper > 0 { return .interior(self) }
            if left && upper == 0 { return .rail(high: rising) }
            if !left && lower == 0 { return .rail(high: !rising) }
            return nil
        }
    }

    internal static func joins(_ before: Self, _ after: Self, at cut: CompensatedValue,
        family: NativePrescribedVoltageInputFamily) throws -> Bool {
        guard case let .allPhaseLinearTransitions(rise, fall) = family,
              let left = try before.boundary(at: cut, left: true, rise: rise, fall: fall),
              let right = try after.boundary(at: cut, left: false, rise: rise, fall: fall) else { return false }
        return left == right
    }
}
