import CoreSpice
import CoreSpiceIO
import CoreSpiceIR
import CoreSpiceParsedIR
import CoreSpiceDevices
import CoreSpiceWaveform

/// Inspection-only canonical source law; decoding grants no numerical proof authority.
struct CoreSpiceCLISupplyCoverage: Codable, Sendable {
    let sourceName: String
    let positiveNode: Int
    let negativeNode: Int
    let startTime: Double
    let stopTime: Double
    let sourceInputIdentity: String
    let conditionIdentity: String
    let configurationIdentity: String
    let family: String
    let values: [Double]

    private var reservation: SPICESourceStorageReservation? = nil
    private enum CodingKeys: String, CodingKey {
        case sourceName, positiveNode, negativeNode, startTime, stopTime, sourceInputIdentity, conditionIdentity,
             configurationIdentity, family, values
    }

    init(_ coverage: SPICEPrescribedSupplyCoverage, configurationIdentity: String,
         resources: any SPICESourceResourceAccounting) throws {
        let count: Int
        switch coverage.waveform {
        case .dc: count = 1
        case .pulse: count = 7
        case .sine: count = 5
        case .dampedSine: count = 6
        case .pwl(let points): count = points.count * 2
        }
        try resources.checkCancellation(); try resources.charge(.retainedElements, units: UInt64(count))
        reservation = try resources.reserveStorage(kind: .liveOwnedBytes, byteCount: UInt64(count) * 16 + 512)

        sourceName = coverage.binding.sourceName; positiveNode = coverage.binding.positiveNode.id
        negativeNode = coverage.binding.negativeNode.id
        startTime = coverage.timeDomain.lowerBound; stopTime = coverage.timeDomain.upperBound
        sourceInputIdentity = coverage.sourceInputIdentity.hexadecimalValue
        conditionIdentity = coverage.conditionIdentity.hexadecimalValue
        self.configurationIdentity = configurationIdentity
        switch coverage.waveform {
        case .dc(let value): family = "dc"; values = [value]
        case .pulse(let first, let second, let delay, let rise, let fall, let width, let period):
            family = "indexedPulse"; values = [first, second, delay, rise, fall, width, period]
        case .sine(let offset, let amplitude, let frequency, let delay, let phase):
            family = "sine"; values = [offset, amplitude, frequency, delay, phase]
        case .dampedSine(let offset, let amplitude, let frequency, let delay, let damping, let phase):
            family = "dampedSine"; values = [offset, amplitude, frequency, delay, damping, phase]
        case .pwl(let points):
            family = "pwl"; values = points.flatMap { [$0.time, $0.value] }
        }
    }

    func validate(sourceInputIdentity: String, configurationIdentity: String, analysis: AnalysisKind) throws {
        guard self.sourceInputIdentity == sourceInputIdentity, self.configurationIdentity == configurationIdentity,
              !sourceName.isEmpty, positiveNode >= 0, negativeNode >= 0,
              startTime == 0, stopTime.isFinite,
              (analysis == .transient || analysis == .fourier ? stopTime > 0 : stopTime == 0),
              conditionIdentity.utf8.count == 64,
              conditionIdentity.utf8.allSatisfy({ (48...57).contains($0) || (97...102).contains($0) }) else {
            throw CoreSpiceCLIOSDIError.incompleteReceipt("Prescribed supply coverage identity or time domain differs")
        }
        try waveform().validateTimeDomain(through: stopTime)
    }

    func value(at time: Double) throws -> Double {
        guard time.isFinite, time >= startTime, time <= stopTime else {
            throw SPICEPrescribedSupplyCoverage.Failure.missingTimeCoverage
        }
        let law = try waveform()
        if family == "pulse" { return try law.historicalPulseValue(at: time) }
        return law.value(at: time)
    }

    private func waveform() throws -> Waveform {
        let keys: [String]
        switch family {
        case "dc": keys = ["v"]
        case "pulse", "indexedPulse": keys = ["v1", "v2", "td", "tr", "tf", "pw", "per"]
        case "sine": keys = ["vo", "va", "freq", "td", "phase"]
        case "dampedSine": keys = ["vo", "va", "freq", "td", "theta", "phase"]
        case "pwl": keys = []
        default: throw CoreSpiceCLIOSDIError.incompleteReceipt("Unknown prescribed source law")
        }
        var parameters: [String: ParameterValue] = [:]
        if family == "pwl" { parameters["pwl"] = .realVector(values) }
        else {
            guard keys.count == values.count else { throw CoreSpiceCLIOSDIError.incompleteReceipt("Incomplete prescribed source law") }
            for (key, value) in zip(keys, values) { parameters[key] = .real(value) }
        }
        let admitted = try VoltageSourceDescriptor().prescribedWaveform(for: .init(name: sourceName, typeName: "vsource",
            nodes: [.init(id: positiveNode), .init(id: negativeNode)], parameters: parameters))
        if family == "sine" {
            // Historical inspection retains its original pre-delay offset hold.
            guard case .dampedSine(let offset, let amplitude, let frequency, let delay, _, let phase) = admitted else {
                throw CoreSpiceCLIOSDIError.incompleteReceipt("Invalid historical sine law")
            }
            return .sine(offset: offset, amplitude: amplitude, frequency: frequency, delay: delay, phase: phase)
        }
        return admitted
    }
}
