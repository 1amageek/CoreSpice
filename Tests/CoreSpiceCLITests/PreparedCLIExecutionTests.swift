import CoreSpice
import CoreSpiceIO
import CoreSpiceMOSContracts
@testable import CoreSpiceCLICore
import Foundation
import Testing

@Suite("Prepared CLI owns exact native input", .timeLimit(.minutes(1)))
struct PreparedCLIExecutionTests {
    @Test func refinedACReplaysTheCapturedSelectionAndChargesEveryFrequency() async throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".cir")
        defer {
            do { try FileManager.default.removeItem(at: url) }
            catch { Issue.record("AC fixture cleanup failed: \(error)") }
        }
        let deck = """
        Weak loading
        V1 p 0 dc 0 ac 1
        RF p m 1k
        RL m 0 1e10
        .ac lin 2 1e6 2e6
        .end

        """
        let command = CoreSpicePreparedCommand(arguments: [url.path])
        let refined = deck.replacingOccurrences(of: "V1 p", with: ".options corespice_ac_refine=1\nV1 p")
        try refined.write(to: url, atomically: true, encoding: .utf8)
        let selected = try await command.execute()
        try deck.write(to: url, atomically: true, encoding: .utf8)
        let raw = try await command.execute()
        #expect(selected.configurationIdentity != raw.configurationIdentity)
        #expect(selected.prepared.algorithmIdentity != raw.prepared.algorithmIdentity)
        #expect(selected.statistics.solveAttempts == raw.statistics.solveAttempts + 2)
        let engine = SPICENativeSimulation()
        let captured = try engine.prepare(selected.prepared.input, limits: selected.prepared.limits)
        let replay = try await engine.execute(captured, cancellation: .init())
        #expect(replay.configurationIdentity == selected.configurationIdentity)
        let branch = try #require(selected.waveform.variables.firstIndex { $0.name.lowercased() == "i(v1)" })
        let g = 1.0 / 1e3
        let expected = 1 / g + 1 / ((g + 1 / 1e10) - g)
        for index in 0..<2 {
            let current = try #require(selected.waveform.realValue(variable: branch, point: index))
            #expect(abs(-1 / current - expected) <= 1e-10 * expected)
            #expect(replay.waveform.realValue(variable: branch, point: index) == current)
        }
    }

    @Test func gradedRampStartup() async throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".cir")
        defer {
            do { try FileManager.default.removeItem(at: url) }
            catch { Issue.record("Ramp fixture cleanup failed: \(error)") }
        }
        let deck = """
        Graded startup
        .options trangridresolution=512 initstep=1e-29
        V1 in 0 PULSE(0 1 0 1p 1p 1 2)
        R1 in out 1k
        C1 out 0 100n
        .tran 100u 500u
        .end

        """
        let command = CoreSpicePreparedCommand(arguments: [url.path])
        try deck.write(to: url, atomically: true, encoding: .utf8)
        let ordinary = try await command.execute()
        let standardTimes = ordinary.waveform.sweepValues
        try #require(standardTimes.count > 1)
        #expect(standardTimes[1] == 1e-18)

        let refined = deck.replacingOccurrences(of: ".options", with: ".options minstep=1e-29")
        try refined.write(to: url, atomically: true, encoding: .utf8)
        let result = try await command.execute()
        #expect(result.configurationIdentity != ordinary.configurationIdentity)
        let waveform = result.waveform
        let times = waveform.sweepValues
        let rise = 1e-12
        let tau = 1e-4
        let edge = try #require(times.firstIndex(of: rise))
        try #require(edge > 1)
        #expect(times[0] == 0 && times[1] == 1e-29)
        let out = try #require(waveform.variables.firstIndex { $0.name.lowercased() == "v(out)" })
        for point in 0...edge {
            let time = times[point]
            let u = time / tau
            // Expand (u - 1 + exp(-u)) / (rise / tau) without cancellation.
            // For u <= 1e-8 the first omitted term is at most 1e-32 / 120 V.
            let expected = (time / rise) * u * (0.5 - u / 6 + u * u / 24)
            let actual = try #require(waveform.realValue(variable: out, point: point))
            let error = abs(actual - expected)
            #expect(error <= 1e-9 && error <= 1e-9 * max(abs(expected), 1e-30), "Ramp at \(time) s")
        }
    }

    @Test func gradedGridReplaysFromCapturedInput() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".cir")
        defer {
            do { try FileManager.default.removeItem(at: root) }
            catch { Issue.record("Grid fixture cleanup failed: \(error)") }
        }
        let source = """
        Grid replay
        .options trangridresolution=512
        V1 in 0 PULSE(0 1 0 1p 1p 1 2)
        R1 in out 1k
        C1 out 0 1u
        .tran 1m 5m
        .end

        """
        try source.write(to: root, atomically: true, encoding: .utf8)
        let command = CoreSpicePreparedCommand(arguments: [root.path])
        let original = try await command.execute()
        let changed = source.replacingOccurrences(of: "resolution=512", with: "resolution=2048")
        try changed.write(to: root, atomically: true, encoding: .utf8)
        let next = try await command.execute()
        #expect(next.configurationIdentity != original.configurationIdentity)
        #expect(next.waveform.pointCount > original.waveform.pointCount)
        let replay = try await SPICENativeSimulation().execute(
            SPICENativeSimulation().prepare(original.prepared.input, limits: original.prepared.limits),
            cancellation: .init())
        #expect(replay.configurationIdentity == original.configurationIdentity)
        #expect(replay.waveform.pointCount == original.waveform.pointCount)
        let out = try #require(original.waveform.variables.firstIndex { $0.name.lowercased() == "v(out)" })
        for index in 0..<original.waveform.pointCount {
            let expected = try #require(original.waveform.realValue(variable: out, point: index))
            #expect(replay.waveform.realValue(variable: out, point: index) == expected)
        }
    }

    @Test func namedDeveloperTemporaryCeilingRejectsExcessReservation() throws {
        let policy = try CoreSpiceCLIExecutionPolicy.developerV1()
        #expect(policy.maximumTemporaryBytes == 64 * 1024 * 1024)
        let resources = try policy.resources()
        let admitted = try resources.reserveStorage(kind: .temporaryBytes, byteCount: policy.maximumTemporaryBytes)
        defer { withExtendedLifetime(admitted) {} }
        do {
            _ = try resources.reserveStorage(kind: .temporaryBytes, byteCount: 1)
            Issue.record("The named temporary ceiling was silently enlarged")
        } catch let error as SPICESimulationResources.ResourceError {
            guard case .storageLimit = error else { Issue.record("Unexpected resource failure: \(error)"); return }
        }
    }

    @Test func actualCatalogCLIExecutesRetainedOwnerAfterFilesChange() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at:directory,withIntermediateDirectories:true)
        defer {
            do { try FileManager.default.removeItem(at:directory) }
            catch { Issue.record("Temporary fixture cleanup failed: \(error)") }
        }
        let root = directory.appendingPathComponent("root.cir")
        let library = directory.appendingPathComponent("metal.lib")
        let original = "cli owned\n.lib 'metal.lib' tt\nV1 out 0 2\nR1 out 0 metal\n.op\n.end\n"
        try original.write(to:root,atomically:true,encoding:.utf8)
        try "library\n.lib tt\n.model metal R r=1k\n.endl\n".write(to:library,atomically:true,encoding:.utf8)
        let retained = try await {
            let output = try await CoreSpicePreparedCommand(arguments:[root.path,"--source","metal",library.path,
                "--library","root","metal.lib","metal","tt"]).execute()
            return (input: output.prepared.input, limits: output.prepared.limits,
                configurationIdentity: output.configurationIdentity)
        }()
        try "changed\nV1 out 0 9\nR1 out 0 1k\n.op\n.end\n".write(to:root,atomically:true,encoding:.utf8)
        try "changed library\n.end\n".write(to:library,atomically:true,encoding:.utf8)
        let repeated = try await SPICENativeSimulation().execute(
            SPICENativeSimulation().prepare(retained.input, limits: retained.limits), cancellation:.init())
        #expect(retained.input.sources.count == 2)
        #expect(String(decoding:retained.input.sources[0].bytes,as:UTF8.self) == original)
        #expect(retained.configurationIdentity == repeated.configurationIdentity)
        let voltage = try #require(repeated.waveform.variables.firstIndex { $0.name.lowercased() == "v(out)" })
        #expect(abs(try #require(repeated.waveform.realValue(variable:voltage,point:0))-2) < 1e-8)
        #expect(repeated.executedModels.contains { $0.model?.name.lowercased() == "metal" })
    }

    @Test func preparationFailureKeepsOwningTypedCause() {
        let cases: [(SPICESimulationPreparationError, String, String)] = [
            (.resolution(.invalidRequest, resourceCause: SPICESimulationResources.ResourceError.workLimit), "invocation.work-limit", "admission"),
            (.resource(SPICESimulationCapacityError.elements(boundary: .parsedTransform, limit: 1, requested: 2)), "preparation.element-limit", "preparation"),
            (.resource(SPICESimulationCapacityError.transformBytes(limit: 1, requested: 2)), "preparation.transform-byte-limit", "preparation"),
            (.source(SPICEExactSourceError.sourceDrift("model")), "io.exact-source", "load"),
            (.parser(SPICESimulationResources.ResourceError.workLimit), "invocation.work-limit", "admission"),
            (.resolution(.invalidRequest, resourceCause: nil), "mos.resolution", "lower"),
            (.unsupportedCapability("analysis"), "preparation.unsupported-capability", "preparation")
        ]
        for (error, code, stage) in cases {
            let failure = CoreSpiceCLIFailure(error: error)
            #expect(failure.code == code && failure.stage == stage, "\(failure)")
            #expect(!failure.message.isEmpty)
        }
    }

    @Test func preparationCapacityFeedbackPreservesCauseAndPolicyBoundary() throws {
        let native = CoreSpiceCLIFailure(error: SPICENativePreparationError.capacityExceeded)
        let bytes = try JSONEncoder().encode(native)
        let decoded = try JSONDecoder().decode(CoreSpiceCLIFailure.self, from: bytes)
        #expect(decoded == native)
        #expect(decoded.code == "preparation.capacity" && decoded.stage == "preparation")
        #expect(decoded.message == "capacityExceeded")
        let hints = decoded.suggestedActions?.joined(separator: " ") ?? ""
        for field in ["tranmaxdimension", "--execution-profile", "maximumElements", "maximumNativeAllocationBytes"] {
            #expect(hints.contains(field))
        }
        let retained = MOSResolutionFailure.limitExceeded(.retainedBytes)
        let lower = SPICESimulationPreparationError.resolution(retained, resourceCause: nil)
        let resolution = CoreSpiceCLIFailure(error: lower)
        #expect(resolution.code == "mos.resolution" && resolution.stage == "lower")
        let limits = resolution.suggestedActions?.joined(separator: " ") ?? ""
        #expect(limits.contains("maximumResolutionRetainedBytes"))
        #expect(limits.contains("maximumLiveOwnedBytes"))
        #expect(!limits.contains("tranmaxdimension"))
        let first = SPICESimulationResources.ResourceError.workLimit
        let wrapped = SPICESimulationPreparationError.resolution(retained, resourceCause: first)
        let failure = CoreSpiceCLIFailure(error: wrapped)
        #expect(failure.code == "invocation.work-limit")
        #expect(failure.suggestedActions == CoreSpiceCLIFailure(error: first).suggestedActions)
        #expect(CoreSpiceCLIFailure(error: MOSResolutionFailure.invalidRequest).suggestedActions == nil)
        #expect(CoreSpiceCLIFailure(error: SPICENativePreparationError.invalidLimits).suggestedActions == nil)
    }

    @Test func preparedSolverIdentityReloadsAndRejectsExplicitLegacyIdentity() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("prepared-solver-\(UUID().uuidString).cir")
        defer {
            do { try FileManager.default.removeItem(at: root) }
            catch { Issue.record("Temporary fixture cleanup failed: \(error)") }
        }
        try "solver identity\nV1 out 0 1\nR1 out 0 1k\n.op\n.end\n".write(to: root, atomically: true, encoding: .utf8)
        let completed = try await CoreSpicePreparedCommand(arguments: [root.path]).executeWithRecord()
        let bytes = Data(try CoreSpiceCLIJSON.encode(completed.record).utf8)
        let restored = try JSONDecoder().decode(CoreSpiceCLIPreparedRunRecord.self, from: bytes)
        #expect(restored.solverIdentity == "CoreSpice.SparseLU.SwiftCSC.v3")
        #expect(restored.configurationIdentity == completed.output.configurationIdentity.hexadecimalValue)
        var fields = try #require(JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        fields.removeValue(forKey: "solverIdentity")
        let legacy = try JSONDecoder().decode(CoreSpiceCLIPreparedRunRecord.self,
            from: JSONSerialization.data(withJSONObject: fields))
        #expect(legacy.solverIdentity == nil)
        #expect(legacy.executionProfile == nil && legacy.executionProfileReference == nil)
        for unsupported in ["CoreSpice.SparseLU.Accelerate.v1", "CoreSpice.SparseLU.SwiftCSC.v2"] {
            fields["solverIdentity"] = unsupported
            let wrongIdentity = try JSONSerialization.data(withJSONObject: fields)
            #expect(throws: DecodingError.self) {
                try JSONDecoder().decode(CoreSpiceCLIPreparedRunRecord.self, from: wrongIdentity)
            }
        }
    }

    @Test func preparedJSONExecutesInsteadOfRejectingOutputFlag() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("prepared-json-\(UUID().uuidString).cir")
        defer {
            do { try FileManager.default.removeItem(at: root) }
            catch { Issue.record("Temporary fixture cleanup failed: \(error)") }
        }
        try "json execution\nV1 out 0 1\nR1 out 0 1k\n.op\n.end\n".write(to: root, atomically: true, encoding: .utf8)
        #expect(await CoreSpiceCLI.run(arguments: ["prepared", root.path, "--json"]) == 0)
    }
}
