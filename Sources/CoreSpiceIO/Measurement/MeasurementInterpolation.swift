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

        var numerator = Sum()
        var denominator = Sum()
        numerator.add(first, timesDistance: end)
        numerator.add(last, timesDistance: start)
        denominator.add(1, timesDistance: start)
        denominator.add(1, timesDistance: end)
        return roundedQuotient(numerator, denominator)
    }

    /// The evaluator supplies at least two finite samples on a strictly increasing axis.
    static func trapezoids(sweep: [Double], values: [Double], normalized: Bool) -> Double {
        var twiceArea = Sum()
        for index in 1..<sweep.count {
            let span = (sweep[index], sweep[index - 1])
            twiceArea.add(values[index - 1], timesDistance: span)
            twiceArea.add(values[index], timesDistance: span)
        }
        let width = normalized ? (sweep[sweep.count - 1], sweep[0]) : (1.0, 0.0)
        var denominator = Sum()
        denominator.add(2, timesDistance: width)
        return roundedQuotient(twiceArea, denominator)
    }

    private static func roundedQuotient(_ numerator: borrowing Sum, _ denominator: borrowing Sum) -> Double {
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

    private struct Sum {
        var plus = Magnitude()
        var minus = Magnitude()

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

        func magnitude() -> Magnitude {
            let negative = plus.less(than: minus)
            var result = negative ? minus : plus
            result.subtract(negative ? plus : minus)
            return result
        }
    }

    private struct Magnitude {
        private var words = InlineArray<67, UInt64>(repeating: 0)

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

        mutating func addProduct(_ x: Double, _ y: Double) {
            if x == 0 || y == 0 { return }
            let a = x.significandBitPattern | (x.isNormal ? 1 << 52 : 0)
            let b = y.significandBitPattern | (y.isNormal ? 1 << 52 : 0)
            // The least subnormal is one unit of 2^-1074. Subnormals and
            // the first normal binade have the same significand scale.
            let offset = max(1, Int(x.exponentBitPattern)) + max(1, Int(y.exponentBitPattern)) - 2
            let product = a.multipliedFullWidth(by: b)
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
