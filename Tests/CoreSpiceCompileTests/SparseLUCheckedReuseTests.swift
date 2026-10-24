import Synchronization
import Testing
@testable import CoreSpiceCompile

@Suite("Checked sparse LU reach and prefix guards", .timeLimit(.minutes(1)))
struct SparseLUCheckedReuseTests {
    @Test(arguments: [false, true])
    func changedPivotABARestartsAndMatchesDynamic(ordering: Bool) throws {
        let a = [[1.0, 2, 0], [10, 1, 4], [0, 3, 5]]
        let b = [[20.0, 2, 0], [0.02, 1, 4], [0, 0.01, 5]]
        try compareSequence([a, b, a], ordering: ordering, expectsRestart: true)
    }

    @Test func samePivotWithActivatedAndDeactivatedFillRestarts() throws {
        for sequence in [
            [[[2.0, 0], [1, 2]], [[2, 1], [1, 2]], [[2, 0], [1, 2]]],
            [[[2.0, 0], [0, 2]], [[2, 0], [1, 2]], [[2, 0], [0, 2]]]
        ] {
            try compareSequence(sequence, ordering: false, expectsRestart: true)
        }
    }

    @Test(arguments: [1.0, 1e-200, 1e200, Double.leastNormalMagnitude])
    func guardedUpdatesPreserveBitwiseArithmeticAndDiagonalTieMarks(scale: Double) throws {
        let a = [[3.0 * scale, 0], [scale, 2 * scale]]
        let tied = [[scale, 0], [scale, 2 * scale]]
        try compareSequence([a, tied], ordering: false, expectsRestart: false)
        // Column zero leaves original row zero available. At column one the diagonal
        // row wins a tie against the smaller row ID only when reach marks are restored.
        let swapped = [[1.0, 1, 3], [0, 2, 0], [4, 0, 1]].map { $0.map { $0 * scale } }
        let swappedTie = [[1.0, 2, 3], [0, 2, 0], [4, 0, 1]].map { $0.map { $0 * scale } }
        try compareSequence([swapped, swappedTie], ordering: false, expectsRestart: false)
    }

    @Test func complexPivotFillAndSuccessfulCheckedUpdatesMatchDynamic() throws {
        let sequences = [
            [[[1.0, 2, 0], [10, 1, 4], [0, 3, 5]], [[20, 2, 0], [0.02, 1, 4], [0, 0.01, 5]]],
            [[[2.0, 0], [1, 2]], [[2, 1], [1, 2]], [[2, 0], [1, 2]]],
            [[[3.0, 0], [1, 2]], [[1, 0], [1, 2]]]
        ]
        for sequence in sequences {
            let n = sequence[0].count
            let structure = try fullStructure(n)
            var checked = SparseLUFactorization<ComplexPair>(reusePolicy: .checkedRefactorization)
            for dense in sequence {
                // Common non-real scale exercises both scalar components without changing graph authority.
                let values = dense.flatMap { $0.map { ComplexPair(real: $0, imag: $0 * 0.25) } }
                var dynamic = SparseLUFactorization<ComplexPair>()
                try dynamic.factorize(structure: structure, values: values, useAMDOrdering: false)
                try checked.factorize(structure: structure, values: values, useAMDOrdering: false)
                try expectSameFactors(checked, dynamic)
                let rhs = (0..<n).map { ComplexPair(real: Double($0 + 1), imag: -0.5) }
                let expected = try dynamic.solve(rhs: rhs), actual = try checked.solve(rhs: rhs)
                let reference = try denseComplexSolve(values, dimension: n, rhs: rhs)
                for index in rhs.indices {
                    #expect(actual[index].luHasIdenticalBits(to: expected[index]))
                    #expect(abs(actual[index].real - reference[index].real) < 1e-10)
                    #expect(abs(actual[index].imag - reference[index].imag) < 1e-10)
                }
                for row in 0..<n {
                    var residual = ComplexPair.zero
                    for col in 0..<n { residual = residual + values[row * n + col] * actual[col] }
                    #expect(abs(residual.real - rhs[row].real) < 1e-11)
                    #expect(abs(residual.imag - rhs[row].imag) < 1e-11)
                }
            }
            #expect(checked.statistics.checkedPlanAttempts == sequence.count - 1)
        }
    }

    @Test func faultsAtEveryGuardRestartAndPublicationCallbackKeepCopiesAndLeasesValid() throws {
        let structure = try fullStructure(3)
        let a = [1.0, 2, 0, 10, 1, 4, 0, 3, 5]
        let b = [20.0, 2, 0, 0.02, 1, 4, 0, 0.01, 5]
        try exerciseFaults(structure: structure, first: a, second: b, rhs: [1.0, 2, 3])
        try exerciseFaults(structure: structure, first: a, second: a.map { $0 * 2 }, rhs: [1.0, 2, 3])
        try exerciseFaults(structure: structure,
            first: a.map { ComplexPair(real: $0, imag: $0 / 4) },
            second: b.map { ComplexPair(real: $0, imag: $0 / 4) },
            rhs: [.one, .init(real: 2), .init(real: 3)])
    }

    @Test func structuralAndOrderingChangesDiscardPlanAuthority() throws {
        var checked = SparseLUFactorization<Double>(reusePolicy: .checkedRefactorization)
        for (n, ordered) in [(3, false), (1, false), (4, false), (4, true), (2, true)] {
            let structure = try fullStructure(n)
            let values = (0..<(n * n)).map { $0 / n == $0 % n ? 4.0 : 0.125 }
            try checked.factorize(structure: structure, values: values, useAMDOrdering: ordered)
            var dynamic = SparseLUFactorization<Double>()
            try dynamic.factorize(structure: structure, values: values, useAMDOrdering: ordered)
            try expectSameFactors(checked, dynamic)
            #expect(checked.statistics.checkedPlanAttempts == 0)
        }
    }

    @Test func singularGuardMissRestartsThenLeavesNoUsableGeneration() throws {
        let structure = try fullStructure(2)
        var checked = SparseLUFactorization<Double>(reusePolicy: .checkedRefactorization)
        try checked.factorize(structure: structure, values: [2, 0, 1, 2], useAMDOrdering: false)
        #expect(throws: CompileError.singularMatrix) {
            try checked.factorize(structure: structure, values: [0, 0, 0, 0], useAMDOrdering: false)
        }
        #expect(checked.statistics.dynamicRestarts == 1)
        #expect(checked.statistics.pivotPlanMisses == 1)
        #expect(throws: CompileError.singularMatrix) { _ = try checked.solve(rhs: [1, 2]) }
        try checked.factorize(structure: structure, values: [2, 0, 1, 2], useAMDOrdering: false)
        #expect(checked.statistics.exactFactorHits == 0)
        #expect(try checked.solve(rhs: [2, 3]) == [1, 1])
    }

    @Test func guardMissCannotResetCumulativeWorkBeforeDynamicRestart() throws {
        let n = 12, structure = try fullStructure(12)
        var first = Array(repeating: 0.0, count: n * n)
        var second = first
        for row in 0..<n { first[row * n + row] = 2; second[row * n + row] = 2 }
        first[0] = 0; first[n * n - 1] = 0
        first[n - 1] = 2; first[(n - 1) * n] = 2
        let measurement = FaultControl()
        var measured = SparseLUFactorization<Double>(reusePolicy: .checkedRefactorization)
        try measured.configureExecution(measurement)
        try measured.factorize(structure: structure, values: first, useAMDOrdering: false)
        let before = measurement.workUnits
        try measured.factorize(structure: structure, values: second, useAMDOrdering: false)
        let restartCharge = measurement.workUnits - before
        #expect(restartCharge > 256)
        let control = FaultControl()
        var kernel = SparseLUFactorization<Double>(reusePolicy: .checkedRefactorization)
        try kernel.configureExecution(control)
        try kernel.factorize(structure: structure, values: first, useAMDOrdering: false)
        control.setWorkLimit(control.workUnits + restartCharge - 1)
        #expect(throws: Refusal.work) {
            try kernel.factorize(structure: structure, values: second, useAMDOrdering: false)
        }
        #expect(kernel.statistics.dynamicRestarts == 1)
        #expect(kernel.statistics.dynamicRestartWorkUnits > 0)
        #expect(throws: CompileError.singularMatrix) { _ = try kernel.solve(rhs: Array(repeating: 2, count: n)) }
        control.setWorkLimit(.max)
        try kernel.factorize(structure: structure, values: second, useAMDOrdering: false)
        #expect(try kernel.solve(rhs: Array(repeating: 2, count: n)) == Array(repeating: 1, count: n))
    }

    @Test func immutablePlanSharesItsOriginalAdmissionAcrossWarmGenerations() throws {
        let structure = try fullStructure(2), control = FaultControl()
        do {
            var kernel = SparseLUFactorization<Double>(reusePolicy: .checkedRefactorization)
            try kernel.configureExecution(control)
            try kernel.factorize(structure: structure, values: [3, 1, 1, 2], useAMDOrdering: false)
            for scale in [2.0, 4.0, 8.0] {
                let reservations = control.reservationCount
                try kernel.factorize(structure: structure,
                    values: [3, 1, 1, 2].map { $0 * scale }, useAMDOrdering: false)
                // Workspace replacement and new exact-input snapshot; the immutable
                // reach plan keeps its original leases without duplicate admission.
                #expect(control.reservationCount - reservations == 2)
                #expect(control.liveBytes == kernel.statistics.managedBytes)
            }
            #expect(kernel.statistics.checkedPlanCompletions == 3)
        }
        #expect(control.liveBytes == 0)
    }

    @Test func corruptPrivateColumnBoundsAndDuplicateReachFailExplicitly() throws {
        for column in [
            SparseLUColumnPlan(reach: [0, 2], pivot: 0, lower: [], upper: [0]),
            .init(reach: [0, 0], pivot: 0, lower: [], upper: [0]),
            .init(reach: [0], pivot: 1, lower: [], upper: [0]),
            .init(reach: [0], pivot: 0, lower: [2], upper: [0]),
            .init(reach: [0], pivot: 0, lower: [], upper: [1])
        ] {
            var post = [0, 0], marks = [-1, -1]
            var meter = SparseLUWorkMeter(control: nil)
            #expect(throws: SparseSolverError.invalidReusePlan) {
                _ = try column.restoreReach(dimension: 2, generation: 0, post: &post, marks: &marks, meter: &meter)
            }
        }
    }

    private func compareSequence(_ sequence: [[[Double]]], ordering: Bool, expectsRestart: Bool) throws {
        let n = sequence[0].count, structure = try fullStructure(sequence[0].count)
        var checked = SparseLUFactorization<Double>(reusePolicy: .checkedRefactorization)
        for dense in sequence {
            let values = dense.flatMap { $0 }
            var dynamic = SparseLUFactorization<Double>()
            try dynamic.factorize(structure: structure, values: values, useAMDOrdering: ordering)
            try checked.factorize(structure: structure, values: values, useAMDOrdering: ordering)
            try expectSameFactors(checked, dynamic)
            let rhs = (0..<n).map { Double($0 + 1) * dense.flatMap { $0 }.map(abs).max()! }
            let actual = try checked.solve(rhs: rhs), reference = try denseSolve(dense, rhs: rhs)
            #expect(actual.map(\.bitPattern) == (try dynamic.solve(rhs: rhs)).map(\.bitPattern))
            for row in 0..<n {
                #expect(abs(actual[row] - reference[row]) < 1e-10 * max(1, abs(reference[row])))
                var sum = 0.0
                for col in 0..<n { sum = sum.addingProduct(dense[row][col], actual[col]) }
                #expect(abs(sum - rhs[row]) <= 1e-10 * max(abs(rhs[row]), Double.leastNormalMagnitude))
            }
        }
        #expect(checked.statistics.checkedPlanAttempts == sequence.count - 1)
        #expect(checked.statistics.retainedPlanBytes > 0)
        if expectsRestart {
            #expect(checked.statistics.dynamicRestarts > 0)
            #expect(checked.statistics.lastPlanMissColumn != nil)
            #expect(checked.statistics.dynamicRestartWorkUnits > 0)
        } else {
            #expect(checked.statistics.dynamicRestarts == 0)
            #expect(checked.statistics.checkedPlanCompletions == sequence.count - 1)
        }
    }

    private func expectSameFactors<Scalar: SparseLUScalar>(
        _ checked: SparseLUFactorization<Scalar>, _ dynamic: SparseLUFactorization<Scalar>
    ) throws {
        func field<T>(_ value: SparseLUFactorization<Scalar>, _ label: String, as: T.Type) throws -> T {
            try #require(Mirror(reflecting: value).children.first { $0.label == label }?.value as? T)
        }
        for label in ["lp", "up", "pinv", "diagonal"] {
            #expect(try field(checked, label, as: [Int].self) == field(dynamic, label, as: [Int].self))
        }
        for (rowLabel, valueLabel, countLabel) in [("li", "lx", "lnz"), ("ui", "ux", "unz")] {
            let count = try field(checked, countLabel, as: Int.self)
            #expect(count == (try field(dynamic, countLabel, as: Int.self)))
            let rows = try field(checked, rowLabel, as: [Int].self), expectedRows = try field(dynamic, rowLabel, as: [Int].self)
            #expect(Array(rows.prefix(count)) == Array(expectedRows.prefix(count)))
            let values = try field(checked, valueLabel, as: [Scalar].self)
            let expected = try field(dynamic, valueLabel, as: [Scalar].self)
            for index in 0..<count { #expect(values[index].luHasIdenticalBits(to: expected[index])) }
        }
    }

    private func exerciseFaults<Scalar: SparseLUScalar>(structure: SparseStructure, first: [Scalar],
                                                        second: [Scalar], rhs: [Scalar]) throws {
        let measurement = FaultControl()
        var measured = SparseLUFactorization<Scalar>(reusePolicy: .checkedRefactorization)
        try measured.configureExecution(measurement)
        try measured.factorize(structure: structure, values: first, useAMDOrdering: false)
        let before = measurement.callbackCount
        try measured.factorize(structure: structure, values: second, useAMDOrdering: false)
        let callbacks = measurement.callbackCount - before
        for fault in 1...callbacks {
            let control = FaultControl()
            do {
                var kernel = SparseLUFactorization<Scalar>(reusePolicy: .checkedRefactorization)
                try kernel.configureExecution(control)
                try kernel.factorize(structure: structure, values: first, useAMDOrdering: false)
                let copy = kernel
                let expected = try copy.solve(rhs: rhs)
                control.failAfter(fault)
                #expect(throws: Refusal.injected) {
                    try kernel.factorize(structure: structure, values: second, useAMDOrdering: false)
                }
                #expect(throws: CompileError.singularMatrix) { _ = try kernel.solve(rhs: rhs) }
                let old = try copy.solve(rhs: rhs)
                for index in rhs.indices { #expect(old[index].luHasIdenticalBits(to: expected[index])) }
                try kernel.factorize(structure: structure, values: second, useAMDOrdering: false)
                #expect(kernel.statistics.numericFactorGenerations == 2)
                #expect(control.peakBytes >= control.liveBytes)
            }
            #expect(control.liveBytes == 0)
        }
    }

    private func fullStructure(_ n: Int) throws -> SparseStructure {
        try SparseStructure.fromTriplets(dimension: n, entries: (0..<n).flatMap { row in (0..<n).map { (row, $0) } })
    }
    private func denseComplexSolve(_ input: [ComplexPair], dimension n: Int,
                                   rhs: [ComplexPair]) throws -> [ComplexPair] {
        var a = input, b = rhs
        for col in 0..<n {
            // The independent dense reference uses Euclidean-magnitude pivoting and
            // ordinary complex products, unlike the sparse max-component/FMA path.
            let pivot = try #require((col..<n).max { a[$0 * n + col].magnitude < a[$1 * n + col].magnitude })
            for index in 0..<n { a.swapAt(col * n + index, pivot * n + index) }
            b.swapAt(col, pivot)
            for row in (col + 1)..<n {
                let multiplier = a[row * n + col] / a[col * n + col]
                for index in col..<n { a[row * n + index] = a[row * n + index] - multiplier * a[col * n + index] }
                b[row] = b[row] - multiplier * b[col]
            }
        }
        for row in (0..<n).reversed() {
            for col in (row + 1)..<n { b[row] = b[row] - a[row * n + col] * b[col] }
            b[row] = b[row] / a[row * n + row]
        }
        return b
    }

    private func denseSolve(_ input: [[Double]], rhs: [Double]) throws -> [Double] {
        var a = input, b = rhs
        for col in a.indices {
            let pivot = try #require((col..<a.count).max { abs(a[$0][col]) < abs(a[$1][col]) })
            a.swapAt(col, pivot); b.swapAt(col, pivot)
            for row in (col + 1)..<a.count {
                let multiplier = a[row][col] / a[col][col]
                for index in col..<a.count { a[row][index] -= multiplier * a[col][index] }
                b[row] -= multiplier * b[col]
            }
        }
        for row in a.indices.reversed() {
            for col in (row + 1)..<a.count { b[row] -= a[row][col] * b[col] }
            b[row] /= a[row][row]
        }
        return b
    }

    private enum Refusal: Error { case injected, work }
    private final class FaultControl: LinearSolverExecutionControlling {
        private struct State { var callbacks = 0; var bytes = 0; var peak = 0; var work = 0; var workLimit = Int.max; var reservations = 0; var failAt: Int? }
        private let state = Mutex(State())
        var callbackCount: Int { state.withLock { $0.callbacks } }
        var reservationCount: Int { state.withLock { $0.reservations } }
        var workUnits: Int { state.withLock { $0.work } }
        func setWorkLimit(_ limit: Int) { state.withLock { $0.workLimit = limit } }
        var liveBytes: Int { state.withLock { $0.bytes } }
        var peakBytes: Int { state.withLock { $0.peak } }
        func failAfter(_ count: Int) { state.withLock { $0.failAt = $0.callbacks + count } }
        private func callback() throws {
            try state.withLock {
                $0.callbacks += 1
                if $0.callbacks == $0.failAt { $0.failAt = nil; throw Refusal.injected }
            }
        }
        func checkpoint(workUnits: Int) throws {
            try callback()
            try state.withLock {
                guard workUnits <= $0.workLimit - $0.work else { throw Refusal.work }
                $0.work += workUnits
            }
        }
        func reserveStorage(byteCount: Int) throws -> any Sendable {
            try callback()
            state.withLock { $0.bytes += byteCount; $0.peak = max($0.peak, $0.bytes); $0.reservations += 1 }
            return Lease(owner: self, bytes: byteCount)
        }
        private final class Lease: Sendable {
            let owner: FaultControl
            let bytes: Int
            init(owner: FaultControl, bytes: Int) { self.owner = owner; self.bytes = bytes }
            deinit { owner.state.withLock { $0.bytes -= bytes } }
        }
    }
}
