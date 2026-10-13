import CoreSpice

/// Inspection-only completed summary; decoding cannot authorize executable state.
struct CoreSpiceCLIPreparedRunRecord: Codable, Sendable {
    let schemaVersion: Int
    let status: String
    let sourceInputIdentity: String
    let configurationIdentity: String
    let diodeModels: [CoreSpiceCLIDiodeRecord]
    let points: Int
    let newtonIterations: Int
    private enum CodingKeys: String, CodingKey {
        case schemaVersion, status, sourceInputIdentity, configurationIdentity, diodeModels, points, newtonIterations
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
    }
    init(from decoder: any Decoder) throws {
        let c=try decoder.container(keyedBy: CodingKeys.self)
        schemaVersion=try c.decode(Int.self,forKey: .schemaVersion); status=try c.decode(String.self,forKey: .status)
        guard schemaVersion==2, status=="succeeded" else {
            throw DecodingError.dataCorruptedError(forKey: .schemaVersion,in: c,debugDescription: "Unsupported prepared completion schema/status")
        }
        sourceInputIdentity=try c.decode(String.self,forKey: .sourceInputIdentity)
        configurationIdentity=try c.decode(String.self,forKey: .configurationIdentity)
        diodeModels=try c.decode([CoreSpiceCLIDiodeRecord].self,forKey: .diodeModels)
        points=try c.decode(Int.self,forKey: .points); newtonIterations=try c.decode(Int.self,forKey: .newtonIterations)
        guard points>0, newtonIterations>=0, diodeModels.allSatisfy({$0.completedPointCount==points}) else {
            throw DecodingError.dataCorruptedError(forKey: .points,in: c,debugDescription: "Invalid completed numerical point counts")
        }
    }
}
