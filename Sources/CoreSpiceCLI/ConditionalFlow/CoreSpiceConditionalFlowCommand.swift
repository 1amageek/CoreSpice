import CoreSpice
import CoreSpiceIO
import Foundation

/// Dedicated conditional numerical operation; ordinary transient commands retain their contracts.
struct CoreSpiceConditionalFlowCommand {
    let arguments: [String]
    func execute(cancellation: CancellationToken = .init()) async throws -> CoreSpiceCLIConditionalFlowRecord {
        guard let deckPath = arguments.first, !deckPath.hasPrefix("--") else {
            throw CLIError.invalidArguments("conditional-flow requires a SPICE deck path")
        }
        var requestPath: String?, outputPath: String?, replayPath: String?, catalogPath: String?
        var hasJSON = false
        var cursor = CoreSpiceCLIArgumentCursor(arguments: Array(arguments.dropFirst()))
        while !cursor.isAtEnd {
            let flag = cursor.current
            if flag == "--json" {
                guard !hasJSON else { throw CLIError.invalidArguments("Duplicate --json") }
                hasJSON = true; cursor.advance(); continue
            }
            let path = try cursor.nonOptionValue(after: flag)
            switch flag {
            case "--request": guard requestPath == nil else { throw CLIError.invalidArguments("Duplicate --request") }; requestPath = path
            case "--output": guard outputPath == nil else { throw CLIError.invalidArguments("Duplicate --output") }; outputPath = path
            case "--replay": guard replayPath == nil else { throw CLIError.invalidArguments("Duplicate --replay") }; replayPath = path
            case "--osdi-catalog": guard catalogPath == nil else { throw CLIError.invalidArguments("Duplicate --osdi-catalog") }; catalogPath = path
            default: throw CLIError.invalidArguments("Unknown conditional-flow argument: \(flag)")
            }
        }
        guard let requestPath, let outputPath else {
            throw CLIError.invalidArguments("conditional-flow requires --request and --output")
        }
        let catalog = try catalogPath.map { try CoreSpiceCLIOSDICatalog.load(path: $0) }
        let policy = try CoreSpiceCLIExecutionPolicy.developerV1().applying(catalog?.executionBudget)
        let resources = try policy.resources()
        func check() throws {
            try Task.checkCancellation(); try resources.checkCancellation()
            if cancellation.isCancelled { throw CancellationError() }
        }
        try check()
        let requestInput: Admitted<CoreSpiceCLIConditionalFlowRequest> = try decode(path: requestPath,
            maximumBytes: 4 * 1024 * 1024, resources: resources)
        defer { withExtendedLifetime(requestInput) {} }
        let request = requestInput.value
        try request.validate()
        if let ceiling = catalog?.executionBudget?.maximumEvidenceBytes, request.maximumRecordBytes > ceiling {
            throw CLIError.invalidArguments("Flow record ceiling exceeds the explicit OSDI execution budget")
        }
        let replay: Admitted<CoreSpiceCLIConditionalFlowRecord>? = try replayPath.map {
            try decode(path: $0, maximumBytes: request.maximumRecordBytes, resources: resources)
        }
        defer { withExtendedLifetime(replay) {} }
        guard (catalog == nil) == (request.osdi == nil) else {
            throw CLIError.invalidArguments("OSDI flow requires both an exact catalog and explicit cover/identity limits")
        }
        let loaded = try await SPICEDeckLoader.loadFile(at: deckPath,
            capturePolicy: .init(maximumTotalByteCount: policy.maximumSourceBytes,
                maximumSourceCount: UInt64(policy.maximumElements), maximumPageByteCount: 4096), resources: resources)
        let captured = try CoreSpiceCLICapturedSourceCatalog(loaded, resources: resources)
        let protected = loaded.captures.compactMap(\.resolvedPath) + [requestPath] + [replayPath, catalogPath].compactMap { $0 }
            + (catalog?.protectedInputPaths ?? [])
        var publication = try CoreSpiceCLIPrecisionPublication(inputs: protected, outputs: [outputPath])
        let input = try await CoreSpicePreparedCommand.prepareInput(sources: captured.sources, routes: captured.routes,
            policy: policy, osdiCatalog: catalog, resources: resources, cancellation: cancellation)
        let nativeLimits = SPICENativeExecutionLimits(maximumDeviceCount: policy.maximumElements,
            maximumMatrixDimension: input.configuration.numericalLimits.maximumMatrixDimension,
            maximumAllocationBytes: policy.maximumAllocationBytes)
        let flowRequest = try request.request.request(maximumDimension: nativeLimits.maximumMatrixDimension,
            maximumNonzeros: request.limits.maximumPreconditionerNonzeros)
        let prepared: PreparedNativeSPICESimulation
        let osdiInputs: CoreSpiceCLIConditionalFlowOSDI?
        if let catalog, let osdi = request.osdi {
            let value = try CoreSpiceCLIConditionalFlowOSDI(catalog: catalog, policy: osdi)
            osdiInputs = value
            prepared = try await SPICENativeSimulation().prepare(input, limits: nativeLimits, osdi: catalog.runtime,
                constitutive: value.constitutive, cancellation: cancellation)
        } else {
            osdiInputs = nil
            prepared = try SPICENativeSimulation().prepareNativeConstitutive(input, limits: nativeLimits, cancellation: cancellation)
        }
        let record: CoreSpiceCLIConditionalFlowRecord
        do {
            try check()
            if let saved = replay?.value {
                guard saved.schemaVersion == 1, saved.status == "conditional", saved.request == request,
                      saved.sourceInputIdentity == prepared.input.sourceInputIdentity,
                      saved.sourceConfigurationIdentity == prepared.input.configuration.identity,
                      saved.nativeConfigurationIdentity == prepared.configurationIdentity,
                      saved.osdiCatalog == catalog?.sourceReference else {
                    throw CoreSpiceCLIConditionalFlowFailure.replayIdentityMismatch
                }
            }
            let result = try await prepared.certifyPrescribedVoltageFlow(request: flowRequest,
                capture: osdiInputs?.capture, range: osdiInputs?.range, limits: request.limits, cancellation: cancellation)
            let inspection = try result.inspection(maximumRetainedBytes: request.maximumInspectionBytes, cancellation: cancellation)
            record = .init(schemaVersion: 1, status: "conditional", sourceInputIdentity: prepared.input.sourceInputIdentity,
                sourceConfigurationIdentity: prepared.input.configuration.identity, nativeConfigurationIdentity: prepared.configurationIdentity,
                algorithmIdentity: "CoreSpice.NativeCPU.prescribed-voltage-conditional-flow.v1", solverIdentity: prepared.solverIdentity,
                request: request, sources: captured.sources.map { $0.binding.reference },
                osdiCatalog: catalog?.sourceReference, inspection: inspection)
            if let saved = replay?.value, saved != record { throw CoreSpiceCLIConditionalFlowFailure.replayInspectionMismatch }
            try check()
        } catch { try prepared.close(after: error) }
        do { try prepared.close() }
        catch { try prepared.close(after: error) }
        do {
            try check()
            let upper = try CoreSpiceCLIJSONUpperBound.count(record, maximumBytes: request.maximumRecordBytes, resources: resources)
            let scratch = try resources.reserveStorage(kind: .temporaryBytes, byteCount: upper)
            defer { withExtendedLifetime(scratch) {} }
            let encoder = JSONEncoder(); encoder.outputFormatting = [.sortedKeys]
            let encoded = try encoder.encode(record)
            guard UInt64(encoded.count) <= upper else { throw CLIError.state("Conditional-flow serialization bound exceeded") }
            try check()
            let staged = try publication.stage(for: outputPath)
            try encoded.write(to: URL(fileURLWithPath: staged))
            try check()
            try publication.publish()
        } catch { try publication.failed(error) }
        return record
    }
    private struct Admitted<Value> {
        let value: Value
        let lease: SPICESourceStorageReservation
    }
    /// Finite transport cap and conservative decoded logical payload admission precede JSON materialization.
    private func decode<Value: Decodable>(path: String, maximumBytes: UInt64,
        resources: SPICESimulationResources) throws -> Admitted<Value> {
        let readLease = try resources.reserveStorage(kind: .temporaryBytes, byteCount: maximumBytes)
        defer { withExtendedLifetime(readLease) {} }
        let bytes = try LocalSPICESourceReader().read(at: path, maximumByteCount: maximumBytes,
            maximumPageByteCount: min(4096, maximumBytes))
        let upper = try CoreSpiceCLIPrecisionExecution.add(4096,
            CoreSpiceCLIPrecisionExecution.multiply(UInt64(bytes.count), 32))
        let lease = try resources.reserveStorage(kind: .liveOwnedBytes, byteCount: upper)
        try resources.charge(.projectedBytes, units: UInt64(bytes.count))
        let value = try JSONDecoder().decode(Value.self, from: bytes)
        return .init(value: value, lease: lease)
    }
}
