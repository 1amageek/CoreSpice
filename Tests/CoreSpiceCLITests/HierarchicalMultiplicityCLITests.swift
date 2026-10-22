import CoreSpice
import CoreSpiceIO
import Foundation
import Testing
@testable import CoreSpiceCLICore

@Suite("Hierarchical multiplicity CLI persistence", .timeLimit(.minutes(1)))
struct HierarchicalMultiplicityCLITests {
    @Test func diodeInheritedMExecutesAndReloadsSeparatelyFromModelM() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: false)
        defer { do { try FileManager.default.removeItem(at: root) } catch { Issue.record("Fixture cleanup failed: \(error)") } }
        var currents: [Double] = []
        for multiplier in [1, 3] {
            let deck = root.appendingPathComponent("diode-\(multiplier).cir")
            let csv = root.appendingPathComponent("diode-\(multiplier).csv")
            let saved = root.appendingPathComponent("diode-\(multiplier).json")
            try """
            diode hierarchy persistence
            .options gmin=0
            .model dm D is=1e-14 m=.4 cjo=1p
            .subckt cell out
            D1 out 0 dm m={missing}
            .ends
            Vdrive out 0 .2
            X1 out cell m=\(multiplier)
            .op
            .end
            """.write(to: deck, atomically: true, encoding: .utf8)
            let result = try await CoreSpicePreparedCommand(arguments: [deck.path, "--csv", csv.path]).executeWithRecord()
            try Data(CoreSpiceCLIJSON.encode(result.record).utf8).write(to: saved)
            let record = try JSONDecoder().decode(CoreSpiceCLIPreparedRunRecord.self, from: Data(contentsOf: saved))
            let diode = try #require(record.diodeModels.first)
            #expect(diode.modelParameters["m"] == 0.4)
            #expect(diode.instanceParameters["m"] == Double(multiplier))
            #expect(diode.orderedAssignmentEvidence && diode.captureID != nil)
            #expect(record.nativeDCResult == result.record.nativeDCResult)
            #expect(record.sourceInputIdentity == result.output.sourceInputIdentity.hexadecimalValue)
            let row = try #require(result.output.waveform.variables.firstIndex { $0.name.lowercased() == "i(vdrive)" })
            let current = try #require(result.output.waveform.realValue(variable: row, point: 0))
            currents.append(current)
            let lines = try String(contentsOf: csv, encoding: .utf8).split(whereSeparator: \.isNewline)
            let values = try #require(lines.last).split(separator: ",")
            #expect(abs(try #require(Double(values[row + 1])) - current) < 1e-18)
        }
        #expect(currents[0] < 0 && abs(currents[1] - 3 * currents[0]) < 1e-14)
    }

    @Test func behavioralAndStaticCapacitorHierarchyPersistActualDifferentCurrents() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: false)
        defer { do { try FileManager.default.removeItem(at: root) } catch { Issue.record("Fixture cleanup failed: \(error)") } }
        for (index, pair) in [("q={1n*v(out)} m=7 m=11", 7.0), ("q={1n*v(out)}", 3.0),
                              ("1n m=7", 3.0), ("m={7} q={1n*v(out)}", 0.0)].enumerated() {
            let deck = root.appendingPathComponent("cap-\(index).cir"), csv = root.appendingPathComponent("cap-\(index).csv")
            let saved = root.appendingPathComponent("cap-\(index).json")
            try """
            capacitor hierarchy persistence
            .subckt cell out
            C1 out 0 \(pair.0)
            .ends
            Vdrive out 0 PWL(0 1 1u 2)
            X1 out cell m=3
            .tran 20n 1u
            .end
            """.write(to: deck, atomically: true, encoding: .utf8)
            let result = try await CoreSpicePreparedCommand(arguments: [deck.path, "--csv", csv.path]).executeWithRecord()
            try Data(CoreSpiceCLIJSON.encode(result.record).utf8).write(to: saved)
            let record = try JSONDecoder().decode(CoreSpiceCLIPreparedRunRecord.self, from: Data(contentsOf: saved))
            #expect(record.status == "succeeded" && record.points == result.output.waveform.pointCount)
            #expect(record.configurationIdentity == result.output.configurationIdentity.hexadecimalValue)
            #expect(record.sourceInputIdentity == result.output.sourceInputIdentity.hexadecimalValue)
            let row = try #require(result.output.waveform.variables.firstIndex { $0.name.lowercased() == "i(vdrive)" })
            let current = try #require(result.output.waveform.realValue(variable: row, point: result.output.waveform.pointCount - 1))
            #expect(abs(current + pair.1 * 1e-3) < 1e-9)
            let lines = try String(contentsOf: csv, encoding: .utf8).split(whereSeparator: \.isNewline)
            #expect(lines.count == record.points + 1)
            let values = try #require(lines.last).split(separator: ",")
            #expect(abs(try #require(Double(values[row + 1])) - current) < 1e-15)
        }
    }
}
