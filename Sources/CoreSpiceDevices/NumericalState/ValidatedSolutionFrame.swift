/// A sealed immutable pair vector validated under one prepared layout owner.
public struct ValidatedSolutionFrame: Sendable {
    private final class Storage: Sendable {
        let layout: ValidatedSolutionLayout
        let vector: NumericalStateOwnedVector
        let lease: any Sendable

        init(layout: ValidatedSolutionLayout, vector: NumericalStateOwnedVector, lease: any Sendable) {
            self.layout = layout
            self.vector = vector
            self.lease = lease
        }
    }

    private let storage: Storage

    fileprivate init(layout: ValidatedSolutionLayout, vector: NumericalStateOwnedVector, lease: any Sendable) {
        self.storage = Storage(layout: layout, vector: vector, lease: lease)
    }

    public var count: Int { storage.vector.high.count }
    public var hasLowComponents: Bool { storage.vector.low != nil }

    public borrowing func withHighValues<Result>(
        _ body: (borrowing Span<Double>) throws -> Result
    ) rethrows -> Result {
        try storage.vector.withHighValues(body)
    }

    public borrowing func withLowValues<Result>(
        _ body: (borrowing Span<Double>?) throws -> Result
    ) rethrows -> Result {
        try storage.vector.withLowValues(body)
    }

    internal var layout: ValidatedSolutionLayout { storage.layout }
    internal var high: [Double] { storage.vector.high }
    internal var low: [Double]? { storage.vector.low }
}

extension ValidatedSolutionLayout {
    /// Validates and admits newly retained caller storage before publication.
    public func validateFrame(
        high: [Double], low: [Double]?, control: any NumericalStateValidationControlling
    ) throws -> ValidatedSolutionFrame {
        try checkDimensions(high: high, low: low)
        let owned = try NumericalStateOwnedVector.retaining(high: high, low: low, control: control)
        return try validateFrame(owned: owned, control: control)
    }

    /// Retains the already admitted vector owner without reserving its buffers again.
    package func validateFrame(
        owned: NumericalStateOwnedVector, control: any NumericalStateValidationControlling
    ) throws -> ValidatedSolutionFrame {
        try control.checkpoint(workUnits: 0)
        try checkDimensions(high: owned.high, low: owned.low)
        let metadataBytes = MemoryLayout<ValidatedSolutionLayout>.stride
            + MemoryLayout<NumericalStateOwnedVector>.stride + MemoryLayout<any Sendable>.stride + 16
        let lease = try control.reserveStorage(byteCount: metadataBytes)
        var index = 0
        while index < dimension {
            let batch = min(NumericalStateValidationStorage.batchSize, dimension - index)
            try control.checkpoint(workUnits: batch)
            let end = index + batch
            while index < end {
                _ = try CompensatedValue(high: owned.high[index], low: owned.low?[index] ?? 0)
                index += 1
            }
        }
        try control.checkpoint(workUnits: 0)
        return ValidatedSolutionFrame(layout: self, vector: owned, lease: lease)
    }

    private func checkDimensions(high: [Double], low: [Double]?) throws {
        guard high.count == dimension else {
            throw SolutionStateAccessError.frameDimensionMismatch(expected: dimension, actual: high.count)
        }
        if let low, low.count != high.count {
            throw NumericalStateError.lowComponentCountMismatch(expected: high.count, actual: low.count)
        }
    }
}
