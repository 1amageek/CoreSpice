import CoreSpiceWaveform

/// Meaning of a retained observation; no comparison or qualification is performed here.
struct CoreSpiceCLIMetricSemantics: Codable, Sendable, Hashable {
    let unitID: String
    let declaredUnit: String
    let extractionID: String
    let quantity: String
    let unitMeaning: String

    static func waveform(_ variable: VariableDescriptor, complexPart: String? = nil) -> Self {
        let unit = variable.unit.rawValue
        // FIXME(INCOMPLETE_IMPLEMENTATION): Noise-density waveform metadata has no physical PSD unit.
        // Original CLI definitions explicitly mark that unit unavailable; physical noise qualification requires a typed voltage/current PSD unit before this branch can claim one.
        let unavailable = variable.type == .noiseDensity
        return .init(unitID: unavailable ? "CoreSpice.unit.unspecified.noise-density"
            : "CoreSpice.waveform-declared-unit." + (unit.isEmpty ? "dimensionless" : unit),
            declaredUnit: unit,
            extractionID: "CoreSpice.final-phase-sample." + (complexPart ?? "real") + ".v1",
            quantity: variable.name, unitMeaning: unavailable ? "physical-unit-unavailable" : "declared-waveform-header-unit")
    }
    static func poleZero(name: String, gain: Bool = false) -> Self {
        .init(unitID: gain ? "CoreSpice.pole-zero.unit.dimensionless" : "CoreSpice.pole-zero.unit.radian-per-second",
            declaredUnit: gain ? "" : "rad/s", extractionID: "CoreSpice.pole-zero.indexed-value.v1",
            quantity: name, unitMeaning: "declared-typed-pole-zero-result-unit")
    }
    static func measurement(name: String, unit: String) -> Self {
        .init(unitID: "CoreSpice.measurement-declared-unit." + (unit.isEmpty ? "unspecified" : unit),
              declaredUnit: unit, extractionID: "CoreSpice.source-measurement.v1", quantity: name,
              unitMeaning: "declared-measurement-result-unit")
    }
}
