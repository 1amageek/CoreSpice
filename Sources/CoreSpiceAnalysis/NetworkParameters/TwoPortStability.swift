import CoreSpiceCompile
import CoreSpiceDevices

/// Pointwise algebraic observations, never an internal/pole/broadband stability certificate.
public struct TwoPortStability: Sendable, Equatable {
    public enum Metric: Sendable, Equatable {
        case defined(Double)
        case undefined(Reason)
    }
    public enum Reason: String, Sendable, Equatable {
        case zeroDenominator
        case nonFiniteArithmetic
    }
    public let delta: ComplexPair
    public let rollettK: Metric
    public let mu: Metric
    public let reverseMu: Metric
    /// Nil means K is undefined; this is only K > 1 and |delta| < 1 at this sample.
    public let satisfiesRollettInequalities: Bool?

    /// Decodes saved scalar observations without granting source or mathematical authority.
    /// Pass this value through `NetworkParameterPoint.validatingSaved` before accepting it.
    public init(savedDelta: ComplexPair, rollettK: Metric, mu: Metric, reverseMu: Metric,
                satisfiesRollettInequalities: Bool?) throws {
        guard savedDelta.real.isFinite, savedDelta.imag.isFinite else {
            throw NetworkParameterError.nonFinite("saved two-port determinant")
        }
        for metric in [rollettK, mu, reverseMu] {
            if case .defined(let value) = metric, !value.isFinite {
                throw NetworkParameterError.nonFinite("saved two-port metric")
            }
        }
        self.delta = savedDelta; self.rollettK = rollettK; self.mu = mu; self.reverseMu = reverseMu
        self.satisfiesRollettInequalities = satisfiesRollettInequalities
    }

    package enum Arithmetic {
        case original
        case factored

        var workUnits: Int {
            switch self {
            case .original: 128
            case .factored: 128 + 2 * 256
            }
        }
    }

    public init(scattering: NetworkParameterMatrix) throws {
        try self.init(scattering: scattering, arithmetic: .factored)
    }

    package init(scattering: NetworkParameterMatrix, arithmetic: Arithmetic) throws {
        guard scattering.portCount == 2 else {
            throw NetworkParameterError.invalidConfiguration("Two-port metrics require two ports")
        }
        let s11 = scattering.values[0], s12 = scattering.values[1]
        let s21 = scattering.values[2], s22 = scattering.values[3]
        let product = s12 * s21
        let delta = s11 * s22 - product
        guard delta.real.isFinite, delta.imag.isFinite else {
            throw NetworkParameterError.nonFinite("two-port determinant")
        }
        self.delta = delta
        let d = delta.magnitude
        switch arithmetic {
        case .original:
            // Historical RF 1 and 2 inspection must reproduce the recorded binary64 order.
            let a = s11.magnitude, b = s22.magnitude
            rollettK = Self.ratio(1 - a * a - b * b + d * d, 2 * product.magnitude)
            mu = Self.ratio(1 - a * a, (s22 - delta * s11.conjugate).magnitude + product.magnitude)
            reverseMu = Self.ratio(1 - b * b, (s11 - delta * s22.conjugate).magnitude + product.magnitude)
        case .factored:
            let a = try Self.deficit(s11)
            let b = try Self.deficit(s22)
            let transmission = product.magnitude
            if transmission < 1 {
                let cross = (s11 * s22) * product.conjugate
                // Expand |S11 S22 - p|² before subtracting the near-unit reflections.
                let numerator = (a * b).addingProduct(transmission, transmission) - 2 * cross.real
                rollettK = Self.ratio(numerator, 2 * transmission)
                let forward = s22 * ComplexPair(real: a) + product * s11.conjugate
                let reverse = s11 * ComplexPair(real: b) + product * s22.conjugate
                mu = Self.ratio(a, forward.magnitude + transmission)
                reverseMu = Self.ratio(b, reverse.magnitude + transmission)
            } else {
                // Large equal transmission and reflection products cancel in delta.
                // Squaring them separately in the expansion can overflow even for finite K.
                let reflection = s22.magnitude
                let numerator = a - reflection * reflection + d * d
                rollettK = Self.ratio(numerator, 2 * transmission)
                mu = Self.ratio(a, (s22 - delta * s11.conjugate).magnitude + transmission)
                reverseMu = Self.ratio(b, (s11 - delta * s22.conjugate).magnitude + transmission)
            }
        }
        if case .defined(let k) = rollettK {
            satisfiesRollettInequalities = k > 1 && d < 1
        } else {
            satisfiesRollettInequalities = nil
        }
    }

    /// Round 1 - |s|² only after both product residuals have contributed.
    private static func deficit(_ s: ComplexPair) throws -> Double {
        guard (s.real * s.real + s.imag * s.imag).isFinite else { return -.infinity }
        let real = try CompensatedValue(high: s.real)
        let imag = try CompensatedValue(high: s.imag)
        let realSquare = try real.multiplied(by: real)
        let imagSquare = try imag.multiplied(by: imag)
        let remainder = try CompensatedValue(high: 1).subtracting(realSquare)
        let value = try remainder.subtracting(imagSquare)
        return value.high + value.low
    }

    private static func ratio(_ numerator: Double, _ denominator: Double) -> Metric {
        guard numerator.isFinite, denominator.isFinite else { return .undefined(.nonFiniteArithmetic) }
        guard denominator != 0 else { return .undefined(.zeroDenominator) }
        let value = numerator / denominator
        return value.isFinite ? .defined(value) : .undefined(.nonFiniteArithmetic)
    }
}
