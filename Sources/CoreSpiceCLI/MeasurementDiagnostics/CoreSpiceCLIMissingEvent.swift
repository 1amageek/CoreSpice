import CoreSpiceIO

/// One unmet explicit crossing request on the evaluated waveform.
public struct CoreSpiceCLIMissingEvent: Codable, Sendable, Hashable {
  public let name: String
  public let variable: String
  public let direction: String
  /// Nil means LAST, not the first event.
  public let ordinal: Int?
  public let matched: Int

  init?(_ error: SPICEMeasurementError) {
    guard case let .eventNotFound(name, variable, selection, matched) = error else {
      return nil
    }
    self.name = name
    self.variable = variable
    self.direction = selection.direction.rawValue
    self.ordinal = selection.ordinal
    self.matched = matched
  }
}
