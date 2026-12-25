/// Closed outer enclosure of finite reals. Infinities denote unbounded sides only.
package struct OSDIExteriorRange: Equatable, Sendable {
    package let lower: Double
    package let upper: Double

    package init(_ lower: Double, _ upper: Double) {
        self.lower = lower
        self.upper = upper
    }

    package static let whole = Self(-.infinity, .infinity)
    package static let zero = Self(0, 0)
    static let one = Self(1, 1)
    var valid: Bool { lower <= upper && lower < .infinity && upper > -.infinity }
    package var excludesZero: Bool { valid && (lower > 0 || upper < 0) }

    package static prefix func - (a: Self) -> Self { Self(-a.upper, -a.lower) }

    package static func + (a: Self, b: Self) -> Self {
        if a == .zero { return b }
        if b == .zero { return a }
        return Self((a.lower + b.lower).nextDown, (a.upper + b.upper).nextUp)
    }

    package static func * (a: Self, b: Self) -> Self {
        if a == .zero || b == .zero { return .zero }
        if a == .one { return b }
        if b == .one { return a }
        func bound(_ x: Double, _ y: Double) -> Double { x == 0 || y == 0 ? 0 : x * y }
        let ll = bound(a.lower, b.lower), lh = bound(a.lower, b.upper)
        let hl = bound(a.upper, b.lower), hh = bound(a.upper, b.upper)
        let lo = min(ll, lh, hl, hh).nextDown
        let hi = max(ll, lh, hl, hh).nextUp
        if (a.lower >= 0 && b.lower >= 0) || (a.upper <= 0 && b.upper <= 0) {
            return Self(max(0, lo), hi)
        }
        if (a.lower >= 0 && b.upper <= 0) || (a.upper <= 0 && b.lower >= 0) {
            return Self(lo, min(0, hi))
        }
        return Self(lo, hi)
    }

    private var reciprocal: Self? {
        guard excludesZero else { return nil }
        let lo = (1 / upper).nextDown, hi = (1 / lower).nextUp
        return lower > 0 ? Self(max(0, lo), hi) : Self(lo, min(0, hi))
    }

    /// Proves only analytic inequalities. Never uses a rounded libm value as an endpoint.
    private var integer: Int32? { lower == upper ? Int32(exactly: lower) : nil }

    private static func exact(_ value: Int32) -> Self { Self(Double(value), Double(value)) }

    /// Bounds the diagonal product, including intervals straddling zero.
    private var squared: Self {
        if self == .one || self == .zero { return self }
        let low = excludesZero ? min(abs(lower), abs(upper)) : 0
        let high = max(abs(lower), abs(upper))
        return Self(max(0, (low * low).nextDown), (high * high).nextUp)
    }

    /// Uses the signed long exponent domain of the native precision worker.
    private func raised(to exponent: Self) -> Self? {
        if exponent == .zero || self == .one { return .one }
        if exponent.lower == exponent.upper, let n = Int64(exactly: exponent.lower) {
            var base = self
            if n < 0 {
                guard let inverse = reciprocal else { return nil }
                base = inverse
            }
            var bits = n.magnitude
            var result = Self.one
            while bits != 0 {
                if bits & 1 != 0 { result = result * base }
                bits >>= 1
                if bits != 0 { base = base.squared }
            }
            return result
        }
        guard lower > 0 || (lower == 0 && exponent.lower > 0) else { return nil }
        if self == .zero { return .zero }
        let atLeastOne = (lower >= 1 && exponent.lower >= 0) || (upper <= 1 && exponent.upper <= 0)
        let atMostOne = (upper <= 1 && exponent.lower >= 0) || (lower >= 1 && exponent.upper <= 0)
        return Self(atLeastOne ? 1 : 0, atMostOne ? 1 : .infinity)
    }

    /// Shared register identity is additional input evidence, independent of interval equality.
    static func diagonal(_ op: Int, _ value: Self?) -> Self? {
        guard let value, value.valid else { return nil }
        switch op {
        case 45, 53, 54, 62: return .zero
        case 46: return value.squared
        case 47: return value.excludesZero ? .one : nil
        case 55, 56, 58: return .one
        default: return apply(op, value, value, nil)
        }
    }

    /// Uses the rounded period index only as a proposal, then verifies both pole faces.
    private var tangent: Self? {
        guard lower.isFinite, upper.isFinite else { return nil }
        let pi = Self(0x1.921fb54442d18p1, 0x1.921fb54442d19p1)
        let multiple = (lower / pi.lower).rounded()
        let reduced = self + Self(-multiple, -multiple) * pi
        let half = pi.lower / 2
        guard reduced.lower > -half, reduced.upper < half else { return nil }
        let lo = reduced.lower >= 0 ? reduced.lower : (reduced.lower >= -1 ? -2 : -Double.infinity)
        let hi = reduced.upper <= 0 ? reduced.upper : (reduced.upper <= 1 ? 2 : Double.infinity)
        return Self(lo, hi)
    }

    private func unary(_ op: Int) -> Self? {
        switch op {
        case 1: return integer.map { Self.exact(~$0) }
        case 4: return integer.map { Self.exact(0 &- $0) }
        case 5, 6:
            let rounding: FloatingPointRoundingRule = op == 5 ? .toNearestOrAwayFromZero : .towardZero
            let value = lower.rounded(rounding)
            guard value == upper.rounded(rounding), let result = Int32(exactly: value) else { return nil }
            return Self.exact(result)
        case 19:
            guard let x = integer, x != 0 else { return nil }
            return Self.exact(Int32(32 - x.leadingZeroBitCount))
        case 24: return tangent
        case 2 where self == .zero: return .one
        case 2 where self == .one: return .zero
        case 3: return -self
        case 7, 8, 11, 12: return self
        case 9, 10: return self == .zero ? .zero : (excludesZero ? .one : nil)
        case 13 where lower >= 0: return Self(min(lower, 1), max(upper, 1))
        case 14: return Self(max(0, (1 + lower).nextDown), upper <= 0 ? 1 : .infinity)
        case 15: return Self(max(-1, lower), upper <= 0 ? 0 : .infinity)
        case 16, 18:
            guard lower > 0 else { return nil }
            if self == .one { return .zero }
            let lo = (1 - (1 / lower).nextUp).nextDown
            let hi = (upper - 1).nextUp
            let natural = Self(lower >= 1 ? max(0, lo) : lo, upper <= 1 ? min(0, hi) : hi)
            if op == 16 { return natural }
            return natural * Self((1.0 / 3.0).nextDown, 0.5)
        case 17 where lower > -1:
            return Self(lower >= 0 ? 0 : -.infinity, min(upper, upper <= 0 ? 0 : .infinity))
        case 20: return Self(lower.rounded(.down), upper.rounded(.down))
        case 21: return Self(lower.rounded(.up), upper.rounded(.up))
        case 22, 23: return Self(-1, 1)
        case 25, 26: return lower >= -1 && upper <= 1 ? Self(-4, 4) : nil
        case 27: return Self(-2, 2)
        case 28, 31: return Self(lower >= 0 ? 0 : -.infinity, upper <= 0 ? 0 : .infinity)
        case 29: return Self(1, .infinity)
        case 30: return Self(-1, 1)
        case 32 where lower >= 1: return Self(0, .infinity)
        case 33 where lower > -1 && upper < 1: return .whole
        default: return nil
        }
    }

    /// A nil value propagates an undischarged obligation until a definite selection discards it.
    static func apply(_ op: Int, _ x: Self?, _ y: Self?, _ other: Self?) -> Self? {
        guard let x, x.valid else { return nil }
        if op == 74 { return x == .one ? y : (x == .zero ? other : nil) }
        if op <= 33 { return x.unary(op) }
        guard let y, y.valid else { return nil }
        func predicate(_ yes: Bool, _ no: Bool) -> Self? { yes ? .one : (no ? .zero : nil) }
        switch op {
        case 34...43:
            guard let a = x.integer, let b = y.integer else { return nil }
            switch op {
            case 34: return exact(a &+ b)
            case 35: return exact(a &- b)
            case 36: return exact(a &* b)
            case 37, 38:
                guard b != 0, !(a == .min && b == -1) else { return nil }
                return exact(op == 37 ? a / b : a % b)
            case 39, 40:
                guard b >= 0, b < 32 else { return nil }
                return exact(op == 39 ? a << b : Int32(bitPattern: UInt32(bitPattern: a) >> b))
            case 41: return exact(a ^ b)
            case 42: return exact(a & b)
            default: return exact(a | b)
            }
        case 44: return x + y
        case 45: return x + (-y)
        case 46: return x * y
        case 47: return y.reciprocal.map { x * $0 }
        case 49, 53: return predicate(x.upper < y.lower, x.lower >= y.upper)
        case 50, 54: return predicate(x.lower > y.upper, x.upper <= y.lower)
        case 51, 55: return predicate(x.lower >= y.upper, x.upper < y.lower)
        case 52, 56: return predicate(x.upper <= y.lower, x.lower > y.upper)
        case 57, 58, 60, 61, 62, 64:
            let equal = x == y && x.lower == x.upper
            let apart = x.upper < y.lower || y.upper < x.lower
            return op <= 60 ? predicate(equal, apart) : predicate(apart, equal)
        case 65: return Self(0, .infinity)
        case 66: return x.excludesZero || y.excludesZero ? Self(-4, 4) : nil
        case 67: return x.raised(to: y)
        default: return nil
        }
    }
}
