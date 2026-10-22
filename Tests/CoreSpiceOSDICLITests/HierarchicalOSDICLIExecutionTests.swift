import CoreSpice
import CoreSpiceExporterCSV
import CoreSpiceOSDITestSupport
import Foundation
import Testing
@testable import CoreSpiceCLICore

@Suite("Hierarchical N catalog CLI execution", .timeLimit(.minutes(1)))
struct HierarchicalOSDICLIExecutionTests {
    @Test func excludedNRetainsCatalogAndNumericsThroughActualCLIAndReload() async throws {
        let support = OSDICLIExecutionTests()
        let manifest = try support.manifest()
        let profile = ProcessInfo.processInfo.environment["CORESPICE_OSDI_DC_PROFILE"] ?? "latest-soi101-v1"
        let id = try #require(OSDIFamilyProfileAdmission.cliRepresentativeCaseIDs(profile: profile, prepared: true).first)
        let point = try #require(manifest.cases.first { $0.id == id })
        let fixture = try support.fixture(point, manifest: manifest)
        defer { support.cleanup(fixture) }
        let arguments = [fixture.deck.path, "--osdi-catalog", fixture.catalog.path, "--csv", fixture.csv.path]
        let baseline = try await CoreSpicePreparedCommand(arguments: [fixture.deck.path, "--osdi-catalog", fixture.catalog.path]).execute()
        let baselineRecord = try CoreSpiceCLIPreparedRunRecord(baseline)
        var wrappers: [String] = [], lines: [String] = []
        var renamed: [String: String] = [:]
        for line in try String(contentsOf: fixture.deck, encoding: .utf8).components(separatedBy: "\n") {
            let fields = line.split(whereSeparator: \.isWhitespace).map(String.init)
            guard let name = fields.first, name.lowercased().hasPrefix("n_") else { lines.append(line); continue }
            let wrapper = "wrapper\(wrappers.count)"
            let instance = "xhier\(wrappers.count)"
            let terminals = Array(fields.dropFirst().dropLast())
            let formal = terminals.indices.map { "p\($0)" }
            wrappers.append(".subckt \(wrapper) \(formal.joined(separator: " "))\n\(name) \(formal.joined(separator: " ")) \(try #require(fields.last))\n.ends")
            lines.append(([instance] + terminals + [wrapper, "m=3"]).joined(separator: " "))
            renamed[name.lowercased()] = instance + "." + name.lowercased()
        }
        try #require(!wrappers.isEmpty)
        // Definitions precede instances while the original title remains first.
        lines.insert(contentsOf: wrappers, at: 1)
        try lines.joined(separator: "\n").write(to: fixture.deck, atomically: true, encoding: .utf8)
        var catalog = fixture.json
        var instances = try #require(catalog["instances"] as? [[String: Any]])
        for index in instances.indices {
            let old = try #require(instances[index]["instanceName"] as? String)
            let replacement = try #require(renamed[old])
            instances[index]["instanceName"] = replacement
        }
        catalog["instances"] = instances
        try JSONSerialization.data(withJSONObject: catalog, options: [.sortedKeys]).write(to: fixture.catalog)
        let output = try await CoreSpicePreparedCommand(arguments: arguments).execute()
        let record = try CoreSpiceCLIPreparedRunRecord(output)
        let saved = fixture.root.appendingPathComponent("hierarchical.json")
        try JSONEncoder().encode(record).write(to: saved)
        let reloaded = try JSONDecoder().decode(CoreSpiceCLIPreparedRunRecord.self, from: Data(contentsOf: saved))
        #expect(reloaded.sourceInputIdentity == output.sourceInputIdentity.hexadecimalValue)
        #expect(reloaded.configurationIdentity == output.configurationIdentity.hexadecimalValue)
        let models = try #require(reloaded.osdiModels)
        for original in try #require(baselineRecord.osdiModels) {
            let actual = try #require(models.first { $0.instanceName == renamed[original.instanceName] })
            #expect(actual.modelParameters == original.modelParameters)
            #expect(actual.instanceParameters == original.instanceParameters)
            #expect(actual.previousState == original.previousState)
        }
        let csv = try CSVWaveformReader().read(contentsOfFile: fixture.csv.path)
        for variable in try #require(reloaded.osdiVariables) {
            let exported = try #require(csv.realValue(variable: variable.row, point: 0))
            #expect(abs(exported - variable.value) <= max(abs(variable.value) * 8e-15, Double.leastNonzeroMagnitude))
            guard let name = variable.sourceName else { continue }
            let original = try #require(baselineRecord.osdiVariables?.first { $0.sourceName == name && $0.kind == variable.kind })
            let tolerance = try #require(point.input.policy.unknownAbsoluteTolerances[variable.unit])
                + point.input.policy.relativeTolerance * abs(original.value)
            #expect(abs(variable.value - original.value) <= tolerance)
        }
    }
}
