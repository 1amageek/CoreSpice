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
