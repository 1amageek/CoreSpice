/// An admitted immutable vector and the leases covering its retained buffers.
///
/// This is storage ownership, not a numerical-validity certificate. Publication
/// through a validated layout still checks every coordinate.
package final class NumericalStateOwnedVector: Sendable {
    internal let high: [Double]
    internal let low: [Double]?
    private let lease: any Sendable

    private init(high: [Double], low: [Double]?, lease: any Sendable) {
        self.high = high
        self.low = low
        self.lease = lease
    }

    package static func retaining(
        high: [Double], low: [Double]?, control: any NumericalStateValidationControlling
    ) throws -> NumericalStateOwnedVector {
        try control.checkpoint(workUnits: 0)
        let (count, overflow) = high.capacity.addingReportingOverflow(low?.capacity ?? 0)
        guard !overflow else { throw SolutionStateAccessError.storageSizeOverflow }
        let bytes = try NumericalStateValidationStorage.byteCount(count: count,
            stride: MemoryLayout<Double>.stride,
            overhead: 2 * MemoryLayout<[Double]>.stride + MemoryLayout<any Sendable>.stride + 16)
        let lease = try control.reserveStorage(byteCount: bytes)
        try control.checkpoint(workUnits: 0)
        return NumericalStateOwnedVector(high: high, low: low, lease: lease)
    }

    /// Admits backing before allocation, then lends fixed-size mutable storage.
    /// The initialized owner remains numerically unvalidated until frame publication.
    package static func allocating(
        count: Int, hasLowComponents: Bool,
        control: any NumericalStateValidationControlling,
        initialize: (inout MutableSpan<Double>, inout MutableSpan<Double>?) throws -> Void
    ) throws -> NumericalStateOwnedVector {
        try control.checkpoint(workUnits: 0)
        let bytes = try NumericalStateValidationStorage.byteCount(count: count,
            stride: MemoryLayout<Double>.stride * (hasLowComponents ? 2 : 1),
            overhead: 2 * MemoryLayout<[Double]>.stride + MemoryLayout<any Sendable>.stride + 16)
        let lease = try control.reserveStorage(byteCount: bytes)
        var high = [Double](repeating: 0, count: count)
        var low: [Double]? = hasLowComponents ? [Double](repeating: 0, count: count) : nil
        if low != nil {
            // Move the unique low Array out of its Optional before lending it.
            var lowValues = low.take()!
            do {
                var highSpan = high.mutableSpan
                var lowSpan: MutableSpan<Double>? = lowValues.mutableSpan
                try initialize(&highSpan, &lowSpan)
            }
            low = consume lowValues
        } else {
            var noLow: MutableSpan<Double>? = nil
            var highSpan = high.mutableSpan
            try initialize(&highSpan, &noLow)
        }
        try control.checkpoint(workUnits: 0)
        return NumericalStateOwnedVector(high: high, low: low, lease: lease)
    }

    package borrowing func withHighValues<Result>(
        _ body: (borrowing Span<Double>) throws -> Result
    ) rethrows -> Result {
        let values = high
        return try body(values.span)
    }

    package borrowing func withLowValues<Result>(
        _ body: (borrowing Span<Double>?) throws -> Result
    ) rethrows -> Result {
        if let low { return try body(low.span) }
        return try body(nil)
    }
}
