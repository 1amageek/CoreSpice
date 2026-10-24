/// Left-looking column LU; factors store all nonzero numeric fill, without a dense fallback.
struct SparseLUFactorization<Scalar: SparseLUScalar>: Sendable {
    private let reusePolicy: SparseLUReusePolicy
    private var completedValues: [Scalar]?
    private var completedSnapshotLease: (any Sendable)?
    private var snapshotBytes = 0
    private var numericPlan: SparseLUNumericPlan?
    private var planBytes = 0
    private var planAttempts = 0, planCompletions = 0, restarts = 0
    private var pivotMisses = 0, lowerMisses = 0, upperMisses = 0
    private var lastMissReason: SparseLUPlanMissReason?
    private var lastMissColumn: Int?
    private var guardWork = 0, restartWork = 0
    private var exactHits = 0, comparedScalars = 0
    private var control: (any LinearSolverExecutionControlling)?
    private var structure: SparseStructure?
    private var orderingMode = false
    private var ordering = Permutation.identity(size: 0)
    private var n = 0
    private var ready = false
    private var ap: [Int] = [], ai: [Int] = [], axIndex: [Int] = []
    private var leaders: [Int] = [], leaderCount = 0
    private var pinv: [Int] = [], marks: [Int] = []
    private var dfsRows: [Int] = [], dfsNext: [Int] = [], post: [Int] = []
    private var x: [Scalar] = []
    private var lp: [Int] = [], li: [Int] = [], lx: [Scalar] = [], lnz = 0
    private var up: [Int] = [], ui: [Int] = [], ux: [Scalar] = [], unz = 0
    private var diagonal: [Int] = []
    private var leases: [any Sendable] = []
    private var leaseBytes = 0, coexistingBytes = 0, peakBytes = 0
    private var baseBytes = 20 * MemoryLayout<Array<Int>>.stride
    private var factorBytes = 0
    private var lastWork = 0, lastCharge = 0, swaps = 0
    private var analyses = 0, factorizations = 0, allocations = 0

    init(reusePolicy: SparseLUReusePolicy = .disabled) { self.reusePolicy = reusePolicy }

    var statistics: SparseFactorizationStatistics {
        .init(dimension: n, inputNonZeroCount: structure?.nonZeroCount ?? 0,
            lowerNonZeroCount: lnz, upperNonZeroCount: unz, factorCapacity: li.count + ui.count,
            managedBytes: baseBytes + factorBytes + snapshotBytes + planBytes, peakManagedBytes: peakBytes,
            workUnits: lastWork, chargedWorkUnits: lastCharge, pivotInterchanges: swaps,
            structuralAnalyses: analyses, numericFactorizations: factorizations, bufferAllocations: allocations,
            exactFactorHits: exactHits, comparedScalarCount: comparedScalars,
            numericFactorGenerations: factorizations,
            checkedPlanAttempts: planAttempts, checkedPlanCompletions: planCompletions,
            dynamicRestarts: restarts, pivotPlanMisses: pivotMisses,
            lowerPatternPlanMisses: lowerMisses, upperPatternPlanMisses: upperMisses,
            lastPlanMissReason: lastMissReason, lastPlanMissColumn: lastMissColumn,
            checkedGuardWorkUnits: guardWork, dynamicRestartWorkUnits: restartWork,
            retainedPlanBytes: planBytes)
    }

    mutating func configureExecution(_ control: (any LinearSolverExecutionControlling)?) throws {
        if reusePolicy != .disabled { self = Self(reusePolicy: reusePolicy) }
        self.control = control
    }

    mutating func factorize(structure input: SparseStructure, values: borrowing [Scalar],
                           useAMDOrdering: Bool) throws {
        ready = false
        try control?.checkpoint(workUnits: 0)
        guard values.count == input.nonZeroCount else {
            throw CompileError.vectorDimensionMismatch(vector: "matrixValues", expected: input.nonZeroCount, actual: values.count)
        }
        var meter = SparseLUWorkMeter(control: control)
        defer { lastWork = meter.work; lastCharge = meter.charged }
        for i in values.indices {
            try meter.spend()
            guard values[i].luIsFinite else { throw SparseSolverError.nonFiniteMatrixValue(index: i) }
        }
        let matchingStructure = try matchesStructure(input, useAMDOrdering: useAMDOrdering, meter: &meter)
        if reusePolicy != .disabled, matchingStructure,
           let completedValues {
            var identical = true
            for index in values.indices {
                try meter.spend()
                comparedScalars = try Self.add(comparedScalars, 1)
                if !values[index].luHasIdenticalBits(to: completedValues[index]) { identical = false }
            }
            if identical {
                try control?.checkpoint(workUnits: 0)
                exactHits = try Self.add(exactHits, 1)
                ready = true
                return
            }
        }
        // Admission precedes possible COW detachment. Copies keep the old buffers and leases.
        let previous = leases
        let previousSnapshotLease = completedSnapshotLease
        let oldBytes = leaseBytes
        let previousPlan = numericPlan
        let oldPlan = matchingStructure ? numericPlan : nil
        let oldPlanBytes = matchingStructure ? planBytes : 0
        let payload = try Self.add(baseBytes, factorBytes)
        let replacement = try control?.reserveStorage(byteCount: payload)
        leases = []
        if let replacement { leases.append(replacement) }
        leaseBytes = payload
        coexistingBytes = oldBytes
        peakBytes = max(peakBytes, try Self.add(oldBytes, payload))
        defer {
            coexistingBytes = 0
            withExtendedLifetime((previous, previousSnapshotLease, previousPlan)) {}
        }
        completedValues = nil
        completedSnapshotLease = nil
        snapshotBytes = 0
        numericPlan = nil
        planBytes = 0
        if !matchingStructure {
            // A refused partial rebuild must never match the previous structure on retry.
            structure = nil
            try prepare(input, useAMDOrdering: useAMDOrdering, meter: &meter)
        }
        var nextPlan = oldPlan
        var nextPlanBytes = oldPlanBytes
        var checkedCompleted = false
        if let oldPlan {
            planAttempts = try Self.add(planAttempts, 1)
            let start = meter.work
            let result: (plan: SparseLUNumericPlan?, bytes: Int, miss: SparseLUPlanMissReason?, column: Int?)
            do { result = try numericFactorize(values: values, plan: oldPlan.columns, capturePlan: false, meter: &meter) }
            catch { guardWork = try Self.add(guardWork, meter.work - start); throw error }
            guardWork = try Self.add(guardWork, meter.work - start)
            if let miss = result.miss {
                restarts = try Self.add(restarts, 1)
                lastMissReason = miss; lastMissColumn = result.column
                switch miss {
                case .pivot: pivotMisses = try Self.add(pivotMisses, 1)
                case .lowerPattern: lowerMisses = try Self.add(lowerMisses, 1)
                case .upperPattern: upperMisses = try Self.add(upperMisses, 1)
                }
                // A miss starts at column zero with the same meter, credit and control.
                let restartStart = meter.work
                let dynamic: (plan: SparseLUNumericPlan?, bytes: Int, miss: SparseLUPlanMissReason?, column: Int?)
                do { dynamic = try numericFactorize(values: values, plan: nil, capturePlan: true, meter: &meter) }
                catch { restartWork = try Self.add(restartWork, meter.work - restartStart); throw error }
                restartWork = try Self.add(restartWork, meter.work - restartStart)
                nextPlan = dynamic.plan; nextPlanBytes = dynamic.bytes
            } else {
                checkedCompleted = true
            }
        } else {
            let dynamic = try numericFactorize(values: values, plan: nil,
                capturePlan: reusePolicy == .checkedRefactorization, meter: &meter)
            nextPlan = dynamic.plan; nextPlanBytes = dynamic.bytes
        }
        var nextSnapshot: [Scalar]?
        var nextSnapshotLease: (any Sendable)?
        var nextSnapshotBytes = 0
        if reusePolicy != .disabled {
            let bytes = try Self.add(Self.multiply(values.count, MemoryLayout<Scalar>.stride), Self.add(MemoryLayout<Array<Scalar>>.stride, MemoryLayout<(any Sendable)?>.stride))
            nextSnapshotLease = try reserve(bytes, retainInWorkspace: false)
            try meter.spend(values.count)
            var snapshot = Array(repeating: Scalar.luZero, count: values.count)
            for index in values.indices { try meter.spend(); snapshot[index] = values[index] }
            nextSnapshot = snapshot
            nextSnapshotBytes = bytes
            allocations = try Self.add(allocations, 1)
        }
        // Immutable plan storage remains admitted by its original shared owner.
        // Transfer its bytes into this value's ledger without a second reservation.
        let publishedLeaseBytes = checkedCompleted ? try Self.add(leaseBytes, nextPlanBytes) : leaseBytes
        try control?.checkpoint(workUnits: 0)
        leaseBytes = publishedLeaseBytes
        factorizations = try Self.add(factorizations, 1)
        if checkedCompleted { planCompletions = try Self.add(planCompletions, 1) }
        completedValues = nextSnapshot
        completedSnapshotLease = nextSnapshotLease
        snapshotBytes = nextSnapshotBytes
        numericPlan = nextPlan
        planBytes = nextPlanBytes
        ready = true
    }

    private mutating func numericFactorize(values: borrowing [Scalar], plan: [SparseLUColumnPlan]?,
                                          capturePlan: Bool, meter: inout SparseLUWorkMeter) throws
        -> (plan: SparseLUNumericPlan?, bytes: Int, miss: SparseLUPlanMissReason?, column: Int?) {
        var captured: [SparseLUColumnPlan] = []
        var capturedBytes = 0
        var capturedLease: (any Sendable)?
        if capturePlan {
            capturedBytes = try Self.add(Self.multiply(n, MemoryLayout<SparseLUColumnPlan>.stride),
                                         MemoryLayout<SparseLUNumericPlan>.stride)
            capturedLease = try reserve(capturedBytes, retainInWorkspace: false)
            try meter.spend(n)
            captured = Array(repeating: .empty, count: n)
            allocations = try Self.add(allocations, 1)
        }
        if let plan, plan.count != n { throw SparseSolverError.invalidReusePlan }
        lnz = 0; unz = 0; swaps = 0
        for i in 0..<n { try meter.spend(); pinv[i] = -1; marks[i] = -1 }
        for k in 0..<n {
            try meter.spend()
            lp[k] = lnz; up[k] = unz
            let col = ordering.inverse[k]
            let count: Int
            if let plan {
                count = try plan[k].restoreReach(dimension: n, generation: k,
                    post: &post, marks: &marks, meter: &meter)
                guard pinv[plan[k].pivot] < 0 else { throw SparseSolverError.invalidReusePlan }
                for position in ap[col]..<ap[col + 1] {
                    try meter.spend()
                    guard marks[ai[position]] == k else { throw SparseSolverError.invalidReusePlan }
                }
            } else {
                count = try reach(column: col, generation: k, meter: &meter)
            }
            for p in 0..<count { try meter.spend(); x[post[p]] = .luZero }
            for p in ap[col]..<ap[col + 1] {
                try meter.spend()
                x[ai[p]] = values[axIndex[p]]
            }
            // Reverse graph postorder updates a pivot before its descendant rows.
            for p in (0..<count).reversed() {
                try meter.spend()
                let row = post[p], j = pinv[row]
                guard j >= 0 else { continue }
                let value = x[row]
                for q in lp[j]..<lp[j + 1] {
                    try meter.spend()
                    let target = li[q]
                    let updated = Scalar.luSubtractProduct(x[target], lx[q], value)
                    guard updated.luIsFinite else { throw SparseSolverError.nonFiniteArithmetic }
                    x[target] = updated
                }
            }
            var pivot = -1
            var maximum = 0.0
            for p in 0..<count {
                try meter.spend()
                let row = post[p], value = x[row]
                guard value.luIsFinite else { throw SparseSolverError.nonFiniteArithmetic }
                if pinv[row] < 0 {
                    let magnitude = value.luMagnitude
                    if magnitude > maximum || (magnitude == maximum && magnitude > 0 && row < pivot) {
                        maximum = magnitude; pivot = row
                    }
                } else if value != .luZero {
                    try appendUpper(row: pinv[row], value: value, meter: &meter)
                }
            }
            guard pivot >= 0, maximum > 0 else {
                if plan != nil { return (nil, 0, .pivot, k) }
                throw CompileError.singularMatrix
            }
            if pinv[col] < 0, marks[col] == k, x[col].luMagnitude >= maximum { pivot = col }
            if let plan, pivot != plan[k].pivot { return (nil, 0, .pivot, k) }
            if pivot != col { swaps += 1 }
            let pivotValue = x[pivot]
            diagonal[k] = unz
            try appendUpper(row: k, value: pivotValue, meter: &meter)
            pinv[pivot] = k
            for p in 0..<count {
                try meter.spend()
                let row = post[p]
                guard pinv[row] < 0, x[row] != .luZero else { continue }
                let value = Scalar.luDivide(x[row], pivotValue)
                guard value.luIsFinite else { throw SparseSolverError.nonFiniteArithmetic }
                if value != .luZero { try appendLower(row: row, value: value, meter: &meter) }
            }
            lp[k + 1] = lnz; up[k + 1] = unz
            if let plan {
                if let miss = try plan[k].matchPatterns(lowerRows: li, lowerRange: lp[k]..<lnz,
                    upperRows: ui, upperRange: up[k]..<unz, meter: &meter) {
                    return (nil, 0, miss, k)
                }
            } else if capturePlan {
                let countToCopy = try Self.add(Self.add(count, lnz - lp[k]), unz - up[k])
                let bytes = try Self.multiply(countToCopy, MemoryLayout<Int>.stride)
                capturedBytes = try Self.add(capturedBytes, bytes)
                let columnLease = try reserve(bytes, retainInWorkspace: false)
                try meter.spend(countToCopy)
                var reached = Array(repeating: 0, count: count)
                var lower = Array(repeating: 0, count: lnz - lp[k])
                var upper = Array(repeating: 0, count: unz - up[k])
                for index in reached.indices { try meter.spend(); reached[index] = post[index] }
                for index in lower.indices { try meter.spend(); lower[index] = li[lp[k] + index] }
                for index in upper.indices { try meter.spend(); upper[index] = ui[up[k] + index] }
                captured[k] = .init(reach: reached, pivot: pivot, lower: lower, upper: upper, storageLease: columnLease)
                allocations = try Self.add(allocations, 3)
            }
        }
        for p in 0..<lnz { try meter.spend(); li[p] = pinv[li[p]] }
        return (capturePlan ? .init(columns: captured, storageLease: capturedLease) : nil, capturedBytes, nil, nil)
    }

    private func matchesStructure(_ input: SparseStructure, useAMDOrdering: Bool,
                                  meter: inout SparseLUWorkMeter) throws -> Bool {
        guard let structure, orderingMode == useAMDOrdering,
              structure.dimension == input.dimension,
              structure.nonZeroCount == input.nonZeroCount else { return false }
        for index in input.rowPointers.indices {
            try meter.spend()
            if structure.rowPointers[index] != input.rowPointers[index] { return false }
        }
        for index in input.columnIndices.indices {
            try meter.spend()
            if structure.columnIndices[index] != input.columnIndices[index] { return false }
        }
        return true
    }

    /// Factors remain immutable; the caller-owned output is the only solve work vector.
    func solve(rhs: [Scalar], into result: inout [Scalar]) throws {
        guard ready else { throw CompileError.singularMatrix }
        guard rhs.count == n else {
            throw CompileError.vectorDimensionMismatch(vector: "rhs", expected: n, actual: rhs.count)
        }
        guard result.count == n else {
            throw CompileError.vectorDimensionMismatch(vector: "result", expected: n, actual: result.count)
        }
        try control?.checkpoint(workUnits: 0)
        var meter = SparseLUWorkMeter(control: control)
        for row in 0..<n {
            try meter.spend()
            guard rhs[row].luIsFinite else { throw SparseSolverError.nonFiniteRHSValue(index: row) }
            result[pinv[row]] = rhs[row]
        }
        for col in 0..<n {
            try meter.spend()
            let value = result[col]
            for p in lp[col]..<lp[col + 1] {
                try meter.spend()
                let row = li[p]
                let value = Scalar.luSubtractProduct(result[row], lx[p], value)
                guard value.luIsFinite else { throw SparseSolverError.nonFiniteArithmetic }
                result[row] = value
            }
        }
        for col in (0..<n).reversed() {
            try meter.spend()
            let d = diagonal[col]
            let value = Scalar.luDivide(result[col], ux[d])
            guard value.luIsFinite else { throw SparseSolverError.nonFiniteArithmetic }
            result[col] = value
            for p in up[col]..<d {
                try meter.spend()
                let row = ui[p]
                let updated = Scalar.luSubtractProduct(result[row], ux[p], value)
                guard updated.luIsFinite else { throw SparseSolverError.nonFiniteArithmetic }
                result[row] = updated
            }
        }
        for p in 0..<leaderCount {
            let leader = leaders[p]
            var current = leader, carried = result[leader]
            repeat {
                try meter.spend()
                let target = ordering.inverse[current], next = result[target]
                result[target] = carried; carried = next; current = target
            } while current != leader
        }
        try control?.checkpoint(workUnits: 0)
    }

    func solve(rhs: [Scalar]) throws -> [Scalar] {
        guard ready else { throw CompileError.singularMatrix }
        guard rhs.count == n else {
            throw CompileError.vectorDimensionMismatch(vector: "rhs", expected: n, actual: rhs.count)
        }
        let lease = try control?.reserveStorage(byteCount: Self.multiply(n, MemoryLayout<Scalar>.stride))
        defer { withExtendedLifetime(lease) {} }
        var result = Array(repeating: Scalar.luZero, count: n)
        try solve(rhs: rhs, into: &result)
        return result
    }

    private mutating func prepare(_ input: SparseStructure, useAMDOrdering: Bool,
                                  meter: inout SparseLUWorkMeter) throws {
        let size = input.dimension, nnz = input.nonZeroCount
        let indices = try Self.add(Self.add(Self.multiply(size + 1, 3), Self.multiply(nnz, 2)), Self.multiply(size, 9))
        let bytes = try Self.add(Self.multiply(indices, MemoryLayout<Int>.stride),
            Self.add(Self.multiply(size, MemoryLayout<Scalar>.stride), 20 * MemoryLayout<Array<Int>>.stride))
        _ = try Self.add(bytes, factorBytes)
        try reserve(bytes)
        let permutation = useAMDOrdering
            ? try AMDOrdering.compute(structure: input, control: control)
            : Permutation.identity(size: size)
        // Array initialization is a single library primitive, admitted before allocation.
        // Explicit traversal below polls independently of this precharged allocation work.
        try meter.spend(try Self.add(indices, size))
        ap = Array(repeating: 0, count: size + 1)
        ai = Array(repeating: 0, count: nnz); axIndex = Array(repeating: 0, count: nnz)
        leaders = Array(repeating: 0, count: size); pinv = Array(repeating: -1, count: size)
        marks = Array(repeating: 0, count: size); dfsRows = Array(repeating: 0, count: size)
        dfsNext = Array(repeating: 0, count: size); post = Array(repeating: 0, count: size)
        x = Array(repeating: Scalar.luZero, count: size)
        lp = Array(repeating: 0, count: size + 1); up = Array(repeating: 0, count: size + 1)
        diagonal = Array(repeating: 0, count: size)
        // Keep retained storage and its admission estimate consistent if preparation is interrupted.
        ordering = permutation; baseBytes = bytes
        allocations = try Self.add(allocations, 13)
        try control?.checkpoint(workUnits: 0)
        for col in input.columnIndices { try meter.spend(); ap[col + 1] += 1 }
        for col in 0..<size { try meter.spend(); ap[col + 1] += ap[col]; dfsNext[col] = ap[col] }
        for row in 0..<size {
            try meter.spend()
            for p in input.rowPointers[row]..<input.rowPointers[row + 1] {
                try meter.spend()
                let col = input.columnIndices[p], destination = dfsNext[col]
                ai[destination] = row; axIndex[destination] = p; dfsNext[col] += 1
            }
        }
        leaderCount = 0
        for start in 0..<size {
            try meter.spend()
            guard marks[start] == 0 else { continue }
            var current = start
            if ordering.inverse[start] != start { leaders[leaderCount] = start; leaderCount += 1 }
            repeat {
                try meter.spend()
                marks[current] = 1; current = ordering.inverse[current]
            } while current != start
        }
        n = size; structure = input; orderingMode = useAMDOrdering
        analyses = try Self.add(analyses, 1)
    }

    private mutating func reach(column: Int, generation: Int, meter: inout SparseLUWorkMeter) throws -> Int {
        var count = 0
        for p in ap[column]..<ap[column + 1] {
            try meter.spend()
            let start = ai[p]
            guard marks[start] != generation else { continue }
            var depth = 0
            dfsRows[0] = start; marks[start] = generation
            let pivot = pinv[start]
            dfsNext[0] = pivot < 0 ? 0 : lp[pivot]
            while depth >= 0 {
                try meter.spend()
                let row = dfsRows[depth], pivot = pinv[row]
                let end = pivot < 0 ? 0 : lp[pivot + 1]
                var next = dfsNext[depth]
                while next < end && marks[li[next]] == generation { try meter.spend(); next += 1 }
                if next < end {
                    dfsNext[depth] = next + 1
                    let child = li[next]
                    depth += 1; dfsRows[depth] = child; marks[child] = generation
                    let childPivot = pinv[child]
                    dfsNext[depth] = childPivot < 0 ? 0 : lp[childPivot]
                } else {
                    post[count] = row; count += 1; depth -= 1
                }
            }
        }
        return count
    }

    private mutating func appendLower(row: Int, value: Scalar, meter: inout SparseLUWorkMeter) throws {
        try grow(lower: true, required: Self.add(lnz, 1), meter: &meter)
        li[lnz] = row; lx[lnz] = value; lnz += 1
    }
    private mutating func appendUpper(row: Int, value: Scalar, meter: inout SparseLUWorkMeter) throws {
        try grow(lower: false, required: Self.add(unz, 1), meter: &meter)
        ui[unz] = row; ux[unz] = value; unz += 1
    }
    private mutating func grow(lower: Bool, required: Int, meter: inout SparseLUWorkMeter) throws {
        let old = lower ? li.count : ui.count
        guard required > old else { return }
        let capacity = max(required, old == 0 ? max(1, structure?.nonZeroCount ?? 0) : try Self.multiply(old, 2))
        let stride = MemoryLayout<Int>.stride + MemoryLayout<Scalar>.stride
        let bytes = try Self.multiply(capacity, stride)
        let updated = try Self.add(factorBytes - Self.multiply(old, stride), bytes)
        _ = try Self.add(baseBytes, updated)
        try reserve(bytes)
        let used = lower ? lnz : unz
        try meter.spend(capacity)
        var rows = Array(repeating: 0, count: capacity)
        var values = Array(repeating: Scalar.luZero, count: capacity)
        try control?.checkpoint(workUnits: 0)
        if lower {
            for p in 0..<used { try meter.spend(); rows[p] = li[p]; values[p] = lx[p] }
            li = rows; lx = values
        } else {
            for p in 0..<used { try meter.spend(); rows[p] = ui[p]; values[p] = ux[p] }
            ui = rows; ux = values
        }
        factorBytes = updated; allocations = try Self.add(allocations, 2)
    }
    @discardableResult
    private mutating func reserve(_ bytes: Int, retainInWorkspace: Bool = true) throws -> (any Sendable)? {
        let total = try Self.add(leaseBytes, bytes), peak = try Self.add(coexistingBytes, total)
        try control?.checkpoint(workUnits: 0)
        let lease = try control?.reserveStorage(byteCount: bytes)
        if let lease, retainInWorkspace { leases.append(lease) }
        leaseBytes = total; peakBytes = max(peakBytes, peak)
        return lease
    }
    private static func add(_ a: Int, _ b: Int) throws -> Int {
        let (value, overflow) = a.addingReportingOverflow(b)
        guard !overflow else { throw SparseSolverError.capacityOverflow }; return value
    }
    private static func multiply(_ a: Int, _ b: Int) throws -> Int {
        let (value, overflow) = a.multipliedReportingOverflow(by: b)
        guard !overflow else { throw SparseSolverError.capacityOverflow }; return value
    }
}
