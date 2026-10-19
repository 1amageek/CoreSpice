import CoreSpiceCompile
import CoreSpiceDevices
import CoreSpiceEvent

/// Conditional inverse action using only the matched chart's retained checked preconditioner.
internal enum NativePrescribedVoltageEvolutionInverse {
    static func enclose(record: NativeCircuitPreparationRecord, chart: NativePrescribedVoltageChart,
        rightHandSide: borrowing Span<CompensatedEnclosure>, into: inout MutableSpan<CompensatedEnclosure>,
        cancellation: CancellationToken) throws {
        let payload = try chart.evolutionPayload(record: record)
        let control = payload.control
        func tick(_ units: Int = 1) throws {
            guard !cancellation.isCancelled, !Task.isCancelled else { throw NativeConstitutiveInspection.Failure.cancelled }
            try control.checkpoint(workUnits: units)
        }
        try tick(0)
        let n = chart.dimension, inverse = payload.inverse
        let norm = payload.root.normUpperBound
        guard rightHandSide.count == n, into.count == n else { throw NativePrescribedVoltageEvolutionFailure.invalidInput }
        guard n > 0, inverse.dimension == n, payload.jacobian.dimension == n,
              payload.inverseValues.count == inverse.nonZeroCount,
              norm.isFinite, norm >= 0, norm < 1 else { throw NativePrescribedVoltageEvolutionFailure.invalidBinding }
        // Canonical CSR and every Y coefficient were checked when this immutable chart was created.
        for row in 0..<n {
            try tick()
            guard rightHandSide[row].absoluteUpperBound.isFinite else { throw NumericalStateError.arithmeticOverflow }
        }
        let zero = try CompensatedEnclosure(center: .zero)
        var maximum = 0.0
        for row in 0..<n {
            try tick()
            var value = zero
            for index in inverse.rowPointers[row]..<inverse.rowPointers[row + 1] {
                // Structural zero slots still consume the original request's work allowance.
                try tick()
                let coefficient = try CompensatedEnclosure(center: .init(high: payload.inverseValues[index]))
                value = try value.adding(coefficient.multiplied(by: rightHandSide[inverse.columnIndices[index]]))
            }
            let magnitude = value.absoluteUpperBound
            guard magnitude.isFinite else { throw NumericalStateError.arithmeticOverflow }
            maximum = max(maximum, magnitude)
            into[row] = value
        }
        // Admit the bounded six directed scalar operations before computing the tail.
        try tick(6)
        let tail = try tailUpperBound(normUpperBound: norm, maximumMagnitude: maximum)
        let error = try CompensatedEnclosure(center: .zero, radius: tail)
        for row in 0..<n {
            try tick()
            // A zero tail preserves W's existing enclosure exactly.
            if tail != 0 { into[row] = try into[row].adding(error) }
            guard into[row].absoluteUpperBound.isFinite else { throw NumericalStateError.arithmeticOverflow }
        }
        // The caller owns and publishes the complete Evolution only after all actions succeed.
        try tick(0)
    }

    /// Scalar arithmetic only: this function creates no chart, root or evolution certificate.
    static func tailUpperBound(normUpperBound q: Double, maximumMagnitude m: Double) throws -> Double {
        guard q.isFinite, q >= 0, q < 1, m.isFinite, m >= 0 else {
            throw NativePrescribedVoltageEvolutionFailure.invalidInput
        }
        if q == 0 || m == 0 { return 0 }
        let denominator = (1 - q).nextDown
        guard denominator.isFinite, denominator > 0 else { throw NumericalStateError.arithmeticOverflow }
        let quotient = q / denominator
        guard quotient.isFinite, quotient.nextUp.isFinite else { throw NumericalStateError.arithmeticOverflow }
        let factor = quotient.nextUp
        let product = factor * m
        guard product.isFinite, product.nextUp.isFinite else { throw NumericalStateError.arithmeticOverflow }
        // A positive real tail that rounds to zero is still bounded by the least subnormal.
        return product.nextUp
    }
}
