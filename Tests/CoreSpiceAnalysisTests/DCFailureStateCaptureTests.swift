import Testing
import Synchronization
import CoreSpiceDevices
import CoreSpiceEvent
import CoreSpiceIR
@testable import CoreSpiceAnalysis
@testable import CoreSpiceCompile

@Suite("Correlated terminal DC state capture", .timeLimit(.minutes(1)))
struct DCFailureStateCaptureTests {
    private final class InjectedFailure: Error {}
    private final class Storage: AnalysisResultStorageAccounting {
        private let live = Mutex<UInt64>(0)
        let refusal: FailureDiagnosticStorageAdmission?
        let cancellation: CancellationToken?
        init(refusal: FailureDiagnosticStorageAdmission? = nil, cancellation: CancellationToken? = nil) {
            self.refusal = refusal; self.cancellation = cancellation
        }
        private final class Lease: Sendable {
            let owner: Storage
            let bytes: UInt64
            init(owner: Storage, bytes: UInt64) { self.owner = owner; self.bytes = bytes }
            deinit { owner.live.withLock { $0 -= bytes } }
        }
        var liveBytes: UInt64 { live.withLock { $0 } }
        func reserveResultScalars(_ capacity: Int) throws {}
        func reserveTemporaryBytes(_ byteCount: UInt64) throws -> any Sendable {
            live.withLock { $0 += byteCount }; return Lease(owner: self, bytes: byteCount)
        }
        func reserveFailureDiagnosticBytes(_ byteCount: UInt64) -> FailureDiagnosticStorageAdmission {
            if let refusal { return refusal }
            live.withLock { $0 += byteCount }
            cancellation?.cancel()
            return .admitted(Lease(owner: self, bytes: byteCount))
        }
    }
    private struct Solver: LinearSolver {
        var factorCount = 0
        var primary = false
        private var control: (any LinearSolverExecutionControlling)?
        mutating func configureExecution(_ control: (any LinearSolverExecutionControlling)?) throws {
            self.control = control
        }
        mutating func factorize(matrix: SparseMatrix) throws {
            try control?.checkpoint(workUnits: 1)
            factorCount += 1; primary = true
        }
        func solve(rhs: [Double]) throws -> [Double] {
            try control?.checkpoint(workUnits: 1)
            return rhs
        }
        mutating func solve(rhs: [Double], into result: inout [Double]) throws {
            try control?.checkpoint(workUnits: 1)
            if primary { result[0] = factorCount == 1 ? 0.5 : 4.5; primary = false }
            else { result[0] = 0 }
        }
    }
    private struct PhysicalEquation: NonlinearPhysicalResidualEvaluating {
        func accumulateResidual(state: SolutionState, add: (Int, Double) -> Void) throws {
            add(0, state.voltage(at: Node(id: 1)) - 2)
        }
    }
    private struct Result {
        let solution: Double
        let iterations: Int
        let residual: Double
        let statistics: TransientExecutionStatistics
        var capture: DCFailureStateCaptureSlot.Outcome?
    }
    private func run(captured: Bool, storage: Storage, work: Int = 1_000_000,
                     cancellation: CancellationToken = .init(), correctionMode: Bool = false) async throws -> Result {
        let budget = try TransientExecutionBudget(limits: .init(maximumAcceptedSteps: 8,
            maximumSolveAttempts: 32, maximumNewtonIterations: 8, maximumSavedScalars: 16,
            maximumMatrixDimension: 1, maximumWorkUnits: work, maximumBreakpoints: 8),
            dimension: 1, nonZeroCount: 1, deviceCount: 0)
        let map: [MNAVariable: Int] = [.nodeVoltage(Node(id: 1)): 0]
        let preparation = try AnalysisSolutionStatePreparation(variableMap: map, dimension: 1,
            control: AnalysisNumericalStateControl(budget: budget, cancellation: cancellation, storage: storage))
        var newton = NewtonRaphsonSolver(config: .init(reltol: 0, vntol: 1e-6, maxIterations: 2, gmin: 0.25),
            physicalResidualEvaluator: correctionMode ? PhysicalEquation() : nil)
        newton.executionBudget = budget; newton.resultStorage = storage
        newton.numericalStatePreparation = preparation
        let slot = captured ? DCFailureStateCaptureSlot() : nil
        newton.failureCaptureSlot = slot
        newton.failureCaptureContext = slot?.begin(gmin: 0.25, sourceScale: 0.1, sourceMode: .operatingPoint)
        var matrix = SparseMatrix(structure: try SparseStructure.fromTriplets(dimension: 1, entries: [(0, 0)]))
        var rhs = [0.0], solution = [0.0]
        var solver: any LinearSolver = Solver()
        do {
            _ = try await newton.solve(initialGuess: [0], solution: &solution, matrix: &matrix, rhs: &rhs,
                devices: [], variableMap: map, solver: &solver, stampFunction: { stamper, state in
                    stamper.stampMatrix(0, 0, 1)
                    stamper.stampRHS(0, state.voltage(at: Node(id: 1)) + 1)
                }, observer: nil, analysisID: .init(), cancellation: cancellation)
            Issue.record("The injected changing equation must fail its original update gate")
            throw InjectedFailure()
        } catch let failure as AnalysisError {
            guard case .convergenceFailure(let iterations, let residual) = failure else { throw failure }
            return Result(solution: solution[0], iterations: iterations, residual: residual,
                statistics: budget.statistics, capture: slot?.take(matching: failure))
        }
    }
    @Test func exactSystemAbsoluteAndDampedFramesPreserveOriginalFailure() async throws {
        let plain = try await run(captured: false, storage: Storage())
        let storage = Storage()
        var observed: Result? = try await run(captured: true, storage: storage)
        let result = try #require(observed)
        #expect(result.solution.bitPattern == plain.solution.bitPattern)
        #expect(result.iterations == plain.iterations && result.residual.bitPattern == plain.residual.bitPattern)
        #expect(result.statistics.solveAttempts == plain.statistics.solveAttempts)
        #expect(result.statistics.newtonIterations == plain.statistics.newtonIterations)
        let outcome = try #require(result.capture)
        #expect(outcome.availability == .available)
        let capture = try #require(outcome.capture)
        #expect(capture.context.gmin == 0.25 && capture.context.sourceScale == 0.1)
        #expect(capture.context.linearUnknownMode == .absoluteSolution)
        #expect(capture.matrix.values == [1.25] && capture.rhs == [1.5])
        #expect(capture.damping == 0.125)
        capture.previous.withHighValues { #expect($0[0] == 0.5) }
        capture.refinedAbsoluteCandidate.withHighValues { #expect($0[0] == 4.5) }
        capture.current.withHighValues { #expect($0[0] == 1) }
        capture.withStageResidual { #expect($0[0] == -0.75) }
        #expect(outcome.workUnits == 36)
        #expect(result.statistics.workUnits == plain.statistics.workUnits + 36)
        #expect(storage.liveBytes > 0)
        observed = nil
        // result/capture intentionally retain the same immutable owner until this scope exits.
        #expect(storage.liveBytes > 0)
    }
    @Test func correctionUnknownModeKeepsTheActualAbsoluteCandidateWithoutInventingRawDelta() async throws {
        let plain = try await run(captured: false, storage: Storage(), correctionMode: true)
        let result = try await run(captured: true, storage: Storage(), correctionMode: true)
        #expect(result.solution.bitPattern == plain.solution.bitPattern)
        #expect(result.iterations == plain.iterations && result.residual.bitPattern == plain.residual.bitPattern)
        let capture = try #require(result.capture?.capture)
        #expect(capture.context.linearUnknownMode == .newtonCorrection)
        #expect(capture.matrix.values == [1.25] && capture.rhs == [1.375])
        capture.previous.withHighValues { #expect($0[0] == 0.5) }
        capture.refinedAbsoluteCandidate.withHighValues { #expect($0[0] == 5) }
        capture.current.withHighValues { #expect($0[0].bitPattern == result.solution.bitPattern) }
        // The retained value is the actual post-add absolute candidate, not a saved raw correction.
        #expect(result.statistics.solveAttempts == plain.statistics.solveAttempts)
    }

    @Test func admissionRefusalAndUnexpectedCauseDoNotReplaceThePrimaryFailure() async throws {
        let unexpected = InjectedFailure()
        for admission in [FailureDiagnosticStorageAdmission.unavailable(.capacity),
                          .unavailable(.unsupported), .unexpectedFailure(unexpected)] {
            let storage = Storage(refusal: admission)
            let result = try await run(captured: true, storage: storage)
            #expect(result.iterations == 2 && result.solution == 1 && result.residual == 0.75)
            let outcome = try #require(result.capture)
            #expect(outcome.capture == nil && outcome.availability != .available)
            if case .unexpectedFailure = admission { #expect((outcome.secondary as? InjectedFailure) === unexpected) }
            #expect(storage.liveBytes == 0)
        }
    }
    @Test func workRefusalPreservesAcceptedChargesAndRefundsPartialFrames() async throws {
        let plain = try await run(captured: false, storage: Storage())
        let storage = Storage()
        let result = try await run(captured: true, storage: storage, work: plain.statistics.workUnits)
        #expect(result.iterations == plain.iterations && result.residual == plain.residual)
        #expect(result.capture?.availability == .workLimit && result.capture?.capture == nil)
        #expect(result.statistics.workUnits == plain.statistics.workUnits)
        #expect(storage.liveBytes == 0)
    }
    @Test func finalReleaseRefundsFramesAndDiagnosticCancellationKeepsPrimary() async throws {
        let storage = Storage()
        var result: Result? = try await run(captured: true, storage: storage)
        #expect(result?.capture?.capture != nil && storage.liveBytes > 0)
        result = nil
        #expect(storage.liveBytes == 0)
        let cancellation = CancellationToken()
        let cancelledStorage = Storage(cancellation: cancellation)
        let cancelled = try await run(captured: true, storage: cancelledStorage, cancellation: cancellation)
        #expect(cancelled.capture?.availability == .cancelled)
        #expect(cancelled.iterations == 2 && cancelled.residual == 0.75)
        #expect(cancelledStorage.liveBytes == 0)
    }
    @Test func nextEntryInvalidatesARecordedFailureAndExplicitUnavailableRemainsCorrelated() throws {
        let slot = DCFailureStateCaptureSlot()
        let first = try #require(slot.begin(gmin: 1e-3, sourceScale: 1, sourceMode: .operatingPoint))
        let matrix = SparseMatrix(structure: try SparseStructure.fromTriplets(dimension: 1, entries: [(0, 0)]))
        slot.record(context: first, iterations: 2, residualNorm: 1, damping: 1, matrix: matrix, rhs: [0],
            previous: [0], current: [1], refined: [1], residual: [1], linearUnknownMode: .newtonCorrection, compensated: true, unfinished: false,
            preparation: nil, budget: nil, storage: nil, cancellation: .init())
        let error = AnalysisError.convergenceFailure(iterations: 2, residualNorm: 1)
        let captured = try #require(slot.take(matching: error))
        #expect(captured.context.token == first.token && captured.availability == .compensatedCoordinates)
        #expect(slot.take(matching: error) == nil)
        let second = try #require(slot.begin(gmin: 1e-12, sourceScale: 0.1, sourceMode: .operatingPoint))
        #expect(second.token != first.token && slot.take(matching: error) == nil)
        slot.record(context: first, iterations: 2, residualNorm: 1, damping: 1, matrix: matrix, rhs: [0],
            previous: [0], current: [1], refined: [1], residual: [1], linearUnknownMode: .newtonCorrection, compensated: true, unfinished: false,
            preparation: nil, budget: nil, storage: nil, cancellation: .init())
        #expect(slot.take(matching: error) == nil)
        slot.invalidate(second)
        #expect(slot.take(matching: error) == nil)
        do {
            _ = try DCFailureDiagnosticControl.product(Int.max, 2)
            Issue.record("Overflow must refuse before allocation")
        } catch DCFailureDiagnosticControl.Failure.unavailable(.invalidCapture) {}
    }
}
