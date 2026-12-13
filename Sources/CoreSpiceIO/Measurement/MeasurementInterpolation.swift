/// Exact arithmetic for piecewise-linear binary64 samples. The fixed storage
/// and rounding bounds are derived in CoreSpiceIO/DESIGN.md.
enum MeasurementInterpolation {
    /// Distances from each endpoint to the comparison line are supplied as
    /// operand pairs so neither subtraction has to round or overflow.
    static func value(
        from first: Double, to last: Double,
        start: (Double, Double), end: (Double, Double)
    ) -> Double {
        if start.0 == start.1 { return first }
        if end.0 == end.1 { return last }
        if first == last { return first }

        var numerator = Sum<67>()
        var denominator = Sum<67>()
        numerator.add(first, timesDistance: end)
        numerator.add(last, timesDistance: start)
        denominator.add(1, timesDistance: start)
        denominator.add(1, timesDistance: end)
        return roundedQuotient(numerator, denominator)
    }

    struct Crossing {
        let first: Double
        let last: Double
        let start: (Double, Double)
        let end: (Double, Double)

        var coordinate: Double {
            MeasurementInterpolation.value(from: first, to: last, start: start, end: end)
        }

        // A flat segment on the threshold selects its first endpoint.
        private var endWeight: (Double, Double) {
            start.0 == start.1 && end.0 == end.1 ? (1, 0) : end
        }

        /// A nil result means an earlier or simultaneous event, even when
        /// the two reported coordinates have the same binary64 value.
        func duration(since earlier: Crossing) -> Double? {
            let a = earlier.endWeight
            let b = endWeight
            var numerator = Sum<99>()
            // Cross multiply the barycentric coordinates before subtracting.
            numerator.add(first, times: b, and: a)
            numerator.add(first, times: b, and: earlier.start)
            numerator.add(last, times: start, and: a)
            numerator.add(last, times: start, and: earlier.start)
            numerator.add(-earlier.first, times: a, and: b)
            numerator.add(-earlier.first, times: a, and: start)
            numerator.add(-earlier.last, times: earlier.start, and: b)
            numerator.add(-earlier.last, times: earlier.start, and: start)
            guard numerator.minus.less(than: numerator.plus) else { return nil }
            var denominator = Sum<99>()
            denominator.add(1, times: b, and: a)
            denominator.add(1, times: b, and: earlier.start)
            denominator.add(1, times: start, and: a)
            denominator.add(1, times: start, and: earlier.start)
            return roundedQuotient(numerator, denominator)
        }
    }

    /// The evaluator supplies at least two finite samples on a strictly increasing axis.
    static func trapezoids(sweep: [Double], values: [Double], normalized: Bool) -> Double {
        var twiceArea = Sum<67>()
        for index in 1..<sweep.count {
            let span = (sweep[index], sweep[index - 1])
            twiceArea.add(values[index - 1], timesDistance: span)
            twiceArea.add(values[index], timesDistance: span)
        }
        let width = normalized ? (sweep[sweep.count - 1], sweep[0]) : (1.0, 0.0)
        var denominator = Sum<67>()
        denominator.add(2, timesDistance: width)
        return roundedQuotient(twiceArea, denominator)
    }

    private static func roundedQuotient<let Count: Int>(
        _ numerator: borrowing Sum<Count>, _ denominator: borrowing Sum<Count>
    ) -> Double {
        let negative = numerator.plus.less(than: numerator.minus)
        var dividend = numerator.magnitude()
        var divisor = denominator.magnitude()
        guard let top = dividend.leadingBit, let base = divisor.leadingBit else { return 0 }

        var exponent = top - base
        if exponent > 0 { divisor.shiftLeft(exponent) }
        if exponent < 0 { dividend.shiftLeft(-exponent) }
        if dividend.less(than: divisor) {
            dividend.shiftLeft(1)
            exponent -= 1
        }

        let sign: FloatingPointSign = negative ? .minus : .plus
        let bits = min(53, exponent + 1075)
        if bits <= 0 {
            let roundsUp = bits == 0 && divisor.less(than: dividend)
            let magnitude = roundsUp ? Double.leastNonzeroMagnitude : 0
            return negative ? -magnitude : magnitude
        }
        var significand: UInt64 = 0
        for _ in 0..<bits {
            significand <<= 1
            if !dividend.less(than: divisor) {
                dividend.subtract(divisor)
                significand |= 1
            }
            dividend.shiftLeft(1)
        }
        // The final dividend is twice the remainder. Round once, ties to even.
        if divisor.less(than: dividend) || (significand & 1 == 1 && !dividend.less(than: divisor)) {
            significand += 1
        }
        return Double(sign: sign, exponent: exponent - bits + 1, significand: Double(significand))
    }

    private struct Sum<let Count: Int> {
        var plus = Magnitude<Count>()
        var minus = Magnitude<Count>()

        mutating func add(_ value: Double, timesDistance pair: (Double, Double)) {
            addProduct(value, max(pair.0, pair.1))
            addProduct(value, -min(pair.0, pair.1))
        }

        private mutating func addProduct(_ x: Double, _ y: Double) {
            if x.sign == y.sign {
                plus.addProduct(x, y)
            } else {
                minus.addProduct(x, y)
            }
        }

        mutating func add(_ x: Double, times a: (Double, Double), and b: (Double, Double)) where Count == 99 {
            let u = max(a.0, a.1)
            let v = -min(a.0, a.1)
            let w = max(b.0, b.1)
            let z = -min(b.0, b.1)
            addTriple(x, u, w)
            addTriple(x, u, z)
            addTriple(x, v, w)
            addTriple(x, v, z)
        }

        private mutating func addTriple(_ x: Double, _ y: Double, _ z: Double) where Count == 99 {
            if (x.sign != y.sign) != (z.sign == .minus) {
                minus.addTriple(x, y, z)
            } else {
                plus.addTriple(x, y, z)
            }
        }

        func magnitude() -> Magnitude<Count> {
            let negative = plus.less(than: minus)
            var result = negative ? minus : plus
            result.subtract(negative ? plus : minus)
            return result
        }
    }

    private struct Magnitude<let Count: Int> {
        private var words = InlineArray<Count, UInt64>(repeating: 0)

        var leadingBit: Int? {
            for i in words.indices.reversed() where words[i] != 0 {
                return 64 * i + 63 - words[i].leadingZeroBitCount
            }
            return nil
        }

        func less(than other: borrowing Magnitude) -> Bool {
            for i in words.indices.reversed() where words[i] != other.words[i] {
                return words[i] < other.words[i]
            }
            return false
        }

        private func significand(_ x: Double) -> UInt64 {
            x.significandBitPattern | (x.isNormal ? 1 << 52 : 0)
        }

        // Subnormals and the first normal binade share the 2^-1074 scale.
        private func offset(_ x: Double) -> Int {
            max(1, Int(x.exponentBitPattern)) - 1
        }

        mutating func addProduct(_ x: Double, _ y: Double) {
            if x == 0 || y == 0 { return }
            let product = significand(x).multipliedFullWidth(by: significand(y))
            add(product, offset: offset(x) + offset(y))
        }

        mutating func addTriple(_ x: Double, _ y: Double, _ z: Double) where Count == 99 {
            if x == 0 || y == 0 || z == 0 { return }
            let pair = significand(x).multipliedFullWidth(by: significand(y))
            let scale = offset(x) + offset(y) + offset(z)
            let factor = significand(z)
            add(pair.low.multipliedFullWidth(by: factor), offset: scale)
            add(pair.high.multipliedFullWidth(by: factor), offset: scale + 64)
        }

        private mutating func add(_ product: (high: UInt64, low: UInt64), offset: Int) {
            let index = offset / 64
            let shift = offset % 64
            add(product.low << shift, at: index)
            add((product.low >> (64 - shift)) | (product.high << shift), at: index + 1)
            add(product.high >> (64 - shift), at: index + 2)
        }

        private mutating func add(_ value: UInt64, at index: Int) {
            var carry = value
            var i = index
            while carry != 0 {
                let (sum, overflow) = words[i].addingReportingOverflow(carry)
                words[i] = sum
                carry = overflow ? 1 : 0
                i += 1
            }
        }

        mutating func subtract(_ other: borrowing Magnitude) {
            var borrow: UInt64 = 0
            for i in words.indices {
                let (difference, a) = words[i].subtractingReportingOverflow(other.words[i])
                let (result, b) = difference.subtractingReportingOverflow(borrow)
                words[i] = result
                borrow = a || b ? 1 : 0
            }
        }

        mutating func shiftLeft(_ distance: Int) {
            let whole = distance / 64
            let shift = distance % 64
            for i in words.indices.reversed() {
                let source = i - whole
                let carry = source > 0 ? words[source - 1] >> (64 - shift) : 0
                words[i] = source >= 0 ? (words[source] << shift) | carry : 0
            }
        }
    }
}
