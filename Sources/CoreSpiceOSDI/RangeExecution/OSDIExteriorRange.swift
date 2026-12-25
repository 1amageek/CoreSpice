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
        case 24 where lower >= -1 && upper <= 1: return Self(-2, 2)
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
            return Self(lower >= 1 ? 0 : -.infinity, upper <= 1 ? 0 : .infinity)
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
    // FIXME(INCOMPLETE_IMPLEMENTATION): A subset of non-integral power and transcendental
    // laws lacks an unbounded extension. Demanded opaque results keep the
    // exterior proof open until the remaining model operations are checked.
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
        case 67:
            guard y.lower == y.upper, var exponent = Int32(exactly: y.lower) else {
                return x.lower > 0 ? Self(0, .infinity) : nil
            }
            if exponent <= 0 && !x.excludesZero { return nil }
            var power = x, result = Self.one
            let inverse = exponent < 0
            while exponent != 0 {
                if exponent % 2 != 0 { result = result * power }
                power = power * power
                exponent /= 2
            }
            return inverse ? result.reciprocal : result
        default: return nil
        }
    }
}
