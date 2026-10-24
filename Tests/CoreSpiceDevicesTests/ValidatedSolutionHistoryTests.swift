import Testing
import Synchronization
import CoreSpiceDevices
import CoreSpiceIR

@Suite(.timeLimit(.minutes(1)))
struct ValidatedSolutionHistoryTests {
    private let node = Node(id: 1)
    private let other = Node(id: 2)

    private func layout(_ control: ValidationControl) throws -> ValidatedSolutionLayout {
        try .validate(variableMap: [.nodeVoltage(node): 0], dimension: 1, control: control)
    }

    @Test
    func layoutRejectsNonDenseDuplicateGroundAndInvalidDimensions() throws {
        let control = ValidationControl()
        #expect(throws: SolutionStateAccessError.invalidLayoutDimension(-1)) {
            _ = try ValidatedSolutionLayout.validate(variableMap: [:], dimension: -1, control: control)
        }
        #expect(throws: SolutionStateAccessError.layoutVariableCountMismatch(expected: 2, actual: 1)) {
            _ = try ValidatedSolutionLayout.validate(variableMap: [.nodeVoltage(node): 0], dimension: 2, control: control)
        }
        #expect(throws: SolutionStateAccessError.duplicateLayoutIndex(0)) {
            _ = try ValidatedSolutionLayout.validate(variableMap: [.nodeVoltage(node): 0, .nodeVoltage(other): 0],
                dimension: 2, control: control)
        }
        #expect(throws: SolutionStateAccessError.valueIndexOutOfBounds(index: 1, count: 1)) {
            _ = try ValidatedSolutionLayout.validate(variableMap: [.nodeVoltage(node): 1], dimension: 1, control: control)
        }
        #expect(throws: SolutionStateAccessError.groundVariableInLayout) {
            _ = try ValidatedSolutionLayout.validate(variableMap: [.nodeVoltage(.ground): 0], dimension: 1, control: control)
        }
        #expect(control.snapshot.liveBytes == 0)
    }

    @Test
    func publicationRejectsAllMalformedRepresentations() throws {
        let control = ValidationControl()
        let layout = try layout(control)
        let retained = control.snapshot.liveBytes
        #expect(throws: SolutionStateAccessError.frameDimensionMismatch(expected: 1, actual: 0)) {
            _ = try layout.validateFrame(high: [], low: nil, control: control)
        }
        #expect(throws: NumericalStateError.lowComponentCountMismatch(expected: 1, actual: 0)) {
            _ = try layout.validateFrame(high: [1], low: [], control: control)
        }
        for high in [Double.nan, .infinity, -.infinity] {
            #expect(throws: NumericalStateError.nonFiniteComponent) {
                _ = try layout.validateFrame(high: [high], low: nil, control: control)
            }
        }
        for low in [Double.nan, .infinity, -.infinity] {
            #expect(throws: NumericalStateError.nonFiniteComponent) {
                _ = try layout.validateFrame(high: [0.5], low: [low], control: control)
            }
        }
        #expect(throws: NumericalStateError.nonNormalizedPair) {
            _ = try layout.validateFrame(high: [0.5], low: [1], control: control)
        }
        #expect(control.snapshot.liveBytes == retained)
    }

    @Test
    func exactPairsSurvivePreviousAndTwoPreviousSnapshots() throws {
        let control = ValidationControl()
        let layout = try layout(control)
        let first = try layout.validateFrame(high: [0.5], low: [0x1p-57], control: control)
        let second = try layout.validateFrame(high: [0.5], low: [0x1p-56], control: control)
        let third = try layout.validateFrame(high: [0.5], low: [0x1.8p-56], control: control)
        let state = try SolutionState(current: third, previous: second, twoPrevious: first)
        let previous = try state.checkedPreviousSnapshot()
        let twoPrevious = try previous.checkedPreviousSnapshot()
        #expect(try state.checkedCompensatedValue(at: 0).low == 0x1.8p-56)
        #expect(try previous.checkedCompensatedValue(at: 0).low == 0x1p-56)
        #expect(try twoPrevious.checkedCompensatedValue(at: 0).low == 0x1p-57)
        #expect(try previous.checkedCompensatedValue(at: 0)
            .subtracting(twoPrevious.checkedCompensatedValue(at: 0)) == CompensatedValue(high: 0x1p-57))
        #expect(try state.checkedCompensatedVoltage(at: .ground) == .zero)
        let noLow = try layout.validateFrame(high: [0.5], low: nil, control: control)
        #expect(!noLow.hasLowComponents)
        #expect(try SolutionState(current: noLow).checkedCompensatedValue(at: 0).low == 0)
    }

    @Test
    func separateAndSwappedLayoutsCannotBeComposedOrReadAsBoundIdentity() throws {
        let control = ValidationControl()
        let first = try layout(control)
        let equalButSeparate = try layout(control)
        let a = try first.validateFrame(high: [1], low: nil, control: control)
        let b = try equalButSeparate.validateFrame(high: [1], low: nil, control: control)
        #expect(throws: SolutionStateAccessError.incompatibleValidatedLayout) {
            _ = try SolutionState(current: a, previous: b)
        }
        #expect(throws: SolutionStateAccessError.missingPreviousValidatedHistory) {
            _ = try SolutionState(current: a, twoPrevious: a)
        }
        let swapped = try ValidatedSolutionLayout.validate(
            variableMap: [.nodeVoltage(node): 1, .nodeVoltage(other): 0], dimension: 2, control: control)
        let state = try SolutionState(current: swapped.validateFrame(high: [1, 1], low: nil, control: control))
        #expect(throws: SolutionStateAccessError.variableIndexMismatch(expected: 0, actual: 1)) {
            _ = try state.checkedBoundCompensatedValue(at: 0, for: .nodeVoltage(node))
        }
    }

    @Test
    func callerMutationDetachesAndThrowingBorrowRetainsOwner() throws {
        let control = ValidationControl()
        var source = [0.5]
        var low = [0x1p-56]
        let frame: ValidatedSolutionFrame
        do {
            let temporaryLayout = try layout(control)
            frame = try temporaryLayout.validateFrame(high: source, low: low, control: control)
        }
        source[0] = 2
        low[0] = 0
        #expect(frame.withHighValues { $0[0] } == 0.5)
        #expect(frame.withLowValues { $0?[0] } == 0x1p-56)
        #expect(throws: ValidationFailure.borrow) {
            try frame.withHighValues { values in
                #expect(values[0] == 0.5)
                throw ValidationFailure.borrow
            }
        }
        #expect(try SolutionState(current: frame).checkedCompensatedValue(at: 0).low == 0x1p-56)
    }

    @Test
    func repeatedReadsPerformNoValidationWorkOrReservation() throws {
        let control = ValidationControl()
        let dimension = 1_025
        let map: [MNAVariable: Int] = Dictionary(uniqueKeysWithValues:
            (0..<dimension).map { (.nodeVoltage(Node(id: $0 + 1)), $0) })
        let layout = try ValidatedSolutionLayout.validate(variableMap: map, dimension: dimension, control: control)
        let first = try layout.validateFrame(high: [Double](repeating: 0.5, count: dimension), low: nil, control: control)
        let second = try layout.validateFrame(high: [Double](repeating: 1, count: dimension), low: nil, control: control)
        let state = try SolutionState(current: second, previous: first)
        let baseline = control.snapshot
        #expect(baseline.work == dimension * 3)
        for index in 0..<10_000 {
            let previous = try state.checkedPreviousSnapshot()
            try previous.validateCompensatedComponents()
            #expect(try previous.checkedCompensatedValue(at: index % dimension).high == 0.5)
        }
        #expect(control.snapshot.work == baseline.work)
        #expect(control.snapshot.checkpoints == baseline.checkpoints)
        #expect(control.snapshot.reservations == baseline.reservations)
    }

    @Test
    func capacityWorkAndFinalCheckpointFailuresReleaseUnpublishedStorage() throws {
        let control = ValidationControl()
        let layout = try layout(control)
        let baseline = control.snapshot.liveBytes
        control.configure(maximumBytes: baseline)
        #expect(throws: ValidationFailure.storage) {
            _ = try layout.validateFrame(high: [1], low: nil, control: control)
        }
        #expect(control.snapshot.liveBytes == baseline)
        control.configure(maximumBytes: .max, maximumWork: control.snapshot.work)
        #expect(throws: ValidationFailure.work) {
            _ = try layout.validateFrame(high: [1], low: nil, control: control)
        }
        #expect(control.snapshot.liveBytes == baseline)
        // retaining checks twice, frame checks once, then one charged batch and final check.
        control.configure(maximumWork: .max, cancelAtCheckpoint: control.snapshot.checkpoints + 5)
        #expect(throws: ValidationFailure.cancelled) {
            _ = try layout.validateFrame(high: [1], low: nil, control: control)
        }
        #expect(control.snapshot.liveBytes == baseline)
    }

    @Test
    func ownedPublicationChargesBackingOnceAndFinalReferenceReleasesLeases() throws {
        let control = ValidationControl()
        do {
            let layout = try layout(control)
            let owned = try NumericalStateOwnedVector.retaining(high: [0.5], low: [0x1p-56], control: control)
            let baseline = control.snapshot
            let frame = try layout.validateFrame(owned: owned, control: control)
            #expect(control.snapshot.reservations == baseline.reservations + 1)
            let state = try SolutionState(current: frame, previous: frame, twoPrevious: frame)
            #expect(try state.checkedPreviousSnapshot().checkedCompensatedValue(at: 0).low == 0x1p-56)
            #expect(control.snapshot.reservations == baseline.reservations + 1)
        }
        #expect(control.snapshot.liveBytes == 0)
        #expect(control.snapshot.releases == control.snapshot.reservations)
    }

    @Test
    func ownedRetentionAdmitsActualSpareCapacityAndRefusalPublishesNothing() throws {
        var high = [Double](repeating: 0.5, count: 1_025)
        var low = [Double](repeating: 0, count: high.count)
        high.reserveCapacity(high.count + 1)
        low.reserveCapacity(low.count + 17)
        let capacityBytes = (high.capacity + low.capacity) * MemoryLayout<Double>.stride
        let control = ValidationControl()
        control.configure(maximumBytes: capacityBytes - 1)
        #expect(throws: ValidationFailure.storage) {
            _ = try NumericalStateOwnedVector.retaining(high: high, low: low, control: control)
        }
        #expect(control.snapshot.liveBytes == 0)
        #expect(control.snapshot.reservations == 0)
        control.configure(maximumBytes: .max)
        do {
            let owned = try NumericalStateOwnedVector.retaining(high: high, low: low, control: control)
            #expect(control.snapshot.liveBytes >= capacityBytes)
            #expect(owned.withHighValues { $0.count } == high.count)
            #expect(owned.withLowValues { $0?[0] } == 0)
        }
        #expect(control.snapshot.liveBytes == 0)
        #expect(control.snapshot.reservations == control.snapshot.releases)
    }

    @Test
    func failedCandidateLeavesRetainedAcceptedFrameUnchanged() throws {
        let control = ValidationControl()
        let layout = try layout(control)
        let accepted = try layout.validateFrame(high: [0.5], low: [0x1p-56], control: control)
        let state = try SolutionState(current: accepted)
        let baseline = control.snapshot.liveBytes
        #expect(throws: NumericalStateError.nonNormalizedPair) {
            _ = try layout.validateFrame(high: [0.5], low: [1], control: control)
        }
        #expect(control.snapshot.liveBytes == baseline)
        #expect(try state.checkedCompensatedValue(at: 0).low == 0x1p-56)
        #expect(throws: DeviceBindingError.self) { _ = try state.checkedPreviousSnapshot() }
        let raw = SolutionState(variables: [1], previousVariables: [.infinity],
            variableMap: [.nodeVoltage(node): 0])
        #expect(throws: DeviceBindingError.self) { _ = try raw.checkedPreviousSnapshot() }
        #expect(throws: NumericalStateError.missingHighHistory) {
            try SolutionState(variables: [1], variableMap: [.nodeVoltage(node): 0],
                previousVariableLowComponents: [0]).validateCompensatedComponents()
        }
    }
}

private enum ValidationFailure: Error, Equatable { case storage, work, cancelled, borrow }

private final class ValidationControl: NumericalStateValidationControlling {
    struct State: Sendable {
        var liveBytes = 0
        var work = 0
        var checkpoints = 0
        var reservations = 0
        var releases = 0
        var maximumBytes = Int.max
        var maximumWork = Int.max
        var cancelAtCheckpoint: Int?
    }

    private let state = Mutex(State())
    var snapshot: State { state.withLock { $0 } }

    func configure(maximumBytes: Int? = nil, maximumWork: Int? = nil, cancelAtCheckpoint: Int? = nil) {
        state.withLock {
            if let maximumBytes { $0.maximumBytes = maximumBytes }
            if let maximumWork { $0.maximumWork = maximumWork }
            $0.cancelAtCheckpoint = cancelAtCheckpoint
        }
    }

    func checkpoint(workUnits: Int) throws {
        try state.withLock {
            $0.checkpoints += 1
            if $0.cancelAtCheckpoint == $0.checkpoints { throw ValidationFailure.cancelled }
            guard workUnits <= $0.maximumWork - $0.work else { throw ValidationFailure.work }
            $0.work += workUnits
        }
    }

    func reserveStorage(byteCount: Int) throws -> any Sendable {
        try state.withLock {
            guard byteCount <= $0.maximumBytes - $0.liveBytes else { throw ValidationFailure.storage }
            $0.liveBytes += byteCount
            $0.reservations += 1
        }
        return Lease(owner: self, byteCount: byteCount)
    }

    private func release(byteCount: Int) {
        state.withLock { $0.liveBytes -= byteCount; $0.releases += 1 }
    }

    private final class Lease: Sendable {
        let owner: ValidationControl
        let byteCount: Int
        init(owner: ValidationControl, byteCount: Int) { self.owner = owner; self.byteCount = byteCount }
        deinit { owner.release(byteCount: byteCount) }
    }
}
