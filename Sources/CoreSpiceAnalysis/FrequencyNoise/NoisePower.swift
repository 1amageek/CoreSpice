/// Nonnegative power with a binary exponent retained until publication.
/// A channel combines at most three binary64 factors. Sums add at most
/// Int.bitWidth exponent bits, and normalization divides by two factors.
/// Zero has a canonical exponent to avoid arithmetic on Double.zero.exponent.
package struct NoisePower {
    private let fraction: Double
    private let exponent: Int

    init() {
        fraction = 0
        exponent = 0
    }

    private init(_ magnitude: Double, shift: Int = 0) {
        fraction = magnitude.significand
        exponent = magnitude == 0 ? 0 : magnitude.exponent + shift
    }

    private func adding(_ other: Self) -> Self {
        if fraction == 0 { return other }
        if other.fraction == 0 { return self }
        let (high, low) = exponent >= other.exponent ? (self, other) : (other, self)
        let shift = low.exponent - high.exponent
        // A smaller positive addend below half an ulp cannot change this sum.
        guard shift >= -(Double.significandBitCount + 1) else { return high }
        let aligned = Double(sign: .plus, exponent: shift, significand: low.fraction)
        return Self(high.fraction + aligned, shift: high.exponent)
    }

    private static func squaredGain(real: Double, imaginary: Double) throws -> Self {
        guard real.isFinite, imaginary.isFinite else {
            throw AnalysisError.invalidConfiguration("Nonfinite noise transfer")
        }
        func square(_ value: Double) -> Self {
            guard value != 0 else { return Self() }
            return Self(value.significand * value.significand, shift: 2 * value.exponent)
        }
        return square(real).adding(square(imaginary))
    }

    func value(named quantity: String) throws -> Double {
        if fraction == 0 { return 0 }
        let result = Double(sign: .plus, exponent: exponent, significand: fraction)
        guard result.isFinite, result > 0 else {
            throw AnalysisError.invalidConfiguration("\(quantity) outside binary64 noise power range")
        }
        return result
    }

    mutating func addTransferred(density: Double, real: Double, imaginary: Double) throws -> Double {
        guard density.isFinite, density >= 0 else {
            throw AnalysisError.invalidConfiguration("Invalid source noise density")
        }
        let gain = try Self.squaredGain(real: real, imaginary: imaginary)
        guard density != 0 else { return 0 }
        let channel = Self(gain.fraction * density.significand, shift: gain.exponent + density.exponent)
        let published = try channel.value(named: "Channel density")
        self = adding(channel)
        return published
    }

    mutating func addOutput(_ density: Double) throws {
        guard density.isFinite, density >= 0 else {
            throw AnalysisError.invalidConfiguration("Invalid output noise density")
        }
        self = adding(Self(density))
    }

    func referred(real: Double, imaginary: Double) throws -> Double {
        let gain = try Self.squaredGain(real: real, imaginary: imaginary)
        guard gain.fraction > 0 else {
            throw AnalysisError.invalidConfiguration("Cannot refer noise through zero transfer")
        }
        let input = Self(fraction / gain.fraction, shift: exponent - gain.exponent)
        return try input.value(named: "Input density")
    }

    package static func integratedRMS(frequencies: [Double], noiseDensity: [Double]) throws -> Double {
        guard !frequencies.isEmpty, frequencies.count == noiseDensity.count else {
            throw AnalysisError.invalidConfiguration("Invalid noise spectrum dimensions")
        }
        var variance = Self()
        for index in frequencies.indices {
            let frequency = frequencies[index]
            let density = noiseDensity[index]
            guard frequency.isFinite, frequency >= 0, density.isFinite, density >= 0 else {
                throw AnalysisError.invalidConfiguration("Invalid noise spectrum sample")
            }
            if index == 0 { continue }
            let width = frequency - frequencies[index - 1]
            guard width >= 0 else {
                throw AnalysisError.invalidConfiguration("Decreasing noise frequency")
            }
            if width == 0 { continue }
            let sum = Self(density).adding(Self(noiseDensity[index - 1]))
            let area = Self(sum.fraction * width.significand, shift: sum.exponent + width.exponent - 1)
            variance = variance.adding(area)
        }
        let odd = variance.exponent & 1
        let radicand = variance.fraction * (odd == 0 ? 1 : 2)
        let rms = Self(radicand.squareRoot(), shift: (variance.exponent - odd) / 2)
        return try rms.value(named: "Integrated RMS")
    }
}
