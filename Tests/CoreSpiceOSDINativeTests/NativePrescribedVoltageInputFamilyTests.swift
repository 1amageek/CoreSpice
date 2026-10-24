@testable import CoreSpice
import CoreSpiceDevices
import CoreSpiceEvent
import Foundation
import Testing

@Suite("Nonempty finite-slab prescribed input families", .timeLimit(.minutes(1)))
struct NativePrescribedVoltageInputFamilyTests {
    let fixture = NativePrescribedVoltageFlowTests()
    let family = NativePrescribedVoltageInputFamily.allPhaseLinearTransitions(riseDuration: 2...3, fallDuration: 4...5)

    func request(family: NativePrescribedVoltageInputFamily?, initial: ClosedRange<Double> = 0...1,
        normalized: ClosedRange<Double> = 0...1, derivative: ClosedRange<Double> = -1...1,
        zero: Double = 0, one: Double = 1, origin: Double = 0, scale: Double = 2,
        deviceIndex: Int = 0, duration: Double = 0.125) throws -> NativePrescribedVoltageFlowRequest {
        .init(originalLower: try [-1.0, -4, -4, -10].map { try .init(high: $0) },
            originalUpper: try [2.0, 4, 4, 10].map { try .init(high: $0) },
            startTime: try .init(high: 0.25, low: 0x1p-60), duration: try .init(high: duration),
            sources: [.init(deviceIndex: deviceIndex, zeroVoltage: zero, oneVoltage: one,
                timeOrigin: origin, timeScale: scale, initialNormalized: initial, normalized: normalized,
                normalizedDerivativePerSecond: derivative, family: family)],
            algebraicRows: [1], dynamicInitialCoordinates: [try fixture.e(0.49, 0.51)],
            initial: try fixture.proposal([fixture.e(0.4, 0.6), fixture.e(-0.25, 1.25)], initial: true),
            chargeBox: [try fixture.e(0, 2)],
            window: try fixture.proposal([fixture.e(-0.5, 1.5), fixture.e(-0.5, 1.5)], initial: false))
    }

    @Test func allPhasesIncludeBothRailsRampsPlateausAndNonemptyWitness() async throws {
        let resources = NativePrescribedVoltageFlowTests.Resources()
        do {
            let owner = try fixture.fixture(resources: resources, isolated: true)
            do {
                let flow = try await fixture.flow(owner, request(family: family))
                #expect(flow.hasAdmittedSourceFamilies)
                flow.withScope { scope in
                    let admission = scope.sources[0].familyAdmission
                    #expect(admission?.witness == .constantZero)
                    #expect(admission?.initialNormalized == (0...1) && admission?.normalized == (0...1))
                    #expect(admission?.family == family && admission?.maximumExternalCorners == 6)
                    #expect(admission?.fact.positiveNode == fixture.p && admission?.fact.negativeNode == .ground)
                    #expect(admission?.source.zeroVoltage == 0 && admission?.source.oneVoltage == 1)
                    #expect(admission?.startTime == scope.startTime && admission?.duration == scope.duration)
                    if let derivative = admission?.normalizedDerivativePerSecond {
                        #expect(derivative.lowerBound <= -0.25 && derivative.upperBound >= 0.5)
                        #expect(derivative.lowerBound >= (-0.25).nextDown.nextDown)
                        #expect(derivative.upperBound <= 0.5.nextUp.nextUp)
                    } else { Issue.record("Missing admitted derivative hull") }
                    #expect(scope.sources[0].internalNormalizedSlope.lowerBound <= -2)
                    #expect(scope.sources[0].internalNormalizedSlope.upperBound >= 2)
                }
                fixture.contains(try flow.coordinate(at: 0), 0)
                fixture.contains(try flow.coordinate(at: 0), 1)
            } catch { try owner.close(); throw error }
            try owner.close()
        }
        #expect(resources.live == 0 && resources.temporary == 0)
    }

    @Test func impossibleValueDerivativeProjectionCannotGainFamilyAuthority() async throws {
        let owner = try fixture.fixture(isolated: true)
        do {
            let conditional = try await fixture.flow(owner, request(family: nil, initial: 0.5...0.5,
                normalized: 0.5...0.5, derivative: 1...1))
            #expect(!conditional.hasAdmittedSourceFamilies)
            do {
                _ = try await fixture.flow(owner, request(family: family, initial: 0.5...0.5,
                    normalized: 0.5...0.5, derivative: 1...1))
                Issue.record("Impossible projected family was admitted")
            } catch NativePrescribedVoltageFlowFailure.invalidInput {}
            do {
                _ = try await fixture.flow(owner, request(family: family, derivative: 0...0.5))
                Issue.record("Falling histories or plateaus were omitted")
            } catch NativePrescribedVoltageFlowFailure.invalidInput {}
        } catch { try owner.close(); throw error }
        try owner.close()
    }

    @Test func exactClockKeepsRootRelativeLawWhileItsHullRemainsConservative() async throws {
        let clock = NativePrescribedVoltageInputFamily.rootRelativeClock(riseStart: -0.0, riseDuration: 2,
            highDuration: 0, fallDuration: 4, lowDuration: 8)
        let owner = try fixture.fixture(isolated: true)
        do {
            let flow = try await fixture.flow(owner, request(family: clock, origin: 0.125))
            flow.withScope { scope in
                let admission = scope.sources[0].familyAdmission
                #expect(admission?.witness == .exactRootRelativeClock)
                #expect(admission?.family == clock && admission?.source.timeOrigin == 0.125)
                #expect(admission?.normalized == (0...1))
            }
            let encoded = try JSONEncoder().encode(clock)
            let decoded = try JSONDecoder().decode(NativePrescribedVoltageInputFamily.self, from: encoded)
            #expect(decoded != .rootRelativeClock(riseStart: 0.0, riseDuration: 2,
                highDuration: 0, fallDuration: 4, lowDuration: 8))
            if case .rootRelativeClock(let root, _, _, _, _) = decoded { #expect(root.bitPattern == (-0.0).bitPattern) }
            else { Issue.record("Clock descriptor changed kind") }
        } catch { try owner.close(); throw error }
        try owner.close()
    }

    @Test func invalidDurationsOverflowSourceMismatchQuotaAndCancellationRefund() async throws {
        let resources = NativePrescribedVoltageFlowTests.Resources()
        do {
            let owner = try fixture.fixture(resources: resources, isolated: true)
            let baseline = resources.live + resources.temporary
            for invalid in [NativePrescribedVoltageInputFamily.allPhaseLinearTransitions(riseDuration: 0...2, fallDuration: 4...5),
                .rootRelativeClock(riseStart: 0, riseDuration: 2, highDuration: -1, fallDuration: 4, lowDuration: 8)] {
                do { _ = try await fixture.flow(owner, request(family: invalid)); Issue.record("Invalid source family admitted") }
                catch NativePrescribedVoltageFlowFailure.invalidInput {}
                #expect(resources.live + resources.temporary == baseline)
            }
            do { _ = try await fixture.flow(owner, request(family: family, deviceIndex: 1)); Issue.record("Non-source binding admitted") }
            catch NativePrescribedVoltageFlowFailure.invalidInput {}
            for value in [try request(family: .allPhaseLinearTransitions(riseDuration: 0x1p-1000...0x1p-1000,
                    fallDuration: 0x1p-1000...0x1p-1000), derivative: -1e302...1e302),
                try request(family: family, duration: 1024)] {
                do { _ = try await fixture.flow(owner, value); Issue.record("Corner count overflow/ceiling ignored") }
                catch NativePrescribedVoltageFlowFailure.capacityExceeded {}
                #expect(resources.live + resources.temporary == baseline)
            }
            await #expect(throws: (any Error).self) {
                try await fixture.flow(owner, request(family: .rootRelativeClock(riseStart: 0,
                    riseDuration: .greatestFiniteMagnitude, highDuration: .greatestFiniteMagnitude,
                    fallDuration: .greatestFiniteMagnitude, lowDuration: 0)))
            }
            let token = CancellationToken(); token.cancel()
            await #expect(throws: NativePrescribedVoltageFlowFailure.self) {
                try await fixture.flow(owner, request(family: family), cancellation: token)
            }
            resources.arm(deny: true)
            await #expect(throws: (any Error).self) { try await fixture.flow(owner, request(family: family)) }
            resources.arm()
            #expect(resources.live + resources.temporary == baseline)
            resources.arm(work: 0)
            await #expect(throws: (any Error).self) { try await fixture.flow(owner, request(family: family)) }
            resources.arm()
            #expect(resources.live + resources.temporary == baseline)
            try owner.close()
        }
        #expect(resources.live == 0 && resources.temporary == 0)
    }

    @Test func durableDescriptorFreshReplayAndTamperEvidenceRetainActualIdentity() async throws {
        let resources = NativePrescribedVoltageFlowTests.Resources()
        do {
            let owner = try fixture.fixture(resources: resources, isolated: true)
            var retained: NativePrescribedVoltageInputFamilyAdmission?
            let saved: NativePrescribedVoltageFlowInspection
            do {
                let flow = try await fixture.flow(owner, request(family: family))
                flow.withScope { retained = $0.sources[0].familyAdmission }
                saved = try flow.inspection(maximumRetainedBytes: 1_048_576, cancellation: .init())
                #expect(saved.values.sources[0].familyWitness == "constant-zero")
                #expect(saved.values.sources[0].familyCornerBound == 6)
            }
            try owner.close()
            let decoded = try JSONDecoder().decode(NativePrescribedVoltageFlowInspection.self, from: JSONEncoder().encode(saved))
            let fresh = try fixture.fixture(resources: resources, isolated: true)
            do {
                let replay = try await fixture.flow(fresh, decoded.values.request.request(maximumDimension: 16, maximumNonzeros: 128))
                #expect(replay.hasAdmittedSourceFamilies)
                #expect(try replay.inspection(maximumRetainedBytes: 1_048_576, cancellation: .init()) == saved)
                for changed in [try request(family: family, origin: 0.5), try request(family: family, scale: 3),
                    try request(family: family, one: 0.75),
                    try request(family: .allPhaseLinearTransitions(riseDuration: 2...4, fallDuration: 4...5))] {
                    #expect(NativePrescribedVoltageFlowStoredRequest(changed) != saved.values.request)
                }
                let unknown = Data("{\"kind\":\"unknown-family\",\"scalarBits\":[]}".utf8)
                #expect(throws: DecodingError.self) { try JSONDecoder().decode(NativePrescribedVoltageInputFamily.self, from: unknown) }
            } catch { try fresh.close(); throw error }
            try fresh.close()
            #expect(retained?.fact.instance.name == "Vp")
            retained = nil
        }
        #expect(resources.live == 0 && resources.temporary == 0)
    }
}
