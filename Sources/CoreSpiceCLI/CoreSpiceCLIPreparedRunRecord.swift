import CoreSpice

/// Inspection-only completed summary; decoding cannot authorize executable state.
struct CoreSpiceCLIPreparedRunRecord: Codable, Sendable {
    let schemaVersion: Int
    let status: String
    let sourceInputIdentity: String
    let configurationIdentity: String
    let osdiVariables: [CoreSpiceCLIOSDIVariableRecord]?
    let osdiModels: [CoreSpiceCLIOSDIRecord]?
    let diodeModels: [CoreSpiceCLIDiodeRecord]
    let points: Int
    let newtonIterations: Int
    private enum CodingKeys: String, CodingKey {
        case schemaVersion, status, sourceInputIdentity, configurationIdentity, osdiModels, osdiVariables, diodeModels, points, newtonIterations
    }
    init(_ output: SPICENativeSimulationOutput) throws {
        schemaVersion=2; status="succeeded"
        sourceInputIdentity=output.sourceInputIdentity.hexadecimalValue
        configurationIdentity=output.configurationIdentity.hexadecimalValue
        points=output.waveform.pointCount; newtonIterations=output.statistics.newtonIterations
        let phase: String
        switch output.prepared.input.configuration.analysis { case .op: phase="op"; case .dc: phase="dc"; case .transient: phase="tran" }
        var models: [CoreSpiceCLIDiodeRecord]=[]
        for model in output.executedModels where model.deviceType == "diode" {
            guard let receipt=model.diodePreparation, let name=model.selectedModelIdentifier else {
                throw CoreSpiceCLICaseError.incompleteOutput("completed diode receipt is missing")
            }
            models.append(.init(phase: phase,receipt: receipt,modelName: name,completedPointCount: model.completedPointCount))
        }
        diodeModels=models
        let completedOSDI = try output.executedModels.filter { $0.deviceType == "osdi" }.map { model in
            guard let receipt = model.osdiPreparation else { throw CoreSpiceCLIOSDIError.incompleteReceipt("Completed native OSDI receipt is absent") }
            return try CoreSpiceCLIOSDIRecord(phase: phase, completed: receipt, completedPointCount: model.completedPointCount)
        }
        let expectedOSDI = output.prepared.input.circuit.instances.filter { $0.osdi != nil }.count
        guard completedOSDI.count == expectedOSDI else { throw CoreSpiceCLIOSDIError.incompleteReceipt("Completed native OSDI model count differs") }
        osdiModels = completedOSDI.isEmpty ? nil : completedOSDI
        osdiVariables = try CoreSpiceCLIOSDIVariableRecord.records(output.prepared.circuitPreparation, waveform: output.waveform)
        try CoreSpiceCLIOSDIVariableRecord.validate(models: osdiModels, variables: osdiVariables)
    }
    init(from decoder: any Decoder) throws {
        let c=try decoder.container(keyedBy: CodingKeys.self)
        schemaVersion=try c.decode(Int.self,forKey: .schemaVersion); status=try c.decode(String.self,forKey: .status)
        guard schemaVersion==2, status=="succeeded" else {
            throw DecodingError.dataCorruptedError(forKey: .schemaVersion,in: c,debugDescription: "Unsupported prepared completion schema/status")
        }
        sourceInputIdentity=try c.decode(String.self,forKey: .sourceInputIdentity)
        configurationIdentity=try c.decode(String.self,forKey: .configurationIdentity)
        osdiVariables=try c.decodeIfPresent([CoreSpiceCLIOSDIVariableRecord].self,forKey: .osdiVariables)
        osdiModels=try c.decodeIfPresent([CoreSpiceCLIOSDIRecord].self,forKey: .osdiModels)
        diodeModels=try c.decode([CoreSpiceCLIDiodeRecord].self,forKey: .diodeModels)
        points=try c.decode(Int.self,forKey: .points); newtonIterations=try c.decode(Int.self,forKey: .newtonIterations)
        try CoreSpiceCLIOSDIVariableRecord.validate(models: osdiModels, variables: osdiVariables)
        guard (osdiModels == nil || points == 1), points>0, newtonIterations>=0, diodeModels.allSatisfy({$0.completedPointCount==points}) else {
            throw DecodingError.dataCorruptedError(forKey: .points,in: c,debugDescription: "Invalid completed numerical point counts")
        }
    }
}
