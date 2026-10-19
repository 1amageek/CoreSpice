package enum ContinuousEquationStructureFailure: Error, Sendable, Equatable {
    case invalidBinding(device: String)
}
