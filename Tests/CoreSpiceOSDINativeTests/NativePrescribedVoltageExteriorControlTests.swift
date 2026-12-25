import CoreSpiceAnalysis
import CoreSpiceDevices
import CoreSpiceEvent
import CoreSpiceIR
import CoreSpiceParsedIR
import Synchronization
import Testing
@testable import CoreSpice

@Suite("Exterior proof accounting and cancellation", .timeLimit(.minutes(2)))
struct NativePrescribedVoltageExteriorControlTests {
    private typealias Failure = NativePrescribedVoltageExteriorExclusionFailure
    private typealias Result = NativePrescribedVoltageExteriorExclusion
    private let helpers = NativePrescribedVoltageInitialCoverTests()
    private let flow = NativePrescribedVoltageFlowTests()

    private func limits(axes: Int = 16, retained: Int = 1_048_576,
        workspace: Int = 1_048_576) -> NativePrescribedVoltageExteriorExclusionLimits {
        .init(maximumAxes: axes, maximumRetainedBytes: retained, maximumWorkspaceBytes: workspace)
    }

    private func prepare(_ resources: Resources, cancellation: CancellationToken = .init()) throws -> PreparedNativeCircuit {
        let ir = CircuitIR(nodes: [.ground, flow.p, flow.d, flow.x], branches: [flow.branch], instances: [
            helpers.voltage("Vp", positive: flow.p, negative: .ground, branch: flow.branch),
            .init(name: "Cd", typeName: "capacitor", nodes: [flow.d, .ground], parameters: ["c": .real(2)]),
            .init(name: "Rx", typeName: "resistor", nodes: [flow.x, flow.p], parameters: ["r": .real(4)]),
            .init(name: "Rd", typeName: "resistor", nodes: [flow.d, flow.p], parameters: ["r": .real(2)])])
        return try NativeCircuitPreparer().prepareNativeConstitutive(ir: ir, registry: .standard(),
            operatingConditions: .init(temperatureKelvin: 300.15),
            limits: .init(maximumDeviceCount: 16, maximumMatrixDimension: 16, maximumAllocationBytes: 268_435_456),
            numericalLimits: .init(maximumAcceptedSteps: 10, maximumSolveAttempts: 10,
                maximumNewtonIterations: 10, maximumSavedScalars: 100, maximumMatrixDimension: 16,
                maximumWorkUnits: 1_000_000, maximumBreakpoints: 10),
            resources: resources, cancellation: cancellation)
    }

    private func structure(_ owner: borrowing PreparedNativeCircuit) async throws -> NativePrescribedVoltageInitialStructure {
        let values = try await helpers.slab(owner)
        return try await helpers.plane(owner, values)
    }

    private func check(_ owner: borrowing PreparedNativeCircuit, _ structure: NativePrescribedVoltageInitialStructure,
        limits ceiling: NativePrescribedVoltageExteriorExclusionLimits? = nil,
        method: Result.Method = .boundedHistory, cancellation: CancellationToken = .init()) throws -> Result {
        let lower = try [-3.0, -3].map { try CompensatedValue(high: $0) }
        let upper = try [3.0, 3].map { try CompensatedValue(high: $0) }
        return try owner.checkPrescribedVoltageExteriorExclusion(structure: structure,
            reducedLower: lower, reducedUpper: upper, method: method,
            limits: ceiling ?? limits(), cancellation: cancellation)
    }

    private func expectRefund(_ resources: Resources, live: UInt64, temporary: UInt64,
        sourceLocation: Testing.SourceLocation = #_sourceLocation) {
        #expect(resources.base.live == live, sourceLocation: sourceLocation)
        #expect(resources.base.temporary == temporary, sourceLocation: sourceLocation)
    }

    @Test func actualOwnerAndControlledPreparationRemainRequired() async throws {
        let resources = Resources()
        do {
            let owner = try prepare(resources), other = try prepare(Resources())
            let ordinary = try flow.fixture(controlled: false)
            let s = try await structure(owner)
            let live = resources.base.live, temporary = resources.base.temporary
            do { _ = try check(other, s); Issue.record("Foreign preparation acquired exterior authority") }
            catch Failure.wrongOwner {}
            do { _ = try check(ordinary, s); Issue.record("Ordinary preparation acquired a new execution control") }
            catch Failure.missingControlledPreparation {}
            expectRefund(resources, live: live, temporary: temporary)
            do { #expect(try check(owner, s).status == .uniformlyEnclosed) }
            expectRefund(resources, live: live, temporary: temporary)
            try ordinary.close()
            try other.close()
            try owner.close()
        }
        expectRefund(resources, live: 0, temporary: 0)
    }

    @Test func localCapacityAndOriginalAccountantRefusalsRefundEveryTicket() async throws {
        let resources = Resources()
        do {
            let owner = try prepare(resources), s = try await structure(owner)
            let live = resources.base.live, temporary = resources.base.temporary
            for ceiling in [limits(axes: 1), limits(retained: 1), limits(workspace: 1)] {
                do { _ = try check(owner, s, limits: ceiling); Issue.record("Exterior capacity limit ignored") }
                catch Failure.capacityExceeded {}
                expectRefund(resources, live: live, temporary: temporary)
            }
            resources.base.arm(deny: true)
            do { _ = try check(owner, s); Issue.record("Original storage refusal was hidden") }
            catch Failure.resourceFailure(let cause) {
                guard case NativePrescribedVoltageFlowTests.Refusal.storage = cause else { throw cause }
            }
            resources.base.arm()
            expectRefund(resources, live: live, temporary: temporary)
            let before = resources.base.work
            do { #expect(try check(owner, s).status == .uniformlyEnclosed) }
            let cost = resources.base.work - before
            try #require(cost > 0)
            try resources.base.charge(.retainedElements, units: 17)
            let charged = resources.base.work
            resources.base.arm(work: cost - 1)
            do { _ = try check(owner, s); Issue.record("Exterior proof reset cumulative work") }
            catch Failure.resourceFailure(let cause) {
                guard case NativePrescribedVoltageFlowTests.Refusal.work = cause else { throw cause }
            }
            #expect(resources.base.work >= charged)
            resources.base.arm()
            expectRefund(resources, live: live, temporary: temporary)
            do { #expect(try check(owner, s).status == .uniformlyEnclosed) }
            expectRefund(resources, live: live, temporary: temporary)
            try owner.close()
        }
        expectRefund(resources, live: 0, temporary: 0)
    }

    @Test func onlyFinalResultReleaseRefundsRetainedStorageAndTemporaryStorageNeverEscapes() async throws {
        let resources = Resources()
        do {
            let owner = try prepare(resources), s = try await structure(owner)
            let live = resources.base.live, temporary = resources.base.temporary
            resources.disarm()
            var result: Result? = try check(owner, s)
            var copy = result
            result = nil
            #expect(resources.base.live > live && resources.base.temporary == temporary)
            #expect(resources.events.temporaryReservations > 0 && resources.events.retainedReservations > 0)
            try owner.close()
            #expect(try #require(copy).status == .uniformlyEnclosed)
            copy = nil
            expectRefund(resources, live: live, temporary: temporary)
        }
        expectRefund(resources, live: 0, temporary: 0)
    }

    @Test(arguments: [false, true])
    func alreadyCancelledOriginalAndAdditionalTokensPreventAccounting(original: Bool) async throws {
        let resources = Resources(), preparationToken = CancellationToken(), callToken = CancellationToken()
        do {
            let owner = try prepare(resources, cancellation: preparationToken), s = try await structure(owner)
            let live = resources.base.live, temporary = resources.base.temporary
            resources.disarm()
            if original { preparationToken.cancel() } else { callToken.cancel() }
            do { _ = try check(owner, s, cancellation: callToken); Issue.record("Cancelled exterior proof was published") }
            catch Failure.cancelled {}
            #expect(resources.events.callbacks == 0)
            expectRefund(resources, live: live, temporary: temporary)
            try owner.close()
        }
        expectRefund(resources, live: 0, temporary: 0)
    }

    @Test(arguments: [false, true])
    func everyAccountingCallbackStopsBothIndependentCancellationPaths(original: Bool) async throws {
        let count = try await callbackCount()
        for callback in 1...count {
            let resources = Resources(), preparationToken = CancellationToken(), callToken = CancellationToken()
            do {
                let owner = try prepare(resources, cancellation: preparationToken), s = try await structure(owner)
                let live = resources.base.live, temporary = resources.base.temporary
                resources.arm(original ? preparationToken : callToken, atCallback: callback)
                do { _ = try check(owner, s, cancellation: callToken); Issue.record("Callback cancellation published an exterior proof") }
                catch Failure.cancelled {}
                #expect(preparationToken.isCancelled == original && callToken.isCancelled != original)
                assertStopped(resources.events, at: callback)
                expectRefund(resources, live: live, temporary: temporary)
                resources.disarm()
                if !original {
                    do { #expect(try check(owner, s).status == .uniformlyEnclosed) }
                    expectRefund(resources, live: live, temporary: temporary)
                }
                try owner.close()
            }
            expectRefund(resources, live: 0, temporary: 0)
        }
    }

    @Test(arguments: [false, true])
    func everyCallbackFailureKeepsItsCauseWhenItAlsoCancelsEitherToken(original: Bool) async throws {
        let count = try await callbackCount()
        for callback in 1...count {
            let resources = Resources(), preparationToken = CancellationToken(), callToken = CancellationToken()
            do {
                let owner = try prepare(resources, cancellation: preparationToken), s = try await structure(owner)
                let live = resources.base.live, temporary = resources.base.temporary
                resources.arm(original ? preparationToken : callToken, atCallback: callback, fail: true)
                do { _ = try check(owner, s, cancellation: callToken); Issue.record("Failed callback published an exterior proof") }
                catch Failure.resourceFailure(let cause) {
                    guard case Resources.CallbackFailure.injected = cause else { throw cause }
                }
                #expect(preparationToken.isCancelled == original && callToken.isCancelled != original)
                assertStopped(resources.events, at: callback)
                expectRefund(resources, live: live, temporary: temporary)
                resources.disarm()
                if !original {
                    do { #expect(try check(owner, s).status == .uniformlyEnclosed) }
                    expectRefund(resources, live: live, temporary: temporary)
                }
                try owner.close()
            }
            expectRefund(resources, live: 0, temporary: 0)
        }
    }

    @Test func nestedReductionHonorsCancellationAtEveryAccountingBoundary() async throws {
        let resources = Resources()
        let owner = try prepare(resources), s = try await structure(owner)
        let live = resources.base.live, temporary = resources.base.temporary
        let method = Result.Method.rowDominance(dynamicInitialCoordinates: [try helpers.scalar(0.25)])
        resources.disarm()
        do { #expect(try check(owner, s, method: method).status == .conditionallyExcluded) }
        let events = resources.events
        try #require(events.temporaryReservations >= 3 && events.callbacks > 0)
        for callback in 1...events.callbacks {
            let token = CancellationToken()
            resources.arm(token, atCallback: callback)
            do {
                _ = try check(owner, s, method: method, cancellation: token)
                Issue.record("Cancelled row test published a result")
            } catch Failure.cancelled {}
            assertStopped(resources.events, at: callback)
            expectRefund(resources, live: live, temporary: temporary)
        }
        resources.disarm()
        let root = try await helpers.certify(owner, s.values)
        do { #expect(try check(owner, s, method: .affine(root)).status == .conditionallyExcluded) }
        try owner.close()
    }

    @Test func cancelledTaskRefusesPublicationWithoutCancellingThePreparation() async throws {
        let resources = Resources()
        let owner = try prepare(resources), s = try await structure(owner)
        resources.disarm()
        let stopped = await Task {
            withUnsafeCurrentTask { task in task?.cancel() }
            do {
                _ = try check(owner, s)
                return false
            } catch Failure.cancelled { return true }
            catch { Issue.record(error); return false }
        }.value
        #expect(stopped && resources.events.callbacks == 0)
        #expect(try check(owner, s).status == .uniformlyEnclosed)
        try owner.close()
    }

    private func callbackCount() async throws -> Int {
        let resources = Resources()
        let owner = try prepare(resources), s = try await structure(owner)
        resources.disarm()
        do { #expect(try check(owner, s).status == .uniformlyEnclosed) }
        let count = resources.events.callbacks
        try #require(count > 0)
        try owner.close()
        return count
    }

    private func assertStopped(_ events: Resources.Events, at callback: Int,
        sourceLocation: Testing.SourceLocation = #_sourceLocation) {
        #expect(events.callbacks == callback, sourceLocation: sourceLocation)
        #expect(events.callbacksAfterCancellation == 0, sourceLocation: sourceLocation)
        #expect(events.reservationsAfterCancellation == 0, sourceLocation: sourceLocation)
        #expect(events.workAfterCancellation == 0, sourceLocation: sourceLocation)
    }

    private final class Resources: SPICESourceResourceAccounting {
        enum CallbackFailure: Error { case injected }
        struct Events {
            var callbacks = 0
            var callbacksAfterCancellation = 0
            var reservationsAfterCancellation = 0
            var workAfterCancellation: UInt64 = 0
            var temporaryReservations = 0
            var retainedReservations = 0
        }
        private struct State {
            var token: CancellationToken?
            var atCallback: Int?
            var fail = false
            var cancelled = false
            var events = Events()
        }
        let base = NativePrescribedVoltageFlowTests.Resources()
        private let state = Mutex(State())
        var events: Events { state.withLock { $0.events } }

        func arm(_ token: CancellationToken, atCallback: Int, fail: Bool = false) {
            state.withLock { $0 = State(token: token, atCallback: atCallback, fail: fail) }
        }
        func disarm() { state.withLock { $0 = State() } }
        func checkCancellation() throws {
            try base.checkCancellation()
            try didCallback()
        }
        func charge(_ kind: SPICESourceWorkKind, units: UInt64) throws {
            try base.charge(kind, units: units)
            try didCallback(work: units)
        }
        func chargeHashedBytes(_ byteCount: UInt64) throws { try charge(.retainedElements, units: byteCount) }
        func reserveStorage(kind: SPICESourceStorageKind, byteCount: UInt64) throws -> SPICESourceStorageReservation {
            let reservation = try base.reserveStorage(kind: kind, byteCount: byteCount)
            try didCallback(reservation: kind)
            return reservation
        }
        private func didCallback(work: UInt64 = 0, reservation: SPICESourceStorageKind? = nil) throws {
            let action = state.withLock { value -> (token: CancellationToken?, fail: Bool) in
                value.events.callbacks += 1
                if value.cancelled {
                    value.events.callbacksAfterCancellation += 1
                    value.events.workAfterCancellation += work
                    if reservation != nil { value.events.reservationsAfterCancellation += 1 }
                }
                if let reservation {
                    if reservation == .liveOwnedBytes { value.events.retainedReservations += 1 }
                    else { value.events.temporaryReservations += 1 }
                }
                guard let token = value.token, value.atCallback == value.events.callbacks else { return (nil, false) }
                value.token = nil
                value.cancelled = true
                return (token, value.fail)
            }
            action.token?.cancel()
            if action.fail { throw CallbackFailure.injected }
        }
    }
}
