import Synchronization
import Testing
@testable import CoreSpiceCompile

@Suite("Exact sparse LU generation reuse", .timeLimit(.minutes(1)))
struct SparseLUExactReuseTests {
    @Test(arguments: [SparseLUReusePolicy.identicalValues, .checkedRefactorization])
    func exactHitPreservesGenerationAndValidatesRHS(policy: SparseLUReusePolicy) throws {
        let matrix = try realMatrix([2, 1, 1, 3])
        var solver = SparseLUSolver(useAMDOrdering: false, reusePolicy: policy)
        try solver.factorize(matrix: matrix)
        let first = try solver.solve(rhs: [4, 7])
        try solver.factorize(matrix: matrix)
        #expect(solver.statistics.exactFactorHits == 1)
        #expect(solver.statistics.numericFactorGenerations == 1)
        #expect(solver.statistics.comparedScalarCount == 4)
        #expect(try solver.solve(rhs: [4, 7]).map(\.bitPattern) == first.map(\.bitPattern))
        #expect(throws: SparseSolverError.nonFiniteRHSValue(index: 0)) { _ = try solver.solve(rhs: [.nan, 1]) }
        let multiplied = try matrix.multiply(vector: first)
        for index in multiplied.indices { #expect(abs(multiplied[index] - [4.0, 7][index]) < 1e-12) }
    }

    @Test func scalarBitKeysIncludeSignedZeroAndEveryComplexComponent() throws {
        let structure = try fullStructure()
        var real = SparseLUFactorization<Double>(reusePolicy: .identicalValues)
        for values in [[2.0, 0.0, 1, 3], [2, -0.0, 1, 3], [2, -0.0, 1, 3], [Double(2).nextUp, -0.0, 1, 3]] {
            try real.factorize(structure: structure, values: values, useAMDOrdering: false)
        }
        #expect(real.statistics.exactFactorHits == 1)
        #expect(real.statistics.numericFactorGenerations == 3)
        var complex = SparseLUFactorization<ComplexPair>(reusePolicy: .identicalValues)
        var values = [ComplexPair(real: 2), .zero, .one, ComplexPair(real: 3)]
        try complex.factorize(structure: structure, values: values, useAMDOrdering: false)
        values[1].imag = -0.0
        try complex.factorize(structure: structure, values: values, useAMDOrdering: false)
        try complex.factorize(structure: structure, values: values, useAMDOrdering: false)
        values[0].imag = Double.leastNonzeroMagnitude
        try complex.factorize(structure: structure, values: values, useAMDOrdering: false)
        #expect(complex.statistics.exactFactorHits == 1)
        #expect(complex.statistics.numericFactorGenerations == 3)
    }

    @Test func failedComparisonPublicationAndNonfiniteInputRevokeReadiness() throws {
        let matrix = try realMatrix([2, 1, 1, 3])
        let control = Control()
        var solver = SparseLUSolver(useAMDOrdering: false, reusePolicy: .identicalValues)
        try solver.configureExecution(control)
        try solver.factorize(matrix: matrix)
        control.failAfterCheckpoints(3)
        #expect(throws: Refusal.injected) { try solver.factorize(matrix: matrix) }
        #expect(solver.statistics.exactFactorHits == 0)
        #expect(throws: CompileError.singularMatrix) { _ = try solver.solve(rhs: [4, 7]) }
        control.clearFailure()
        try solver.factorize(matrix: matrix)
        #expect(solver.statistics.exactFactorHits == 1)
        #expect(throws: SparseSolverError.nonFiniteMatrixValue(index: 0)) {
            try solver.factorize(matrix: realMatrix([.infinity, 1, 1, 3]))
        }
        #expect(throws: CompileError.singularMatrix) { _ = try solver.solve(rhs: [4, 7]) }
    }

    @Test func copiedGenerationStaysUsableAndEpochReleasesFinalOwner() throws {
        let matrix = try realMatrix([2, 1, 1, 3])
        let control = Control()
        var solver = SparseLUSolver(useAMDOrdering: false, reusePolicy: .identicalValues)
        try solver.configureExecution(control)
        try solver.factorize(matrix: matrix)
        var copied: SparseLUSolver? = solver
        let oldBytes = control.liveBytes
        try solver.factorize(matrix: realMatrix([4, 1, 1, 3]))
        #expect(control.liveBytes > oldBytes)
        #expect(try copied?.solve(rhs: [4, 7]) == [1, 2])
        try solver.configureExecution(nil)
        #expect(control.liveBytes > 0)
        #expect(throws: CompileError.singularMatrix) { _ = try solver.solve(rhs: [4, 7]) }
        copied = nil
        #expect(control.liveBytes == 0)
        try solver.factorize(matrix: matrix)
        #expect(solver.statistics.exactFactorHits == 0)
        #expect(solver.statistics.numericFactorGenerations == 1)
    }

    @Test func complexCopyAndChangedImaginaryValuesHaveIndependentFactors() throws {
        let structure = try fullStructure()
        var matrix = ComplexSparseMatrix(structure: structure)
        for (index, value) in [ComplexPair(real: 2, imag: 1), .one, .one, ComplexPair(real: 3, imag: -1)].enumerated() {
            matrix.addValueDirect(at: index, value: value)
        }
        var solver = ComplexSparseLUSolver(useAMDOrdering: false, reusePolicy: .identicalValues)
        try solver.factorize(matrix: matrix)
        let copied = solver
        let expected = [ComplexPair(real: 1, imag: -1), ComplexPair(real: 2, imag: 1)]
        let rhs = try matrix.multiply(vector: expected)
        try solver.factorize(matrix: matrix)
        #expect(solver.statistics.exactFactorHits == 1)
        matrix.addValue(row: 0, col: 0, value: .init(imag: 0.5))
        try solver.factorize(matrix: matrix)
        let original = try copied.solve(rhs: rhs)
        for index in expected.indices {
            #expect(abs(original[index].real - expected[index].real) < 1e-12)
            #expect(abs(original[index].imag - expected[index].imag) < 1e-12)
        }
        let updatedRHS = try matrix.multiply(vector: expected)
        let updated = try solver.solve(rhs: updatedRHS)
        for index in expected.indices {
            #expect(abs(updated[index].real - expected[index].real) < 1e-12)
            #expect(abs(updated[index].imag - expected[index].imag) < 1e-12)
        }
    }

    @Test func orderingChangeAndDisabledPolicyNeverReuseExactFactors() throws {
        let matrix = try realMatrix([2, 1, 1, 3])
        var solver = SparseLUSolver(useAMDOrdering: false, reusePolicy: .identicalValues)
        try solver.factorize(matrix: matrix)
        solver.useAMDOrdering = true
        try solver.factorize(matrix: matrix)
        #expect(solver.statistics.exactFactorHits == 0)
        var disabled = SparseLUSolver()
        try disabled.factorize(matrix: matrix)
        try disabled.factorize(matrix: matrix)
        #expect(disabled.statistics.exactFactorHits == 0)
        #expect(disabled.statistics.numericFactorGenerations == 2)
    }

    private func fullStructure() throws -> SparseStructure {
        try SparseStructure.fromTriplets(dimension: 2, entries: [(0, 0), (0, 1), (1, 0), (1, 1)])
    }
    private func realMatrix(_ values: [Double]) throws -> SparseMatrix {
        var matrix = SparseMatrix(structure: try fullStructure())
        for index in values.indices { matrix.addValueDirect(at: index, value: values[index]) }
        return matrix
    }
    private enum Refusal: Error { case injected }
    private final class Control: LinearSolverExecutionControlling {
        private struct State { var bytes = 0; var checkpoints = 0; var failAt: Int? }
        private let state = Mutex(State())
        var liveBytes: Int { state.withLock { $0.bytes } }
        func failAfterCheckpoints(_ count: Int) { state.withLock { $0.failAt = $0.checkpoints + count } }
        func clearFailure() { state.withLock { $0.failAt = nil } }
        func checkpoint(workUnits: Int) throws {
            try state.withLock {
                $0.checkpoints += 1
                if $0.checkpoints == $0.failAt { throw Refusal.injected }
            }
        }
        func reserveStorage(byteCount: Int) throws -> any Sendable {
            state.withLock { $0.bytes += byteCount }
            return Lease(owner: self, bytes: byteCount)
        }
        private final class Lease: Sendable {
            let owner: Control
            let bytes: Int
            init(owner: Control, bytes: Int) { self.owner = owner; self.bytes = bytes }
            deinit { owner.state.withLock { $0.bytes -= bytes } }
        }
    }
}
