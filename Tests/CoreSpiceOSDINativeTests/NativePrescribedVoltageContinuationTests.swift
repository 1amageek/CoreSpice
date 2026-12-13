import CoreSpiceAnalysis
import CoreSpiceCompile
import CoreSpiceDevices
import CoreSpiceEvent
import CoreSpiceIR
import CoreSpiceParsedIR
import Foundation
import Synchronization
import Testing
import CoreSpice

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
}
