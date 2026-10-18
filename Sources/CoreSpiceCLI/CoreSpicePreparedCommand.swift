import CircuiteFoundation
import CircuiteFoundationCrypto
import CoreSpice
import CoreSpiceDevices
import CoreSpiceIO
import CoreSpiceMOSContracts
import CoreSpiceDiodeContracts
import Foundation

/// Explicit source catalog CLI adapter; all grammar, settings and numerical dispatch belong to CoreSpice.
struct CoreSpicePreparedCommand {
    let arguments: [String]
    func execute(cancellation: CancellationToken = .init()) async throws -> SPICENativeSimulationOutput {
        try await executeWithRecord(cancellation: cancellation).output
    }
    func executeWithRecord(cancellation: CancellationToken = .init()) async throws -> (output: SPICENativeSimulationOutput, record: CoreSpiceCLIPreparedRunRecord, serializedPrecisionJSON: String?, serializationReservation: SPICESourceStorageReservation?) {
        try Task.checkCancellation()
        if cancellation.isCancelled { throw CancellationError() }
        guard let rootPath = arguments.first, !rootPath.hasPrefix("--") else {
            throw CLIError.invalidArguments("prepared requires a root deck path")
        }
        var paths: [(String,String)] = [("root",rootPath)]
        var routes: [SPICESourceCatalogRoute] = []
        var profile: MOSInputProfile = .pinnedNgspiceNormalV1
        var seed: UInt64 = 1
        var diodeProfile: DiodeInputProfile = .genericDiodeV1
        var hasDiodeProfile = false
        var hasProfile = false
        var hasSeed = false
        var hasJSON = false
        var osdiCatalogPath: String?
        var executionProfilePath: String?
        var csvPath: String?
        var pairedCSVPath: String?
        var index = 1
        while index < arguments.count {
            let flag = arguments[index]; index += 1
            if flag == "--execution-profile" {
                guard executionProfilePath == nil, index < arguments.count, !arguments[index].hasPrefix("--") else {
                    throw CLIError.invalidArguments("--execution-profile requires one profile path")
                }
                executionProfilePath = arguments[index]; index += 1; continue
            }
            if flag == "--osdi-catalog" || flag == "--csv" || flag == "--paired-csv" {
                guard index < arguments.count, !arguments[index].hasPrefix("--") else {
                    throw CLIError.invalidArguments("Missing value after \(flag)")
                }
                if flag == "--osdi-catalog" {
                    guard osdiCatalogPath == nil else { throw CLIError.invalidArguments("duplicate --osdi-catalog") }
                    osdiCatalogPath = arguments[index]
                } else if flag == "--paired-csv" {
                    guard pairedCSVPath == nil else { throw CLIError.invalidArguments("duplicate --paired-csv") }
                    pairedCSVPath = arguments[index]
                } else {
                    guard csvPath == nil else { throw CLIError.invalidArguments("duplicate --csv") }
                    csvPath = arguments[index]
                }
                index += 1; continue
            }
            if flag == "--json" {
                guard !hasJSON else { throw CLIError.invalidArguments("duplicate --json") }
                hasJSON = true; continue
            }
            if flag == "--mos-profile" {
                guard !hasProfile else { throw CLIError.invalidArguments("duplicate --mos-profile") }
                hasProfile = true
                guard index < arguments.count, let selected = MOSInputProfile(rawValue: arguments[index]) else {
                    throw CLIError.invalidArguments("--mos-profile expects coreStrictV1 or pinnedNgspiceNormalV1")
                }
                profile = selected; index += 1; continue
            }
            if flag == "--diode-profile" {
                guard !hasDiodeProfile else { throw CLIError.invalidArguments("duplicate --diode-profile") }
                hasDiodeProfile = true
                guard index < arguments.count, let selected = CoreSpiceCLIDiodeRecord.profile(named: arguments[index]) else {
                    throw CLIError.invalidArguments("--diode-profile expects coreDiodeV1 or genericDiodeV1")
                }
                diodeProfile = selected; index += 1; continue
            }
            if flag == "--seed" {
                guard !hasSeed else { throw CLIError.invalidArguments("duplicate --seed") }
                hasSeed = true
                guard index < arguments.count, let selected = UInt64(arguments[index]) else {
                    throw CLIError.invalidArguments("--seed expects a nonnegative integer")
                }
                seed = selected; index += 1; continue
            }
            let count: Int
            switch flag { case "--source": count = 2; case "--include": count = 3; case "--library": count = 4
            default: throw CLIError.invalidArguments("unknown prepared argument: \(flag)") }
            guard count <= arguments.count - index else { throw CLIError.invalidArguments("missing values after \(flag)") }
            if flag == "--source" { paths.append((arguments[index],arguments[index+1])) }
            else { routes.append(.init(parentKey:arguments[index],childKey:arguments[index+2],literalRoute:arguments[index+1],
                kind:flag == "--include" ? .include : .externalLibrary,
                selectedSection:flag == "--library" ? arguments[index+3] : nil)) }
            index += count
        }
        let osdiCatalog = try osdiCatalogPath.map { try CoreSpiceCLIOSDICatalog.load(path: $0) }
        var policy = try CoreSpiceCLIExecutionPolicy.developerV1(profile: profile, seed: seed, diodeProfile: diodeProfile)
        if let executionProfilePath {
            let selected = try CoreSpiceCLIExecutionProfile.load(path: executionProfilePath)
            policy = try policy.applying(selected.profile, reference: selected.reference)
        }
        policy = try policy.applying(osdiCatalog?.executionBudget)
        if pairedCSVPath != nil && osdiCatalog?.executionBudget == nil {
            throw CoreSpiceCLIOSDIError.unsupportedAnalysis("paired CSV requires explicit precision transient input")
        }
        var publication = try osdiCatalog?.executionBudget.map { _ in
            try CoreSpiceCLIPrecisionPublication(inputs: paths.map { $0.1 } + (osdiCatalog?.protectedInputPaths ?? []),
                outputs: [csvPath, pairedCSVPath].compactMap { $0 })
        }
        // CLI finite developer policy v1; source-declared complete numerical policy remains authoritative.
        let resources = try policy.resources()
        var sources: [SPICECheckedSource] = []
        var totalSourceBytes: UInt64 = 0
        for (key,path) in paths {
            try resources.checkCancellation()
            if cancellation.isCancelled { throw CancellationError() }
            let readReservation = try resources.reserveStorage(kind:.temporaryBytes,byteCount:policy.maximumSourceBytes)
            let bytes = try LocalSPICESourceReader().read(at:path,maximumByteCount:policy.maximumSourceBytes,maximumPageByteCount:min(4096, policy.maximumSourceBytes))
            let (nextSourceBytes, sourceOverflow) = totalSourceBytes.addingReportingOverflow(UInt64(bytes.count))
            if policy.executionProfile != nil {
                guard !sourceOverflow, nextSourceBytes <= policy.maximumSourceBytes else {
                    throw SPICESourceCaptureError.totalByteLimitExceeded(limit: policy.maximumSourceBytes, requested: nextSourceBytes)
                }
            }
            totalSourceBytes = nextSourceBytes
            let arrayReservation = try resources.reserveStorage(kind:.temporaryBytes,byteCount:UInt64(bytes.count))
            try resources.charge(.projectedBytes,units:UInt64(bytes.count)); try resources.chargeHashedBytes(UInt64(bytes.count))
            let array = Array(bytes)
            let digest = try SHA256ContentDigester().digest(using:.sha256,
                limits:.init(maximumChunkByteCount:UInt64(max(1,bytes.count)),maximumTotalByteCount:UInt64(max(1,bytes.count)),maximumUpdateCount:1)) {
                    (lease: borrowing ContentDigestUpdateLease) throws(ContentDigestError) in
                try lease.update(array)
            }
            let binding = SPICEExactSourceBinding(key:key,reference:try ArtifactReference(digest:digest.digest,
                byteCount:UInt64(bytes.count),descriptor:.init(role:.input,kind:.netlist,format:.spice)))
            sources.append(try .admit(binding:binding,bytes:array.span,resources:resources,maximumPageByteCount:4096))
            withExtendedLifetime((readReservation,arrayReservation)) {}
        }
        let output = try await Self.execute(sources: sources, routes: routes, policy: policy,
            osdiCatalog: osdiCatalog, resources: resources, cancellation: cancellation)
        let record = try CoreSpiceCLIPreparedRunRecord(output, budget: osdiCatalog?.executionBudget,
            executionProfile: policy.executionProfile, executionProfileReference: policy.executionProfileReference)
        // Serialize and strictly reload precision evidence before publishing files.
        let serializedPrecisionJSON = record.osdiExecution?.precision == nil ? nil : try CoreSpiceCLIJSON.encode(record)
        let serializationReservation = try serializedPrecisionJSON.map { try resources.reserveStorage(kind: .liveOwnedBytes, byteCount: UInt64($0.utf8.count)) }
        do {
            if let pairedCSVPath {
                guard let execution = record.osdiExecution else { throw CoreSpiceCLIOSDIError.incompleteReceipt("Missing precision companion source") }
                let target = try publication?.stage(for: pairedCSVPath) ?? pairedCSVPath
                try execution.savePairedCSV(path: target)
            }
            if let csvPath {
                try Task.checkCancellation()
                if cancellation.isCancelled { throw CancellationError() }
                let projected = try SPICEOutputProjector.project(output.waveform, controls: output.prepared.input.netlist.controls)
                let target = try publication?.stage(for: csvPath) ?? csvPath
                _ = try await SPICEIO.exportToCSV(projected, path: target)
            }
            try publication?.publish()
        } catch {
            if var publication { try publication.failed(error) }
            throw error
        }
        return (output, record, serializedPrecisionJSON, serializationReservation)
    }

    /// Shared typed composition; callers supply the exact already captured immutable source graph.
    static func execute(sources: [SPICECheckedSource], routes: [SPICESourceCatalogRoute],
                        policy: CoreSpiceCLIExecutionPolicy, osdiCatalog: CoreSpiceCLIOSDICatalog.Loaded?,
                        resources: SPICESimulationResources, cancellation: CancellationToken = .init()) async throws -> SPICENativeSimulationOutput {
        guard !sources.isEmpty else { throw CLIError.state("No captured root source") }
        let parser = ParserConfiguration(resolveIncludes:true)
        let environment = try SPICEPreprocessingEnvironment.empty(policyIdentity:"corespice-cli-prepared-v1",
            configuration:parser,resources:resources,maximumPageByteCount:4096)
        let limits = policy.numericalLimits
        let input = try await SPICESimulationPreparer().prepare(.init(root:sources[0],environment:environment,
            catalog:sources.map(\.binding),routes:routes,provider:Provider(sources:sources),configuration:parser,
            operatingPolicy:.recordActual,limits:.init(maximumElements:policy.maximumElements,maximumTransformBytes:policy.maximumTemporaryBytes,
                maximumSweepPoints:1000,maximumPageByteCount:4096,numerical:limits),profile:policy.profile,seed:policy.seed,resolutionLimits:policy.resolutionLimits,diodeProfile:policy.diodeProfile,osdiInstances:osdiCatalog?.instances ?? [:]),resources:resources)
        if osdiCatalog?.executionBudget != nil {
            guard case .transient = input.configuration.analysis else {
                throw CoreSpiceCLIOSDIError.unsupportedAnalysis("precision catalog supports transient only")
            }
        }
        let native = SPICENativeSimulation()
        let conditions = try input.configuration.options.operatingConditions()
        let capabilities: MOSAnalysisCapabilities
        switch input.configuration.analysis {
        case .op, .dc: capabilities = [.dc]
        case .transient: capabilities = [.dc, .transient]
        case .ac: capabilities = [.dc, .ac]
        case .noise: capabilities = [.dc, .ac, .noise]
        }
        if input.configuration.options.bsim4PreparationPolicy == nil,
           let instance = input.circuit.instances.first(where: {
               if case .resolved(let selected) = $0.mos { return selected.release == .bsim4_4_8_3 }; return false
           }) { throw CoreSpiceDevices.BSIM4DeviceError.missingPreparationPolicy(instance.name) }
        let nativeLimits = SPICENativeExecutionLimits(maximumDeviceCount:policy.maximumElements,
            maximumMatrixDimension:input.configuration.numericalLimits.maximumMatrixDimension,maximumAllocationBytes:policy.maximumAllocationBytes,
            mosPreparationLimits:policy.preparationLimits,
            mosPreparationConditions:try .init(ambientKelvin:conditions.temperatureKelvin,
                nominalKelvin:conditions.nominalTemperatureKelvin,analysisCapabilities:capabilities,
                maximumStressIterations:input.configuration.options.bsim4PreparationPolicy?.maximumStressIterations ?? 1),
            diodePreparationLimits:policy.diodePreparationLimits,diodeAnalyses:.init(rawValue:capabilities.rawValue))
        if cancellation.isCancelled { throw CancellationError() }
        let prepared: PreparedNativeSPICESimulation
        if let osdiCatalog { prepared = try await native.prepare(input, limits: nativeLimits, osdi: osdiCatalog.runtime) }
        else { prepared = try native.prepare(input, limits: nativeLimits) }
        let output = try await native.execute(prepared,cancellation:cancellation)
        return output
    }
    private struct Provider: SPICEExactSourceProviding {
        let sources: [SPICECheckedSource]
        func source(for binding:SPICEExactSourceBinding,work:any SPICESourceWorkAccounting,
                    maximumPageByteCount:UInt64) async throws -> SPICECheckedSource {
            guard let source = sources.first(where:{$0.binding == binding}) else { throw SPICEExactSourceError.undeclaredSource(binding.key) }
            return source
        }
    }
}
