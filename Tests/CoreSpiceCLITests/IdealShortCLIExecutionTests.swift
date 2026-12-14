import CoreSpice
import CoreSpiceExporterCSV
import Foundation
import SignoffToolSupport
import Testing
@testable import CoreSpiceCLICore

@Suite("Original ideal-short executable save and fresh reload", .timeLimit(.minutes(2)))
struct IdealShortCLIExecutionTests {
    private func directory() throws -> URL {
        let root: URL
        if let path = ProcessInfo.processInfo.environment["CORESPICE_IDEAL_SHORT_OUTPUT"] {
            root = URL(fileURLWithPath: path).appendingPathComponent(UUID().uuidString)
        } else {
            root = FileManager.default.temporaryDirectory.appendingPathComponent("ideal-short-cli-" + UUID().uuidString)
        }
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        return root
    }
    private func cleanup(_ root: URL) {
        if ProcessInfo.processInfo.environment["CORESPICE_IDEAL_SHORT_OUTPUT"] == nil {
            do { try FileManager.default.removeItem(at: root) }
            catch { Issue.record("Ideal-short fixture cleanup failed: \(error)") }
        }
    }
    private func process(_ arguments: [String], output: URL) async throws -> TimedProcessResult {
        let environment = ProcessInfo.processInfo.environment
        let workspace = try WorkspaceCLIExecutable.path(in: environment)
        let executable = try #require(workspace ?? environment["CORESPICE_OSDI_CLI_EXECUTABLE"])
        let runner = TimedProcessRunner(timeoutSeconds: 15, maximumOutputByteCount: 2_000_000, cleanupTimeoutSeconds: 2)
        let result: TimedProcessResult
        do { result = try await runner.run(executableURL: URL(fileURLWithPath: executable), arguments: arguments, control: .init()) }
        catch TimedProcessError.executionFailed(let failure) {
            if let handle = failure.cleanupHandle { try await handle.close(timeoutSeconds: 2) }
            throw TimedProcessError.executionFailed(failure)
        }
        try result.standardOutputData.write(to: output)
        try result.standardErrorData.write(to: output.appendingPathExtension("stderr"))
        return result
    }
    private func equalCSVScalar(_ actual: Double, _ expected: Double) {
        if expected == 0 { #expect(actual == 0) }
        else { #expect(abs(actual - expected) <= 5e-15 * abs(expected) + max(actual.ulp, expected.ulp)) }
    }

    @Test func actualOPACAndTransientSaveAllScalarsAndFreshProcessesMatch() async throws {
        let root = try directory(); defer { cleanup(root) }
        for (name, analysis) in [("op", ".op"), ("ac", ".ac lin 2 1k 2k"), ("tran", ".tran 100u 1m")] {
            let deck = root.appendingPathComponent(name + ".cir")
            let source = "Original source-exact short\nV1 in 0 dc 1 ac 1\nRshort in out -0\nRload out 0 1k\nCload out 0 1u\n" + analysis + "\n.end\n"
            let bytes = Data(source.utf8); try bytes.write(to: deck)
            let firstCSV = root.appendingPathComponent(name + ".csv")
            let secondCSV = root.appendingPathComponent(name + "-fresh.csv")
            let firstPath = root.appendingPathComponent(name + ".json")
            let secondPath = root.appendingPathComponent(name + "-fresh.json")
            let first = try await process(["prepared", deck.path, "--csv", firstCSV.path, "--json"], output: firstPath)
            let second = try await process(["prepared", deck.path, "--csv", secondCSV.path, "--json"], output: secondPath)
            try #require(first.exitCode == 0 && second.exitCode == 0,
                "Actual executable refused \(name): \(String(decoding: first.standardOutputData, as: UTF8.self)); \(String(decoding: second.standardOutputData, as: UTF8.self))")
            let saved = try JSONDecoder().decode(CoreSpiceCLIPreparedRunRecord.self, from: Data(contentsOf: firstPath))
            let fresh = try JSONDecoder().decode(CoreSpiceCLIPreparedRunRecord.self, from: Data(contentsOf: secondPath))
            let api = try await CoreSpicePreparedCommand(arguments: [deck.path]).executeWithRecord()
            #expect(saved.status == "succeeded" && fresh.status == "succeeded")
            #expect(saved.sourceInputIdentity == fresh.sourceInputIdentity && saved.sourceInputIdentity == api.record.sourceInputIdentity)
            #expect(saved.configurationIdentity == fresh.configurationIdentity && saved.configurationIdentity == api.record.configurationIdentity)
            #expect(saved.points == fresh.points && saved.points == api.output.waveform.pointCount)
            #expect(try Data(contentsOf: deck) == bytes)
            #expect(try Data(contentsOf: firstCSV) == Data(contentsOf: secondCSV))
            let cold = try CSVWaveformReader().read(contentsOfFile: firstCSV.path)
            let waveform = api.output.waveform
            #expect(cold.pointCount == waveform.pointCount && cold.variableCount == waveform.variableCount)
            #expect(cold.variables.map(\.name) == waveform.variables.map(\.name))
            for point in 0..<waveform.pointCount {
                equalCSVScalar(cold.sweepValues[point], waveform.sweepValues[point])
                for variable in 0..<waveform.variableCount {
                    if waveform.isComplex {
                        let actual = try #require(cold.complexValue(variable: variable, point: point))
                        let expected = try #require(waveform.complexValue(variable: variable, point: point))
                        equalCSVScalar(actual.real, expected.real); equalCSVScalar(actual.imag, expected.imag)
                    } else {
                        equalCSVScalar(try #require(cold.realValue(variable: variable, point: point)),
                            try #require(waveform.realValue(variable: variable, point: point)))
                    }
                }
            }
        }
    }

    @Test func actualRefusalsPreserveSourceAndPublishNoPartialCSV() async throws {
        let root = try directory(); defer { cleanup(root) }
        let cases = [
            "Rshort in out 0 m=2\nRload out 0 1k\n",
            "Rshort in out metal r=0\nRload out 0 1k\n.model metal R r=1k\n",
            "Rshort in out r=0 resistance=1\nRload out 0 1k\n",
            "R1 in a 0\nR2 a b 0\nR3 b in 0\nRload b 0 1k\n"
        ]
        for (index, resistor) in cases.enumerated() {
            let deck = root.appendingPathComponent("refuse-\(index).cir")
            let bytes = Data(("Refused original short\nV1 in 0 1\n" + resistor + ".op\n.end\n").utf8)
            try bytes.write(to: deck)
            let csv = root.appendingPathComponent("refuse-\(index).csv")
            let result = try await process(["prepared", deck.path, "--csv", csv.path, "--json"],
                output: root.appendingPathComponent("refuse-\(index).json"))
            #expect(result.exitCode != 0)
            let failure = try #require(JSONSerialization.jsonObject(with: result.standardOutputData) as? [String: Any])
            #expect(failure["status"] as? String == "failed")
            let code = try #require(failure["code"] as? String)
            if index == 3 { #expect(["analysis.singular-matrix", "analysis.convergence-failure"].contains(code)) }
            else { #expect(code == "compile.device-binding" && failure["stage"] as? String == "compile") }
            #expect(!FileManager.default.fileExists(atPath: csv.path))
            #expect(try Data(contentsOf: deck) == bytes)
        }
    }
}
