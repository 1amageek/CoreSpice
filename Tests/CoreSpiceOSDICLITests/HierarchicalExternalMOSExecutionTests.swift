import Foundation
import CircuiteFoundation
import CircuiteFoundationCrypto
import CircuiteFoundationFileSystem
import CircuiteFoundationFoundation
import CoreSpice
import CoreSpiceIO
import CoreSpiceEvent
import CoreSpiceLowering
import CoreSpiceMOSContracts
import CoreSpiceParsedIR
import OSDIContracts
import OSDIRuntime
import SignoffToolSupport
import Synchronization
import Testing
@testable import CoreSpiceCLICore

@Suite("Hierarchical external M numerical API and executable CLI", .timeLimit(.minutes(3)))
struct HierarchicalExternalMOSExecutionTests {
    private struct Input: Decodable {
        let libraryPath: String
        let sourceManifestPath: String
        let pdkRoot: String
        let sourceLevel: Int
        let sourceVersions: [String]
        let candidateOrder: String
        let endpointToleranceSI: Double
    }
    private struct ProviderManifest: Decodable {
        let schema: Int
        let parameterTable: [Parameter]
        struct Parameter: Decodable {
            let scope: Int
            let type: String
            let names: [String]
            let exportedNames: [String]
        }
    }
    private enum Failure: Error { case invalidInput(String), mismatch(String) }
    private final class BootstrapResources: SPICESourceResourceAccounting {
        private struct State { var checks = 0; var target: Int?; var token: CancellationToken? }
        private let state = Mutex(State())
        private let owner: SPICESimulationResources
        private let live: UInt64
        private let temporary: UInt64
        init(live: UInt64 = 2_000_000_000, temporary: UInt64 = 1_000_000_000) throws {
            self.live = live; self.temporary = temporary
            owner = try .init(maximumLiveBytes: live, maximumTemporaryBytes: temporary,
                maximumWorkUnits: 2_000_000_000, maximumHashedBytes: 64_000_000)
        }
        func cancel(at checkpoint: Int?, token: CancellationToken? = nil) {
            state.withLock { $0 = State(checks: 0, target: checkpoint, token: token) }
        }
        func checkCancellation() throws {
            let token = state.withLock { value in
                value.checks += 1
                return value.target == value.checks ? value.token : nil
            }
            token?.cancel()
            try owner.checkCancellation()
        }
        func charge(_ kind: SPICESourceWorkKind, units: UInt64) throws { try owner.charge(kind, units: units) }
        func chargeHashedBytes(_ byteCount: UInt64) throws { try owner.chargeHashedBytes(byteCount) }
        func reserveStorage(kind: SPICESourceStorageKind, byteCount: UInt64) throws -> SPICESourceStorageReservation {
            try owner.reserveStorage(kind: kind, byteCount: byteCount)
        }
        func proveFullRefund() throws {
            let a = try owner.reserveStorage(kind: .liveOwnedBytes, byteCount: live)
            let b = try owner.reserveStorage(kind: .temporaryBytes, byteCount: temporary)
            withExtendedLifetime((a, b)) {}
        }
    }
    private struct Sources: SPICEExactSourceProviding {
        let values: [SPICECheckedSource]
        func source(for binding: SPICEExactSourceBinding, work: any SPICESourceWorkAccounting,
                    maximumPageByteCount: UInt64) async throws -> SPICECheckedSource {
            guard let source = values.first(where: { $0.binding == binding }) else {
                throw SPICEExactSourceError.undeclaredSource(binding.key)
            }
            return source
        }
    }

    @Test func originalSourceMUsesActualSetupAndScalesDCAndACBeforeRecordReload() async throws {
        let inputPath = try #require(ProcessInfo.processInfo.environment["CORESPICE_HIERARCHICAL_MOS_INPUT"])
        let input = try JSONDecoder().decode(Input.self, from: Data(contentsOf: URL(fileURLWithPath: inputPath)))
        let requestedNominal = try OSDISimulationParameter(name: "tnom", value: .real(298.15))
        let requestedSimulationRecords = try [CoreSpiceCLIOSDISimulationParameterRecord(requestedNominal)]
        let manifest = try JSONDecoder().decode(ProviderManifest.self,
            from: Data(contentsOf: URL(fileURLWithPath: input.sourceManifestPath)))
        try #require(manifest.schema == 2)
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("hierarchical-m-api-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
        defer { do { try FileManager.default.removeItem(at: directory) } catch { Issue.record("Fixture cleanup failed: \(error)") } }
        let libraryURL = URL(fileURLWithPath: input.libraryPath)
        let root = libraryURL.deletingLastPathComponent()
        let reference = try LocalArtifactReferencer(digester: SHA256ContentDigester()).reference(
            ArtifactLocator(location: ArtifactLocation(workspaceRelativePath: libraryURL.lastPathComponent),
                role: .input, kind: .model, format: .raw), relativeTo: root)
        let rootID = try ArtifactRootID(rawValue: UUID().uuidString)
        let intent = try ArtifactAccessIntent(expectedReference: reference,
            availability: .local(artifactID: reference.id, rootID: rootID,
                relativePath: ArtifactRelativePath(segments: [libraryURL.lastPathComponent])), operation: .read,
            budget: ArtifactAccessBudget(maximumPageByteCount: 65536, maximumTotalByteCount: 64_000_000,
                maximumPageCount: 4096, maximumWorkUnitCount: 100000, maximumDurationNanoseconds: 10_000_000_000))
        let provider = try SPICEOSDILocalLibraryProvider(rootID: rootID, directoryURL: root, intents: [intent],
            stagingParentDirectory: directory, digester: SHA256ContentDigester())
        let loadLimits = try OSDILoadLimits(maximumDescriptors: 4, maximumMetadataBytes: 16_000_000, maximumStorageBytes: 64_000_000)
        let library = try await provider.load(reference: reference, limits: loadLimits)
        let profile: ExternalMOSNormalizationProfile
        do {
            let descriptor = try #require(library.descriptors.first)
            try #require(library.descriptors.count == 1 && descriptor.name == "bsim450" && descriptor.terminalCount == 4)
            var bootstrap = try OSDINativeModelPreparer().prepare(library: library, descriptorIndex: descriptor.index,
                options: .init(parameters: [], simulationParameters: [requestedNominal],
                    temperatureKelvin: 298.15, connectedTerminalCount: 4,
                    limits: .init(maximumWorkspaceBytes: 64_000_000, maximumDiagnosticCount: 256,
                        maximumDiagnosticBytes: 1_000_000, maximumStringBytes: 65536)))
            let metadata = bootstrap.parameterMetadata
            bootstrap.close()
            try #require(metadata.count == manifest.parameterTable.count)
            profile = try normalizationProfile(input: input, reference: reference, descriptor: descriptor,
                metadata: metadata, manifest: manifest)
            try library.close()
        } catch {
            do { try library.close() } catch { Issue.record("Bootstrap library cleanup failed: \(error)") }
            throw error
        }
        var dc: [Double] = [], ac: [(Double, Double)] = []
        for multiplier in [1, 3] {
            for analysis in [".op", ".ac lin 1 1k 1k"] {
                let resources = try SPICESimulationResources(maximumLiveBytes: 2_000_000_000,
                    maximumTemporaryBytes: 1_000_000_000, maximumWorkUnits: 2_000_000_000, maximumHashedBytes: 64_000_000)
                let preparer = try MOSBinExternalPreparer(profile: profile, resources: resources, maximumIdentityBytes: 4_000_000)
                let files = ["sky130_fd_pr__nfet_01v8__tt.pm3.spice", "sky130_fd_pr__nfet_01v8__mismatch.corner.spice"]
                let spice = URL(fileURLWithPath: input.pdkRoot).appendingPathComponent("libs.ref/sky130_fd_pr/spice")
                let includes = try files.map { file in
                    try capture(Data(contentsOf: spice.appendingPathComponent(file)), key: file, resources: resources)
                }
                let deck = """
                Original TT hierarchical M numerical witness
                .param mc_mm_switch=0 mc_pr_switch=0
                .options scale=1u temp=25 tnom=25 gmin=0
                \(files.map { ".include \"\($0)\"" }.joined(separator: "\n"))
                Vd d 0 dc .1 ac 1
                Vg g 0 dc 1 ac 0
                XN d g 0 0 sky130_fd_pr__nfet_01v8 l=.15 w=.65 nf=1 m=\(multiplier)
                \(analysis)
                .end
                """
                let caller = try capture(Data(deck.utf8), key: "caller", resources: resources)
                let runName = "m\(multiplier)-\(analysis.hasPrefix(".op") ? "op" : "ac")"
                let deckURL = directory.appendingPathComponent(runName + ".cir")
                try Data(deck.utf8).write(to: deckURL)
                let parser = ParserConfiguration(resolveIncludes: true)
                let environment = try SPICEPreprocessingEnvironment.empty(policyIdentity: preparer.identity,
                    configuration: parser, resources: resources, maximumPageByteCount: 65536)
                let resolution = try MOSResolutionLimits(maximumRetainedBytes: 256_000_000, maximumDiagnosticBytes: 1_000_000,
                    maximumScopeDepth: 32, maximumSymbols: 8192, maximumScopes: 32, maximumInvocations: 64,
                    maximumInvocationBindings: 8192, maximumDeclarations: 1024, maximumPrograms: 200000,
                    maximumBindings: 16384, maximumFunctions: 64, maximumFunctionDepth: 32,
                    maximumExpressionNodes: 1024, maximumExpressionDepth: 128, maximumCandidates: 1024,
                    maximumCacheEntries: 200000, maximumEvaluationSteps: 500_000_000)
                let numerical = TransientExecutionLimits(maximumAcceptedSteps: 32, maximumSolveAttempts: 128,
                    maximumNewtonIterations: 1024, maximumSavedScalars: 4096, maximumMatrixDimension: 64,
                    maximumWorkUnits: 10_000_000, maximumBreakpoints: 16)
                let prepared = try await SPICESimulationPreparer().prepare(.init(root: caller, environment: environment,
                    catalog: [caller.binding] + includes.map(\.binding), routes: files.map {
                        SPICESourceCatalogRoute(parentKey: "caller", childKey: $0, literalRoute: $0, kind: .include)
                    }, provider: Sources(values: includes), configuration: parser, operatingPolicy: .recordActual,
                    limits: .init(maximumElements: 32768, maximumTransformBytes: 256_000_000,
                        maximumSweepPoints: 8, maximumPageByteCount: 65536, numerical: numerical),
                    profile: .pinnedNgspiceNormalV1, seed: 42, resolutionLimits: resolution,
                    externalMOSPreparers: ["xn.msky130_fd_pr__nfet_01v8": preparer]), resources: resources)
                let selected = try #require(prepared.lowered.externalMOSPreparations.first)
                #expect(selected.preparation.facts.geometry.parallelMultiplier == Double(multiplier))
                let native = SPICENativeSimulation()
                let owner = try await native.prepare(prepared, limits: .init(maximumDeviceCount: 32,
                    maximumMatrixDimension: 64, maximumAllocationBytes: 256_000_000),
                    osdi: .init(provider: provider, loadLimits: loadLimits,
                        evaluationLimits: .init(maximumWorkspaceBytes: 64_000_000, maximumDiagnosticCount: 256,
                            maximumDiagnosticBytes: 1_000_000, maximumStringBytes: 65536),
                        maximumInstanceCount: 4, maximumAdapterBytes: 64_000_000,
                        tolerances: .init(temperatureAbsoluteKelvin: 1e-9, thermalResidualAbsoluteWatts: 1e-12),
                        simulationParameters: [requestedNominal]))
                let setup = try #require(owner.record.osdiPreparationRecords.first)
                #expect(try setup.receipt.simulationParameters.map { try CoreSpiceCLIOSDISimulationParameterRecord($0) } == requestedSimulationRecords)
                let multiplicityName = try #require(manifest.parameterTable.first { $0.scope == 1 && $0.names.contains("m") }?.exportedNames.first)
                let actualM = try #require(setup.receipt.resolvedParameters.first { $0.scope == .instance && $0.parameter.names.contains(multiplicityName) })
                #expect(actualM.isGiven && actualM.value == .real(Double(multiplier)))
                let output = try await native.execute(owner, cancellation: .init())
                let row = try #require(output.waveform.variables.firstIndex { $0.name.lowercased() == "i(vd)" })
                let record = try CoreSpiceCLIPreparedRunRecord(output)
                let saved = directory.appendingPathComponent("m\(multiplier)-\(analysis.hasPrefix(".op") ? "op" : "ac").json")
                try JSONEncoder().encode(record).write(to: saved)
                let reloaded = try JSONDecoder().decode(CoreSpiceCLIPreparedRunRecord.self, from: Data(contentsOf: saved))
                #expect(reloaded.sourceInputIdentity == output.sourceInputIdentity.hexadecimalValue)
                #expect(reloaded.configurationIdentity == output.configurationIdentity.hexadecimalValue)
                let persistedModel = try #require(reloaded.osdiModels?.first)
                #expect(try persistedModel.instanceParameters.map { try $0.assignment() } == setup.receipt.resolved.instanceParameters)
                // This lane launches the built executable; constructing a record above is API evidence only.
                let catalog = try writeCatalog(profile: profile, libraryURL: libraryURL, directory: directory,
                    runName: runName, simulationParameters: [requestedNominal])
                if multiplier == 1 && analysis == ".op" { try await refuseInvalidBootstrap(catalog: catalog, directory: directory) }
                let executionProfile = directory.appendingPathComponent("execution-profile.json")
                // The existing profile uses this ceiling for both programs and cache entries, as in the API above.
                let admission: [String: Any] = ["schemaVersion": 1, "maximumElements": 200000,
                    "maximumNativeAllocationBytes": 256_000_000, "maximumLiveOwnedBytes": 2_000_000_000,
                    "maximumTemporaryBytes": 1_000_000_000, "maximumHashedBytes": 64_000_000,
                    "maximumSourceBytes": 16_000_000, "maximumPreparationWorkUnits": 2_000_000_000,
                    "maximumResolutionRetainedBytes": 256_000_000]
                try JSONSerialization.data(withJSONObject: admission).write(to: executionProfile)
                var arguments = ["prepared", deckURL.path, "--osdi-catalog", catalog.path,
                    "--execution-profile", executionProfile.path, "--seed", "42", "--json"]
                for file in files {
                    arguments += ["--source", file, spice.appendingPathComponent(file).path,
                        "--include", "root", file, file]
                }
                let cli = try await executable(arguments, output: directory.appendingPathComponent(runName + "-cli.json"))
                let freshCLI = try await executable(arguments, output: directory.appendingPathComponent(runName + "-cli-fresh.json"))
                #expect(cli.sourceInputIdentity == freshCLI.sourceInputIdentity)
                #expect(cli.configurationIdentity == freshCLI.configurationIdentity)
                let cliModel = try #require(cli.osdiModels?.first), freshModel = try #require(freshCLI.osdiModels?.first)
                #expect(cliModel.instanceName == "xn.msky130_fd_pr__nfet_01v8")
                #expect(cliModel.artifact == persistedModel.artifact)
                #expect(cliModel.modelParameters == persistedModel.modelParameters && cliModel.instanceParameters == persistedModel.instanceParameters)
                #expect(freshModel.modelParameters == cliModel.modelParameters && freshModel.instanceParameters == cliModel.instanceParameters)
                #expect(cliModel.resolvedParameters == persistedModel.resolvedParameters && cliModel.effectiveKelvin == persistedModel.effectiveKelvin)
                #expect(cliModel.simulationParameters == persistedModel.simulationParameters)
                #expect(cliModel.simulationParameters == requestedSimulationRecords)
                if analysis == ".op" {
                    let current = try #require(output.waveform.realValue(variable: row, point: 0))
                    dc.append(current)
                    #expect(try #require(reloaded.osdiVariables?.first { $0.sourceName == "vd" && $0.kind == "branch" }).value == current)
                    let cliCurrent = try #require(cli.osdiVariables?.first { $0.sourceName == "vd" && $0.kind == "branch" }).value
                    #expect(abs(cliCurrent - current) <= abs(current) * 1e-7)
                    #expect(cli.osdiVariables == freshCLI.osdiVariables)
                } else {
                    let current = try #require(output.waveform.complexValue(variable: row, point: 0))
                    ac.append((current.real, current.imag))
                    let persisted = try #require(reloaded.osdiExecution)
                    #expect(persisted.real[row] == current.real)
                    #expect(try #require(persisted.imaginary)[row] == current.imag)
                    let cliExecution = try #require(cli.osdiExecution)
                    let cliRow = try #require(cliExecution.rows.first { $0.sourceName == "vd" && $0.kind == "branch" }).row
                    #expect(abs(cliExecution.real[cliRow] - current.real) <= abs(current.real) * 1e-7)
                    #expect(abs(try #require(cliExecution.imaginary)[cliRow] - current.imag) <= abs(current.imag) * 1e-7)
                    #expect(cli.osdiExecution == freshCLI.osdiExecution)
                }
            }
        }
        #expect(dc.count == 2 && dc[0] < -1e-8)
        #expect(abs(dc[1] - 3 * dc[0]) <= abs(dc[0]) * 1e-7)
        #expect(ac.count == 2 && ac[0].0 < 0 && abs(ac[0].1) > 1e-14)
        #expect(abs(ac[1].0 - 3 * ac[0].0) <= abs(ac[0].0) * 1e-7)
        #expect(abs(ac[1].1 - 3 * ac[0].1) <= abs(ac[0].1) * 1e-7)
    }

    private func object<T: Encodable>(_ value: T) throws -> Any {
        try JSONSerialization.jsonObject(with: JSONEncoder().encode(value))
    }
    private func writeCatalog(profile: ExternalMOSNormalizationProfile, libraryURL: URL,
        directory: URL, runName: String, simulationParameters: [OSDISimulationParameter]) throws -> URL {
        let rules: [[String: Any]] = profile.rules.map { rule in
            var result: [String: Any] = ["sourceNames": rule.sourceNames,
                "scope": rule.scope == .model ? "model" : "instance", "meaning": rule.meaning.rawValue,
                "nonnegative": rule.nonnegative]
            switch rule.scale { case .none: result["scale"] = "none"; case .length: result["scale"] = "length"; case .area: result["scale"] = "area" }
            result["providerName"] = rule.providerName; result["requiredValue"] = rule.requiredValue
            return result
        }
        var selected: [String: Any] = ["id": "original-source", "label": profile.label,
            "artifact": try object(profile.artifact), "descriptorIndex": profile.descriptor.index,
            "expectedDescriptorName": profile.descriptor.name, "metadataTemperatureKelvin": 298.15,
            "metadataParameters": [], "maximumIdentityBytes": 4_000_000,
            "sourceLevel": profile.sourceLevel, "sourceVersions": profile.sourceVersions, "rules": rules,
            "nmosAssignments": try profile.nmosAssignments.map { try object(CoreSpiceCLIOSDIParameterRecord($0)) },
            "pmosAssignments": try profile.pmosAssignments.map { try object(CoreSpiceCLIOSDIParameterRecord($0)) },
            "sourceWidth": profile.sourceWidth.rawValue, "selectionWidth": profile.selectionWidth.rawValue,
            "providerWidth": profile.providerWidth.rawValue, "candidateOrder": profile.candidateOrder.rawValue,
            "duplicateModels": profile.duplicateModels.rawValue, "endpointToleranceSI": profile.endpointToleranceSI]
        selected["versionParameter"] = profile.versionParameter; selected["omittedFingerCount"] = profile.omittedFingerCount
        let catalog: [String: Any] = ["schemaVersion": 4, "baseCatalogSchemaVersion": 1,
            "simulationParameters": try simulationParameters.map { try object(CoreSpiceCLIOSDISimulationParameterRecord($0)) },
            "libraryRootPath": libraryURL.deletingLastPathComponent().path, "stagingParentDirectory": directory.path,
            "externalMOSProfiles": [selected], "externalMOSSelections": [["instanceName": "xn.msky130_fd_pr__nfet_01v8", "profileID": "original-source"]],
            "artifacts": [["reference": try object(profile.artifact), "relativePath": [libraryURL.lastPathComponent],
                "accessBudget": ["maximumPageByteCount": 65536, "maximumTotalByteCount": 64_000_000,
                    "maximumPageCount": 4096, "maximumWorkUnitCount": 100000, "maximumDurationNanoseconds": 10_000_000_000]]],
            "instances": [], "loadLimits": ["maximumDescriptors": 4, "maximumMetadataBytes": 16_000_000, "maximumStorageBytes": 64_000_000],
            "evaluationLimits": ["maximumWorkspaceBytes": 64_000_000, "maximumDiagnosticCount": 256,
                "maximumDiagnosticBytes": 1_000_000, "maximumStringBytes": 65536],
            "maximumInstanceCount": 4, "maximumAdapterBytes": 64_000_000,
            "tolerances": ["temperatureAbsoluteKelvin": 1e-9, "thermalResidualAbsoluteWatts": 1e-12]]
        let url = directory.appendingPathComponent(runName + "-catalog.json")
        try JSONSerialization.data(withJSONObject: catalog, options: [.sortedKeys]).write(to: url)
        return url
    }
    private func executable(_ arguments: [String], output: URL) async throws -> CoreSpiceCLIPreparedRunRecord {
        let path = try #require(ProcessInfo.processInfo.environment["CORESPICE_OSDI_CLI_EXECUTABLE"])
        let runner = TimedProcessRunner(timeoutSeconds: 20, maximumOutputByteCount: 16_000_000, cleanupTimeoutSeconds: 2)
        let result: TimedProcessResult
        do { result = try await runner.run(executableURL: URL(fileURLWithPath: path), arguments: arguments, control: .init()) }
        catch TimedProcessError.executionFailed(let failure) {
            if let handle = failure.cleanupHandle {
                do { try await handle.close(timeoutSeconds: 2) }
                catch { throw TimedProcessError.executionFailed(failure) }
            }
            throw TimedProcessError.executionFailed(failure)
        }
        try result.standardOutputData.write(to: output)
        try result.standardErrorData.write(to: output.appendingPathExtension("stderr"))
        if result.exitCode != 0 {
            // The fixture directory is removed on exit; preserve bounded child diagnostics independently.
            let retained = FileManager.default.temporaryDirectory.appendingPathComponent("hierarchical-m-cli-failure-" + UUID().uuidString)
            var persistenceIssue: String?
            do {
                try FileManager.default.createDirectory(at: retained, withIntermediateDirectories: false)
                try result.standardOutputData.write(to: retained.appendingPathComponent("stdout.json"))
                try result.standardErrorData.write(to: retained.appendingPathComponent("stderr.txt"))
                try JSONEncoder().encode(arguments).write(to: retained.appendingPathComponent("arguments.json"))
            } catch { persistenceIssue = String(describing: error) }
            let stdout = String(decoding: result.standardOutputData.prefix(8192), as: UTF8.self)
            let stderr = String(decoding: result.standardErrorData.prefix(2048), as: UTF8.self)
            try #require(result.exitCode == 0,
                "External MOS executable exit \(result.exitCode); stdout: \(stdout); stderr: \(stderr); retained: \(retained.path); persistence: \(persistenceIssue ?? "complete")")
        }
        return try JSONDecoder().decode(CoreSpiceCLIPreparedRunRecord.self, from: Data(contentsOf: output))
    }
    private func refuseInvalidBootstrap(catalog: URL, directory: URL) async throws {
        let loaded = try CoreSpiceCLIOSDICatalog.load(path: catalog.path)
        let small = try BootstrapResources(live: 1_000_000, temporary: 1)
        await #expect(throws: SPICESimulationResources.ResourceError.self) {
            try await CoreSpiceCLIExternalMOSLoader.prepare(catalog: loaded, resources: small, cancellation: .init())
        }
        try small.proveFullRefund()
        let ordinary = try BootstrapResources()
        let cancelled = CancellationToken(); cancelled.cancel()
        await #expect(throws: CancellationError.self) {
            try await CoreSpiceCLIExternalMOSLoader.prepare(catalog: loaded, resources: ordinary, cancellation: cancelled)
        }
        try ordinary.proveFullRefund()
        // Resource checkpoints 3 and 4 follow the entry/per-profile checks, then actual library/model acquisition.
        for checkpoint in [3, 4] {
            let token = CancellationToken()
            ordinary.cancel(at: checkpoint, token: token)
            let before = Set(try FileManager.default.contentsOfDirectory(atPath: directory.path))
            await #expect(throws: CancellationError.self) {
                try await CoreSpiceCLIExternalMOSLoader.prepare(catalog: loaded, resources: ordinary, cancellation: token)
            }
            #expect(token.isCancelled)
            #expect(try Set(FileManager.default.contentsOfDirectory(atPath: directory.path)) == before)
            ordinary.cancel(at: nil)
            try ordinary.proveFullRefund()
        }
        let original = try #require(JSONSerialization.jsonObject(with: Data(contentsOf: catalog)) as? [String: Any])
        for wrongDescriptor in [true, false] {
            var json = original
            var profiles = try #require(json["externalMOSProfiles"] as? [[String: Any]])
            if wrongDescriptor { profiles[0]["expectedDescriptorName"] = "unavailable-descriptor" }
            else {
                var rules = try #require(profiles[0]["rules"] as? [[String: Any]])
                rules[0]["providerName"] = "unavailable-setter"; profiles[0]["rules"] = rules
            }
            json["externalMOSProfiles"] = profiles
            let path = directory.appendingPathComponent("invalid-bootstrap-\(wrongDescriptor).json")
            try JSONSerialization.data(withJSONObject: json).write(to: path)
            let bad = try CoreSpiceCLIOSDICatalog.load(path: path.path)
            let before = Set(try FileManager.default.contentsOfDirectory(atPath: directory.path))
            await #expect(throws: CoreSpiceCLIOSDIError.self) {
                try await CoreSpiceCLIExternalMOSLoader.prepare(catalog: bad, resources: ordinary, cancellation: .init())
            }
            #expect(try Set(FileManager.default.contentsOfDirectory(atPath: directory.path)) == before)
            try ordinary.proveFullRefund()
        }
        do {
            let fresh = try await CoreSpiceCLIExternalMOSLoader.prepare(catalog: loaded, resources: ordinary, cancellation: .init())
            #expect(fresh.count == 1 && fresh["xn.msky130_fd_pr__nfet_01v8"]?.identity.hasPrefix("external-mos-profile-v1:") == true)
            withExtendedLifetime(fresh) {}
        }
        try ordinary.proveFullRefund()
    }

    private func capture(_ data: Data, key: String, resources: any SPICESourceResourceAccounting) throws -> SPICECheckedSource {
        let bytes = Array(data)
        let hash = try SHA256ContentDigester().digest(using: .sha256,
            limits: .init(maximumChunkByteCount: UInt64(max(1, bytes.count)),
                maximumTotalByteCount: UInt64(max(1, bytes.count)), maximumUpdateCount: 1)) {
                    (lease: borrowing ContentDigestUpdateLease) throws(ContentDigestError) in try lease.update(bytes)
        }
        let binding = SPICEExactSourceBinding(key: key, reference: try .init(digest: hash.digest,
            byteCount: UInt64(bytes.count), descriptor: .init(role: .input, kind: .netlist, format: .spice)))
        return try .admit(binding: binding, bytes: bytes.span, resources: resources, maximumPageByteCount: 65536)
    }

    private func normalizationProfile(input: Input, reference: ArtifactReference,
        descriptor: OSDIDescriptorInfo, metadata: [OSDIParameterInfo], manifest: ProviderManifest) throws -> ExternalMOSNormalizationProfile {
        guard let order = ExternalMOSNormalizationProfile.CandidateOrder(rawValue: input.candidateOrder) else {
            throw Failure.invalidInput("explicit candidate order")
        }
        var rules: [ExternalMOSParameterRule] = []
        var versionName: String?, nmosName: String?, pmosName: String?
        for entry in manifest.parameterTable {
            guard let original = entry.names.first, let exported = entry.exportedNames.first,
                  metadata.contains(where: { $0.names == entry.exportedNames }) else {
                throw Failure.mismatch("manifest/export metadata mapping")
            }
            let scope: OSDIParameterScope = entry.scope == 0 ? .model : .instance
            if scope == .model && original == "version" { versionName = exported; continue }
            if scope == .model && original == "nmos" { nmosName = exported; continue }
            if scope == .model && original == "pmos" { pmosName = exported; continue }
            guard entry.type != "IF_STRING" else { throw Failure.mismatch("unsupported source string setter") }
            let meaning: ExternalMOSParameterRule.Meaning
            if scope == .instance {
                switch original {
                case "l": meaning = .length
                case "w": meaning = .width
                case "nf": meaning = .fingerCount
                case "m": meaning = .multiplicity
                default: meaning = .ordinary
                }
            } else {
                switch original {
                case "lmin": meaning = .lengthMinimum
                case "lmax": meaning = .lengthMaximum
                case "wmin": meaning = .widthMinimum
                case "wmax": meaning = .widthMaximum
                default: meaning = .ordinary
                }
            }
            let lengths = ["l", "w", "pd", "ps", "sa", "sb", "sd", "xgw"]
            let areas = ["ad", "as"]
            let scale: MOSParameterScale = scope == .model ? .none
                : (areas.contains(original) ? .area : (lengths.contains(original) ? .length : .none))
            let nonnegative = scope == .instance && (areas.contains(original)
                || ["pd", "ps", "sa", "sb", "sd", "xgw"].contains(original))
            rules.append(.init(sourceNames: entry.names, scope: scope, providerName: exported, scale: scale,
                meaning: meaning, requiredValue: ["trnqsmod", "acnqsmod"].contains(original) ? 0 : nil,
                nonnegative: nonnegative))
        }
        guard let version = versionName, let nmos = nmosName, let pmos = pmosName else {
            throw Failure.mismatch("actual polarity/version setters")
        }
        return .init(label: "original-tt-source-explicit-bsim450-caller-v1", artifact: reference,
            descriptor: descriptor, parameters: metadata, sourceLevel: input.sourceLevel,
            sourceVersions: input.sourceVersions, rules: rules,
            nmosAssignments: [try .init(name: nmos, scope: .model, value: .integer(1))],
            pmosAssignments: [try .init(name: pmos, scope: .model, value: .integer(1))],
            versionParameter: version, sourceWidth: .total, selectionWidth: .sourceFlag,
            providerWidth: .total, omittedFingerCount: 1, candidateOrder: order,
            duplicateModels: .reject, endpointToleranceSI: input.endpointToleranceSI)
    }

}
