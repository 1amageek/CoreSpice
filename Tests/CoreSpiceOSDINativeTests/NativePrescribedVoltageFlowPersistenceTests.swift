import CoreSpice
import CoreSpiceDevices
import CoreSpiceEvent
import Foundation
import Testing

@Suite("Conditional flow durable values retain their actual admission", .timeLimit(.minutes(1)))
struct NativePrescribedVoltageFlowPersistenceTests {
    @Test func exactBitsRoundtripWithoutRestoringAuthorityAndFinalReleaseRefunds() async throws {
        let fixture = NativePrescribedVoltageFlowTests(), resources = NativePrescribedVoltageFlowTests.Resources()
        do {
            let owner = try fixture.fixture(resources: resources)
            do {
                let request = try fixture.request()
                let flow = try await fixture.flow(owner, request)
                let before = resources.live
                var escaped: NativePrescribedVoltageFlowInspection.Values?
                do {
                    let stored = try flow.inspection(maximumRetainedBytes: 1_048_576, cancellation: .init())
                    #expect(resources.live > before)
                    let read = try JSONDecoder().decode(NativePrescribedVoltageFlowInspection.self, from: JSONEncoder().encode(stored))
                    #expect(read == stored && read.values.status == "conditional")
                    escaped = stored.values
                    #expect(read.values.request == NativePrescribedVoltageFlowStoredRequest(request))
                    #expect(read.values.initialReducedLower.count == 2 && read.values.contexts.count == 9)
                    #expect(read.values.axisKinds == ["nodeVoltage", "nodeVoltage", "nodeVoltage", "branchCurrent"])
                    #expect(read.values.sources[0].branchRow == 3)
                }
                #expect(resources.live > before)
                withExtendedLifetime(escaped) {}
                escaped = nil
                #expect(resources.live == before)
                let cancellation = CancellationToken(); cancellation.cancel()
                #expect(throws: (any Error).self) {
                    try flow.inspection(maximumRetainedBytes: 1_048_576, cancellation: cancellation)
                }
                #expect(throws: (any Error).self) {
                    try flow.inspection(maximumRetainedBytes: 1, cancellation: .init())
                }
                #expect(resources.live == before)
                _ = try flow.inspection(maximumRetainedBytes: 1_048_576, cancellation: .init())
            } catch { try owner.close(); throw error }
            try owner.close()
        }
        #expect(resources.live == 0 && resources.temporary == 0)
    }
    @Test func allProposalComponentsSurviveDurableRequestConversion() throws {
        let fixture = NativePrescribedVoltageFlowTests(), proposal = try fixture.request()
        let stored = NativePrescribedVoltageFlowStoredRequest(proposal)
        let read = try JSONDecoder().decode(NativePrescribedVoltageFlowStoredRequest.self, from: JSONEncoder().encode(stored))
        let actual = try read.request(maximumDimension: 4, maximumNonzeros: 128)
        #expect(NativePrescribedVoltageFlowStoredRequest(actual) == stored)
        #expect(actual.startTime.low.bitPattern == proposal.startTime.low.bitPattern)
        #expect(throws: (any Error).self) { try read.request(maximumDimension: 1, maximumNonzeros: 128) }
        #expect(throws: (any Error).self) { try read.request(maximumDimension: 4, maximumNonzeros: 1) }
    }
}
