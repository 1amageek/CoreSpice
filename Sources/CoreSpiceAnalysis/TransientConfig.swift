import CoreSpiceDevices
import CoreSpiceIR

/// Configuration parameters for transient (time-domain) analysis.
///
/// Controls the simulation time span, timestep limits, integration
/// method, and local truncation error (LTE) tolerance.
public struct TransientConfig: Sendable {

    /// Whole-run resource policy; applications should supply their explicit unattended limits.
    public var executionLimits: TransientExecutionLimits?

    /// Optional graded timestep cap. This does not grant additional work or storage.
    public let gradedGridResolution: UInt32?

    /// Simulation end time (seconds).
    public var stopTime: Double

    /// Maximum allowed timestep (seconds).
    public var maxTimeStep: Double

    /// Initial timestep, or `nil` to auto-compute from `maxTimeStep`.
    public var initialTimeStep: Double?

    /// Minimum adaptive timestep proposal (seconds).
    /// Accepted steps clamp their next proposal to this value; a rejected trial
    /// that requires a smaller step fails. Exact stop-time or breakpoint
    /// intervals may be shorter.
    public var minTimeStep: Double

    /// Integration method after checked backward-Euler startup and smooth history formation.
    public var preferredMethod: IntegrationMethod

    /// Normalized LTE tolerance (dimensionless).
    /// After normalization, 1.0 means every variable is at its tolerance boundary.
    public var lteTolerance: Double

    /// Maximum number of timestep reductions before declaring failure.
    public var maxTimeStepReductions: Int

    /// Factor by which the timestep is multiplied when a step is rejected.
    public var shrinkFactor: Double

    /// When `true`, skip the DC operating point at t=0 and use device
    /// initial conditions (`.ic` / UIC) to build the starting solution.
    public var useInitialConditions: Bool

    /// Node voltages applied to the t=0 solution when UIC mode is enabled.
    public var initialNodeVoltages: [Node: Double]

    /// Node voltage guesses supplied to the DC operating point solve.
    public var nodeVoltageGuesses: [Node: Double]

    /// Number of consecutive timestep reductions before attempting GMIN stepping.
    /// Set to `Int.max` to disable GMIN stepping in transient.
    public var gminSteppingThreshold: Int

    /// GMIN stepping configuration for transient convergence assistance.
    public var gminStepping: GminStepping

    public init(
        stopTime: Double,
        executionLimits: TransientExecutionLimits? = nil,
        maxTimeStep: Double? = nil,
        initialTimeStep: Double? = nil,
        minTimeStep: Double = 1e-18,
        preferredMethod: IntegrationMethod = .trapezoidal,
        lteTolerance: Double = 1.0,
        maxTimeStepReductions: Int = 30,
        shrinkFactor: Double = 0.5,
        useInitialConditions: Bool = false,
        initialNodeVoltages: [Node: Double] = [:],
        nodeVoltageGuesses: [Node: Double] = [:],
        gminSteppingThreshold: Int = 5,
        gminStepping: GminStepping = GminStepping(
            initialGmin: 1e-3,
            finalGmin: 1e-12,
            reductionFactor: 10.0,
            maxSteps: 5
        ),
        gradedGridResolution: UInt32? = nil
    ) {
        self.gradedGridResolution = gradedGridResolution
        self.executionLimits = executionLimits
        self.stopTime = stopTime
        self.maxTimeStep = maxTimeStep ?? stopTime / 50.0
        self.initialTimeStep = initialTimeStep
        self.minTimeStep = minTimeStep
        self.preferredMethod = preferredMethod
        self.lteTolerance = lteTolerance
        self.maxTimeStepReductions = maxTimeStepReductions
        self.shrinkFactor = shrinkFactor
        self.useInitialConditions = useInitialConditions
        self.initialNodeVoltages = initialNodeVoltages
        self.nodeVoltageGuesses = nodeVoltageGuesses
        self.gminSteppingThreshold = gminSteppingThreshold
        self.gminStepping = gminStepping
    }

    public func validate() throws {
        if let gradedGridResolution, gradedGridResolution < 2 {
            throw AnalysisError.invalidConfiguration("gradedGridResolution must be at least two")
        }
        try validatePositiveFinite(stopTime, name: "stopTime")
        try validatePositiveFinite(maxTimeStep, name: "maxTimeStep")
        try validatePositiveFinite(minTimeStep, name: "minTimeStep")
        if let initialTimeStep {
            try validatePositiveFinite(initialTimeStep, name: "initialTimeStep")
        }
        try validatePositiveFinite(lteTolerance, name: "lteTolerance")

        guard minTimeStep <= maxTimeStep else {
            throw AnalysisError.invalidConfiguration(
                "minTimeStep must be less than or equal to maxTimeStep."
            )
        }
        guard maxTimeStepReductions >= 0 else {
            throw AnalysisError.invalidConfiguration(
                "maxTimeStepReductions must be greater than or equal to zero."
            )
        }
        guard shrinkFactor > 0, shrinkFactor < 1, shrinkFactor.isFinite else {
            throw AnalysisError.invalidConfiguration(
                "shrinkFactor must be finite and in the open interval (0, 1)."
            )
        }
        guard gminSteppingThreshold > 0 else {
            throw AnalysisError.invalidConfiguration(
                "gminSteppingThreshold must be greater than zero."
            )
        }
        try validateFiniteNodeVoltages(initialNodeVoltages, name: "initialNodeVoltages")
        try validateFiniteNodeVoltages(nodeVoltageGuesses, name: "nodeVoltageGuesses")

        try validateGminStepping()
        try requiredExecutionLimits().validate()
    }

    /// Rejects missing resource policy before any analysis allocation or execution.
    public func requiredExecutionLimits() throws -> TransientExecutionLimits {
        guard let executionLimits else { throw TransientExecutionError.missingExecutionLimits }
        return executionLimits
    }

    public func effectiveInitialTimeStep() throws -> Double {
        try validate()
        return max(initialTimeStep ?? (maxTimeStep / 10.0), minTimeStep)
    }

    private func validatePositiveFinite(_ value: Double, name: String) throws {
        guard value > 0, value.isFinite else {
            throw AnalysisError.invalidConfiguration(
                "\(name) must be finite and greater than zero."
            )
        }
    }

    private func validateFiniteNodeVoltages(_ values: [Node: Double], name: String) throws {
        for (node, value) in values {
            guard value.isFinite else {
                throw AnalysisError.invalidConfiguration(
                    "\(name)[node \(node.id)] must be finite."
                )
            }
        }
    }

    private func validateGminStepping() throws {
        guard gminStepping.initialGmin > 0, gminStepping.initialGmin.isFinite else {
            throw AnalysisError.invalidConfiguration(
                "gminStepping.initialGmin must be finite and greater than zero."
            )
        }
        guard gminStepping.finalGmin >= 0, gminStepping.finalGmin.isFinite else {
            throw AnalysisError.invalidConfiguration(
                "gminStepping.finalGmin must be finite and greater than or equal to zero."
            )
        }
        guard gminStepping.initialGmin >= gminStepping.finalGmin else {
            throw AnalysisError.invalidConfiguration(
                "gminStepping.initialGmin must be greater than or equal to finalGmin."
            )
        }
        guard gminStepping.reductionFactor > 1, gminStepping.reductionFactor.isFinite else {
            throw AnalysisError.invalidConfiguration(
                "gminStepping.reductionFactor must be finite and greater than one."
            )
        }
        guard gminStepping.maxSteps > 0 else {
            throw AnalysisError.invalidConfiguration(
                "gminStepping.maxSteps must be greater than zero."
            )
        }
    }
}
