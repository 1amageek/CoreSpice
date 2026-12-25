import CoreSpiceAnalysis
import CoreSpiceCompile
import CoreSpiceDevices
import CoreSpiceEvent
import CoreSpiceIR
import CoreSpiceParsedIR
import Foundation
import Synchronization
import Testing
@testable import CoreSpice

@Suite("Multi-slab prescribed-voltage continuation", .timeLimit(.minutes(1)))
struct NativePrescribedVoltageContinuationTests {
    typealias E = CompensatedEnclosure
    enum Refusal: Error, Equatable { case work, storage }

    final class Resources: SPICESourceResourceAccounting {
        struct State { var live: UInt64 = 0; var temporary: UInt64 = 0; var work: UInt64 = 0; var deny = false }
        private let state = Mutex(State())
        var live: UInt64 { state.withLock { $0.live } }
        var temporary: UInt64 { state.withLock { $0.temporary } }
        func arm(deny: Bool = false) { state.withLock { $0.deny = deny } }
        func checkCancellation() throws { if Task.isCancelled { throw CancellationError() } }
        func charge(_ kind: SPICESourceWorkKind, units: UInt64) throws {
            try checkCancellation()
            try state.withLock { s in
                let (next, overflow) = s.work.addingReportingOverflow(units)
                guard !overflow, next <= 8_000_000_000 else { throw Refusal.work }
                s.work = next
            }
        }
        func chargeHashedBytes(_ byteCount: UInt64) throws { try charge(.retainedElements, units: byteCount) }
        func reserveStorage(kind: SPICESourceStorageKind, byteCount: UInt64) throws -> SPICESourceStorageReservation {
            try checkCancellation()
            try state.withLock { s in
                let current = kind == .liveOwnedBytes ? s.live : s.temporary
                guard !s.deny, byteCount <= 536_870_912 - current else { throw Refusal.storage }
                if kind == .liveOwnedBytes { s.live += byteCount } else { s.temporary += byteCount }
            }
            return .init(kind: kind, byteCount: byteCount) { [self] in
                state.withLock { s in
                    if kind == .liveOwnedBytes { s.live -= byteCount } else { s.temporary -= byteCount }
                }
            }
        }
    }

    let p = Node(id: 1), d = Node(id: 2), x = Node(id: 3), branch = Branch(id: 0)

    func e(_ lo: Double, _ hi: Double) throws -> E {
        try .init(center: .init(high: lo / 2 + hi / 2), radius: (hi - lo) / 2)
    }

    func proposal(_ coordinates: [E], initial: Bool) throws -> NativePrescribedVoltageFlowRootProposal {
        .init(
            coordinates: coordinates,
            center: try [.init(high: 0.5), .init(high: 1)],
            inverse: try .init(dimension: 2, rowPointers: [0, 1, 2], columnIndices: [0, 1]),
            inverseValues: initial ? [1, 4] : [0.5, 4]
        )
    }

    func source(
        initial: ClosedRange<Double> = 0.5...0.5,
        window: ClosedRange<Double> = 0.5...0.5,
        slope: ClosedRange<Double> = 0...0
    ) -> NativePrescribedVoltageFlowSource {
        .init(
            deviceIndex: 0, zeroVoltage: 0, oneVoltage: 2, timeOrigin: 0, timeScale: 2,
            initialNormalized: initial, normalized: window, normalizedDerivativePerSecond: slope
        )
    }

    func request(
        startTime: Double,
        duration: Double = 0.015625,
        initialCoords: [E]? = nil,
        windowCoords: [E]? = nil,
        charge: ClosedRange<Double> = 0.75...1.25,
        source input: NativePrescribedVoltageFlowSource? = nil
    ) throws -> NativePrescribedVoltageFlowRequest {
        let initZ = try initialCoords ?? [e(0.4, 0.6), e(0.8, 1.2)]
        let winZ = try windowCoords ?? [e(0.3, 0.7), e(0.8, 1.2)]
        return .init(
            originalLower: try [0.0, -4, -4, -10].map { try .init(high: $0) },
            originalUpper: try [2.0, 4, 4, 10].map { try .init(high: $0) },
            startTime: try .init(high: startTime),
            duration: try .init(high: duration),
            sources: [input ?? source()],
            algebraicRows: [1],
            dynamicInitialCoordinates: [try e(0.49, 0.51)],
            initial: try proposal(initZ, initial: true),
            chargeBox: [try e(charge.lowerBound, charge.upperBound)],
            window: try proposal(winZ, initial: false)
        )
    }

    func flowLimits() -> NativePrescribedVoltageFlowLimits {
        let c = NativePrescribedVoltageFlowLimits.Capacity(maximumRetainedBytes: 2_097_152, maximumWorkspaceBytes: 2_097_152)
        return .init(
            maximumNativeTerms: 128, maximumTriplets: 128, maximumPreconditionerNonzeros: 128,
            maximumIntegerBits: 4096, precisionBits: 192,
            values: c, reduction: c, chart: c, exact: c, root: c, evolution: c,
            result: .init(maximumRetainedBytes: 1_048_576, maximumWorkspaceBytes: 1_048_576)
        )
    }

    func continuationLimits() -> NativePrescribedVoltageContinuationLimits {
        .init(maximumSlabs: 8, maximumRetainedBytes: 1_048_576, maximumWorkspaceBytes: 1_048_576)
    }

    func fixture(resources: Resources = .init()) throws -> PreparedNativeCircuit {
        let instances: [Instance] = [
            .init(name: "Vp", typeName: "vsource", nodes: [p, .ground], parameters: ["v": .real(0)], ownedBranches: [branch]),
            .init(name: "Cd", typeName: "capacitor", nodes: [d, .ground], parameters: ["c": .real(2)]),
            .init(name: "Rx", typeName: "resistor", nodes: [x, p], parameters: ["r": .real(4)]),
            .init(name: "Rd", typeName: "resistor", nodes: [d, p], parameters: ["r": .real(2)])
        ]
        let ir = CircuitIR(nodes: [.ground, p, d, x], branches: [branch], instances: instances)
        let native = SPICENativeExecutionLimits(maximumDeviceCount: 16, maximumMatrixDimension: 16, maximumAllocationBytes: 268_435_456)
        let numerical = TransientExecutionLimits(
            maximumAcceptedSteps: 10, maximumSolveAttempts: 10, maximumNewtonIterations: 10,
            maximumSavedScalars: 100, maximumMatrixDimension: 16, maximumWorkUnits: 1_000_000, maximumBreakpoints: 10
        )
        let preparer: any NativeConstitutiveCircuitPreparing = NativeCircuitPreparer()
        return try preparer.prepareNativeConstitutive(
            ir: ir, registry: .standard(), operatingConditions: .init(temperatureKelvin: 300.15),
            limits: native, numericalLimits: numerical, resources: resources, cancellation: .init()
        )
    }

    @Test("Two-slab analytical RC continuation succeeds and refunds temporary storage")
    func twoSlabContinuationSucceeds() async throws {
        let resources = Resources()
        let owner = try fixture(resources: resources)
        let slab0 = try await owner.certifyPrescribedVoltageFlow(
            request: try request(startTime: 0.25, duration: 0.015625),
            capture: nil, range: nil, limits: flowLimits(), cancellation: .init()
        )
        let slab1 = try await owner.certifyPrescribedVoltageFlow(
            request: try request(
                startTime: 0.265625, duration: 0.015625,
                initialCoords: [e(0.3, 0.7), e(0.8, 1.2)],
                windowCoords: [e(0.2, 0.8), e(0.8, 1.2)],
                charge: 0.55...1.45
            ),
            capture: nil, range: nil, limits: flowLimits(), cancellation: .init()
        )

        let tempBefore = resources.temporary
        let chain = try owner.certifyPrescribedVoltageContinuation(
            slabs: [slab0, slab1],
            limits: continuationLimits(),
            cancellation: .init()
        )
        #expect(chain.slabCount == 2)
        #expect(chain.dimension == slab0.dimension)
        #expect(chain.chargeCoordinateCount == 1)
        #expect(chain.selectedSourceCount == 1)
        #expect(resources.temporary == tempBefore)
        _ = try chain.finalEndpointCharge(at: 0)
    }

    @Test("Time gap between slabs is refused")
    func timeGapRefused() async throws {
        let owner = try fixture()
        let slab0 = try await owner.certifyPrescribedVoltageFlow(
            request: try request(startTime: 0.25, duration: 0.015625),
            capture: nil, range: nil, limits: flowLimits(), cancellation: .init()
        )
        let slab1 = try await owner.certifyPrescribedVoltageFlow(
            request: try request(startTime: 0.5, duration: 0.015625),
            capture: nil, range: nil, limits: flowLimits(), cancellation: .init()
        )

        #expect(throws: NativePrescribedVoltageContinuationFailure.self) {
            _ = try owner.certifyPrescribedVoltageContinuation(
                slabs: [slab0, slab1],
                limits: continuationLimits(),
                cancellation: .init()
            )
        }
    }

    @Test("Whole-coordinate escape outside next initial root box is refused")
    func coordinateOutsideNextInitialRefused() async throws {
        let owner = try fixture()
        let slab0 = try await owner.certifyPrescribedVoltageFlow(
            request: try request(startTime: 0.25, duration: 0.015625, windowCoords: [e(0.3, 0.7), e(0.8, 1.2)], charge: 0.75...1.25),
            capture: nil, range: nil, limits: flowLimits(), cancellation: .init()
        )
        let slab1 = try await owner.certifyPrescribedVoltageFlow(
            request: try request(startTime: 0.265625, duration: 0.015625, initialCoords: [e(0.4, 0.6), e(0.8, 1.2)]),
            capture: nil, range: nil, limits: flowLimits(), cancellation: .init()
        )

        #expect(throws: NativePrescribedVoltageContinuationFailure.self) {
            _ = try owner.certifyPrescribedVoltageContinuation(
                slabs: [slab0, slab1],
                limits: continuationLimits(),
                cancellation: .init()
            )
        }
    }

    @Test("Cancellation before continuation refuses without publishing")
    func cancellationRefused() async throws {
        let owner = try fixture()
        let slab0 = try await owner.certifyPrescribedVoltageFlow(
            request: try request(startTime: 0.25, duration: 0.015625),
            capture: nil, range: nil, limits: flowLimits(), cancellation: .init()
        )
        let token = CancellationToken()
        token.cancel()
        #expect(throws: NativePrescribedVoltageContinuationFailure.self) {
            _ = try owner.certifyPrescribedVoltageContinuation(
                slabs: [slab0],
                limits: continuationLimits(),
                cancellation: token
            )
        }
    }

    private func pair(_ owner: borrowing PreparedNativeCircuit,
        startLow: Double = 0, durationLow: Double = 0, next: CompensatedValue,
        first: NativePrescribedVoltageInputFamily, second: NativePrescribedVoltageInputFamily?
    ) async throws -> [NativePrescribedVoltageFlow] {
        var result: [NativePrescribedVoltageFlow] = []
        for i in 0...1 {
            let y = try e(-0.5, 1.5)
            let u = NativePrescribedVoltageFlowSource(deviceIndex: 0, zeroVoltage: 0, oneVoltage: 1,
                timeOrigin: 0, timeScale: 2, initialNormalized: 0...1, normalized: 0...1,
                normalizedDerivativePerSecond: -2...2, family: i == 0 ? first : second)
            let r = try request(startTime: 0.25, initialCoords: [i == 0 ? e(0.4,0.6) : e(0.3,0.7), y],
                windowCoords: [i == 0 ? e(0.3,0.7) : e(0.2,0.8), y],
                charge: i == 0 ? 0.75...1.25 : 0.55...1.45, source: u)
            let actual = try NativePrescribedVoltageFlowRequest(
                originalLower: [-1.0,-4,-4,-10].map { try .init(high: $0) }, originalUpper: r.originalUpper,
                startTime: i == 0 ? .init(high: 0.25, low: startLow) : next,
                duration: i == 0 ? .init(high: 0.015625, low: durationLow) : r.duration,
                sources: r.sources, algebraicRows: r.algebraicRows, dynamicInitialCoordinates: r.dynamicInitialCoordinates,
                initial: r.initial, chargeBox: r.chargeBox, window: r.window)
            result.append(try await owner.certifyPrescribedVoltageFlow(request: actual, capture: nil,
                range: nil, limits: flowLimits(), cancellation: .init()))
        }
        return result
    }

    private func clock(_ origin: Double) -> NativePrescribedVoltageInputFamily {
        .rootRelativeClock(riseStart: origin, riseDuration: 1, highDuration: 1, fallDuration: 1, lowDuration: 1)
    }

    @Test func exactBoundaryAndCommonHistory() async throws {
        let resources = Resources()
        let owner = try fixture(resources: resources)
        let t = 17.0 / 64
        for (next, changed) in [(t.nextUp, false), (t.nextDown, false), (t, true)] {
            let slabs = try await pair(owner, startLow: changed ? 0 : 0x1p-60, durationLow: changed ? 0 : 0x1p-120,
                next: .init(high: next), first: clock(0), second: clock(changed ? 2 : 0))
            let live = resources.live, temporary = resources.temporary
            do {
                _ = try owner.certifyPrescribedVoltageContinuation(slabs: slabs, requireAdmittedSourceFamilies: true,
                    limits: continuationLimits(), cancellation: .init())
                Issue.record("Accepted a disconnected source or time at \(next)")
            } catch NativePrescribedVoltageContinuationFailure.uncertified(let reason) {
                #expect(reason == (changed ? .sourceHistoryMismatch(slabIndex: 0, sourceIndex: 0)
                    : .timeGapOrMismatch(slabIndex: 0)))
            }
            #expect(resources.live == live && resources.temporary == temporary)
        }
        let good = try await pair(owner, startLow: 0x1p-60, durationLow: 0x1p-62,
            next: .init(high: t, low: 0x1.4p-60), first: clock(0), second: clock(0))
        let chain = try owner.certifyPrescribedVoltageContinuation(slabs: good, requireAdmittedSourceFamilies: true,
            limits: continuationLimits(), cancellation: .init())
        #expect(chain.hasAdmittedSourceFamilies)
        try owner.close()
    }

    @Test func rampStateAndConditionalBoundaries() async throws {
        let resources = Resources()
        let owner = try fixture(resources: resources)
        let t = try CompensatedValue(high: 17.0/64)
        let family = NativePrescribedVoltageInputFamily.allPhaseLinearTransitions(riseDuration: 1...2, fallDuration: 1...2)
        let slabs = try await pair(owner, next: t, first: family, second: family)
        let chain = try owner.certifyPrescribedVoltageContinuation(slabs: slabs,
            requireAdmittedSourceFamilies: true, limits: continuationLimits(), cancellation: .init())
        func join(_ a: NativePrescribedVoltagePhase, _ b: NativePrescribedVoltagePhase) throws -> Bool {
            try chain.admitsPhaseJoin(afterSlab: 0, sourceIndex: 0, from: a, to: b)
        }
        let up = NativePrescribedVoltagePhase.ramp(rising: true, start: .zero, duration: 1)
        #expect(try join(up, up))
        #expect(try !join(up, .plateau(high: false)))
        #expect(try !join(up, .ramp(rising: true, start: .zero, duration: 2)))
        #expect(try !join(up, .ramp(rising: true, start: t.negated(), duration: 2)))
        #expect(try join(.constant(0.25), .constant(0.25)))
        #expect(try !join(.constant(0.25), .constant(0.5)))
        let end = NativePrescribedVoltagePhase.ramp(rising: true, start: try .init(high: -47.0/64), duration: 1)
        #expect(try join(end, .plateau(high: true)))
        #expect(try join(end, .ramp(rising: false, start: t, duration: 1)))
        #expect(try !join(end, .ramp(rising: false, start: t, duration: 3)))
        let mixed = try await pair(owner, next: t, first: family, second: nil)
        for required in [false,true] {
            do {
                _ = try owner.certifyPrescribedVoltageContinuation(slabs: mixed, requireAdmittedSourceFamilies: required,
                    limits: continuationLimits(), cancellation: .init())
                Issue.record("Lost an admitted family during a join")
            } catch NativePrescribedVoltageContinuationFailure.uncertified(let reason) {
                #expect(reason == (required ? .missingAdmittedSourceFamilies(slabIndex: 1) :
                    .sourceHistoryMismatch(slabIndex: 0, sourceIndex: 0)))
            }
        }
        let live = resources.live, temp = resources.temporary
        resources.arm(deny: true)
        do {
            _ = try owner.certifyPrescribedVoltageContinuation(slabs: slabs, limits: continuationLimits(), cancellation: .init())
            Issue.record("Rejected storage was used")
        } catch NativePrescribedVoltageContinuationFailure.resourceFailure(let cause) {
            #expect(cause as? Refusal == .storage)
        }
        #expect(resources.live == live && resources.temporary == temp)
        resources.arm()
        try owner.close()
    }

    @Test func residualIncludesEveryBinaryDigitAndCannotOverflow() throws {
        let v = try CompensatedValue(high: .greatestFiniteMagnitude)
        let u = try CompensatedValue(high: .leastNonzeroMagnitude)
        let next = try CompensatedValue(high: v.high, low: u.high)
        let compare = NativePrescribedVoltageTime.compare
        #expect(compare(v, v, v) > 0)
        #expect(compare(v.negated(), v.negated(), v) < 0)
        #expect(compare(v, u, next) == 0)
        #expect(compare(v, u, v) > 0)
        #expect(compare(v.negated(), u.negated(), v.negated()) < 0)
        #expect(compare(next, v.negated(), u) == 0)
        #expect(compare(try .init(high: 0x1p-12), u, try .init(high: 0x1p-12)) > 0)
    }
}
