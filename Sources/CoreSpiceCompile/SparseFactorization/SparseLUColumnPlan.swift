/// Immutable original-row traversal and emitted patterns from one completed dynamic column.
struct SparseLUColumnPlan: Sendable {
    let reach: [Int]
    let pivot: Int
    let lower: [Int]
    let upper: [Int]
    let storageLease: (any Sendable)?

    init(reach: [Int], pivot: Int, lower: [Int], upper: [Int], storageLease: (any Sendable)? = nil) {
        self.reach = reach; self.pivot = pivot; self.lower = lower; self.upper = upper
        self.storageLease = storageLease
    }

    static let empty = Self(reach: [], pivot: -1, lower: [], upper: [])

    func restoreReach(dimension: Int, generation: Int, post: inout [Int], marks: inout [Int],
                      meter: inout SparseLUWorkMeter) throws -> Int {
        guard reach.count <= dimension, lower.count < dimension, upper.count <= dimension,
              pivot >= 0, pivot < dimension, post.count == dimension, marks.count == dimension else {
            throw SparseSolverError.invalidReusePlan
        }
        for row in lower {
            try meter.spend()
            guard row >= 0, row < dimension else { throw SparseSolverError.invalidReusePlan }
        }
        for row in upper {
            try meter.spend()
            guard row >= 0, row <= generation else { throw SparseSolverError.invalidReusePlan }
        }
        guard upper.last == generation else { throw SparseSolverError.invalidReusePlan }
        for index in reach.indices {
            try meter.spend()
            let row = reach[index]
            guard row >= 0, row < dimension, marks[row] != generation else {
                throw SparseSolverError.invalidReusePlan
            }
            post[index] = row
            // Diagonal tie preference requires the same generation marks as dynamic DFS.
            marks[row] = generation
        }
        guard marks[pivot] == generation else { throw SparseSolverError.invalidReusePlan }
        return reach.count
    }

    func matchPatterns(lowerRows: borrowing [Int], lowerRange: Range<Int>,
                       upperRows: borrowing [Int], upperRange: Range<Int>,
                       meter: inout SparseLUWorkMeter) throws -> SparseLUPlanMissReason? {
        guard lower.count == lowerRange.count else { return .lowerPattern }
        for index in lower.indices {
            try meter.spend()
            if lower[index] != lowerRows[lowerRange.lowerBound + index] { return .lowerPattern }
        }
        guard upper.count == upperRange.count else { return .upperPattern }
        for index in upper.indices {
            try meter.spend()
            if upper[index] != upperRows[upperRange.lowerBound + index] { return .upperPattern }
        }
        return nil
    }
}
