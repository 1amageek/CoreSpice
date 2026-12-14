import CoreSpiceIO
import CoreSpiceDevices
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

    @Test func standardSineCoveragePersistsAllCoefficientsAndActualBias() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer {
            do { try FileManager.default.removeItem(at: directory) }
            catch { Issue.record("Temporary fixture cleanup failed: \(error)") }
        }
        let source = directory.appendingPathComponent("sine.cir")
        for analysis in [".op", ".ac lin 2 1k 2k", ".tran 100n 3u"] {
            try "sine\nVDD out 0 DC 2 SIN(3 1 1meg 1u -1meg 90) AC 1\nR1 out 0 1k\n\(analysis)\n.end\n".write(to: source, atomically: true, encoding: .utf8)
            let result = try await CoreSpicePreparedCommand(arguments: [source.path, "--supply-binding", "vdd", "1", "0"]).executeWithRecord()
            let bytes = Data(try CoreSpiceCLIJSON.encode(result.record).utf8)
            let restored = try JSONDecoder().decode(CoreSpiceCLIPreparedRunRecord.self, from: bytes)
            let coverage = try #require(restored.prescribedSupplyCoverage?.first)
            if analysis.hasPrefix(".tran") {
                #expect(coverage.family == "dampedSine")
                #expect(coverage.values == [3, 1, 1e6, 1e-6, -1e6, 90])
                #expect(try coverage.value(at: 0) == 4)
                #expect(try coverage.value(at: 0.5e-6) == 4)
                let voltage = try #require(result.output.waveform.variables.firstIndex { $0.name.lowercased() == "v(out)" })
                for (point, time) in result.output.waveform.sweepValues.enumerated() {
                    #expect(abs(try #require(result.output.waveform.realValue(variable: voltage, point: point)) - coverage.value(at: time)) < 1e-8)
                }
                var fields = try #require(JSONSerialization.jsonObject(with: bytes) as? [String: Any])
                let original = try #require(fields["prescribedSupplyCoverage"] as? [[String: Any]])
                for bad in [[3.0, 1, 1e6, 1e-6, 90], [3, 1, 1e6, 0, -1e300, 90]] {
                    var laws = original; laws[0]["values"] = bad; fields["prescribedSupplyCoverage"] = laws
                    let malformed = try JSONSerialization.data(withJSONObject: fields)
                    #expect(throws: (any Error).self) { try JSONDecoder().decode(CoreSpiceCLIPreparedRunRecord.self, from: malformed) }
                }
            } else {
                #expect(coverage.family == "dc" && coverage.values == [2])
                #expect(try coverage.value(at: 0) == 2)
            }
        }
    }

    @Test func pulseClockPersistsWithoutReinterpretingHistoricalCoverage() async throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".cir")
        let deck = "pulse\nVDD out 0 PULSE(0 1 1m 1p 1p 5p 20p)\nR1 out 0 1k\n.tran 0.03 1.00000001m\n.end\n"
        try deck.write(to: url, atomically: true, encoding: .utf8)
        defer {
            do { try FileManager.default.removeItem(at: url) }
            catch { Issue.record("Temporary fixture cleanup failed: \(error)") }
        }
        let result = try await CoreSpicePreparedCommand(arguments: [url.path, "--supply-binding", "vdd", "1", "0"])
            .executeWithRecord()
        let encoded = try CoreSpiceCLIJSON.encode(result.record)
        let record = try JSONDecoder().decode(CoreSpiceCLIPreparedRunRecord.self, from: Data(encoded.utf8))
        let coverage = try #require(record.prescribedSupplyCoverage?.first)
        #expect(coverage.family == "indexedPulse")
        let end = 1e-3 + 7e-12
        #expect(try coverage.value(at: end) == 0)
        let wave = result.output.waveform
        let column = try #require(wave.variables.firstIndex { $0.name.lowercased() == "v(out)" })
        let index = try #require(wave.sweepValues.firstIndex(of: end))
        #expect(wave.realValue(variable: column, point: index) == 0)

        let original = try JSONEncoder().encode(coverage)
        var fields = try #require(JSONSerialization.jsonObject(with: original) as? [String: Any])
        fields["family"] = "pulse"
        let bytes = try JSONSerialization.data(withJSONObject: fields)
        let historical = try JSONDecoder().decode(CoreSpiceCLISupplyCoverage.self, from: bytes)
        #expect(try historical.value(at: end) == 2.7970619043138356e-8)
        fields["values"] = Array(coverage.values.dropLast())
        let incomplete = try JSONSerialization.data(withJSONObject: fields)
        let invalid = try JSONDecoder().decode(CoreSpiceCLISupplyCoverage.self, from: incomplete)
        #expect(throws: (any Error).self) { try invalid.value(at: end) }
    }

    @Test func historicalUndampedSineInspectionKeepsItsPreDelayHold() throws {
        let identity = String(repeating: "a", count: 64)
        let fields: [String: Any] = ["sourceName": "vdd", "positiveNode": 1, "negativeNode": 0,
            "startTime": 0, "stopTime": 3e-6, "sourceInputIdentity": identity,
            "conditionIdentity": identity, "configurationIdentity": identity,
            "family": "sine", "values": [3.0, 1, 1e6, 1e-6, 90]]
        let bytes = try JSONSerialization.data(withJSONObject: fields)
        let historical = try JSONDecoder().decode(CoreSpiceCLISupplyCoverage.self, from: bytes)
        try historical.validate(sourceInputIdentity: identity, configurationIdentity: identity, analysis: .transient)
        #expect(try historical.value(at: 0.5e-6) == 3)
        #expect(try historical.value(at: 1e-6) == 4)
        let restored = try JSONDecoder().decode(CoreSpiceCLISupplyCoverage.self,
            from: Data(try CoreSpiceCLIJSON.encode(historical).utf8))
        #expect(restored.family == "sine" && restored.values == historical.values)
        #expect(try restored.value(at: 0.5e-6) == 3)
    }

    @Test func rawDualSourceDCSweepExecutesAndReloadsWithoutChangingSourceMetadata() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer {
            do { try FileManager.default.removeItem(at: directory) }
            catch { Issue.record("Temporary fixture cleanup failed: \(error)") }
        }
        let source = directory.appendingPathComponent("dc-source.cir")
        for current in [false, true] {
            let name = current ? "IIN" : "VDD"
            let terminals = current ? "0 out" : "out 0"
            let sweep = current ? "1m 2m 1m" : "1 2 1"
            let text = "dc override\n\(name) \(terminals) DC 2 SIN(3 1 1meg 1u 200k 90) AC 1\nR1 out 0 1k\n.dc \(name) \(sweep)\n.end\n"
            try text.write(to: source, atomically: true, encoding: .utf8)
            let arguments = [source.path] + (current ? [] : ["--supply-binding", "vdd", "1", "0"])
            let result = try await CoreSpicePreparedCommand(arguments: arguments).executeWithRecord()
            let bytes = Data(try CoreSpiceCLIJSON.encode(result.record).utf8)
            let restored = try JSONDecoder().decode(CoreSpiceCLIPreparedRunRecord.self, from: bytes)
            #expect(restored.sourceInputIdentity == result.record.sourceInputIdentity)
            #expect(restored.configurationIdentity == result.record.configurationIdentity)
            #expect(restored.points == 2)
            #expect(try String(contentsOf: source, encoding: .utf8) == text)
            let original = try #require(result.output.prepared.input.circuit.instances.first { $0.name.lowercased() == name.lowercased() })
            guard case .real(let dc)? = original.parameters[current ? "i" : "v"],
                  case .real(let damping)? = original.parameters["theta"],
                  case .real(let phase)? = original.parameters["phase"] else {
                Issue.record("CLI DC override lost original source metadata"); return
            }
            #expect(dc == 2 && damping == 200_000 && phase == 90)
            let voltage = try #require(result.output.waveform.variables.firstIndex { $0.name.lowercased() == "v(out)" })
            for point in 0..<2 {
                #expect(abs(try #require(result.output.waveform.realValue(variable: voltage, point: point)) - Double(point + 1)) < 1e-8)
            }
            for law in ["SIN(3 1 0)", "SIN(3 1 1meg) mystery=1"] {
                let invalid = "invalid dc override\n\(name) \(terminals) DC 2 \(law)\nR1 out 0 1k\n.dc \(name) \(sweep)\n.end\n"
                try invalid.write(to: source, atomically: true, encoding: .utf8)
                do {
                    _ = try await CoreSpicePreparedCommand(arguments: arguments).executeWithRecord()
                    Issue.record("CLI DC override bypassed canonical source admission")
                } catch SPICESimulationPreparationError.lowering(let error) {
                    #expect(error is DeviceBindingError)
                }
            }
        }
    }

}
