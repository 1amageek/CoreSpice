import CoreSpice
import CoreSpiceIO
import CoreSpiceWaveform
import Foundation
import Testing
@testable import CoreSpiceCLICore

@Suite("Actual CLI coupled RC persistence", .timeLimit(.minutes(2)))
struct SparsePEXPersistenceTests {
    @Test(arguments: [".op", ".ac lin 3 1000 1000000", ".tran 1e-8 1e-6 0 1e-8"])
    func actualBatchAndPreparedSaveReloadAllValues(analysis: String) async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("sparse-pex-cli-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
        defer {
            do { try FileManager.default.removeItem(at: directory) }
            catch { Issue.record("Sparse PEX CLI cleanup failed: \(error)") }
        }
        let deck = directory.appendingPathComponent("coupled.cir")
        // One driven aggressor and one grounded driver expose coupling in every phase.
        let source = """
        Source-driven coupled RC persistence
        V1 a 0 AC 1 PWL(0 1 1e-7 1 2e-7 0 1e-6 0)
        V2 b 0 DC .25 AC 0
        R1 a x 1000
        R2 b y 2000
        R3 x 0 10000
        R4 y 0 20000
        C1 x 0 1e-9
        C2 y 0 2e-9
        CC x y 5e-10
        \(analysis)
        .end

        """
        try source.write(to: deck, atomically: true, encoding: .utf8)
        let batchCSV = directory.appendingPathComponent("batch.csv")
        let preparedCSV = directory.appendingPathComponent("prepared.csv")
        let arguments = ["-b", deck.path, "--csv", batchCSV.path, "--json"]
        var session = try Session(policy: .developerV1())
        let record = try await CLI(arguments: arguments).executeBatch(options: .init(arguments: arguments), session: &session)
        let recordFile = directory.appendingPathComponent("completed.json")
        try CoreSpiceCLIJSON.encode(record).write(to: recordFile, atomically: true, encoding: .utf8)
        let restored = try JSONDecoder().decode(CoreSpiceCLIBatchRunRecord.self, from: Data(contentsOf: recordFile))
        #expect(restored == record)
        #expect(restored.solverIdentity == "CoreSpice.SparseLU.SwiftCSC.v2")
        let native = try await CoreSpicePreparedCommand(arguments: [deck.path, "--csv", preparedCSV.path, "--json"]).executeWithRecord()
        let reloadedNative = try JSONDecoder().decode(CoreSpiceCLIPreparedRunRecord.self,
            from: Data(try CoreSpiceCLIJSON.encode(native.record).utf8))
        #expect(reloadedNative.solverIdentity == "CoreSpice.SparseLU.SwiftCSC.v2")
        #expect(reloadedNative.sourceInputIdentity == native.output.sourceInputIdentity.hexadecimalValue)
        #expect(reloadedNative.configurationIdentity == native.output.configurationIdentity.hexadecimalValue)
        #expect(native.output.prepared.solverIdentity == "CoreSpice.SparseLU.SwiftCSC.v2")
        #expect(restored.inputArtifacts.contains { $0.descriptor.kind == .netlist })
        let batch = try CSVWaveformReader().read(contentsOfFile: batchCSV.path)
        let prepared = try CSVWaveformReader().read(contentsOfFile: preparedCSV.path)
        let inMemory = try #require(session.lastWaveform)
        #expect(batch.pointCount == inMemory.pointCount)
        #expect(prepared.pointCount == native.output.waveform.pointCount)
        try compareEveryValue(batch, inMemory)
        try compareEveryValue(prepared, native.output.waveform)
        #expect(batch.variables.map(\.name) == prepared.variables.map(\.name))
        #expect(batch.pointCount == prepared.pointCount)
        // Every serialized value is checked within the existing CSV formatter precision, including both AC lanes.
        if analysis == ".op" {
            let x = try #require(batch.variables.firstIndex { $0.name.lowercased() == "v(x)" })
            let y = try #require(batch.variables.firstIndex { $0.name.lowercased() == "v(y)" })
            #expect(abs(try #require(batch.realValue(variable: x, point: 0)) - 10.0 / 11.0) < 1e-8)
            #expect(abs(try #require(batch.realValue(variable: y, point: 0)) - 2.5 / 11.0) < 1e-8)
        }
        if batch.isComplex {
            let y = try #require(batch.variables.firstIndex { $0.name.lowercased() == "v(y)" })
            #expect(try #require(batch.complexValue(variable: y, point: 0)).imag != 0)
        }
    }

    private func compareEveryValue(_ saved: WaveformData, _ actual: WaveformData) throws {
        #expect(saved.sweepValues.count == actual.sweepValues.count)
        for (lhs, rhs) in zip(saved.sweepValues, actual.sweepValues) {
            #expect(abs(lhs - rhs) <= 5e-15 * max(abs(rhs), 1e-300))
        }
        #expect(saved.variables.map(\.name) == actual.variables.map(\.name))
        #expect(saved.isComplex == actual.isComplex)
        for variable in actual.variables.indices {
            for point in 0..<actual.pointCount {
                let lhs = try #require(saved.complexValue(variable: variable, point: point))
                let rhs = try #require(actual.complexValue(variable: variable, point: point))
                #expect(abs(lhs.real - rhs.real) <= 5e-15 * max(abs(rhs.real), 1e-300))
                #expect(abs(lhs.imag - rhs.imag) <= 5e-15 * max(abs(rhs.imag), 1e-300))
            }
        }
    }
}
