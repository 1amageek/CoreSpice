/// The particular solution and every generator of the original-axis consistency relation.
package struct DescriptorRelation: Sendable {
    package typealias S = DescriptorScalar
    let original: LinearDescriptor
    let basis: LinearDescriptor.Table
    package let depth: Int
    package var dimension: Int { original.dimension }
    package var freeCount: Int { dimension - basis.rank }

    /// Returns a fixed observable value, or nil when a free direction changes it.
    package func constantProjection(_ weights: borrowing [S], tick: (Int) throws -> Void) throws -> S? {
        guard weights.count == dimension else { throw LinearDescriptor.Failure.invalidBinding }
        var value: S = 0
        for j in 0..<dimension {
            try tick(1)
            let p = basis.pivots[j]
            if p >= 0 {
                value = try value + weights[j] * basis[p, dimension]
                continue
            }
            try tick(dimension)
            var coefficient = weights[j]
            for k in 0..<dimension where basis.pivots[k] >= 0 {
                coefficient = try coefficient - weights[k] * basis[basis.pivots[k], j]
            }
            if coefficient != 0 { return nil }
        }
        return value
    }

    /// Identifies an independent axis and tests its generator against every storage row.
    package func freeAxis(_ index: Int, tick: (Int) throws -> Void) throws -> (row: Int, stored: Bool) {
        guard index >= 0, index < freeCount else { throw LinearDescriptor.Failure.invalidBinding }
        try tick(dimension)
        var remaining = index
        for j in 0..<dimension where basis.pivots[j] < 0 {
            if remaining != 0 { remaining -= 1; continue }
            for row in 0..<dimension {
                try tick(dimension)
                var q = original.storageCoefficient(row, j)
                for k in 0..<dimension where basis.pivots[k] >= 0 {
                    q = try q - original.storageCoefficient(row, k) * basis[basis.pivots[k],j]
                }
                if q != 0 { return (j, true) }
            }
            return (j, false)
        }
        throw LinearDescriptor.Failure.invalidBinding
    }

    /// Reconstructs one coordinate with the caller's complete set of independent values in axis order.
    package func coordinate(at row: Int, free: borrowing [S], tick: (Int) throws -> Void) throws -> S {
        guard basis.pivots.indices.contains(row), free.count == freeCount else {
            throw LinearDescriptor.Failure.invalidBinding
        }
        try tick(dimension)
        let pivot = basis.pivots[row]
        var value: S = pivot < 0 ? 0 : basis[pivot, dimension]
        var index = 0
        for j in 0..<dimension where basis.pivots[j] < 0 {
            if j == row { return free[index] }
            if pivot >= 0 { value = try value - basis[pivot, j] * free[index] }
            index += 1
        }
        return value
    }

    /// Checks every original row, signed charge/flux, hidden constraint and its one-sided tangent.
    package func accepts(state: [S], velocity: [S], signedCharge: [S], tick: (Int) throws -> Void) throws -> Bool {
        guard try original.check(state: state, velocity: velocity, charge: signedCharge, tick: tick) else { return false }
        for i in 0..<basis.rank {
            try tick(2*dimension)
            var x: S = 0, v: S = 0
            for j in 0..<dimension {
                x = try x + basis[i,j] * state[j]
                v = try v + basis[i,j] * velocity[j]
            }
            if x != basis[i,dimension] || v != basis[i,dimension+1] { return false }
        }
        return true
    }
}
