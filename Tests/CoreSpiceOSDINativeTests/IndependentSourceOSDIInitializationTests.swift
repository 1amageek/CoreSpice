import Foundation
import CoreSpice
import CoreSpiceDevices
import CoreSpiceIO
import CoreSpiceOSDITestSupport
import Testing

@Suite("OSDI initial source bias selection", .timeLimit(.minutes(3)))
struct IndependentSourceOSDIInitializationTests {
    @Test func ordinaryBiasAndTransientInitialCandidateUseTheirOwnSourceValues() async throws {
        let fixture = try OSDIAnalysisNativeFixture()
        defer { do { try fixture.base.close() } catch { Issue.record("Fixture cleanup failed: \(error)") } }
        let point = try #require(fixture.manifest.cases.first { $0.id == "analytic-uic-rc" })
        let source = try #require(point.input.circuit.voltageSources.first)
        let stimulus = source.id
        let baseline = try await fixture.input(point)
        let original = String(decoding: try #require(baseline.sources.first).bytes, as: UTF8.self)
        let lines = original.split(separator: "\n").map(String.init).filter { !$0.lowercased().hasPrefix(".ic ") }
        let replaced = lines.map { line -> String in
            if line.lowercased().hasPrefix(stimulus.lowercased() + " ") {
                return "\(stimulus) \(source.positive) \(source.negative) DC 2 SIN(0 1 1 1 0 90)"
            }
            if line.lowercased().hasPrefix(".tran ") { return line.replacingOccurrences(of: " uic", with: "") }
            return line
        }.joined(separator: "\n") + "\n"
        let input = try await fixture.base.source(replaced, catalog: fixture.catalog(point))
        let native = SPICENativeSimulation()
        let prepared = try await native.prepare(input, limits: fixture.base.limits, osdi: fixture.runtime(point))
        let output = try await native.execute(prepared, cancellation: .init())
        let node = try #require(input.circuit.nodeNames.first { $0.value == source.positive.lowercased() }?.key)
        #expect(abs(try #require(output.operatingPoint).voltage(at: node) - 1) < 1e-9)
        #expect(output.transientResult?.operatingPoint != nil)
        #expect(output.phases.contains { !$0.osdiPreparationRecords.isEmpty })
        let dcText = replaced.split(separator: "\n").map(String.init).map { $0.lowercased().hasPrefix(".tran ") ? ".op" : $0 }.joined(separator: "\n") + "\n"
        let dcInput = try await fixture.base.source(dcText, catalog: fixture.catalog(point))
        let dcPrepared = try await native.prepare(dcInput, limits: fixture.base.limits, osdi: fixture.runtime(point))
        let dc = try await native.execute(dcPrepared, cancellation: .init())
        #expect(abs(try #require(dc.operatingPoint).voltage(at: node) - 2) < 1e-9)
        #expect(output.prepared.circuitPreparation.sourceSemanticsIdentity == Waveform.sourceSemanticsIdentity)
    }
}
