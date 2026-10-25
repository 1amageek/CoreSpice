import Testing
import CoreSpiceEvent
import CoreSpiceIR
@testable import CoreSpiceAnalysis
@testable import CoreSpiceCompile

@Suite("Failure-only Newton diagnostics", .timeLimit(.minutes(1)))
struct NewtonFailureDiagnosticsTests {
    enum Correction: CaseIterable, Sendable { case zeroResidual, unchanged, noImprovement, limit }
    private enum InjectedFailure: Error { case storage }
    private struct Solver: LinearSolver {
        let correction: Correction
        let cancellation: CancellationToken?
        var primary = true
        var control: (any LinearSolverExecutionControlling)?
        mutating func configureExecution(_ control: (any LinearSolverExecutionControlling)?) throws { self.control = control }
        mutating func factorize(matrix: SparseMatrix) throws { primary = true; try control?.checkpoint(workUnits: 1) }
        func solve(rhs: [Double]) throws -> [Double] { rhs }
        mutating func solve(rhs: [Double], into result: inout [Double]) throws {
            try control?.checkpoint(workUnits: 1)
            if primary { result[0] = rhs[0] - 0.5; primary = false }
            else {
                switch correction {
                case .zeroResidual: result[0] = rhs[0]
                case .unchanged: result[0] = 0
                case .noImprovement: result[0] = -0.5
                case .limit: result[0] = 0.125
                }
                cancellation?.cancel()
            }
        }
    }
    private struct RefusingStorage: AnalysisResultStorageAccounting {
        let admission: FailureDiagnosticStorageAdmission
        func reserveResultScalars(_ capacity: Int) throws {
            guard capacity >= 0, capacity <= 16 else { throw InjectedFailure.storage }
        }
        func reserveTemporaryBytes(_ byteCount: UInt64) throws -> any Sendable {
            guard byteCount <= 1_000_000 else { throw InjectedFailure.storage }
            return byteCount
        }
        func reserveFailureDiagnosticBytes(_ byteCount: UInt64) -> FailureDiagnosticStorageAdmission { admission }
    }
    private struct Outcome {
        let solutionBits: [UInt64]
        let iterations: Int
        let residual: Double?
        let cancelled: Bool
        let statistics: TransientExecutionStatistics
        let failure: NewtonFailureInfo?
    }
    private func run(_ correction: Correction, observed: Bool, success: Bool = false, work: Int = 1_000_000,
                     storage: (any AnalysisResultStorageAccounting)? = nil, cancel: Bool = false) async throws -> Outcome {
        let buffer = observed ? try BufferingObserver(capacity: 16) : nil
        let observer = buffer.map { EventDispatcher(observers: [$0]) }
        let cancellation = CancellationToken()
        let budget = try TransientExecutionBudget(limits: .init(maximumAcceptedSteps: 16, maximumSolveAttempts: 32,
            maximumNewtonIterations: 8, maximumSavedScalars: 16, maximumMatrixDimension: 1,
            maximumWorkUnits: work, maximumBreakpoints: 16), dimension: 1, nonZeroCount: 1, deviceCount: 0)
        var newton = NewtonRaphsonSolver(config: .init(abstol: 1.0 / 1024, reltol: 0,
            vntol: 1.0 / 1024, maxIterations: 2, gmin: 0))
        newton.executionBudget = budget; newton.resultStorage = storage
        var matrix = SparseMatrix(structure: try SparseStructure.fromTriplets(dimension: 1, entries: [(0, 0)]))
        var rhs = [0.0], solution = [0.0]
        var solver: any LinearSolver = Solver(correction: correction, cancellation: cancel ? cancellation : nil)
        var iterations = 0, residual: Double?, cancelled = false
        do {
            iterations = try await newton.solve(initialGuess: [0], solution: &solution, matrix: &matrix, rhs: &rhs,
                devices: [], variableMap: [.nodeVoltage(Node(id: 1)): 0], solver: &solver,
                stampFunction: { stamper, state in
                    stamper.stampMatrix(0, 0, 1)
                    stamper.stampRHS(0, success ? 1 : state.voltage(at: Node(id: 1)) + 1)
                }, observer: observer, analysisID: .init(), cancellation: cancellation)
        } catch AnalysisError.convergenceFailure(let count, let norm) { iterations = count; residual = norm }
        catch AnalysisError.cancelled { cancelled = true }
        let failure = buffer?.events.compactMap { event -> NewtonFailureInfo? in
            if case .newtonConvergenceFailure(let info) = event { return info }; return nil
        }.first
        return Outcome(solutionBits: solution.map(\.bitPattern), iterations: iterations, residual: residual,
            cancelled: cancelled, statistics: budget.statistics, failure: failure)
    }
    @Test(arguments: Correction.allCases)
    func exactDyadicFactsAndUnchangedFailure(_ correction: Correction) async throws {
        let plain = try await run(correction, observed: false)
        let observed = try await run(correction, observed: true)
        #expect(plain.solutionBits == observed.solutionBits)
        #expect(plain.iterations == 2 && observed.iterations == plain.iterations)
        #expect(plain.residual?.bitPattern == observed.residual?.bitPattern)
        #expect(plain.failure == nil)
        #expect(observed.statistics.workUnits == plain.statistics.workUnits + 16)
        #expect(observed.statistics.solveAttempts == plain.statistics.solveAttempts)
        let info = try #require(observed.failure)
        let diagnostic = try #require(info.diagnostics)
        #expect(info.diagnosticStatus == .available)
        #expect(diagnostic.updateAvailability == .measured && diagnostic.updateGatePassed == false)
        let update = try #require(diagnostic.update)
        #expect(update.index == 0 && update.variableTolerance == 1.0 / 1024)
        #expect(update.absoluteChange == abs(update.candidateValue - update.previousValue))
        #expect(update.normalizedChange == update.absoluteChange * 1024)
        #expect(update.candidateValue.bitPattern == observed.solutionBits[0])
        let refinement = try #require(diagnostic.refinement)
        #expect(refinement.qBefore == 512)
        switch correction {
        case .zeroResidual:
            #expect(refinement.stopReason == .zeroResidual && refinement.rhsCount == 1)
            #expect(refinement.qTrial == 0 && refinement.qAccepted == 0)
        case .unchanged:
            #expect(refinement.stopReason == .unchanged && refinement.rhsCount == 1)
            #expect(refinement.qTrial == nil && refinement.qAccepted == 512)
        case .noImprovement:
            #expect(refinement.stopReason == .noImprovement && refinement.rhsCount == 1)
            #expect(refinement.qTrial == 1024 && refinement.qAccepted == 512)
        case .limit:
            #expect(refinement.stopReason == .limit && refinement.rhsCount == 2)
            #expect(refinement.qTrial == 256 && refinement.qAccepted == 256)
        }
        let payload = EventEnvelope(event: .newtonConvergenceFailure(info)).payload
        #expect(payload["diagnostics.update.candidateBits"] == String(update.candidateValue.bitPattern))
        #expect(payload["diagnostics.refinement.stopReason"] == refinement.stopReason.rawValue)
    }
    @Test func successAndCancellationDoNotPublishFailureDiagnosticsOrAddCharges() async throws {
        for cancel in [false, true] {
            let plain = try await run(.zeroResidual, observed: false, success: true, cancel: cancel)
            let observed = try await run(.zeroResidual, observed: true, success: true, cancel: cancel)
            #expect(plain.solutionBits == observed.solutionBits && plain.iterations == observed.iterations)
            #expect(plain.cancelled == cancel && observed.cancelled == cancel)
            #expect(plain.statistics == observed.statistics)
            #expect(observed.failure == nil)
        }
    }
    @Test func diagnosticWorkRefusalPreservesPrimaryFailure() async throws {
        let plain = try await run(.unchanged, observed: false)
        let observed = try await run(.unchanged, observed: true, work: plain.statistics.workUnits)
        #expect(observed.solutionBits == plain.solutionBits && observed.residual == plain.residual)
        #expect(observed.statistics == plain.statistics)
        #expect(observed.failure?.diagnostics?.updateAvailability == .workLimit)
        #expect(observed.failure?.diagnostics?.update == nil)
    }
    @Test func unavailableAndUnexpectedDiagnosticStorageRemainSeparateFromPrimary() async throws {
        let cases: [(FailureDiagnosticStorageAdmission, NewtonFailureInfo.DiagnosticStatus)] = [
            (.unavailable(.unsupported), .unsupportedStorage), (.unavailable(.capacity), .storageCapacity),
            (.unavailable(.cancelled), .storageCancelled), (.unexpectedFailure(InjectedFailure.storage), .unexpectedStorageFailure)]
        let plain = try await run(.unchanged, observed: false)
        for (admission, status) in cases {
            let observed = try await run(.unchanged, observed: true, storage: RefusingStorage(admission: admission))
            #expect(observed.solutionBits == plain.solutionBits && observed.residual == plain.residual)
            #expect(observed.statistics == plain.statistics)
            #expect(observed.failure?.diagnostics == nil && observed.failure?.diagnosticStatus == status)
            if status == .unexpectedStorageFailure {
                let error = try #require(observed.failure?.diagnosticStorageFailure)
                #expect(error is InjectedFailure)
                let info = try #require(observed.failure)
                #expect(EventEnvelope(event: .newtonConvergenceFailure(info)).payload["diagnostics.storageFailurePresent"] == "true")
            }
        }
    }
    @Test func legacyFailureInitializerHasNoDiagnosticPayload() {
        let info = NewtonFailureInfo(id: .init(), iteration: 2, residualNorm: 1, reason: "fixture")
        #expect(info.diagnostics == nil && info.diagnosticStatus == nil && info.diagnosticStorageFailure == nil)
        #expect(!EventEnvelope(event: .newtonConvergenceFailure(info)).payload.keys.contains { $0.hasPrefix("diagnostics.") })
    }
}
