import CoreSpiceIO
@testable import CoreSpiceCLICore
import Foundation
import Testing

@Suite("Prepared supply coverage persistence", .timeLimit(.minutes(1)))
struct PrescribedSupplyCLITests {
    @Test func cliExecutesThenReloadsFullCanonicalCoverageAndRejectsMismatch() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer {
            do { try FileManager.default.removeItem(at: directory) }
            catch { Issue.record("Temporary fixture cleanup failed: \(error)") }
        }
        let source = directory.appendingPathComponent("supply.cir"), saved = directory.appendingPathComponent("completed.json")
        try "supply\nVDD out 0 PWL(0 1 1u 2 2u 1)\nR1 out 0 1k\n.tran 100n 3u\n.end\n".write(to: source, atomically: true, encoding: .utf8)
        let result = try await CoreSpicePreparedCommand(arguments: [source.path, "--supply-binding", "vdd", "1", "0"]).executeWithRecord()
        try Data(CoreSpiceCLIJSON.encode(result.record).utf8).write(to: saved)
        let restored = try JSONDecoder().decode(CoreSpiceCLIPreparedRunRecord.self, from: Data(contentsOf: saved))
        let coverage = try #require(restored.prescribedSupplyCoverage?.first)
        #expect(coverage.family == "pwl" && coverage.values == [0, 1, 1e-6, 2, 2e-6, 1])
        #expect(coverage.startTime == 0 && coverage.stopTime == 3e-6)
        #expect(coverage.conditionIdentity == result.output.prepared.input.configuration.identity.hexadecimalValue)
        #expect(try coverage.value(at: 0.5e-6) == 1.5)
        #expect(try coverage.value(at: 3e-6) == 1)
        #expect(throws: SPICEPrescribedSupplyCoverage.Failure.missingTimeCoverage) { try coverage.value(at: 4e-6) }
        let voltage = try #require(result.output.waveform.variables.firstIndex { $0.name.lowercased() == "v(out)" })
        for (point, time) in result.output.waveform.sweepValues.enumerated() {
            #expect(abs(try #require(result.output.waveform.realValue(variable: voltage, point: point)) - coverage.value(at: time)) < 1e-8)
        }
        var fields = try #require(JSONSerialization.jsonObject(with: Data(contentsOf: saved)) as? [String: Any])
        var records = try #require(fields["prescribedSupplyCoverage"] as? [[String: Any]])
        records[0]["sourceInputIdentity"] = String(repeating: "0", count: 64)
        fields["prescribedSupplyCoverage"] = records
        let mismatched = try JSONSerialization.data(withJSONObject: fields)
        #expect(throws: (any Error).self) { try JSONDecoder().decode(CoreSpiceCLIPreparedRunRecord.self, from: mismatched) }
        do {
            _ = try await CoreSpicePreparedCommand(arguments: [source.path, "--supply-binding", "vdd", "1", "0", "--reference-condition", "27", "1"]).execute()
            Issue.record("CLI accepted a varying supply as a constant reference")
        } catch SPICESimulationPreparationError.conditionMismatch {}
    }
    @Test func zeroTimeBiasCoverageReloadsForOPACAndNonsweptDCBindings() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer {
            do { try FileManager.default.removeItem(at: directory) }
            catch { Issue.record("Temporary fixture cleanup failed: \(error)") }
        }
        let source = directory.appendingPathComponent("bias.cir"), saved = directory.appendingPathComponent("completed.json")
        for analysis in [".op", ".ac lin 2 1k 2k", ".dc VDD 1 2 1"] {
            try "bias\nVDD out 0 2\nVBIAS bias 0 PWL(0 2 1u 3)\nR1 out bias 1k\n\(analysis)\n.end\n".write(to: source, atomically: true, encoding: .utf8)
            let args = [source.path, "--supply-binding", "vdd", "1", "0", "--supply-binding", "vbias", "2", "0"]
            let result = try await CoreSpicePreparedCommand(arguments: args).executeWithRecord()
            try Data(CoreSpiceCLIJSON.encode(result.record).utf8).write(to: saved)
            let bytes = try Data(contentsOf: saved)
            let restored = try JSONDecoder().decode(CoreSpiceCLIPreparedRunRecord.self, from: bytes)
            let coverage = try #require(restored.prescribedSupplyCoverage?.first { $0.sourceName == "vbias" })
            #expect(coverage.positiveNode == 2 && coverage.negativeNode == 0)
            #expect(coverage.startTime == 0 && coverage.stopTime == 0)
            #expect(restored.prescribedSupplyAnalysis == result.output.waveform.metadata.analysisType)
            #expect(try coverage.value(at: 0) == 2)
            #expect(throws: SPICEPrescribedSupplyCoverage.Failure.missingTimeCoverage) { try coverage.value(at: 1e-6) }
            var fields = try #require(JSONSerialization.jsonObject(with: bytes) as? [String: Any])
            fields["prescribedSupplyAnalysis"] = "tran"
            let mismatched = try JSONSerialization.data(withJSONObject: fields)
            #expect(throws: (any Error).self) { try JSONDecoder().decode(CoreSpiceCLIPreparedRunRecord.self, from: mismatched) }
            if analysis != ".dc VDD 1 2 1" {
                _ = try await CoreSpicePreparedCommand(arguments: args + ["--reference-condition", "27", "2"]).execute()
            }
            do {
                _ = try await CoreSpicePreparedCommand(arguments: args + ["--reference-condition", "27", "3"]).execute()
                Issue.record("CLI accepted the wrong time-zero reference")
            } catch SPICESimulationPreparationError.conditionMismatch {}
        }
    }

}
