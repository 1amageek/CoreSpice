/// Manages waveform discontinuity breakpoints for transient analysis.
///
/// During time-domain simulation the integration engine must land on
/// or very near waveform transition times (rising/falling edges of
/// pulse sources, PWL segment boundaries, etc.). The breakpoint
/// manager constrains the proposed timestep so that it does not
/// overshoot the next breakpoint.
public struct BreakpointManager: Sendable {

    /// Sorted array of breakpoint times (deduplicated).
    private var breakpoints: [Double] = []

    /// Index of the next unprocessed breakpoint.
    private var currentIndex: Int = 0

    public init() {}

    /// Adds breakpoints to the schedule, merging and deduplicating.
    ///
    /// - Parameter points: An array of simulation times at which
    ///   waveform discontinuities occur.
    public mutating func addBreakpoints(_ points: [Double]) {
        breakpoints.append(contentsOf: points)
        breakpoints.sort()
        // Remove near-duplicates
        breakpoints = breakpoints.reduce(into: []) { result, point in
            if result.last.map({ $0 != point }) ?? true {
                result.append(point)
            }
        }
    }

    /// Constrains a proposed timestep so that it does not overshoot the
    /// next breakpoint.
    ///
    /// - Parameters:
    ///   - currentTime: The current simulation time.
    ///   - proposedStep: The timestep proposed by the adaptive controller.
    /// - Returns: The constrained timestep, which may be shorter than
    ///   `proposedStep` if a breakpoint is nearby.
    public mutating func constrainTimeStep(
        currentTime: Double,
        proposedStep: Double
    ) -> Double {
        advance(past: currentTime)

        guard currentIndex < breakpoints.count else { return proposedStep }

        let nextBP = breakpoints[currentIndex]
        let distToBP = nextBP - currentTime
        return Self.constrainApproach(distance: distToBP, proposedStep: proposedStep)
    }

    /// Called only at a committed positive breakpoint. Limit the first Euler
    /// interval on either side of a short ramp, even if it starts late.
    mutating func gradedRestartLimit(at time: Double, fraction: Double) -> Double {
        advance(past: time)
        let left = currentIndex > 1 ? time - breakpoints[currentIndex - 2] : time
        let right = currentIndex < breakpoints.count ? breakpoints[currentIndex] - time : time
        // Keep quarter, half and full trials distinct when the clock permits.
        let clock = 4 * time.nextUp.ulp
        return min(time * fraction, max(clock, min(left, right) * fraction))
    }

    /// Returns the width only when both ends are explicit waveform events.
    mutating func enclosingSpan(at time: Double) -> Double? {
        advance(past: time)
        guard currentIndex > 0, currentIndex < breakpoints.count else { return nil }
        return breakpoints[currentIndex] - breakpoints[currentIndex - 1]
    }

    /// Read the next boundary after constraining a proposal at the accepted time.
    func nextBoundary(stop: Double) -> Double {
        currentIndex < breakpoints.count ? min(stop, breakpoints[currentIndex]) : stop
    }

    /// After breakpoint clipping, align a free short interval to the source clock.
    /// This reads the cursor for the accepted time and never advances trial history.
    func clockAlignedStep(at time: Double, proposedStep step: Double, minimum: Double,
                          stop: Double, bootstrap: Bool) -> Double {
        guard step > minimum, step < time else { return step }
        let boundary = nextBoundary(stop: stop)
        guard time + step < boundary else { return step }

        // Since the endpoint is between time and twice time, subtraction is exact.
        // Rounding down also preserves device, grid and retry upper bounds.
        func offset(_ limit: Double) -> Double {
            let end = time + limit
            let delta = end - time
            return delta > limit ? end.nextDown - time : delta
        }
        if bootstrap {
            let aligned = 4 * offset(step / 4)
            if aligned >= minimum, aligned <= step,
               time + aligned / 2 - time == aligned / 2,
               time + aligned - time == aligned {
                return aligned
            }
        }
        let full = offset(step)
        return full >= minimum ? full : step
    }

    private mutating func advance(past time: Double) {
        while currentIndex < breakpoints.count && breakpoints[currentIndex] <= time {
            currentIndex += 1
        }
    }

    /// Approaches an exact endpoint without leaving an avoidable tiny remainder.
    static func constrainApproach(distance: Double, proposedStep: Double) -> Double {
        if distance <= proposedStep { return distance }
        // Divide the final approach into two representable steps instead of leaving
        // a rounding-sized remainder after a full step. Neither step exceeds the proposal.
        if distance / proposedStep < 2 { return distance / 2 }
        return proposedStep
    }

    /// Checks whether the given time coincides with a waveform breakpoint.
    ///
    /// - Parameters:
    ///   - time: The simulation time to check.
    ///   - tolerance: Match tolerance in seconds (default 1e-12).
    /// - Returns: `true` if `time` is within `tolerance` of any breakpoint.
    public func isAtBreakpoint(_ time: Double, tolerance: Double = 0) -> Bool {
        // Binary search for nearest breakpoint
        var lo = 0
        var hi = breakpoints.count
        while lo < hi {
            let mid = (lo + hi) / 2
            if breakpoints[mid] < time - tolerance {
                lo = mid + 1
            } else {
                hi = mid
            }
        }
        if lo < breakpoints.count && abs(breakpoints[lo] - time) <= tolerance {
            return true
        }
        if lo > 0 && abs(breakpoints[lo - 1] - time) <= tolerance {
            return true
        }
        return false
    }
}
