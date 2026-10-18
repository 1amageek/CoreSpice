import CircuiteFoundation
import CircuiteFoundationCrypto
import CoreSpice
import CoreSpiceAnalysis
import CoreSpiceIO
import CoreSpiceMOSContracts
import CoreSpiceWaveform
import Foundation

@main
struct SparseQualificationTool {
    enum Failure: Error { case arguments, missingValue, roundtripMismatch, unexpectedInclude(String), sourceOverridesWorkLimit }
    static func main() async throws {
        let arguments = Array(CommandLine.arguments.dropFirst())
        if arguments.first == "--matrix" { try SparseMatrixQualification.run(arguments); return }
        guard arguments.count == 5, let bytesLimit = UInt64(arguments[3]), bytesLimit > 0,
              let workLimit = Int(arguments[4]), workLimit > 0 else { throw Failure.arguments }
        // Arguments: deck, CSV, JSON, admitted bytes, numerical work units.
        let started = ProcessInfo.processInfo.systemUptime
        let bytes = Array(try Data(contentsOf: URL(fileURLWithPath: arguments[0])))
        let resources = try SPICESimulationResources(maximumLiveBytes: bytesLimit,
            maximumTemporaryBytes: bytesLimit, maximumWorkUnits: UInt64(workLimit), maximumHashedBytes: bytesLimit)
        let digest = try SHA256ContentDigester().digest(using: .sha256,
            limits: .init(maximumChunkByteCount: UInt64(bytes.count), maximumTotalByteCount: UInt64(bytes.count), maximumUpdateCount: 1)) {
                (lease: borrowing ContentDigestUpdateLease) throws(ContentDigestError) in try lease.update(bytes)
        }
        let binding = SPICEExactSourceBinding(key: "root", reference: try ArtifactReference(digest: digest.digest,
            byteCount: UInt64(bytes.count), descriptor: .init(role: .input, kind: .netlist, format: .spice)))
        let source = try SPICECheckedSource.admit(binding: binding, bytes: bytes.span,
            resources: resources, maximumPageByteCount: 4096)
        let parser = ParserConfiguration(resolveIncludes: true)
        let environment = try SPICEPreprocessingEnvironment.empty(policyIdentity: "sparse-qualification-v1",
            configuration: parser, resources: resources, maximumPageByteCount: 4096)
        let limits = TransientExecutionLimits(maximumAcceptedSteps: 10_000, maximumSolveAttempts: 40_000,
            maximumNewtonIterations: 100_000, maximumSavedScalars: 10_000_000, maximumMatrixDimension: 250_000,
            maximumWorkUnits: workLimit, maximumBreakpoints: 100_000)
        let elements = 100_000
        let input = try await SPICESimulationPreparer().prepare(.init(root: source, environment: environment,
            catalog: [binding], routes: [], provider: NoIncludes(), configuration: parser,
            operatingPolicy: .recordActual, limits: .init(maximumElements: elements,
                maximumTransformBytes: bytesLimit, maximumSweepPoints: 1000,
                maximumPageByteCount: 4096, numerical: limits), profile: .coreStrictV1, seed: 1,
            resolutionLimits: MOSResolutionLimits(maximumRetainedBytes: bytesLimit / 8,
                maximumDiagnosticBytes: 1024 * 1024, maximumScopeDepth: 64,
                maximumSymbols: elements, maximumScopes: elements, maximumInvocations: elements,
                maximumInvocationBindings: elements, maximumDeclarations: elements,
                maximumPrograms: elements, maximumBindings: elements, maximumFunctions: elements,
                maximumFunctionDepth: 64, maximumExpressionNodes: elements, maximumExpressionDepth: 64,
                maximumCandidates: elements, maximumCacheEntries: elements,
                maximumEvaluationSteps: UInt64(workLimit))), resources: resources)
        guard input.configuration.numericalLimits.maximumWorkUnits <= workLimit else { throw Failure.sourceOverridesWorkLimit }
        let frontendFinished = ProcessInfo.processInfo.systemUptime
        let prepared = try SPICENativeSimulation().prepare(input, limits: .init(maximumDeviceCount: elements,
            maximumMatrixDimension: input.configuration.numericalLimits.maximumMatrixDimension,
            maximumAllocationBytes: bytesLimit))
        let preparationFinished = ProcessInfo.processInfo.systemUptime
        let output = try await SPICENativeSimulation().execute(prepared, cancellation: .init())
        let executionFinished = ProcessInfo.processInfo.systemUptime
        _ = try await SPICEIO.exportToCSV(output.waveform, path: arguments[1])
        let exported = ProcessInfo.processInfo.systemUptime
        let reloaded = try CSVWaveformReader().read(contentsOfFile: arguments[1])
        guard reloaded.variables.map(\.name) == output.waveform.variables.map(\.name),
              reloaded.pointCount == output.waveform.pointCount,
              reloaded.isComplex == output.waveform.isComplex else { throw Failure.roundtripMismatch }
        var maximumRoundtripError = 0.0
        for point in 0..<output.waveform.pointCount {
            guard let savedCoordinate = reloaded.sweepValue(at: point),
                  let coordinate = output.waveform.sweepValue(at: point),
                  abs(savedCoordinate - coordinate) <= 5e-15 * max(abs(coordinate), 1e-300) else {
                throw Failure.roundtripMismatch
            }
            for variable in output.waveform.variables.indices {
                guard let saved = reloaded.complexValue(variable: variable, point: point),
                      let actual = output.waveform.complexValue(variable: variable, point: point),
                      actual.real.isFinite, actual.imag.isFinite else { throw Failure.missingValue }
                for (lhs, rhs) in [(saved.real, actual.real), (saved.imag, actual.imag)] {
                    let error = abs(lhs - rhs)
                    guard error <= 5e-15 * max(abs(rhs), 1e-300) else { throw Failure.roundtripMismatch }
                    maximumRoundtripError = max(maximumRoundtripError, error)
                }
            }
        }
        let finished = ProcessInfo.processInfo.systemUptime
        let receipt = Receipt(sourceSHA256: digest.digest.hexadecimalValue,
            sourceInputIdentity: output.sourceInputIdentity.hexadecimalValue,
            configurationIdentity: output.configurationIdentity.hexadecimalValue,
            solverIdentity: output.prepared.solverIdentity,
            algorithmIdentity: output.prepared.algorithmIdentity,
            maximumAdmittedBytes: bytesLimit, maximumResolutionRetainedBytes: bytesLimit / 8, maximumWorkUnits: input.configuration.numericalLimits.maximumWorkUnits,
            frontendSeconds: frontendFinished - started,
            nativePreparationSeconds: preparationFinished - frontendFinished,
            executionSeconds: executionFinished - preparationFinished,
            exportSeconds: exported - executionFinished, reloadSeconds: finished - exported,
            measuredTotalSeconds: finished - started, variableNames: reloaded.variables.map(\.name),
            coordinates: reloaded.sweepValues, statistics: output.statistics,
            phases: output.phases.map { Phase(analysis: $0.analysis, points: $0.completedPointCount) },
            maximumCSVRoundtripAbsoluteError: maximumRoundtripError)
        let encoder = JSONEncoder(); encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let encoded = try encoder.encode(receipt)
        try encoded.write(to: URL(fileURLWithPath: arguments[2]), options: .atomic)
        let restored = try JSONDecoder().decode(Receipt.self, from: Data(contentsOf: URL(fileURLWithPath: arguments[2])))
        guard restored == receipt else { throw Failure.roundtripMismatch }
        print(String(decoding: encoded, as: UTF8.self))
    }
    private struct NoIncludes: SPICEExactSourceProviding {
        func source(for binding: SPICEExactSourceBinding, work: any SPICESourceWorkAccounting,
                    maximumPageByteCount: UInt64) async throws -> SPICECheckedSource {
            throw Failure.unexpectedInclude(binding.key)
        }
    }
    private struct Phase: Codable, Equatable { let analysis: String; let points: Int }
    private struct Receipt: Codable, Equatable {
        let sourceSHA256: String
        let sourceInputIdentity: String
        let configurationIdentity: String
        let solverIdentity: String
        let algorithmIdentity: String
        let maximumAdmittedBytes: UInt64
        let maximumResolutionRetainedBytes: UInt64
        let maximumWorkUnits: Int
        let frontendSeconds: Double
        let nativePreparationSeconds: Double
        let executionSeconds: Double
        let exportSeconds: Double
        let reloadSeconds: Double
        let measuredTotalSeconds: Double
        let variableNames: [String]
        let coordinates: [Double]
        let statistics: TransientExecutionStatistics
        let phases: [Phase]
        let maximumCSVRoundtripAbsoluteError: Double
    }
}
