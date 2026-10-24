import CircuiteFoundation
import CoreSpiceIO
import Foundation
import OSDIContracts
import Testing
@testable import CoreSpiceCLICore

@Suite("Descriptor-bound external MOS host catalog", .timeLimit(.minutes(1)))
struct ExternalMOSCatalogTests {
    func reference() throws -> ArtifactReference {
        try .init(digest: .init(algorithm: .sha256, hexadecimalValue: String(repeating: "0", count: 64)),
            byteCount: 16, descriptor: .init(role: .input, kind: .model, format: .raw))
    }
    func object<T: Encodable>(_ value: T) throws -> Any { try JSONSerialization.jsonObject(with: JSONEncoder().encode(value)) }
    func profile() throws -> [String: Any] {
        let meanings = ["length", "width", "fingerCount", "multiplicity", "lengthMinimum", "lengthMaximum", "widthMinimum", "widthMaximum"]
        let names = ["l", "w", "nf", "m", "lmin", "lmax", "wmin", "wmax"]
        let rules: [[String: Any]] = zip(names, meanings).enumerated().map { index, pair in
            var value: [String: Any] = ["sourceNames": [pair.0], "scope": index < 4 ? "instance" : "model",
                "scale": index < 2 ? "length" : "none", "meaning": pair.1, "nonnegative": false]
            if index < 4 { value["providerName"] = pair.0 }
            return value
        }
        return ["id": "test", "label": "explicit-test", "artifact": try object(reference()),
            "descriptorIndex": 0, "expectedDescriptorName": "mos", "metadataTemperatureKelvin": 300.15,
            "metadataParameters": [], "maximumIdentityBytes": 65536, "sourceLevel": 14, "sourceVersions": ["4.5.0"],
            "rules": rules, "nmosAssignments": [["name": "nmos", "scope": "model", "type": "integer", "value": 1]],
            "pmosAssignments": [["name": "pmos", "scope": "model", "type": "integer", "value": 1]],
            "sourceWidth": "total", "selectionWidth": "sourceFlag", "providerWidth": "total",
            "omittedFingerCount": 1, "candidateOrder": "firstReverse", "duplicateModels": "reject", "endpointToleranceSI": 0]
    }
    func catalog(directory: URL) throws -> [String: Any] {
        ["schemaVersion": 4, "baseCatalogSchemaVersion": 1, "libraryRootPath": directory.path,
            "stagingParentDirectory": directory.path, "externalMOSProfiles": [try profile()],
            "externalMOSSelections": [["instanceName": "x.m", "profileID": "test"]], "instances": [],
            "artifacts": [["reference": try object(reference()), "relativePath": ["model.osdi"],
                "accessBudget": ["maximumPageByteCount": 4096, "maximumTotalByteCount": 4096,
                    "maximumPageCount": 16, "maximumWorkUnitCount": 64, "maximumDurationNanoseconds": 1_000_000_000]]],
            "loadLimits": ["maximumDescriptors": 4, "maximumMetadataBytes": 4096, "maximumStorageBytes": 4096],
            "evaluationLimits": ["maximumWorkspaceBytes": 4096, "maximumDiagnosticCount": 16, "maximumDiagnosticBytes": 1024, "maximumStringBytes": 1024],
            "maximumInstanceCount": 4, "maximumAdapterBytes": 65536,
            "tolerances": ["temperatureAbsoluteKelvin": 1e-6, "thermalResidualAbsoluteWatts": 1e-12]]
    }
    @Test func legacySchemasRefuseExternalExtensionKeysAndNewSchemaRequiresExplicitRoutes() throws {
        var value = try catalog(directory: FileManager.default.temporaryDirectory)
        for version in [1, 2, 3] {
            var legacy = value; legacy["schemaVersion"] = version
            legacy.removeValue(forKey: "externalMOSProfiles"); legacy.removeValue(forKey: "externalMOSSelections")
            if version == 3 {
                legacy["simulationParameters"] = [try object(CoreSpiceCLIOSDISimulationParameterRecord(.init(name: "tnom", value: .real(300.15))))]
            } else { legacy.removeValue(forKey: "baseCatalogSchemaVersion") }
            _ = try JSONDecoder().decode(CoreSpiceCLIOSDICatalog.self, from: JSONSerialization.data(withJSONObject: legacy))
            legacy["externalMOSProfiles"] = NSNull()
            #expect(throws: (any Error).self) { try JSONDecoder().decode(CoreSpiceCLIOSDICatalog.self, from: JSONSerialization.data(withJSONObject: legacy)) }
        }
        value["schemaVersion"] = 4; value["externalMOSSelections"] = []
        #expect(throws: (any Error).self) { try JSONDecoder().decode(CoreSpiceCLIOSDICatalog.self, from: JSONSerialization.data(withJSONObject: value)) }
    }
    @Test func duplicateUnusedUnknownAndResolvedConflictingSelectionsRefuseBeforeForeignLoad() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
        defer { do { try FileManager.default.removeItem(at: directory) } catch { Issue.record("Catalog cleanup failed: \(error)") } }
        let base = try catalog(directory: directory), path = directory.appendingPathComponent("catalog.json")
        try JSONSerialization.data(withJSONObject: base).write(to: path)
        let loaded = try CoreSpiceCLIOSDICatalog.load(path: path.path)
        #expect(loaded.instances.isEmpty && loaded.externalMOSProfiles.count == 1)
        for mutation in 0..<5 {
            var value = base
            switch mutation {
            case 0: value["externalMOSProfiles"] = [try profile(), try profile()]
            case 1: value["externalMOSSelections"] = [["instanceName": "x.m", "profileID": "missing"]]
            case 2: value["externalMOSSelections"] = [["instanceName": "x.m", "profileID": "test"], ["instanceName": "x.m", "profileID": "test"]]
            case 3:
                var unused = try profile(); unused["id"] = "unused"; value["externalMOSProfiles"] = [try profile(), unused]
            default:
                value["instances"] = [["instanceName": "X.M", "modelName": "foreign", "artifact": try object(reference()),
                    "descriptorIndex": 0, "expectedDescriptorName": "mos", "modelParameters": [], "instanceParameters": [], "previousState": []]]
            }
            try JSONSerialization.data(withJSONObject: value).write(to: path)
            #expect(throws: (any Error).self) { try CoreSpiceCLIOSDICatalog.load(path: path.path) }
        }
    }
    @Test func actualMetadataRejectsDescriptorTypeScopeAliasAndGivenClaims() throws {
        let descriptor = try OSDIDescriptorInfo(index: 0, name: "mos", nodeCount: 4, terminalCount: 4,
            jacobianEntryCount: 0, stateCount: 0, collapsibleCount: 0, parameterCount: 6,
            instanceParameterCount: 4, operatingPointCount: 0, noiseSourceCount: 0, instanceByteCount: 0, modelByteCount: 0)
        let names = ["l", "w", "nf", "m", "nmos", "pmos"]
        let metadata = try names.enumerated().map { index, name in
            try OSDIParameterInfo(index: index, names: [name], kind: index < 4 ? .instance : .model,
                type: [2, 4, 5].contains(index) ? .integer : .real, arrayLength: 0)
        }
        let resources = try SPICESimulationResources(maximumLiveBytes: 1_000_000, maximumTemporaryBytes: 1_000_000,
            maximumWorkUnits: 1_000_000, maximumHashedBytes: 1_000_000)
        func check(_ value: [String: Any]) throws {
            let dto = try JSONDecoder().decode(CoreSpiceCLIExternalMOSProfile.self, from: JSONSerialization.data(withJSONObject: value))
            _ = try dto.checked(descriptor: descriptor, metadata: metadata, resources: resources)
        }
        try check(profile())
        for mutation in 0..<5 {
            var value = try profile()
            switch mutation {
            case 0: value["expectedDescriptorName"] = "other"
            case 1: value["nmosAssignments"] = [["name": "nmos", "scope": "model", "type": "real", "value": 1]]
            case 2: value["nmosAssignments"] = [["name": "nmos", "scope": "instance", "type": "integer", "value": 1]]
            case 3:
                var rules = try #require(value["rules"] as? [[String: Any]]); rules[1]["providerName"] = "l"; value["rules"] = rules
            default: value["nmosAssignments"] = [["name": "nmos", "scope": "model", "type": "integer", "value": 1, "isGiven": true]]
            }
            #expect(throws: (any Error).self) { try check(value) }
        }
    }
}
