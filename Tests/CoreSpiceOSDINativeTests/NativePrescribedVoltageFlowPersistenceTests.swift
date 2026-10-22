@testable import CoreSpice
import CoreSpiceDevices
import CoreSpiceEvent
import CoreSpiceIR
import CoreSpiceOSDI
import OSDIContracts
import OSDIRuntime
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
    @Test func actualEffectiveModelFactsSurviveColdFlowInspectionAndAdmission() async throws {
        let fixture = try NativeGlobalChargeOSDIFixture(), base = NativePrescribedVoltageFlowTests()
        let resources = NativePrescribedVoltageFlowTests.Resources()
        do {
            let parameters: [OSDISimulationParameter] = try [
                .init(name: "tnom", value: .real(-0.0)),
                .init(name: "mode", value: .string("e\u{301}/\"\n"))]
            let runtime = try SPICEOSDIRuntimeInputs(provider: fixture.provider,
                loadLimits: .init(maximumDescriptors: 4, maximumMetadataBytes: 1_048_576, maximumStorageBytes: 1_048_576),
                evaluationLimits: .init(maximumWorkspaceBytes: 1_048_576, maximumDiagnosticCount: 256,
                    maximumDiagnosticBytes: 65_536, maximumStringBytes: 65_536), maximumInstanceCount: 1,
                maximumAdapterBytes: 16_777_216,
                tolerances: .init(temperatureAbsoluteKelvin: 1e-6, thermalResidualAbsoluteWatts: 1e-12),
                simulationParameters: parameters)
            let factory = OSDINativePrecisionSessionPreparer(stagingParentDirectory: fixture.directory)
            // The snapshot selection is nil: the actual receipt must inherit runtime setup facts.
            let snapshot = NativeConstitutivePreparationInputs(preparer: factory,
                semanticProfile: fixture.snapshot.semanticProfile, options: fixture.snapshot.options)
            let instances: [Instance] = try [
                .init(name: "Vp", typeName: "vsource", nodes: [base.p, .ground], parameters: ["v": .real(0)], ownedBranches: [base.branch]),
                fixture.instance("NQ", nodes: [base.d, .ground], capacitance: 2),
                .init(name: "Rx", typeName: "resistor", nodes: [base.x, base.p], parameters: ["r": .real(4)]),
                .init(name: "Rd", typeName: "resistor", nodes: [base.d, base.p], parameters: ["r": .real(2)])]
            let owner = try await NativeCircuitPreparer().prepare(
                ir: .init(nodes: [.ground, base.p, base.d, base.x], branches: [base.branch], instances: instances),
                registry: .standard(), operatingConditions: .init(temperatureKelvin: 300.15), limits: fixture.nativeLimits,
                numericalLimits: fixture.numerical, resources: resources, osdi: runtime, constitutive: snapshot, cancellation: .init())
            do {
                let original = fixture.capture
                let capture = OSDIConstitutiveCaptureInputs(preparer: factory, worker: original.worker,
                    source: original.source, numericProfile: original.numericProfile, options: original.options,
                    coverLimits: original.coverLimits, limits: original.limits)
                let range = OSDISmoothRangeCaptureInputs(preparer: factory, worker: original.worker,
                    source: original.source, numericProfile: original.numericProfile, options: original.options)
                let flow = try await owner.certifyPrescribedVoltageFlow(request: base.request(), capture: capture,
                    range: range, limits: base.limits(), cancellation: .init())
                flow.withScope { scope in
                    #expect(scope.models.count == 1)
                    #expect(scope.models[0].preparation.receipt.simulationParameters.count == 2)
                }
                let before = resources.live
                do {
                    let stored = try flow.inspection(maximumRetainedBytes: 1_048_576, cancellation: .init())
                    // The public limit bounds logical payload bytes; accountant totals also include lease metadata.
                    let admitted = try #require(stored.values.storage).byteCount
                    #expect(resources.live - before >= admitted)
                    let model = try #require(stored.values.models.first)
                    #expect(model.simulationParameters.count == 2)
                    #expect(model.simulationParameters[0].nameUTF8 == Array("tnom".utf8))
                    #expect(model.simulationParameters[0].kind == .real)
                    #expect(model.simulationParameters[0].realValueBits == (-0.0).bitPattern)
                    #expect(model.simulationParameters[1].kind == .string)
                    #expect(model.simulationParameters[1].stringValueUTF8 == Array("e\u{301}/\"\n".utf8))
                    let bytes = try JSONEncoder().encode(stored)
                    let cold = try JSONDecoder().decode(NativePrescribedVoltageFlowInspection.self, from: bytes)
                    #expect(cold == stored)
                    do {
                        _ = try flow.inspection(maximumRetainedBytes: Int(admitted) - 1, cancellation: .init())
                        Issue.record("Model fact materialization exceeded admission")
                    } catch NativePrescribedVoltageFlowFailure.capacityExceeded {}
                    var object = try #require(JSONSerialization.jsonObject(with: bytes) as? [String: Any])
                    var models = try #require(object["models"] as? [[String: Any]])
                    var facts = try #require(models[0]["simulationParameters"] as? [[String: Any]])
                    facts[0]["realValueBits"] = UInt64(0)
                    models[0]["simulationParameters"] = facts; object["models"] = models
                    let changed = try JSONDecoder().decode(NativePrescribedVoltageFlowInspection.self,
                        from: JSONSerialization.data(withJSONObject: object))
                    #expect(changed != stored)
                    models[0].removeValue(forKey: "simulationParameters"); object["models"] = models
                    let legacy = try JSONDecoder().decode(NativePrescribedVoltageFlowInspection.self,
                        from: JSONSerialization.data(withJSONObject: object))
                    #expect(legacy.values.models[0].simulationParameters.isEmpty && legacy != stored)
                    models[0]["simulationParameters"] = NSNull(); object["models"] = models
                    #expect(throws: DecodingError.self) {
                        try JSONDecoder().decode(NativePrescribedVoltageFlowInspection.self,
                            from: JSONSerialization.data(withJSONObject: object))
                    }
                }
                #expect(resources.live == before)
            } catch { try owner.close(); throw error }
            try owner.close()
        } catch { try await fixture.close(); throw error }
        #expect(resources.live == 0 && resources.temporary == 0)
        try await fixture.close()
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
