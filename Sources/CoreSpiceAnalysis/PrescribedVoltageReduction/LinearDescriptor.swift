/// Original SI rows, a signed storage matrix, and a one-sided affine forcing jet.
package struct LinearDescriptor: Sendable {
    package typealias S = DescriptorScalar
    package enum Failure: Error, Equatable { case invalidBinding, capacityExceeded, nonconstantHistory }
    private enum Contradiction: Error { case inconsistent }
    package let dimension: Int
    private var a: [S]
    private var e: [S]
    private var losses: [S]
    private var b: [S]
    private var d: [S]

    /// Payload bounds include the full reduced basis even for a singular or empty relation.
    package static func storage(dimension n: Int) throws -> (result: Int, scratch: Int) {
        guard n > 0 else { throw Failure.invalidBinding }
        let (square, overflow) = n.multipliedReportingOverflow(by: n)
        guard !overflow, square <= Int.max / 64 / MemoryLayout<S>.stride else { throw Failure.capacityExceeded }
        let result = (4 * square + 4 * n) * MemoryLayout<S>.stride + n * MemoryLayout<Int>.stride
        let scratch = (8 * square + 10 * n) * MemoryLayout<S>.stride + 5 * n * MemoryLayout<Int>.stride
        return (result + MemoryLayout<DescriptorRelation>.stride, scratch + MemoryLayout<Table>.stride * 3)
    }

    package init(dimension n: Int, tick: (Int) throws -> Void) throws {
        _ = try Self.storage(dimension: n)
        try tick(3 * n * n + 2 * n)
        dimension = n
        a = .init(repeating: 0, count: n * n)
        e = .init(repeating: 0, count: n * n)
        losses = .init(repeating: 0, count: n * n)
        b = .init(repeating: 0, count: n)
        d = .init(repeating: 0, count: n)
    }

    /// The caller verifies that the signed incidence stamps form passive two-terminal laws.
    package mutating func stamp(row: Int, column: Int, coefficient: S, storage: Bool = false,
        dissipative: Bool = false) throws {
        guard b.indices.contains(row), b.indices.contains(column), !(storage && dissipative) else {
            throw Failure.invalidBinding
        }
        let index = row * dimension + column
        if storage { e[index] = try e[index] + coefficient }
        else { a[index] = try a[index] + coefficient }
        if dissipative { losses[index] = try losses[index] + coefficient }
    }

    package mutating func force(row: Int, value: S, slope: S) throws {
        guard b.indices.contains(row) else { throw Failure.invalidBinding }
        b[row] = try b[row] + value
        d[row] = try d[row] + slope
    }

    /// A flat table avoids a separate allocation for each row during elimination.
    struct Table: Sendable {
        let width: Int
        var cells: [S]
        var pivots: [Int]
        var rank = 0

        init(rows: Int, variables: Int, tick: (Int) throws -> Void) throws {
            width = variables + 2
            try tick(width * rows + variables)
            cells = .init(repeating: 0, count: width * rows)
            pivots = .init(repeating: -1, count: variables)
        }

        subscript(_ row: Int, _ col: Int) -> S {
            get { cells[row * width + col] }
            set { cells[row * width + col] = newValue }
        }

        /// Reduces only the variable block. Constant and slope must both agree.
        mutating func reduce(rows: Int, tick: (Int) throws -> Void) throws {
            rank = 0
            for col in pivots.indices {
                try tick(rows + 1)
                pivots[col] = -1
                var r = rank
                while r < rows && self[r, col] == 0 { r += 1 }
                if r == rows { continue }
                let divisor = self[r, col]
                try tick(width)
                for j in col..<width {
                    cells.swapAt(rank * width + j, r * width + j)
                    self[rank, j] = try self[rank, j] / divisor
                }
                for i in 0..<rows where i != rank && self[i, col] != 0 {
                    let factor = self[i, col]
                    try tick(width)
                    for j in col..<width {
                        self[i, j] = try self[i, j] - factor * self[rank, j]
                    }
                }
                pivots[col] = rank
                rank += 1
            }
            try tick(rows)
            for i in rank..<rows where self[i, width - 2] != 0 || self[i, width - 1] != 0 {
                throw Contradiction.inconsistent
            }
        }
    }

    /// A bounded entire DC trajectory requires an equilibrium and zero incremental dissipation.
    private func losslessCut(tick: (Int) throws -> Void) throws -> Table {
        let n = dimension
        var dc = try Table(rows: n, variables: n, tick: tick)
        for i in 0..<n {
            try tick(n + 1)
            guard d[i] == 0 else { throw Failure.nonconstantHistory }
            for j in 0..<n { dc[i, j] = a[i*n+j] }
            dc[i, n] = b[i]
        }
        try dc.reduce(rows: n, tick: tick)
        var h = try Table(rows: n, variables: n, tick: tick)
        for i in 0..<n {
            try tick(n)
            for j in 0..<n {
                let g = losses[i*n+j]
                h[i, j] = g
                // Any equilibrium yields the same resistor drops. Free entries stay free in H.
                if dc.pivots[j] >= 0 { h[i, n] = try h[i, n] + g * dc[dc.pivots[j], n] }
            }
        }
        try h.reduce(rows: n, tick: tick)
        return h
    }

    /// Returns the complete affine relation, or an exact contradiction in the selected scope.
    package func solve(entireDC: Bool, tick: (Int) throws -> Void) throws -> DescriptorRelation? {
        do {
            let n = dimension
            var h = try entireDC ? losslessCut(tick: tick) : Table(rows: n, variables: n, tick: tick)
            var t = try Table(rows: 3*n, variables: 2*n, tick: tick)
            for depth in 0...n {
                let count = n + 2*h.rank
                for i in 0..<count {
                    try tick(t.width)
                    for j in 0..<t.width { t[i, j] = 0 }
                }
                for i in 0..<n {
                    try tick(2*n + 2)
                    for j in 0..<n {
                        t[i, j] = e[i*n+j]
                        t[i, n+j] = a[i*n+j]
                    }
                    t[i, 2*n] = b[i]
                    t[i, 2*n+1] = d[i]
                }
                for i in 0..<h.rank {
                    try tick(2*n + 3)
                    for j in 0..<n {
                        t[n+i, j] = h[i, j]
                        t[n+h.rank+i, n+j] = h[i, j]
                    }
                    t[n+i, 2*n] = h[i, n+1]
                    t[n+h.rank+i, 2*n] = h[i, n]
                    t[n+h.rank+i, 2*n+1] = h[i, n+1]
                }
                try t.reduce(rows: count, tick: tick)
                var rank = 0
                try tick(n)
                for j in 0..<n {
                    let row = t.pivots[n+j]
                    h.pivots[j] = -1
                    if row < 0 { continue }
                    try tick(n+2)
                    for k in 0..<(n+2) { h[rank, k] = t[row, n+k] }
                    h.pivots[j] = rank
                    rank += 1
                }
                guard rank >= h.rank else { throw Failure.invalidBinding }
                if rank == h.rank {
                    return DescriptorRelation(original: self, basis: h, depth: depth)
                }
                h.rank = rank
            }
            throw Failure.invalidBinding
        } catch Contradiction.inconsistent { return nil }
    }

    /// Projects the signed-storage join and verifies totality over the original left relation.
    package static func admitsAllSuccessors(from left: DescriptorRelation, to right: DescriptorRelation,
        tick: (Int) throws -> Void) throws -> Bool {
        let n = left.dimension
        guard n == right.dimension else { throw Failure.invalidBinding }
        let l = left.original, r = right.original
        let past = left.basis, future = right.basis
        var joint = try Table(rows: 3*n, variables: 2*n, tick: tick)
        for i in 0..<n {
            try tick(3*n + 1)
            guard l.b[i] == r.b[i] else { throw Failure.invalidBinding }
            for j in 0..<n {
                let k = i*n+j
                guard l.e[k] == r.e[k], l.a[k] == r.a[k], l.losses[k] == r.losses[k] else {
                    throw Failure.invalidBinding
                }
                joint[i,j] = r.e[k]
                joint[i,n+j] = try 0 - l.e[k]
            }
        }
        for i in 0..<future.rank {
            try tick(n+1)
            for j in 0..<n { joint[n+i,j] = future[i,j] }
            joint[n+i,2*n] = future[i,n]
        }
        for i in 0..<past.rank {
            try tick(n+1)
            let offset = n + future.rank + i
            for j in 0..<n { joint[offset,n+j] = past[i,j] }
            joint[offset,2*n] = past[i,n]
        }
        do { try joint.reduce(rows: n + future.rank + past.rank, tick: tick) }
        catch Contradiction.inconsistent { return false }
        try tick(n)
        var projectedRank = 0
        for j in n..<2*n where joint.pivots[j] >= 0 { projectedRank += 1 }
        guard projectedRank == past.rank else { throw Failure.invalidBinding }
        return true
    }

    /// Original signed charge or flux coefficient for a checked axis pair.
    func storageCoefficient(_ row: Int, _ column: Int) -> S { e[row * dimension + column] }

    func check(state: [S], velocity: [S], charge: [S], tick: (Int) throws -> Void) throws -> Bool {
        let n = dimension
        guard state.count == n, velocity.count == n, charge.count == n else { throw Failure.invalidBinding }
        for i in 0..<n {
            try tick(3*n)
            var q: S = 0, balance: S = 0
            for j in 0..<n {
                q = try q + e[i*n+j] * state[j]
                balance = try balance + a[i*n+j] * state[j] + e[i*n+j] * velocity[j]
            }
            if q != charge[i] || balance != b[i] { return false }
        }
        return true
    }
}
