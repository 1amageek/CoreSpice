import CoreSpice
import CoreSpiceIO
import CoreSpiceCompile
import CircuiteFoundation

/// Inspection-only completed summary; decoding cannot authorize executable state.
struct CoreSpiceCLIPreparedRunRecord: Codable, Sendable {
    let schemaVersion: Int
    let status: String
    let sourceInputIdentity: String
    let solverIdentity: String?
    let executionProfile: CoreSpiceCLIExecutionProfile?
    let executionProfileReference: ArtifactReference?
    let configurationIdentity: String
    let nativeDCResult: SPICENativeStoredDCResult?
    let osdiExecution: CoreSpiceCLIOSDIExecutionRecord?
    let osdiVariables: [CoreSpiceCLIOSDIVariableRecord]?
    let osdiModels: [CoreSpiceCLIOSDIRecord]?
    let diodeModels: [CoreSpiceCLIDiodeRecord]
    let points: Int
    let newtonIterations: Int
    private enum CodingKeys: String, CodingKey {
        case executionProfile, executionProfileReference, solverIdentity, nativeDCResult, schemaVersion, status, sourceInputIdentity, configurationIdentity, osdiExecution, osdiModels, osdiVariables, diodeModels, points, newtonIterations
    }
    init(_ output: SPICENativeSimulationOutput, budget: CoreSpiceCLIPrecisionExecutionBudget? = nil,
         executionProfile: CoreSpiceCLIExecutionProfile? = nil, executionProfileReference: ArtifactReference? = nil) throws {
        try CoreSpiceCLIExecutionProfile.validateSaved(executionProfile, reference: executionProfileReference, hasPrecisionBudget: budget != nil)
        self.executionProfile = executionProfile; self.executionProfileReference = executionProfileReference
        guard (budget != nil) == (output.prepared.osdiRuntimeInputs?.transientPrecision != nil) else { throw CoreSpiceCLIOSDIError.incompleteReceipt("Explicit completed precision budget is missing or spurious") }
        nativeDCResult = output.storedDCResult?.points.contains(where: { $0.representation == .compensated }) == true ? output.storedDCResult : nil
        schemaVersion = nativeDCResult != nil ? 5 : budget != nil ? 4 : !output.prepared.circuitPreparation.osdiPreparationRecords.isEmpty && output.waveform.metadata.analysisType != .operatingPoint ? 3 : 2; status="succeeded"
        solverIdentity = output.prepared.solverIdentity
        sourceInputIdentity=output.sourceInputIdentity.hexadecimalValue
        configurationIdentity=output.configurationIdentity.hexadecimalValue
        points=output.waveform.pointCount; newtonIterations=output.statistics.newtonIterations
        let phase: String
        switch output.prepared.input.configuration.analysis { case .op: phase="op"; case .dc: phase="dc"; case .transient: phase="tran"; case .ac: phase="ac"; case .noise: phase="noise" }
        var models: [CoreSpiceCLIDiodeRecord]=[]
        for model in output.executedModels where model.deviceType == "diode" {
            guard let receipt=model.diodePreparation, let name=model.selectedModelIdentifier else {
                throw CoreSpiceCLICaseError.incompleteOutput("completed diode receipt is missing")
            }
            models.append(.init(phase: phase,receipt: receipt,modelName: name,completedPointCount: model.completedPointCount))
        }
        diodeModels=models
        let expectedOSDI = output.prepared.input.circuit.instances.filter { $0.osdi != nil }.count
        var completedOSDI: [CoreSpiceCLIOSDIRecord] = []
        if expectedOSDI > 0 {
            for facts in output.phases {
                guard facts.osdiPreparationRecords.count == expectedOSDI else { throw CoreSpiceCLIOSDIError.incompleteReceipt("Completed native OSDI model count differs") }
                for receipt in facts.osdiPreparationRecords {
                    completedOSDI.append(try .init(phase: facts.analysis, completed: receipt, completedPointCount: facts.completedPointCount))
                }
            }
            guard Set(completedOSDI.map(\.instanceName)).count == expectedOSDI else { throw CoreSpiceCLIOSDIError.incompleteReceipt("Completed native OSDI receipts are absent") }
        }
        osdiModels = completedOSDI.isEmpty ? nil : completedOSDI
        if expectedOSDI > 0 && phase != "op" {
            var execution = try CoreSpiceCLIOSDIExecutionRecord(record: output.prepared.circuitPreparation,
                waveform: output.waveform, operatingPoint: output.operatingPoint,
                transient: output.transientResult, noise: output.noiseResult)
            if let budget { try execution.attachPrecision(output, budget: budget) }
            try execution.project(SPICEOutputProjector.project(output.waveform, controls: output.prepared.input.netlist.controls))
            try execution.validate(models: completedOSDI)
            osdiExecution = execution; osdiVariables = nil
        } else {
            osdiExecution = nil
            osdiVariables = try CoreSpiceCLIOSDIVariableRecord.records(output.prepared.circuitPreparation, waveform: output.waveform)
            try CoreSpiceCLIOSDIVariableRecord.validate(models: osdiModels, variables: osdiVariables)
        }
    }
    init(from decoder: any Decoder) throws {
        let c=try decoder.container(keyedBy: CodingKeys.self)
        schemaVersion=try c.decode(Int.self,forKey: .schemaVersion); status=try c.decode(String.self,forKey: .status)
        guard [2, 3, 4, 5].contains(schemaVersion), status=="succeeded" else {
            throw DecodingError.dataCorruptedError(forKey: .schemaVersion,in: c,debugDescription: "Unsupported prepared completion schema/status")
        }
        solverIdentity = try c.decodeIfPresent(String.self, forKey: .solverIdentity)
        executionProfile = try c.decodeIfPresent(CoreSpiceCLIExecutionProfile.self, forKey: .executionProfile)
        executionProfileReference = try c.decodeIfPresent(ArtifactReference.self, forKey: .executionProfileReference)
        try CoreSpiceCLIExecutionProfile.validateSaved(executionProfile, reference: executionProfileReference, hasPrecisionBudget: schemaVersion == 4)
        guard solverIdentity == nil || solverIdentity == SparseLUSolver.implementationIdentity else {
            throw DecodingError.dataCorruptedError(forKey: .solverIdentity, in: c, debugDescription: "Unsupported saved solver identity")
        }
        sourceInputIdentity=try c.decode(String.self,forKey: .sourceInputIdentity)
        configurationIdentity=try c.decode(String.self,forKey: .configurationIdentity)
        osdiVariables=try c.decodeIfPresent([CoreSpiceCLIOSDIVariableRecord].self,forKey: .osdiVariables)
        osdiModels=try c.decodeIfPresent([CoreSpiceCLIOSDIRecord].self,forKey: .osdiModels)
        diodeModels=try c.decode([CoreSpiceCLIDiodeRecord].self,forKey: .diodeModels)
        points=try c.decode(Int.self,forKey: .points); newtonIterations=try c.decode(Int.self,forKey: .newtonIterations)
        nativeDCResult = try c.decodeIfPresent(SPICENativeStoredDCResult.self, forKey: .nativeDCResult)
        osdiExecution = try c.decodeIfPresent(CoreSpiceCLIOSDIExecutionRecord.self, forKey: .osdiExecution)
        guard (schemaVersion == 5) == (nativeDCResult != nil), nativeDCResult == nil || (nativeDCResult?.points.count == points && nativeDCResult?.points.contains(where: { $0.representation == .compensated }) == true) else {
            throw SPICENativeStoredDCResult.Failure.invalidState
        }
        if let osdiExecution {
            guard schemaVersion == (osdiExecution.precision == nil ? 3 : 4), let osdiModels, osdiVariables == nil, points == osdiExecution.coordinates.count else {
                throw CoreSpiceCLIOSDIError.incompleteReceipt("Incomplete prepared dynamic evidence")
            }
            try osdiExecution.validate(models: osdiModels)
            if let precision = osdiExecution.precision {
                guard diodeModels.isEmpty, precision.configurationSHA256 == configurationIdentity, precision.sourceInputIdentity == sourceInputIdentity else {
                    throw CoreSpiceCLIOSDIError.incompleteReceipt("Prepared precision identity differs from complete evidence")
                }
            }
        } else {
            guard schemaVersion == 2 || schemaVersion == 5 else { throw CoreSpiceCLIOSDIError.incompleteReceipt("Missing dynamic execution evidence") }
            try CoreSpiceCLIOSDIVariableRecord.validate(models: osdiModels, variables: osdiVariables)
            guard osdiModels == nil || points == 1 else { throw CoreSpiceCLIOSDIError.incompleteReceipt("Missing prepared dynamic values") }
        }
        guard points>0, newtonIterations>=0, diodeModels.allSatisfy({$0.completedPointCount==points}) else {
            throw DecodingError.dataCorruptedError(forKey: .points,in: c,debugDescription: "Invalid completed numerical point counts")
        }
    }
}
