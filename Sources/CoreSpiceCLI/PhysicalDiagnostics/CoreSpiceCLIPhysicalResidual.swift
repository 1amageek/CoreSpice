import CoreSpice
import CoreSpiceDevices

/// Original equation rejection at a compiled row, including the transient trial when applicable.
public struct CoreSpiceCLIPhysicalResidual: Codable, Sendable, Hashable {
  public let gate: String
  public let row: Int
  public let kind: String
  public let unit: String
  public let residual: Double
  public let absoluteTolerance: Double
  public let method: String?
  public let timeSeconds: Double?
  public let timeStepSeconds: Double?
  public let timeStepLowSeconds: Double?

  init(_ failure: SPICEOSDIPhysicalResidualFailure) {
    row = failure.row
    residual = failure.residual
    absoluteTolerance = failure.absoluteTolerance
    switch failure.kind {
    case .electricalPotential: kind = "electricalPotential"; unit = "A"
    case .electricalFlow: kind = "electricalFlow"; unit = "V"
    case .thermalPotential: kind = "thermalPotential"; unit = "W"
    }
    let trial: IntegrationState?
    switch failure.gate {
    case .staticEquation: gate = "staticEquation"; trial = nil
    case .transientCompanion(let state): gate = "transientCompanion"; trial = state
    case .transientCanonical(let state): gate = "transientCanonical"; trial = state
    }
    switch trial?.method {
    case .backwardEuler: method = "backwardEuler"
    case .trapezoidal: method = "trapezoidal"
    case nil: method = nil
    }
    timeSeconds = trial?.currentTime
    timeStepSeconds = trial?.timeStep
    timeStepLowSeconds = trial?.timeStepLowComponent
  }
}
