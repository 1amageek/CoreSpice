/// Threshold and body derivative for the classic Level 1 and Level 2 channel laws.
struct MOSL1L2BodyEffect {
    let threshold: Double
    private let gamma: Double
    private let root: Double

    init(parameters: MOSFETModelParameters, vbs: Double) {
        let floor = 0.01
        let potential = parameters.phi - vbs
        root = max(potential, floor).squareRoot()
        threshold = parameters.vto + parameters.gamma * (root - abs(parameters.phi).squareRoot())
        // At the kink use the slope on the constant side.
        gamma = potential > floor ? parameters.gamma : 0
    }

    func transconductanceMagnitude(gm: Double) -> Double {
        gamma > 0 ? gm * gamma / (2 * root) : 0
    }
}
