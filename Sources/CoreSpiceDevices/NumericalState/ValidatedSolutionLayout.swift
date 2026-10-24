import CoreSpiceIR

/// One immutable prepared binding; equal maps constructed separately remain distinct.
public struct ValidatedSolutionLayout: Sendable {
    private final class Storage: Sendable {
        let variableMap: [MNAVariable: Int]
        let dimension: Int
        let lease: any Sendable

        init(variableMap: [MNAVariable: Int], dimension: Int, lease: any Sendable) {
            self.variableMap = variableMap
            self.dimension = dimension
            self.lease = lease
        }
    }

    private let storage: Storage

    private init(storage: Storage) { self.storage = storage }

    public static func validate(
        variableMap: [MNAVariable: Int], dimension: Int,
        control: any NumericalStateValidationControlling
    ) throws -> Self {
        try control.checkpoint(workUnits: 0)
        guard dimension >= 0 else {
            throw SolutionStateAccessError.invalidLayoutDimension(dimension)
        }
        guard variableMap.count == dimension else {
            throw SolutionStateAccessError.layoutVariableCountMismatch(
                expected: dimension, actual: variableMap.count)
        }
        // Reserve conservative map/owner storage and temporary index tracking before allocation.
        let retainedBytes = try NumericalStateValidationStorage.byteCount(count: variableMap.capacity,
            stride: 2 * (MemoryLayout<MNAVariable>.stride + MemoryLayout<Int>.stride), overhead: 128)
        let lease = try control.reserveStorage(byteCount: retainedBytes)
        let scratchLease = try control.reserveStorage(byteCount:
            NumericalStateValidationStorage.byteCount(count: dimension, stride: MemoryLayout<Bool>.stride,
                overhead: MemoryLayout<UniqueArray<Bool>>.stride + 16))
        defer { withExtendedLifetime(scratchLease) {} }
        do {
            // UniqueArray preserves the admitted exact capacity; its scope owns initialized Bool storage.
            var seen = UniqueArray(repeating: false, count: dimension)
            var processed = 0
            for (variable, index) in variableMap {
                if processed % NumericalStateValidationStorage.batchSize == 0 {
                    try control.checkpoint(workUnits: min(NumericalStateValidationStorage.batchSize,
                        dimension - processed))
                }
                guard index >= 0, index < dimension else {
                    throw SolutionStateAccessError.valueIndexOutOfBounds(index: index, count: dimension)
                }
                if case .nodeVoltage(let node) = variable, node == .ground {
                    throw SolutionStateAccessError.groundVariableInLayout
                }
                guard !seen[index] else { throw SolutionStateAccessError.duplicateLayoutIndex(index) }
                seen[index] = true
                processed += 1
            }
        }
        try control.checkpoint(workUnits: 0)
        return Self(storage: Storage(variableMap: variableMap, dimension: dimension, lease: lease))
    }

    internal var dimension: Int { storage.dimension }
    internal var variableMap: [MNAVariable: Int] { storage.variableMap }
    internal func hasSameOwner(as other: Self) -> Bool { storage === other.storage }
}
