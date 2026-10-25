@testable import CoreSpice
import CoreSpiceAnalysis
import CoreSpiceCompile
import CoreSpiceDevices
import CoreSpiceEvent
import CoreSpiceIO
import CoreSpiceIR
import CoreSpiceParsedIR
import Synchronization
import Testing

@Suite("Terminal Native DC failure observation", .timeLimit(.minutes(1)))
struct NativeDCFailureObservationTests {
    private final class InjectedFailure: Error, Sendable {}
    private enum Refusal: Sendable { case none, capacity, cancelled, unexpected }
    private final class Resources: SPICESourceResourceAccounting {
        private struct State { var live: UInt64 = 0; var temporary: UInt64 = 0; var target: UInt64?; var refusal = Refusal.none }
        private let state = Mutex(State())
        let unexpected = InjectedFailure()
        var live: UInt64 { state.withLock { $0.live } }
        var temporary: UInt64 { state.withLock { $0.temporary } }
        func arm(bytes: UInt64, refusal: Refusal) { state.withLock { $0.target = bytes; $0.refusal = refusal } }
        func checkCancellation() throws { if Task.isCancelled { throw CancellationError() } }
        func charge(_ kind: SPICESourceWorkKind, units: UInt64) throws { try checkCancellation() }
        func chargeHashedBytes(_ byteCount: UInt64) throws { try checkCancellation() }
        func reserveStorage(kind: SPICESourceStorageKind, byteCount: UInt64) throws -> SPICESourceStorageReservation {
            try checkCancellation()
            let refusal = state.withLock { kind == .liveOwnedBytes && $0.target == byteCount ? $0.refusal : .none }
            switch refusal {
            case .capacity: throw SPICESimulationResources.ResourceError.storageLimit
            case .cancelled: throw SPICESimulationResources.ResourceError.cancelled
            case .unexpected: throw unexpected
            case .none: break
            }
            try state.withLock { value in
                let used = kind == .liveOwnedBytes ? value.live : value.temporary
                guard byteCount <= 64_000_000 - used else { throw SPICESimulationResources.ResourceError.storageLimit }
                if kind == .liveOwnedBytes { value.live += byteCount } else { value.temporary += byteCount }
            }
            return .init(kind: kind, byteCount: byteCount) { [self] in state.withLock { value in
                if kind == .liveOwnedBytes { value.live -= byteCount } else { value.temporary -= byteCount }
            }}
        }
    }
    private final class Calls: Sendable {
        struct Value: Sendable, Equatable { var configure = 0; var factors = 0; var solves = 0; var validators = 0 }
        private let state = Mutex(Value())
        var value: Value { state.withLock { $0 } }
        func configure() { state.withLock { $0.configure += 1 } }
        func factor() { state.withLock { $0.factors += 1 } }
        func solve() { state.withLock { $0.solves += 1 } }
        func validate() { state.withLock { $0.validators += 1 } }
    }
    private struct ZeroSolver: LinearSolver {
        let calls: Calls
        let unrelated: InjectedFailure?
        private var control: (any LinearSolverExecutionControlling)?
        init(calls: Calls, unrelated: InjectedFailure? = nil) { self.calls = calls; self.unrelated = unrelated }
        mutating func configureExecution(_ control: (any LinearSolverExecutionControlling)?) throws { calls.configure(); self.control = control }
        mutating func factorize(matrix: SparseMatrix) throws {
            calls.factor(); try control?.checkpoint(workUnits: 1)
            if let unrelated { throw unrelated }
        }
        func solve(rhs: [Double]) throws -> [Double] { calls.solve(); return [Double](repeating: 0, count: rhs.count) }
        mutating func solve(rhs: [Double], into result: inout [Double]) throws {
            calls.solve(); try control?.checkpoint(workUnits: 1)
            for index in result.indices { result[index] = 0 }
        }
    }
    private struct PriorValidator: DCPhysicalResidualValidating {
        let calls: Calls
        let failure: (any Error)?
        func validate(state: SolutionState) throws { calls.validate(); if let failure { throw failure } }
    }
    private struct Finalizer: AnalysisCompletionFinalizing {
        let failure: any Error
        func finalizeCompletion() throws { throw failure }
    }
    private struct Snapshot: Sendable {
        var calls = 0
        var state: NativeDCFailureObservation.Availability?
        var physical: NativeDCFailureObservation.Availability?
        var secondary: (any Error)?
        var token: UInt64?
        var sourceScale: Double?
        var gmin: Double?
        var mode: String?
        var linearMode: NativeDCFailureObservation.LinearUnknownMode?
        var iteration: Int?
        var damping: Double?
        var dimension: Int?
        var contextBytes: UInt64 = 0
        var stateBytes: UInt64 = 0
        var admittedStateBytes: UInt64 = 0
        var physicalBytes: UInt64 = 0
        var admittedPhysicalBytes: UInt64 = 0
        var stateWork = 0
        var physicalWork = 0
        var liveDuring: UInt64 = 0
        var previous: [Double] = []
        var current: [Double] = []
        var refined: [Double] = []
        var physicalPrevious: [Double] = []
        var physicalCurrent: [Double] = []
        var stage: [Double] = []
        var rowPointers: [Int] = []
        var columns: [Int] = []
        var coefficients: [Double] = []
        var rhs: [Double] = []
        var unavailableReadRefused = false
        var accessError: (any Error)?
    }
    private final class Observer: NativeDCFailureObserving {
        private let state = Mutex(Snapshot())
        let resources: Resources
        init(resources: Resources) { self.resources = resources }
        var snapshot: Snapshot { state.withLock { $0 } }
        func observe(_ observation: borrowing NativeDCFailureObservation) {
            var value = Snapshot()
            value.state = observation.stateAvailability; value.physical = observation.physicalAvailability
            value.secondary = observation.secondaryError; value.token = observation.token
            value.sourceScale = observation.sourceScale; value.gmin = observation.gmin; value.mode = observation.sourceMode; value.linearMode = observation.linearUnknownMode
            value.iteration = observation.iteration; value.dimension = observation.dimension
            value.damping = observation.damping
            value.contextBytes = observation.contextRetainedBytes
            value.stateBytes = observation.stateRetainedBytes; value.admittedStateBytes = observation.stateAdmittedBytes
            value.physicalBytes = observation.physicalRetainedBytes; value.admittedPhysicalBytes = observation.physicalAdmittedBytes
            value.stateWork = observation.stateWorkUnits; value.physicalWork = observation.physicalWorkUnits
            value.liveDuring = resources.live
            func copied<T>(_ span: borrowing Span<T>) -> [T] {
                var result: [T] = []; result.reserveCapacity(span.count)
                for index in 0..<span.count { result.append(span[index]) }
                return result
            }
            do {
                if value.state == .available {
                    value.previous = try observation.withPrevious { copied($0) }
                    value.current = try observation.withCurrent { copied($0) }
                    value.refined = try observation.withRefinedAbsoluteCandidate { copied($0) }
                    value.stage = try observation.withStageResidual { copied($0) }
                    try observation.withLinearSystem { rows, columns, coefficients, rhs in
                        value.rowPointers = copied(rows); value.columns = copied(columns)
                        value.coefficients = copied(coefficients); value.rhs = copied(rhs)
                    }
                } else {
                    do { _ = try observation.withCurrent { $0.count } }
                    catch NativeDCFailureObservation.AccessFailure.unavailable { value.unavailableReadRefused = true }
                }
                if value.physical == .available {
                    value.physicalPrevious = try observation.withOriginalPhysicalPrevious { copied($0) }
                    value.physicalCurrent = try observation.withOriginalPhysicalCurrent { copied($0) }
                }
            } catch { value.accessError = error }
            state.withLock { value.calls = $0.calls + 1; $0 = value }
        }
    }
    private let node = Node(id: 1), branch = Branch(id: 0)
    private func prepared(resources: Resources) throws -> PreparedNativeCircuit {
        let ir = CircuitIR(nodes: [.ground, node], branches: [branch], instances: [
            .init(name: "V1", typeName: "vsource", nodes: [node, .ground], parameters: ["v": .real(1)], ownedBranches: [branch]),
            .init(name: "R1", typeName: "resistor", nodes: [node, .ground], parameters: ["r": .real(2)]),
            .init(name: "C1", typeName: "capacitor", nodes: [node, .ground], parameters: ["c": .real(1)])])
        return try NativeCircuitPreparer().prepare(ir: ir, registry: .standard(), operatingConditions: .nominal,
            limits: .init(maximumDeviceCount: 8, maximumMatrixDimension: 8, maximumAllocationBytes: 32_000_000),
            numericalLimits: .init(maximumAcceptedSteps: 8, maximumSolveAttempts: 64, maximumNewtonIterations: 64,
                maximumSavedScalars: 128, maximumMatrixDimension: 8, maximumWorkUnits: 1_000_000, maximumBreakpoints: 8),
            resources: resources)
    }
    private struct Outcome { let iterations: Int?; let residualBits: UInt64?; let secondaryPrimary: (any Error)?; let success: Bool }
    private func run(resources: Resources, calls: Calls, observer: Observer?,
        succeeds: Bool = false, unrelated: InjectedFailure? = nil, finalFailure: (any Error)? = nil,
        completionFailure: (any Error)? = nil, eventObserver: EventDispatcher? = nil,
        physicalCancellation: CancellationToken = .init(), withPhysical: Bool = true) async throws -> Outcome {
        let original = try prepared(resources: resources)
        let (record, devices) = original.takeState()
        let rows = try record.plan.topology.variableMap.sorted { $0.value < $1.value }.map { variable, _ in
            try DCEquationRowPolicy(kind: {
                if case .branchCurrent = variable { return .electricalFlow }; return .electricalPotential
            }(), variableAbsoluteTolerance: 0x1p-10, equationAbsoluteTolerance: 0x1p-10)
        }
        let validator = NativeOSDIPhysicalValidator(contributors: try devices.map { try .init(device: $0) },
            rows: rows, cancellation: physicalCancellation, prior: PriorValidator(calls: calls, failure: finalFailure))
        let analysis = DCAnalysis(config: .init(abstol: 0x1p-10, reltol: 0, vntol: 0x1p-10,
            maxIterations: succeeds ? 8 : 1, gmin: succeeds ? 0 : 0.125),
            gminStepping: .init(initialGmin: 0.25, finalGmin: 0.25, maxSteps: 1), sourceStepping: .init(steps: 2),
            physicalResidualValidator: withPhysical ? validator : nil,
            completionFinalizer: completionFailure.map { Finalizer(failure: $0) }, precisionMode: .binary64)
        let solver: any LinearSolver = succeeds ? SparseLUSolver() : ZeroSolver(calls: calls, unrelated: unrelated)
        do {
            let result = try await analysis.run(circuit: PreparedNativeCircuit(record: record, devices: devices), solver: solver,
                observer: eventObserver, cancellation: .init(), failureObserver: observer)
            #expect(result.result.variables.contains(1))
            return Outcome(iterations: nil, residualBits: nil, secondaryPrimary: nil, success: true)
        } catch SPICENativeExecutionError.numerical(let cause) {
            if case AnalysisError.convergenceFailure(let iterations, let residual) = cause {
                return Outcome(iterations: iterations, residualBits: residual.bitPattern, secondaryPrimary: nil, success: false)
            }
            return Outcome(iterations: nil, residualBits: nil, secondaryPrimary: cause, success: false)
        }
    }

    @Test func terminalNativeCaptureKeepsOriginalSourceResidualAndDefaultPathCalls() async throws {
        let plainResources = Resources(), plainCalls = Calls()
        let plain = try await run(resources: plainResources, calls: plainCalls, observer: nil)
        #expect(plainResources.live == 0 && plainResources.temporary == 0)
        let resources = Resources(), calls = Calls(), observer = Observer(resources: resources)
        let observed = try await run(resources: resources, calls: calls, observer: observer)
        #expect(observed.iterations == plain.iterations && observed.residualBits == plain.residualBits)
        #expect(calls.value == plainCalls.value && calls.value.factors == 3 && calls.value.validators == 0)
        let value = observer.snapshot
        #expect(value.calls == 1 && value.state == .available && value.physical == .available && value.accessError == nil)
        #expect(value.token == 3 && value.sourceScale == 0.5 && value.gmin == 0.125 && value.mode == "operatingPoint")
        #expect(value.linearMode == .absoluteSolution)
        #expect(value.iteration == 1 && value.dimension == 2)
        #expect(value.damping == 1)
        #expect(value.previous == [0, 0] && value.current == [0, 0] && value.refined == [0, 0])
        #expect(value.physicalPrevious == [0, -1] && value.physicalCurrent == [0, -1])
        #expect(value.stage == [0, -0.5] && value.rhs == [0, 0.5])
        #expect(value.rowPointers.count == 3 && value.columns.count == value.coefficients.count)
        for row in 0..<2 {
            var restamped = -value.rhs[row]
            for index in value.rowPointers[row]..<value.rowPointers[row + 1] {
                restamped += value.coefficients[index] * value.current[value.columns[index]]
            }
            #expect(restamped == value.stage[row])
        }
        #expect(value.stateBytes > 0 && value.stateBytes == value.admittedStateBytes)
        #expect(value.physicalBytes > 0 && value.physicalBytes == value.admittedPhysicalBytes)
        #expect(value.contextBytes > 0 && value.stateWork > 0 && value.physicalWork > 0)
        #expect(value.liveDuring >= value.contextBytes + value.stateBytes + value.physicalBytes)
        #expect(resources.live == 0 && resources.temporary == 0)
    }

    @Test func successUnrelatedAndFinalValidatorFailuresNeverInvokeTerminalObserver() async throws {
        for mode in 0..<3 {
            let resources = Resources(), calls = Calls(), observer = Observer(resources: resources)
            let failure = InjectedFailure()
            let result = try await run(resources: resources, calls: calls, observer: observer,
                succeeds: mode != 1, unrelated: mode == 1 ? failure : nil, finalFailure: mode == 2 ? failure : nil)
            #expect(observer.snapshot.calls == 0)
            if mode == 0 { #expect(result.success && calls.value.validators == 1) }
            else { #expect((result.secondaryPrimary as? InjectedFailure) === failure) }
            #expect(resources.live == 0 && resources.temporary == 0)
        }
    }

    @Test func sameEnumFinalValidatorAndFinalizerFailuresAreNotTerminalNRFailures() async throws {
        for finalizer in [false, true] {
            for refuseMetadata in [false, true] {
                let primary = AnalysisError.convergenceFailure(iterations: 1, residualNorm: 0.5)
                let plainResources = Resources(), plainCalls = Calls()
                let plainEvents = try BufferingObserver(capacity: 32)
                let plain = try await run(resources: plainResources, calls: plainCalls, observer: nil,
                    succeeds: true, finalFailure: finalizer ? nil : primary,
                    completionFailure: finalizer ? primary : nil,
                    eventObserver: EventDispatcher(observers: [plainEvents]))
                let resources = Resources(), calls = Calls(), observer = Observer(resources: resources)
                if refuseMetadata {
                    resources.arm(bytes: UInt64(DCFailureStateCaptureSlot.metadataByteCount), refusal: .capacity)
                }
                let observedEvents = try BufferingObserver(capacity: 32)
                let observed = try await run(resources: resources, calls: calls, observer: observer,
                    succeeds: true, finalFailure: finalizer ? nil : primary,
                    completionFailure: finalizer ? primary : nil,
                    eventObserver: EventDispatcher(observers: [observedEvents]))
                #expect(observed.iterations == 1 && observed.residualBits == 0.5.bitPattern)
                #expect(observed.iterations == plain.iterations && observed.residualBits == plain.residualBits)
                #expect(observer.snapshot.calls == 0 && calls.value == plainCalls.value)
                let statuses = { (events: [AnalysisEvent]) in events.compactMap { event -> AnalysisStatus? in
                    if case .analysisFinished(let info) = event { return info.status }; return nil
                }}
                let plainSnapshot = plainEvents.events
                let observedSnapshot = observedEvents.events
                #expect(statuses(plainSnapshot) == [.failed])
                #expect(statuses(observedSnapshot) == statuses(plainSnapshot))
                #expect(observedSnapshot.count == plainSnapshot.count)
                #expect(resources.live == 0 && resources.temporary == 0)
                #expect(plainResources.live == 0 && plainResources.temporary == 0)
            }
        }
    }

    @Test func stateRefusalAndUnknownErrorPreservePrimaryAndSameOwnerRetry() async throws {
        for refusal in [Refusal.capacity, .cancelled, .unexpected] {
            let resources = Resources(), calls = Calls(), observer = Observer(resources: resources)
            resources.arm(bytes: UInt64(DCFailureStateCaptureSlot.metadataByteCount), refusal: refusal)
            let result = try await run(resources: resources, calls: calls, observer: observer)
            #expect(result.iterations == 1 && result.residualBits == 0.5.bitPattern)
            let value = observer.snapshot
            #expect(value.calls == 1 && value.token == nil && value.stateBytes == 0 && value.physicalBytes == 0)
            #expect(value.unavailableReadRefused && value.accessError == nil)
            switch refusal {
            case .capacity: #expect(value.state == .capacity && value.secondary == nil)
            case .cancelled: #expect(value.state == .cancelled && value.secondary == nil)
            case .unexpected:
                #expect(value.state == .unexpectedFailure)
                guard case SPICENativeExecutionError.resource(let error)? = value.secondary else { Issue.record("Lost secondary resource error"); continue }
                #expect((error as? InjectedFailure) === resources.unexpected)
            case .none: Issue.record("Invalid refusal fixture")
            }
            #expect(resources.live == 0 && resources.temporary == 0)
            resources.arm(bytes: 0, refusal: .none)
            let retry = try await run(resources: resources, calls: Calls(), observer: nil, succeeds: true)
            #expect(retry.success && resources.live == 0 && resources.temporary == 0)
        }
    }

    @Test func physicalCancellationAndUnsupportedOwnerKeepStateAndPrimary() async throws {
        for supported in [false, true] {
            let resources = Resources(), calls = Calls(), observer = Observer(resources: resources)
            let cancellation = CancellationToken(); if supported { cancellation.cancel() }
            let result = try await run(resources: resources, calls: calls, observer: observer,
                physicalCancellation: cancellation, withPhysical: supported)
            #expect(result.iterations == 1 && result.residualBits == 0.5.bitPattern)
            let value = observer.snapshot
            #expect(value.state == .available && value.physical == (supported ? .cancelled : .unsupported))
            #expect(value.current == [0, 0] && value.physicalCurrent.isEmpty)
            #expect(value.physicalBytes == 0 && resources.live == 0 && resources.temporary == 0)
        }
    }

    @Test func physicalAdmissionRefusalRetainsStateAndUnknownSecondaryWithoutChangingPrimary() async throws {
        // Mirror only the public collector's concrete two-output admission formula for this two-row fixture.
        let bytes = UInt64(2 * 2 * MemoryLayout<Double>.stride + 2 * MemoryLayout<UniqueArray<Double>>.stride
            + MemoryLayout<any Sendable>.stride + MemoryLayout<UInt64>.stride + MemoryLayout<Int>.stride
            + 2 * MemoryLayout<UInt>.stride)
        for refusal in [Refusal.capacity, .cancelled, .unexpected] {
            let resources = Resources(), observer = Observer(resources: resources)
            resources.arm(bytes: bytes, refusal: refusal)
            let result = try await run(resources: resources, calls: Calls(), observer: observer)
            #expect(result.iterations == 1 && result.residualBits == 0.5.bitPattern)
            let value = observer.snapshot
            #expect(value.state == .available && value.stateBytes > 0 && value.physicalBytes == 0)
            #expect(value.previous == [0, 0] && value.physicalPrevious.isEmpty)
            switch refusal {
            case .capacity: #expect(value.physical == .capacity && value.secondary == nil)
            case .cancelled: #expect(value.physical == .cancelled && value.secondary == nil)
            case .unexpected:
                #expect(value.physical == .unexpectedFailure)
                guard case SPICENativeExecutionError.resource(let error)? = value.secondary else { Issue.record("Lost physical secondary"); continue }
                #expect((error as? InjectedFailure) === resources.unexpected)
            case .none: Issue.record("Invalid refusal fixture")
            }
            #expect(resources.live == 0 && resources.temporary == 0)
            resources.arm(bytes: 0, refusal: .none)
            let fresh = Observer(resources: resources)
            _ = try await run(resources: resources, calls: Calls(), observer: fresh)
            #expect(fresh.snapshot.physical == .available && resources.live == 0 && resources.temporary == 0)
        }
    }
}
