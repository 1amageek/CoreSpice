/// A normalized rational used for exact, capacity-checked descriptor elimination.
package struct DescriptorScalar: Equatable, Sendable, ExpressibleByIntegerLiteral {
    package let numerator: Int128
    package let denominator: Int128
    package enum Failure: Error, Equatable { case invalidCoefficient, capacityExceeded, singularPivot }

    package init(integerLiteral value: Int64) {
        numerator = Int128(value)
        denominator = 1
    }

    private static func gcd(_ left: Int128, _ right: Int128) -> Int128 {
        var a = abs(left), b = abs(right)
        while b != 0 { (a, b) = (b, a % b) }
        return a
    }

    private init(_ n: Int128, _ d: Int128) throws {
        guard d != 0 else { throw Failure.singularPivot }
        guard n != .min, d != .min else { throw Failure.capacityExceeded }
        let common = Self.gcd(n, d)
        numerator = (d < 0 ? -n : n) / common
        denominator = abs(d) / common
    }

    /// Decodes the exact finite binary64 input, including its represented scale.
    package init(_ value: Double) throws {
        guard value.isFinite else { throw Failure.invalidCoefficient }
        if value == 0 { self = 0; return }
        let magnitude = value.magnitude
        let mantissa = magnitude.significandBitPattern | (magnitude.isNormal ? UInt64(1) << 52 : 0)
        let shift = mantissa.trailingZeroBitCount
        let exponent = max(Int(magnitude.exponentBitPattern), 1) - 1023 - 52 + shift
        let reduced = Int128(mantissa >> shift)
        guard exponent >= -126, exponent < reduced.leadingZeroBitCount else { throw Failure.capacityExceeded }
        let n = reduced << max(0, exponent)
        try self.init(value < 0 ? -n : n, 1 << max(0, -exponent))
    }

    private static func product(_ a: Int128, _ b: Int128) throws -> Int128 {
        let (v, overflow) = a.multipliedReportingOverflow(by: b)
        guard !overflow, v != .min else { throw Failure.capacityExceeded }
        return v
    }

    package static func + (a: Self, b: Self) throws -> Self {
        if a.numerator == 0 { return b }
        if b.numerator == 0 { return a }
        let g = gcd(a.denominator, b.denominator)
        let left = try product(a.numerator, b.denominator / g)
        let right = try product(b.numerator, a.denominator / g)
        let (n, overflow) = left.addingReportingOverflow(right)
        guard !overflow else { throw Failure.capacityExceeded }
        return try Self(n, product(a.denominator, b.denominator / g))
    }

    package static func - (a: Self, b: Self) throws -> Self {
        if a == b { return 0 }
        return try a + Self(-b.numerator, b.denominator)
    }

    package static func * (a: Self, b: Self) throws -> Self {
        if a.numerator == 0 || b.numerator == 0 { return 0 }
        let g = gcd(a.numerator, b.denominator), h = gcd(b.numerator, a.denominator)
        return try Self(product(a.numerator / g, b.numerator / h), product(a.denominator / h, b.denominator / g))
    }

    package static func / (a: Self, b: Self) throws -> Self {
        try a * Self(b.denominator, b.numerator)
    }
}
