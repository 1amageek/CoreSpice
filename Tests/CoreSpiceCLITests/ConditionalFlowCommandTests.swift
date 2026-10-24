import CoreSpice
import CoreSpiceCompile
import CoreSpiceDevices
import CoreSpiceEvent
@testable import CoreSpiceCLICore
import Foundation
import Testing

@Suite("Conditional flow actual SPICE save and fresh replay", .timeLimit(.minutes(1)))
struct ConditionalFlowCommandTests {
    private func request(duration: Double = 0.125, inspectionBytes: Int = 1_048_576,
                         recordBytes: UInt64 = 1_048_576,
                         family: NativePrescribedVoltageInputFamily? = nil) throws -> CoreSpiceCLIConditionalFlowRequest {
        typealias E = CompensatedEnclosure
        func e(_ lo: Double, _ hi: Double) throws -> E {
            try .init(center: .init(high: lo / 2 + hi / 2), radius: (hi - lo) / 2)
        }
        func root(_ coordinates: [E], initial: Bool) throws -> NativePrescribedVoltageFlowRootProposal {
            .init(coordinates: coordinates, center: try [.init(high: 0.5), .init(high: 1)],
                inverse: try .init(dimension: 2, rowPointers: [0, 1, 2], columnIndices: [0, 1]),
                inverseValues: initial ? [1, 4] : [0.5, 4])
        }
        let value = try NativePrescribedVoltageFlowRequest(
            originalLower: [family == nil ? 0.0 : -1.0, -4, -4, -10].map { try .init(high: $0) },
            originalUpper: [2.0, 4, 4, 10].map { try .init(high: $0) },
            startTime: .init(high: 0.25, low: 0x1p-60), duration: .init(high: duration),
            sources: [.init(deviceIndex: 0, zeroVoltage: 0, oneVoltage: family == nil ? 2 : 1, timeOrigin: 0, timeScale: 2,
                initialNormalized: family == nil ? 0.5...0.5 : 0...1, normalized: family == nil ? 0.5...0.5 : 0...1,
                normalizedDerivativePerSecond: family == nil ? 0...0 : -1...1, family: family)],
            algebraicRows: [1], dynamicInitialCoordinates: [e(0.49, 0.51)],
            initial: root([e(0.4, 0.6), family == nil ? e(0.8, 1.2) : e(-0.25, 1.25)], initial: true), chargeBox: [e(0, 2)],
            window: root([e(-0.5, 1.5), family == nil ? e(0.5, 1.5) : e(-0.5, 1.5)], initial: false))
        let c = NativePrescribedVoltageFlowLimits.Capacity(maximumRetainedBytes: 2_097_152, maximumWorkspaceBytes: 2_097_152)
        return .init(schemaVersion: 1, request: .init(value),
            limits: .init(maximumNativeTerms: 128, maximumTriplets: 128, maximumPreconditionerNonzeros: 128,
                maximumIntegerBits: 4096, precisionBits: 192, values: c, reduction: c, chart: c, exact: c, root: c, evolution: c, result: c),
            maximumInspectionBytes: inspectionBytes, maximumRecordBytes: recordBytes, osdi: nil)
    }
    private func directory() throws -> URL {
        let result = FileManager.default.temporaryDirectory.appendingPathComponent("conditional-flow-" + UUID().uuidString)
        try FileManager.default.createDirectory(at: result, withIntermediateDirectories: true)
        return result
    }
    private func clean(_ directory: URL) {
        do { try FileManager.default.removeItem(at: directory) }
        catch { Issue.record("Conditional flow fixture cleanup failed: \(error)") }
    }
    private func inputs(_ directory: URL, request: CoreSpiceCLIConditionalFlowRequest) throws -> [String] {
        let deck = directory.appendingPathComponent("input.cir"), json = directory.appendingPathComponent("request.json")
        try "conditional RC\nVp p 0 0\nCd d 0 2\nRx x p 4\nRd d p 2\n.tran 0.01 1\n.end\n".write(to: deck, atomically: true, encoding: .utf8)
        try JSONEncoder().encode(request).write(to: json)
        return [deck.path, "--request", json.path]
    }
    private func contents(_ path: URL) throws -> CoreSpiceCLIConditionalFlowRecord {
        try JSONDecoder().decode(CoreSpiceCLIConditionalFlowRecord.self, from: Data(contentsOf: path))
    }
    @Test func actualKernelSavesExactBitsAndFreshReplayMatches() async throws {
        let dir = try directory(); defer { clean(dir) }
        let proposal = try request(), args = try inputs(dir, request: proposal)
        let saved = dir.appendingPathComponent("first.json"), replayed = dir.appendingPathComponent("replayed.json")
        let actual = try await CoreSpiceConditionalFlowCommand(arguments: args + ["--output", saved.path]).execute()
        let stored = try contents(saved)
        #expect(actual == stored && stored.status == "conditional")
        #expect(stored.inspection.values.request == proposal.request)
        #expect(stored.inspection.values.request.startTime.lowBits == (0x1p-60 as Double).bitPattern)
        #expect(stored.inspection.values.sources.first?.positiveNode == 1)
        #expect(stored.inspection.values.endpointCharge.count == 1)
        let endpoint = try stored.inspection.values.endpointCharge[0].value()
        let analytic = 2 + (1 - 2) * exp(-0.125 / 4)
        #expect(endpoint.center.bounds.lower - endpoint.radius <= analytic)
        #expect(analytic <= endpoint.center.bounds.upper + endpoint.radius)
        let repeated = try await CoreSpiceConditionalFlowCommand(arguments: args + ["--output", replayed.path, "--replay", saved.path]).execute()
        let reloaded = try contents(replayed)
        #expect(repeated == stored && reloaded == stored)
    }
    @Test func admittedAllPhaseSourceFamilySurvivesCLISaveAndFreshReplay() async throws {
        let dir = try directory(); defer { clean(dir) }
        let family = NativePrescribedVoltageInputFamily.allPhaseLinearTransitions(riseDuration: 2...3, fallDuration: 4...5)
        let proposal = try request(family: family), args = try inputs(dir, request: proposal)
        let saved = dir.appendingPathComponent("family.json"), replayed = dir.appendingPathComponent("family-replayed.json")
        let first = try await CoreSpiceConditionalFlowCommand(arguments: args + ["--output", saved.path]).execute()
        #expect(first.status == "conditional")
        #expect(first.inspection.values.sources[0].familyWitness == "constant-zero")
        #expect(first.inspection.values.sources[0].familyCornerBound == 6)
        #expect(first.inspection.values.request.sources[0].family == family)
        let repeated = try await CoreSpiceConditionalFlowCommand(arguments: args + ["--output", replayed.path, "--replay", saved.path]).execute()
        let reloaded = try contents(replayed)
        #expect(repeated == first && reloaded == first)
        var input = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(proposal)) as? [String: Any])
        var value = try #require(input["request"] as? [String: Any])
        var sources = try #require(value["sources"] as? [[String: Any]])
        sources[0]["family"] = ["kind": "unknown-family", "scalarBits": []] as [String: Any]
        value["sources"] = sources; input["request"] = value
        try JSONSerialization.data(withJSONObject: input).write(to: URL(fileURLWithPath: args[2]))
        let denied = dir.appendingPathComponent("denied.json")
        await #expect(throws: (any Error).self) {
            try await CoreSpiceConditionalFlowCommand(arguments: args + ["--output", denied.path]).execute()
        }
        #expect(!FileManager.default.fileExists(atPath: denied.path))
    }
    @Test func clockSignedZeroDescriptorTamperingRefusesAtBothReplayComparisons() async throws {
        let dir = try directory(); defer { clean(dir) }
        let family = NativePrescribedVoltageInputFamily.rootRelativeClock(riseStart: -0.0, riseDuration: 2,
            highDuration: 0, fallDuration: 4, lowDuration: 8)
        let args = try inputs(dir, request: request(family: family))
        let saved = dir.appendingPathComponent("clock.json")
        _ = try await CoreSpiceConditionalFlowCommand(arguments: args + ["--output", saved.path]).execute()
        for key in ["request", "inspection"] {
            var object = try #require(JSONSerialization.jsonObject(with: Data(contentsOf: saved)) as? [String: Any])
            var parent = try #require(object[key] as? [String: Any])
            var proposal = try #require(parent["request"] as? [String: Any])
            var sources = try #require(proposal["sources"] as? [[String: Any]])
            var descriptor = try #require(sources[0]["family"] as? [String: Any])
            var bits = try #require(descriptor["scalarBits"] as? [UInt64]); bits[0] = 0
            descriptor["scalarBits"] = bits; sources[0]["family"] = descriptor
            proposal["sources"] = sources; parent["request"] = proposal; object[key] = parent
            let forged = dir.appendingPathComponent("forged-\(key).json"), denied = dir.appendingPathComponent("denied-\(key).json")
            try JSONSerialization.data(withJSONObject: object).write(to: forged)
            let expected = key == "request" ? CoreSpiceCLIConditionalFlowFailure.replayIdentityMismatch : .replayInspectionMismatch
            await #expect(throws: expected) {
                try await CoreSpiceConditionalFlowCommand(arguments: args + ["--output", denied.path, "--replay", forged.path]).execute()
            }
            #expect(!FileManager.default.fileExists(atPath: denied.path))
        }
    }
    @Test func forgedOutputAndChangedSourceRefuseWithoutPublication() async throws {
        let dir = try directory(); defer { clean(dir) }
        let args = try inputs(dir, request: request())
        let saved = dir.appendingPathComponent("first.json"), forged = dir.appendingPathComponent("forged.json")
        _ = try await CoreSpiceConditionalFlowCommand(arguments: args + ["--output", saved.path]).execute()
        var json = try #require(JSONSerialization.jsonObject(with: Data(contentsOf: saved)) as? [String: Any])
        var inspection = try #require(json["inspection"] as? [String: Any])
        inspection["contractionUpperBoundBits"] = UInt64(0); json["inspection"] = inspection
        try JSONSerialization.data(withJSONObject: json).write(to: forged)
        let denied = dir.appendingPathComponent("denied.json")
        await #expect(throws: CoreSpiceCLIConditionalFlowFailure.replayInspectionMismatch) {
            try await CoreSpiceConditionalFlowCommand(arguments: args + ["--output", denied.path, "--replay", forged.path]).execute()
        }
        #expect(!FileManager.default.fileExists(atPath: denied.path))
        try "changed RC\nVp p 0 0\nCd d 0 2\nRx x p 4\nRd d p 3\n.tran 0.01 1\n.end\n".write(toFile: args[0], atomically: true, encoding: .utf8)
        await #expect(throws: CoreSpiceCLIConditionalFlowFailure.replayIdentityMismatch) {
            try await CoreSpiceConditionalFlowCommand(arguments: args + ["--output", denied.path, "--replay", saved.path]).execute()
        }
        #expect(!FileManager.default.fileExists(atPath: denied.path))
    }
    @Test func finiteInspectionSerializationAndNoncontractiveRefusalsLeaveNoOutput() async throws {
        for proposal in [try request(inspectionBytes: 1), try request(recordBytes: 1), try request(duration: 1)] {
            let dir = try directory(); defer { clean(dir) }
            let args = try inputs(dir, request: proposal), output = dir.appendingPathComponent("output.json")
            await #expect(throws: (any Error).self) {
                try await CoreSpiceConditionalFlowCommand(arguments: args + ["--output", output.path]).execute()
            }
            #expect(!FileManager.default.fileExists(atPath: output.path))
            #expect(try !FileManager.default.contentsOfDirectory(atPath: dir.path).contains { $0.hasPrefix(".corespice-output-") })
        }
    }
    @Test func cancellationAndExistingOutputProtectAllInputs() async throws {
        let dir = try directory(); defer { clean(dir) }
        let args = try inputs(dir, request: request()), output = dir.appendingPathComponent("output.json")
        let cancellation = CancellationToken(); cancellation.cancel()
        await #expect(throws: (any Error).self) {
            try await CoreSpiceConditionalFlowCommand(arguments: args + ["--output", output.path]).execute(cancellation: cancellation)
        }
        #expect(!FileManager.default.fileExists(atPath: output.path))
        let sentinel = Data("sentinel".utf8); try sentinel.write(to: output)
        await #expect(throws: (any Error).self) {
            try await CoreSpiceConditionalFlowCommand(arguments: args + ["--output", output.path]).execute()
        }
        #expect(try Data(contentsOf: output) == sentinel)
    }
    @Test func malformedBitPatternsAndUnsupportedVersionRemainUntrusted() throws {
        let value = try request()
        var object = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(value.request)) as? [String: Any])
        object["schemaVersion"] = 2
        let invalid = try JSONDecoder().decode(NativePrescribedVoltageFlowStoredRequest.self, from: JSONSerialization.data(withJSONObject: object))
        #expect(throws: (any Error).self) { try invalid.request(maximumDimension: 256, maximumNonzeros: 128) }
        object["schemaVersion"] = 1
        var start = try #require(object["startTime"] as? [String: Any]); start["highBits"] = Double.nan.bitPattern
        object["startTime"] = start
        let nan = try JSONDecoder().decode(NativePrescribedVoltageFlowStoredRequest.self, from: JSONSerialization.data(withJSONObject: object))
        #expect(throws: (any Error).self) { try nan.request(maximumDimension: 256, maximumNonzeros: 128) }
    }
}
