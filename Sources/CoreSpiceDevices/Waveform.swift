import Foundation

/// A time-value pair for piecewise-linear waveforms.
public struct PWLPoint: Sendable {
    public let time: Double
    public let value: Double

    public init(time: Double, value: Double) {
        self.time = time
        self.value = value
    }
}

/// Time-varying source waveforms for transient analysis.
public enum Waveform: Sendable {
    package static let sourceSemanticsIdentity = "independent-source.standard-sin-theta-phase.explicit-dc.indexed-pulse.v3"

    /// Constant DC value.
    case dc(Double)

    /// Periodic pulse waveform.
    case pulse(v1: Double, v2: Double, delay: Double, rise: Double, fall: Double, width: Double, period: Double)

    /// Sinusoidal waveform.
    case sine(offset: Double, amplitude: Double, frequency: Double, delay: Double, phase: Double)

    /// Standard SPICE sine law with phase-aware hold and damping in inverse seconds.
    case dampedSine(offset: Double, amplitude: Double, frequency: Double, delay: Double, damping: Double, phase: Double)

    /// Piecewise-linear waveform.
    case pwl(points: [PWLPoint])

    /// The DC operating point value (value at time 0).
    ///
    /// An explicit source DC bias is separate and does not change this value.
    public var dcValue: Double {
        value(at: 0.0)
    }

    /// Proves constancy on every canonical segment of 0...end, never from samples.
    package func constantValue(through end: Double, checkpoint: () throws -> Void = {}) throws -> Double? {
        try validateTimeDomain(through: end)
        try checkpoint()
        if end == 0 { return dcValue }
        switch self {
        case .dc(let value): return value
        case .sine(let offset, let amplitude, _, let delay, _):
            if amplitude == 0 || end < delay { return offset }
            if end == delay, value(at: end) == offset { return offset }
            return nil
        case .dampedSine(let offset, let amplitude, _, let delay, _, _):
            if amplitude == 0 { return offset }
            return end <= delay ? dcValue : nil
        case .pwl(let points):
            guard let first = points.first else { throw WaveformError.invalidDomain }
            for index in points.indices.dropFirst() {
                try checkpoint()
                let previous = points[index - 1], next = points[index]
                if previous.time >= end { break }
                if previous.value != next.value { return nil }
            }
            return first.value
        case .pulse(let low, let high, let delay, let rise, let fall, let width, let period):
            if low == high || end < delay || (rise == 0 && width == 0 && fall == 0) { return low }
            if end == delay { return value(at: end) == low ? low : nil }
            if delay > 0 || rise > 0 { return nil }
            // Starting at a zero-rise high plateau has no preceding low interval.
            if width == period || end < width || (end == width && fall > 0) { return high }
            return nil
        }
    }

    /// The monotone affine sine argument must remain finite over the full domain.
    package func validateTimeDomain(through end: Double) throws {
        guard end.isFinite, end >= 0 else { throw WaveformError.invalidDomain }
        if case .dampedSine(let offset, let amplitude, let frequency, let delay, let damping, let phase) = self {
            guard offset.isFinite, amplitude.isFinite, frequency.isFinite, frequency > 0,
                  delay.isFinite, delay >= 0, damping.isFinite, phase.isFinite else { throw WaveformError.invalidDomain }
            if amplitude == 0 { return }
            let elapsed = max(0, end - delay)
            let growth = damping < 0 ? exp(-damping * elapsed) : 1
            let magnitude = abs(amplitude) * growth
            guard (2.0 * .pi * frequency * elapsed + phase * .pi / 180.0).isFinite,
                  growth.isFinite, magnitude.isFinite, (offset + magnitude).isFinite,
                  (offset - magnitude).isFinite else { throw WaveformError.invalidDomain }
        }
        if case .sine(_, _, let frequency, let delay, let phase) = self, end >= delay {
            guard (2.0 * .pi * frequency * (end - delay) + phase * .pi / 180.0).isFinite else {
                throw WaveformError.invalidDomain
            }
        }
    }

    /// Evaluate the waveform at the given time.
    public func value(at time: Double) -> Double {
        switch self {
        case .dc(let v):
            return v

        case .pulse(let v1, let v2, let delay, let rise, let fall, let width, let period):
            return Self.evaluatePulse(
                time: time, v1: v1, v2: v2, delay: delay,
                rise: rise, fall: fall, width: width, period: period
            )

        case .sine(let offset, let amplitude, let frequency, let delay, let phase):
            return Self.evaluateSine(
                time: time, offset: offset, amplitude: amplitude,
                frequency: frequency, delay: delay, phase: phase
            )

        case .dampedSine(let offset, let amplitude, let frequency, let delay, let damping, let phase):
            if amplitude == 0 { return offset }
            let phaseRadians = phase * .pi / 180.0
            let elapsed = time - delay
            if elapsed <= 0 { return offset + amplitude * sin(phaseRadians) }
            return offset + amplitude * sin(2.0 * .pi * frequency * elapsed + phaseRadians) * exp(-damping * elapsed)

        case .pwl(let points):
            return Self.evaluatePWL(time: time, points: points)
        }
    }

    /// Return discontinuity times within the given interval.
    ///
    /// The breakpoint manager uses these to place integration steps
    /// precisely at waveform transitions.
    public func breakpoints(in interval: ClosedRange<Double>, maximumCount: Int) throws -> [Double] {
        try breakpoints(in: interval, maximumCount: maximumCount, includeJumpPredecessors: false)
    }

    /// Integration needs a left sample at each jump. Keep the public corner list unchanged.
    func breakpoints(in interval: ClosedRange<Double>, maximumCount: Int,
                     includeJumpPredecessors: Bool) throws -> [Double] {
        guard maximumCount >= 0, interval.lowerBound.isFinite, interval.upperBound.isFinite else {
            throw WaveformError.invalidDomain
        }
        var result: [Double] = []
        func append(_ point: Double) throws {
            guard point.isFinite else { throw WaveformError.invalidDomain }
            if interval.contains(point) {
                guard result.count < maximumCount else { throw WaveformError.breakpointLimitExceeded(maximumCount) }
                result.append(point)
            }
        }
        switch self {
        case .dc, .sine:
            return []
        case .dampedSine(_, _, _, let delay, _, _):
            try validateTimeDomain(through: interval.upperBound)
            if delay > 0 { try append(delay) }
        case .pwl(let points):
            for point in points { try append(point.time) }
        case .pulse(_, _, let delay, let rise, let fall, let width, let period):
            guard delay.isFinite, rise.isFinite, fall.isFinite, width.isFinite, period.isFinite,
                  delay >= 0, rise >= 0, fall >= 0, width >= 0, period > 0 else {
                throw WaveformError.invalidDomain
            }
            guard interval.upperBound >= delay else { return [] }
            let clock = PulseClock(delay: delay, period: period, rise: rise, width: width, fall: fall)
            func admitJump(_ time: Double) throws {
                guard includeJumpPredecessors, time > 0, interval.contains(time),
                      time.nextDown >= interval.lowerBound,
                      value(at: time.nextDown) != value(at: time) else { return }
                try append(time.nextDown)
            }
            let first = clock.index(at: max(delay, interval.lowerBound))
            guard first < PulseClock.indexLimit else { throw WaveformError.nonProgressingCycle }
            // A full-period pulse can also end at the slice's first cycle start.
            var index = first > 0 && clock.start(first) == interval.lowerBound ? first - 1 : first
            while clock.start(index) <= interval.upperBound {
                let edges = clock.edges(index)
                guard edges.next.isFinite, edges.next > edges.start else {
                    throw WaveformError.nonProgressingCycle
                }
                if rise == 0 { try admitJump(edges.start) }
                try append(edges.start)
                // A zero-width plateau can end at the rise endpoint. Emit the
                // predecessor before the first coincident corner to keep order.
                let fallingJump = fall == 0 && edges.falling > edges.start
                if fallingJump && edges.falling == edges.high { try admitJump(edges.falling) }
                try append(edges.high)
                if fallingJump && edges.falling > edges.high { try admitJump(edges.falling) }
                try append(edges.falling)
                try append(edges.low)
                index += 1
            }
        }
        return result
    }

    // MARK: - Private Evaluation Helpers

    /// The solver, device stamps and residual checks share the same represented edges.
    private struct PulseClock {
        static let indexLimit = 0x1p53
        let delay: Double
        let period: Double
        let rise: Double
        let width: Double
        let fall: Double

        func start(_ index: Double) -> Double {
            delay.addingProduct(index, period)
        }

        /// The quotient may round across a cycle boundary in either direction.
        func index(at time: Double) -> Double {
            if time == delay || time < start(1) { return 0 }
            let estimate = min(Self.indexLimit, ((time - delay) / period).rounded(.down))
            if estimate < Self.indexLimit, start(estimate) <= time, time < start(estimate + 1) {
                return estimate
            }
            if estimate > 0, start(estimate - 1) <= time, time < start(estimate) {
                return estimate - 1
            }
            if estimate + 1 < Self.indexLimit, start(estimate + 1) <= time, time < start(estimate + 2) {
                return estimate + 1
            }
            guard time < start(Self.indexLimit) else { return Self.indexLimit }
            var lower = 0.0
            var upper = Self.indexLimit
            while upper - lower > 1 {
                let middle = lower + ((upper - lower) / 2).rounded(.down)
                if start(middle) <= time { lower = middle } else { upper = middle }
            }
            return lower
        }

        func edges(_ index: Double) -> (start: Double, high: Double, falling: Double, low: Double, next: Double) {
            let origin = start(index)
            let next = start(index + 1)
            func edge(_ offset: Double) -> Double {
                offset >= period ? next : min(next, origin + offset)
            }
            let plateauEnd = rise + width
            return (origin, edge(rise), edge(plateauEnd), edge(plateauEnd + fall), next)
        }
    }

    private static func evaluatePulse(
        time: Double, v1: Double, v2: Double, delay: Double,
        rise: Double, fall: Double, width: Double, period: Double
    ) -> Double {
        guard time >= delay, period > 0 else { return v1 }
        let clock = PulseClock(delay: delay, period: period, rise: rise, width: width, fall: fall)
        let index = clock.index(at: time)
        if index == PulseClock.indexLimit {
            // Scalar queries still have a periodic phase beyond the last consecutive
            // binary64 cycle index. A transient schedule explicitly rejects this range.
            return phaseValue(time: time, v1: v1, v2: v2, delay: delay, rise: rise,
                              fall: fall, width: width, period: period)
        }
        let edges = clock.edges(index)
        if time < edges.high {
            // Rounded endpoints select the segment. They must not rescale its slope.
            let fraction = min(1, (time - edges.start) / rise)
            return v1 + (v2 - v1) * fraction
        }
        if time < edges.falling { return v2 }
        if time < edges.low {
            if time == edges.falling { return v2 }
            let elapsed = (time - edges.start) - (rise + width)
            let fraction = min(1, max(0, elapsed / fall))
            return v2 + (v1 - v2) * fraction
        }
        return v1
    }

    /// Only for inspection of pre-indexed pulse records, never for a new transient.
    package func historicalPulseValue(at time: Double) throws -> Double {
        guard case .pulse(let v1, let v2, let delay, let rise, let fall, let width, let period) = self,
              period > 0 else { throw WaveformError.invalidDomain }
        guard time >= delay else { return v1 }
        return Self.phaseValue(time: time, v1: v1, v2: v2, delay: delay, rise: rise,
                               fall: fall, width: width, period: period)
    }

    private static func phaseValue(
        time: Double, v1: Double, v2: Double, delay: Double,
        rise: Double, fall: Double, width: Double, period: Double
    ) -> Double {
        let t = (time - delay).truncatingRemainder(dividingBy: period)
        if t < rise { return v1 + (v2 - v1) * (t / rise) }
        if t < rise + width { return v2 }
        if t < rise + width + fall { return v2 + (v1 - v2) * ((t - rise - width) / fall) }
        return v1
    }

    private static func evaluateSine(
        time: Double, offset: Double, amplitude: Double,
        frequency: Double, delay: Double, phase: Double
    ) -> Double {
        guard time >= delay else { return offset }
        let t = time - delay
        let phaseRadians = phase * .pi / 180.0
        return offset + amplitude * sin(2.0 * .pi * frequency * t + phaseRadians)
    }

    private static func evaluatePWL(time: Double, points: [PWLPoint]) -> Double {
        guard !points.isEmpty else { return 0.0 }
        guard points.count > 1 else { return points[0].value }

        if time <= points[0].time {
            return points[0].value
        }
        if time >= points[points.count - 1].time {
            return points[points.count - 1].value
        }

        for i in 1..<points.count {
            if time <= points[i].time {
                let t0 = points[i - 1].time
                let t1 = points[i].time
                let v0 = points[i - 1].value
                let v1 = points[i].value
                let dt = t1 - t0
                guard dt > 0 else { return v0 }
                let fraction = (time - t0) / dt
                return v0 + (v1 - v0) * fraction
            }
        }

        return points[points.count - 1].value
    }
}
