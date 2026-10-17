import CircuiteFoundation
import CircuiteFoundationCrypto
import CircuiteFoundationFoundation
import CoreSpiceIO
import CoreSpiceMOSContracts
import CoreSpiceMOSResolution
import Foundation

/// Standalone host fixture. Root builds this explicitly; it is not a production runtime target.
@main struct ActualSourceInputExport {
    static let numericProfile = "resolved-binary64-parameters-v1"
    enum Failure: Error {
        case invalid(String)
        case rootInstanceBinding(name: String, type: String, model: String?, hasSourceOrigin: Bool)
    }

    struct Provider: SPICEExactSourceProviding {
        let sources: [SPICECheckedSource]
        func source(for binding: SPICEExactSourceBinding, work: any SPICESourceWorkAccounting,
                    maximumPageByteCount: UInt64) async throws -> SPICECheckedSource {
            try work.checkCancellation()
            guard let source = sources.first(where: { $0.binding == binding }) else {
                throw SPICEExactSourceError.undeclaredSource(binding.key)
            }
            return source
        }
    }

    static func require(_ condition: Bool, _ message: String) throws {
        if !condition { throw Failure.invalid(message) }
    }

    static func scalar(_ value: Double) throws -> [String: Any] {
        try require(value.isFinite, "Nonfinite canonical input")
        let bits = String(format: "%016llx", value.bitPattern)
        return ["value": value, "bitsHex": bits,
                "singleton": ["lowerBitsHex": bits, "upperBitsHex": bits]]
    }

    static func optionalScalar(_ value: Double?) throws -> Any {
        if let value { return try scalar(value) }
        return NSNull()
    }

    static func occurrence(_ value: MOSSourceOccurrence?) -> Any {
        guard let value else { return NSNull() }
        return ["captureID": value.captureID as Any? ?? NSNull(),
                "occurrenceID": value.occurrenceID as Any? ?? NSNull(),
                "path": value.path as Any? ?? NSNull(), "line": value.line as Any? ?? NSNull(),
                "column": value.column as Any? ?? NSNull(),
                "statementByteOffset": value.statementByteOffset as Any? ?? NSNull(),
                "statementOrdinal": value.statementOrdinal as Any? ?? NSNull()]
    }

    static func geometry(_ value: MOSInputGeometry) throws -> [String: Any] {
        try ["length": optionalScalar(value.length), "width": optionalScalar(value.width),
             "drainArea": optionalScalar(value.drainArea), "sourceArea": optionalScalar(value.sourceArea),
             "drainPerimeter": optionalScalar(value.drainPerimeter), "sourcePerimeter": optionalScalar(value.sourcePerimeter)]
    }

    static func geometry(_ value: MOSNormalizedGeometry) throws -> [String: Any] {
        try geometry(MOSInputGeometry(length: value.length, width: value.width,
            drainArea: value.drainArea, sourceArea: value.sourceArea,
            drainPerimeter: value.drainPerimeter, sourcePerimeter: value.sourcePerimeter))
    }

    static func json<T: Encodable>(_ value: T) throws -> Any {
        try JSONSerialization.jsonObject(with: JSONEncoder().encode(value))
    }

    static func capture(_ data: Data, key: String, resources: SPICESimulationResources) throws -> SPICECheckedSource {
        let bytes = Array(data)
        let maximum = max(UInt64(bytes.count), 1)
        let hash = try SHA256ContentDigester().digest(using: .sha256,
            limits: .init(maximumChunkByteCount: maximum, maximumTotalByteCount: maximum, maximumUpdateCount: 1)) {
                (lease: borrowing ContentDigestUpdateLease) throws(ContentDigestError) in
            try lease.update(bytes)
        }
        let reference = try ArtifactReference(digest: hash.digest,
            byteCount: UInt64(data.count), descriptor: .init(role: .input, kind: .netlist, format: .spice))
        return try .admit(binding: .init(key: key, reference: reference), bytes: bytes.span,
                          resources: resources, maximumPageByteCount: 65536)
    }

    static func libertyReference(_ data: Data) throws -> ArtifactReference {
        let bytes = Array(data)
        let maximum = max(UInt64(bytes.count), 1)
        let hash = try SHA256ContentDigester().digest(using: .sha256,
            limits: .init(maximumChunkByteCount: maximum, maximumTotalByteCount: maximum, maximumUpdateCount: 1)) {
                (lease: borrowing ContentDigestUpdateLease) throws(ContentDigestError) in
            try lease.update(bytes)
        }
        return try ArtifactReference(digest: hash.digest, byteCount: UInt64(data.count),
            descriptor: .init(role: .input, kind: .technology, format: .liberty))
    }

    static func main() async {
        do {
            try await export()
        } catch {
            var diagnostic: [String: Any] = ["event": "actual-source-input-export.failed"]
            switch error {
            case Failure.invalid(let reason):
                diagnostic["code"] = "invalidInput"; diagnostic["reason"] = reason
            case Failure.rootInstanceBinding(let name, let type, let model, let hasSourceOrigin):
                diagnostic["code"] = "rootInstanceBinding"
                diagnostic["parsedName"] = String(name.prefix(256)); diagnostic["parsedType"] = type
                diagnostic["parsedModel"] = model.map { String($0.prefix(256)) } as Any? ?? NSNull()
                diagnostic["hasSourceOrigin"] = hasSourceOrigin
            default:
                diagnostic["code"] = "preparationOrOutputFailure"
                diagnostic["reason"] = String(String(describing: error).prefix(2048))
            }
            do {
                var data = try JSONSerialization.data(withJSONObject: diagnostic, options: [.sortedKeys])
                data.append(0x0a)
                try FileHandle.standardError.write(contentsOf: data)
            } catch {
                print("{\"event\":\"actual-source-input-export.failed\",\"code\":\"diagnosticWriteFailed\"}")
            }
            Foundation.exit(1)
        }
    }

    static func export() async throws {
        let clock = ContinuousClock()
        let started = clock.now
        func trace(_ stage: String) throws {
            let line = "ACTUAL_SOURCE_INPUT_STAGE elapsed=\(started.duration(to: clock.now)) stage=\(stage)\n"
            try FileHandle.standardError.write(contentsOf: Data(line.utf8))
        }
        try trace("start")
        let args = Array(CommandLine.arguments.dropFirst())
        try require(args.count == 4 || (args.count == 6 && args[4] == "--corner"),
                    "actual-source-input-export <original-sky130A-root> <fresh-output.json> <ambient-C> <nominal-C> [--corner tt|ss|ff]")
        let root = URL(fileURLWithPath: args[0], isDirectory: true).standardizedFileURL
        let output = URL(fileURLWithPath: args[1]).standardizedFileURL
        try require(!FileManager.default.fileExists(atPath: output.path), "Output must be fresh")
        guard let ambientC = Double(args[2]), let nominalC = Double(args[3]) else {
            throw Failure.invalid("Explicit finite ambient and nominal Celsius inputs required")
        }
        try require(ambientC.isFinite && nominalC.isFinite, "Nonfinite temperature input")
        let explicitCorner = args.count == 6
        let corner = explicitCorner ? args[5] : "tt"
        let pvt: (condition: String, voltage: Double, ambientC: Double)
        switch corner {
        case "tt": pvt = ("tt_025C_1v80", 1.80, 25)
        case "ss": pvt = ("ss_100C_1v60", 1.60, 100)
        case "ff": pvt = ("ff_n40C_1v95", 1.95, -40)
        default: throw Failure.invalid("Explicit primitive corner must be tt, ss or ff")
        }
        if explicitCorner {
            try require(ambientC.bitPattern == pvt.ambientC.bitPattern,
                        "Explicit process corner ambient differs from its bound Liberty condition")
        }
        let resources = try SPICESimulationResources(maximumLiveBytes: 3_000_000_000,
            maximumTemporaryBytes: 2_000_000_000, maximumWorkUnits: 100_000_000_000,
            maximumHashedBytes: 64_000_000)
        let primitive = root.appending(path: "libs.ref/sky130_fd_pr/spice")
        let files: [(String, URL)] = [
            ("original-standard-cells", root.appending(path: "libs.ref/sky130_fd_sc_hd/spice/sky130_fd_sc_hd.spice")),
            ("original-nfet-\(corner)", primitive.appending(path: "sky130_fd_pr__nfet_01v8__\(corner).pm3.spice")),
            ("original-nfet-mismatch", primitive.appending(path: "sky130_fd_pr__nfet_01v8__mismatch.corner.spice")),
            ("original-pfet-\(corner)", primitive.appending(path: "sky130_fd_pr__pfet_01v8_hvt__\(corner).pm3.spice")),
            ("original-pfet-mismatch", primitive.appending(path: "sky130_fd_pr__pfet_01v8_hvt__mismatch.corner.spice"))]
        let reader = LocalSPICESourceReader()
        let libertyPath = root.appending(path: "libs.ref/sky130_fd_sc_hd/lib/sky130_fd_sc_hd__\(pvt.condition).lib")
        let libertyBytes = explicitCorner ? try reader.read(at: libertyPath.path,
            maximumByteCount: 16_000_000, maximumPageByteCount: 65536) : nil
        var sources: [SPICECheckedSource] = []
        try trace("captures.begin")
        for (name, path) in files {
            try trace("capture.\(name).begin")
            sources.append(try capture(reader.read(at: path.path, maximumByteCount: 8_000_000,
                maximumPageByteCount: 65536), key: path.path, resources: resources))
            try trace("capture.\(name).end")
        }
        let callerInstanceName = "XINV"
        let callerSubcircuitName = "sky130_fd_sc_hd__inv_1"
        let deck = """
        Actual INV_1 raw input under resolved-binary64-parameters-v1
        .param mc_mm_switch=0 mc_pr_switch=0
        .option scale=1u tnom=\(nominalC)
        .temp \(ambientC)
        \(files.map { ".include \"\($0.0)\"" }.joined(separator: "\n"))
        \(callerInstanceName) A VGND VNB VPB VPWR Y \(callerSubcircuitName)
        .op
        .end
        """
        try trace("capture.caller.begin")
        let caller = try capture(Data(deck.utf8), key: "actual-inv1-caller", resources: resources)
        try trace("captures.end")
        let admitted = [caller] + sources
        let routes = zip(files, sources).map { file, source in
            SPICESourceCatalogRoute(parentKey: caller.binding.key, childKey: source.binding.key,
                                   literalRoute: file.0, kind: .include)
        }
        let environment = try SPICEPreprocessingEnvironment.empty(policyIdentity: numericProfile,
            configuration: .init(resolveIncludes: true), resources: resources, maximumPageByteCount: 65536)
        let limits = try MOSResolutionLimits(maximumRetainedBytes: 1_000_000_000,
            maximumDiagnosticBytes: 1_000_000, maximumScopeDepth: 32, maximumSymbols: 16384,
            maximumScopes: 2048, maximumInvocations: 256, maximumInvocationBindings: 32768,
            maximumDeclarations: 1024, maximumPrograms: 250_000, maximumBindings: 100_000,
            maximumFunctions: 256, maximumFunctionDepth: 32, maximumExpressionNodes: 8192,
            maximumExpressionDepth: 128, maximumCandidates: 1024, maximumCacheEntries: 500_000,
            maximumEvaluationSteps: 1_000_000_000)
        try trace("prepare.begin")
        let input = try await SPICESimulationPreparer().prepare(.init(root: caller, environment: environment,
            catalog: admitted.map(\.binding), routes: routes, provider: Provider(sources: sources),
            configuration: .init(resolveIncludes: true), operatingPolicy: .recordActual,
            limits: .init(maximumElements: 100_000, maximumTransformBytes: 1_000_000_000,
                maximumSweepPoints: 1, maximumPageByteCount: 65536,
                numerical: .init(maximumAcceptedSteps: 1, maximumSolveAttempts: 1,
                    maximumNewtonIterations: 1, maximumSavedScalars: 1, maximumMatrixDimension: 64,
                    maximumWorkUnits: 1, maximumBreakpoints: 1)),
            profile: .pinnedNgspiceNormalV1, seed: 42, resolutionLimits: limits), resources: resources)
        try trace("prepare.end")
        try trace("connectivity.begin")
        let circuit = input.circuit
        try require(Set(circuit.nodes.map(\.id)).count == circuit.nodes.count,
                    "Circuit node identities must be unique")
        try require(Set(circuit.nodeNames.keys) == Set(circuit.nodes),
                    "Circuit net metadata must cover exactly the public circuit nodes")
        let circuitNets: [[String: Any]] = try circuit.nodes.sorted { $0.id < $1.id }.map { node in
            guard let name = circuit.name(for: node), !name.isEmpty else {
                throw Failure.invalid("Missing public circuit net name")
            }
            return ["nodeID": node.id, "netName": name, "isGround": node == circuit.groundNode]
        }
        let netsByID = Dictionary(uniqueKeysWithValues: zip(circuit.nodes.sorted { $0.id < $1.id }.map(\.id), circuitNets))
        func netRecord(_ id: Int) throws -> [String: Any] {
            guard let net = netsByID[id] else { throw Failure.invalid("Terminal references an unknown circuit node") }
            return net
        }
        try require(input.netlist.components.count == 1, "Captured caller must contain exactly one root instance")
        guard let rootInstance = input.netlist.components.first else {
            throw Failure.invalid("Missing parsed root instance")
        }
        // The checked preparer requires case-insensitive parsing; its lexer lowercases identifiers.
        guard rootInstance.type == .subcircuitInstance, rootInstance.name == callerInstanceName.lowercased(),
              let rootModelName = rootInstance.modelName,
              rootModelName == callerSubcircuitName.lowercased(),
              let rootOrigin = rootInstance.origin else {
            throw Failure.rootInstanceBinding(name: rootInstance.name, type: rootInstance.type.rawValue,
                model: rootInstance.modelName, hasSourceOrigin: rootInstance.origin != nil)
        }
        let rootDeclarations = input.netlist.subcircuits.filter { $0.name.lowercased() == rootModelName.lowercased() }
        try require(rootDeclarations.count == 1, "Root subcircuit declaration must be unambiguous")
        let rootDeclaration = rootDeclarations[0]
        guard let declarationOrigin = rootDeclaration.origin else {
            throw Failure.invalid("Missing original root subcircuit source")
        }
        try require(rootDeclaration.ports.count == rootInstance.nodes.count,
                    "Parsed root formal ports and actual nodes must have equal counts")
        let rootPortMapping: [[String: Any]] = try zip(rootDeclaration.ports, rootInstance.nodes).enumerated().map { index, pair in
            let (formal, actual) = pair
            let matches = circuit.nodes.filter { actual.isGround ? $0 == circuit.groundNode : circuit.name(for: $0) == actual.name }
            try require(matches.count == 1, "Parsed root actual must join exactly one public circuit node")
            var row = try netRecord(matches[0].id)
            row["portIndex"] = index; row["formalPort"] = formal; row["callerNodeName"] = actual.name
            return row
        }
        let connectivity: [String: Any] = ["authority": "Public parsed root ports and lowered CircuitIR instance nodes/nodeNames",
            "terminalOrder": ["drain", "gate", "source", "bulk"], "circuitNets": circuitNets,
            "rootInstance": ["name": rootInstance.name, "sourceInstanceName": callerInstanceName,
                "subcircuit": rootModelName, "sourceSubcircuitName": callerSubcircuitName,
                "source": ["captureID": rootOrigin.captureID, "file": rootOrigin.location.file,
                    "line": rootOrigin.location.line, "column": rootOrigin.location.column,
                    "statementByteOffset": rootOrigin.statementByteOffset as Any? ?? NSNull()],
                "declarationSource": ["captureID": declarationOrigin.captureID,
                    "file": declarationOrigin.location.file, "line": declarationOrigin.location.line,
                    "column": declarationOrigin.location.column,
                    "statementByteOffset": declarationOrigin.statementByteOffset as Any? ?? NSNull()]],
            "rootPortMapping": rootPortMapping]
        try trace("connectivity.end")
        let conditions = try input.configuration.options.operatingConditions()
        var instances: [[String: Any]] = []
        try trace("instances.begin")
        for instance in input.circuit.instances {
            guard case .resolved(let resolved) = instance.mos else { continue }
            try trace("instance.\(resolved.polarity == .nmos ? "nmos" : "pmos").begin")
            try require(resolved.release == .bsim4_4_5, "Actual input must retain exact BSIM4.5 release")
            try trace("instance.inspect.begin")
            _ = try inspectResolvedMOS(resolved, from: input.lowered.snapshot, limits: limits)
            try trace("instance.inspect.end")
            guard let stamp = resolved.evaluationEnvironment,
                  let origin = try input.lowered.compiled.modelOrigin(for: resolved) else {
                throw Failure.invalid("Missing frozen temperature or selected model source")
            }
            try require(stamp.ambientKelvinBits == conditions.temperatureKelvin.bitPattern
                && stamp.nominalKelvinBits == conditions.nominalTemperatureKelvin.bitPattern,
                "Frozen resolver temperatures differ from explicit caller conditions")
            let schema = MOSModelSchema(release: resolved.release)
            var assignments: [[String: Any]] = []
            for (role, values) in [(MOSParameterRole.model, resolved.modelCoefficients), (.instance, resolved.instanceParameters)] {
                for parameter in values {
                    let name = resolved.symbolNames[Int(parameter.symbol.rawValue)]
                    let definition = try schema.parameter(named: name, role: role)
                    var row = try scalar(parameter.value)
                    row.merge(["role": role == .model ? "model" : "instance", "name": name,
                        "canonicalName": definition.canonicalName, "kind": String(describing: definition.kind),
                        "given": true]) { _, new in new }
                    switch definition.authority {
                    case .native(let id): row["authority"] = "native"; row["numericID"] = id.selector
                    case .parallelMultiplicity: row["authority"] = "parallelMultiplicity"; row["numericID"] = NSNull()
                    case .initialConditionComponent(let index):
                        row["authority"] = "initialConditionComponent"; row["component"] = index; row["numericID"] = NSNull()
                    case .schema: throw Failure.invalid("Unconsumed schema-only winning numeric parameter")
                    }
                    assignments.append(row)
                }
            }
            func instanceValue(_ name: String) -> Double? {
                resolved.instanceParameters.first { resolved.symbolNames[Int($0.symbol.rawValue)] == name }?.value
            }
            guard let nf = instanceValue("nf") else { throw Failure.invalid("Original wrapper did not supply NF") }
            var multiplier = try scalar(instanceValue("m") ?? 1)
            multiplier["given"] = instanceValue("m") != nil
            multiplier["omissionDefaultAuthority"] = "NativeMOSDevicePreparer.project45 multiplier starts at exact 1"
            let selected = try input.lowered.snapshot.declaration(resolved.declaration)
            let candidates: [[String: Any]] = try resolved.candidates.map { candidate in
                var row: [String: Any] = ["declarationID": candidate.declaration.rawValue,
                    "disposition": String(describing: candidate.disposition)]
                if let bounds = candidate.bounds {
                    row["bounds"] = try ["lengthMinimum": optionalScalar(bounds.lengthMinimum),
                        "lengthMaximum": optionalScalar(bounds.lengthMaximum), "widthMinimum": optionalScalar(bounds.widthMinimum),
                        "widthMaximum": optionalScalar(bounds.widthMaximum)]
                } else { row["bounds"] = NSNull() }
                return row
            }
            try require(instance.nodes.count == 4, "Resolved MOS must retain four public circuit terminals")
            let terminals: [[String: Any]] = try zip(["drain", "gate", "source", "bulk"], instance.nodes).enumerated().map { index, pair in
                var row = try netRecord(pair.1.id)
                row["terminal"] = pair.0; row["terminalIndex"] = index
                return row
            }
            instances.append(try ["instance": resolved.instance, "polarity": resolved.polarity == .nmos ? "nmos" : "pmos",
                "circuitInstanceName": instance.name, "circuitTypeName": instance.typeName, "terminals": terminals,
                "release": resolved.release.exactVersion as Any? ?? NSNull(), "schemaRevision": resolved.schema.revision,
                "selectedModelName": selected.originalName, "declarationID": resolved.declaration.rawValue,
                "scopeID": resolved.scope.rawValue, "scopeInstantiation": resolved.scopeInstantiation,
                "modelSource": occurrence(resolved.source), "instanceSource": occurrence(resolved.instanceSource),
                "parsedModelOrigin": ["captureID": origin.captureID, "declarationID": origin.declarationID,
                    "file": origin.location.file, "line": origin.location.line, "column": origin.location.column,
                    "ordinal": origin.ordinal, "statementByteOffset": origin.statementByteOffset as Any? ?? NSNull()],
                "profile": resolved.profile.rawValue, "resolutionRules": resolved.rules.map { String(describing: $0) },
                "candidates": candidates, "geometry": ["raw": geometry(resolved.rawGeometry),
                    "normalized": geometry(resolved.normalizedGeometry), "selection": [
                        "length": optionalScalar(resolved.selectionGeometry.length), "width": optionalScalar(resolved.selectionGeometry.width),
                        "fingerDivisor": scalar(resolved.selectionGeometry.fingerDivisor)], "scale": scalar(resolved.geometryScale)],
                "ambientKelvin": scalar(Double(bitPattern: stamp.ambientKelvinBits)),
                "nominalKelvin": scalar(Double(bitPattern: stamp.nominalKelvinBits)), "nf": scalar(nf),
                "multiplier": multiplier, "assignments": assignments])
            try trace("instance.end")
        }
        try require(instances.count == 2 && Set(instances.compactMap { $0["polarity"] as? String }) == ["nmos", "pmos"],
                    "Original INV_1 must resolve exactly its original n/p pair")
        try trace("instances.end")
        try trace("source-recheck.begin")
        for (file, captured) in zip(files, sources) {
            try require(try reader.read(at: file.1.path, maximumByteCount: 8_000_000, maximumPageByteCount: 65536)
                == captured.bytes, "Original source changed during export")
        }
        if let libertyBytes {
            try require(try reader.read(at: libertyPath.path, maximumByteCount: 16_000_000,
                maximumPageByteCount: 65536) == libertyBytes, "Original PVT Liberty changed during export")
        }
        try trace("source-recheck.end")
        try trace("document.begin")
        let provenance = input.lowered.evaluationProvenance
        let invocations: [[String: Any]] = try input.lowered.graph.invocations.map { invocation in
            let actuals: [[String: Any]] = try invocation.actuals.map { actual in
                var row: [String: Any] = ["name": try input.lowered.snapshot.name(of: actual.symbol),
                    "source": occurrence(actual.source)]
                switch actual.value {
                case .program(let program): row["programID"] = program.rawValue
                case .constant(let value): row["constant"] = try scalar(value)
                }
                return row
            }
            return ["id": invocation.id, "scopeID": invocation.scope.rawValue,
                "callerInvocationID": invocation.callerInvocationID as Any? ?? NSNull(),
                "source": occurrence(invocation.source), "actuals": actuals]
        }
        var document: [String: Any] = try ["schemaVersion": 1, "numericProfile": numericProfile,
            "inputMeaning": "Exact resolved binary64 inputs in original native-setter units; explicit ambient/nominal fields are Kelvin; no unrounded SPICE-expression enclosure or foundry-accuracy claim",
            "givenMeaning": "Winning post-lowering setter presence; omitted parameters remain source-defaulted during original preparation",
            "selectorFilter": "none; all winning raw setters retained; no prepared coefficient snapshots",
            "sourceInputIdentity": json(input.sourceInputIdentity), "configurationIdentity": json(input.configuration.identity),
            "connectivity": connectivity,
            "callerDeck": deck, "includeRoutes": zip(files, sources).map { file, source in
                ["parentKey": caller.binding.key, "literalRoute": file.0, "childKey": source.binding.key] },
            "sourceClosure": admitted.map { source in try ["key": source.binding.key,
                "path": source.binding.key == caller.binding.key ? NSNull() : source.binding.key as Any,
                "reference": json(source.binding.reference)] },
            "ambientCelsius": scalar(ambientC), "nominalCelsius": scalar(nominalC),
            "evaluation": ["profile": provenance.profile.rawValue, "seed": provenance.seed,
                "pinnedNgspiceReferenceCommit": MOSInputProfile.pinnedNgspiceCommit,
                "evaluatorVersion": provenance.evaluation.evaluatorVersion,
                "randomGeneratorVersion": provenance.randomGeneratorVersion, "randomDraws": provenance.randomDraws,
                "steps": provenance.evaluationSteps], "invocations": invocations, "instances": instances]
        if let libertyBytes {
            document["processCornerInput"] = try ["corner": corner, "conditionName": pvt.condition,
                "numericProcess": scalar(1), "supplyVolts": scalar(pvt.voltage),
                "ambientCelsius": scalar(pvt.ambientC), "callerNominalCelsius": scalar(nominalC),
                "liberty": ["path": libertyPath.path, "reference": json(libertyReference(libertyBytes))],
                "conditionAuthority": "Explicit fixture condition table bound to original Liberty bytes; no Liberty parsing",
                "modelTemperatureAuthority": "Each original model TNOM setter is retained independently in assignments, in native setter units",
                "scope": "Resolved constitutive input capture; not a cell characterization or all-corner STA result"]
        }
        try trace("document.end")
        try trace("serialize.begin")
        let data = try JSONSerialization.data(withJSONObject: document, options: [.prettyPrinted, .sortedKeys])
        try require(data.count <= 16_000_000, "Export exceeds fixture output cap")
        try trace("serialize.end")
        try trace("write.begin")
        try data.write(to: output, options: .withoutOverwriting)
        try trace("write.end")
        print("ACTUAL_INV1_RAW_INPUT_EXPORTED \(output.path) numericProfile=\(numericProfile)")
    }
}
