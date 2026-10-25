import CoreSpiceIR

/// A source-exact bare zero resistor, retaining its passive identity and owned current.
public struct BoundIdealShortResistor: BoundDevice, NoisyDevice,
    DCPhysicalResidualContributing, DCPhysicalResidualEnclosureContributing,
    TransientPhysicalResidualContributing, TransientPhysicalResidualEnclosureContributing,
    TransientPhysicalEquationDecomposing, TransientPhysicalEquationEnclosureDecomposing {
    public let instance: Instance
    // Reuse only fixed-zero incidence algebra; this type exposes no independent-source fact.
    private let constraint: BoundVoltageSource

    private init(instance: Instance, constraint: BoundVoltageSource) {
        self.instance = instance
        self.constraint = constraint
    }

    static func bind(instance: Instance, parameters: [String: ParameterValue],
        context: inout BindingContext) throws -> Self {
        func invalid(_ parameter: String, _ message: String) -> DeviceBindingError {
            .invalidParameterValue(device: instance.name, parameter: parameter, message: message)
        }
        guard instance.typeName == "resistor", instance.nodes.count == 2, instance.model == nil,
              instance.mos == nil, instance.diode == nil, instance.osdi == nil,
              instance.ownedNodes.isEmpty, instance.referencedNodes.isEmpty,
              instance.referencedBranches.isEmpty, instance.opticalNodes.isEmpty else {
            throw invalid("zeroResistance", "Bare zero resistance requires an original model-free static resistor")
        }
        guard !parameters.isEmpty else { throw invalid("r", "Explicit zero resistance is required") }
        for (name, value) in parameters {
            guard name == "r" || name == "resistance" else {
                throw invalid(name, "Additional parameters are outside the bare zero-resistance profile")
            }
            guard case .real(let value) = value, value.isFinite, value == 0 else {
                throw invalid(name, "Bare zero-resistance aliases must all be exact finite zero")
            }
        }
        guard instance.ownedBranches.count == 1 else {
            throw invalid("branch", "Bare zero resistance requires exactly one explicit compiled owned branch")
        }
        try context.validateOwnedBranches(for: instance)
        let proposed = instance.ownedBranches[0]
        guard let branchIndex = context.branchIndex(proposed),
              (0..<context.matrixDimension).contains(branchIndex) else {
            throw invalid("branch", "Zero-resistance branch has no valid compiled row")
        }
        let positive = instance.nodes[0], negative = instance.nodes[1]
        let positiveIndex = context.nodeIndex(positive), negativeIndex = context.nodeIndex(negative)
        for (node, index) in [(positive, positiveIndex), (negative, negativeIndex)] {
            if node == .ground {
                guard index == nil else { throw invalid("node", "Ground cannot have a zero-resistance coordinate") }
            } else {
                guard let index, (0..<context.matrixDimension).contains(index), index != branchIndex else {
                    throw invalid("node", "Zero-resistance terminal has no distinct valid compiled row")
                }
            }
        }
        func stamp(_ row: Int?, _ column: Int?) -> Int? {
            guard let row, let column else { return nil }
            return context.stampIndex(row: row, col: column)
        }
        let pb = stamp(positiveIndex, branchIndex), bp = stamp(branchIndex, positiveIndex)
        let nb = stamp(negativeIndex, branchIndex), bn = stamp(branchIndex, negativeIndex)
        if context.hasStampIndexResolver {
            guard (positiveIndex == nil || (pb != nil && bp != nil)),
                  (negativeIndex == nil || (nb != nil && bn != nil)) else {
                throw invalid("matrix", "Zero-resistance CSR structure must contain both incidence directions for every non-ground terminal")
            }
        }
        let branch = try context.claimBranch(for: instance)
        let constraint = BoundVoltageSource(instance: instance, posNode: positive, negNode: negative,
            dcVoltage: 0, acMagnitude: 0, waveform: .dc(0), branch: branch,
            posIdx: positiveIndex, negIdx: negativeIndex, branchIdx: branchIndex,
            stampPB: pb, stampBP: bp, stampNB: nb, stampBN: bn)
        return Self(instance: instance, constraint: constraint)
    }

    public var poleZeroStampApplicability: PoleZeroStampApplicability { .affine }

    public func stampDC(into stamper: inout MatrixStamper, state: SolutionState) throws {
        try constraint.accumulatePhysicalResidual(state: state) { _, _ in }
        constraint.stampDC(into: &stamper, state: state)
    }
    public func stampAC(into stamper: inout ComplexMatrixStamper, state: SolutionState, omega: Double) throws {
        try constraint.accumulatePhysicalResidual(state: state) { _, _ in }
        constraint.stampAC(into: &stamper, state: state, omega: omega)
    }
    public func stampTransient(into stamper: inout MatrixStamper, state: SolutionState,
        integration: IntegrationState) throws {
        try constraint.accumulateTransientPhysicalResidual(state: state, integration: integration) { _, _ in }
        constraint.stampTransient(into: &stamper, state: state, integration: integration)
    }
    public func checkConvergence(state: SolutionState, previousState: SolutionState) -> ConvergenceResult {
        .converged
    }
    public func noiseContributions(state: SolutionState, frequency: Double) throws -> [NoiseSource] {
        guard frequency.isFinite, frequency > 0 else {
            throw DeviceBindingError.invalidParameterValue(device: instance.name, parameter: "frequency",
                message: "Noise frequency must be finite and positive")
        }
        return []
    }
    public func accumulatePhysicalResidual(state: SolutionState, add: (Int, Double) -> Void) throws {
        try constraint.accumulatePhysicalResidual(state: state, add: add)
    }
    public func accumulatePhysicalResidualEnclosure(state: SolutionState, sourceScale: Double,
        add: (Int, CompensatedValue, Double) -> Void) throws {
        try constraint.accumulatePhysicalResidualEnclosure(state: state, sourceScale: sourceScale, add: add)
    }
    public func accumulateTransientPhysicalResidual(state: SolutionState, integration: IntegrationState,
        add: (Int, Double) -> Void) throws {
        try constraint.accumulateTransientPhysicalResidual(state: state, integration: integration, add: add)
    }
    public func accumulateTransientPhysicalResidualEnclosure(state: SolutionState, integration: IntegrationState,
        add: (Int, CompensatedValue, Double) -> Void) throws {
        try constraint.accumulateTransientPhysicalResidualEnclosure(state: state, integration: integration, add: add)
    }
    public var transientPhysicalEquationForm: TransientPhysicalEquationForm { .chargeDifference }
    public func validateTransientPhysicalEquationDecomposition() throws {
        try constraint.validateTransientPhysicalEquationDecomposition()
    }
    public func accumulateTransientStaticResidual(state: SolutionState, time: Double,
        add: (Int, Double) -> Void) throws {
        try constraint.accumulateTransientStaticResidual(state: state, time: time, add: add)
    }
    public func accumulateTransientPhysicalEquation(state: SolutionState, integration: IntegrationState,
        add: (Int, TransientPhysicalEquationTerm, Double) -> Void) throws {
        try constraint.accumulateTransientPhysicalEquation(state: state, integration: integration, add: add)
    }
    public func accumulateTransientStaticResidualEnclosure(state: SolutionState, time: Double,
        add: (Int, CompensatedValue, Double) -> Void) throws {
        try constraint.accumulateTransientStaticResidualEnclosure(state: state, time: time, add: add)
    }
    public func accumulateTransientPhysicalEquationEnclosure(state: SolutionState, integration: IntegrationState,
        add: (Int, TransientPhysicalEquationTerm, CompensatedValue, Double) -> Void) throws {
        try constraint.accumulateTransientPhysicalEquationEnclosure(state: state, integration: integration, add: add)
    }
}

extension BoundIdealShortResistor: ContinuousEquationLinearLawProviding {
    package func visitContinuousEquationLinearLaw(checkpoint: () throws -> Void,
        _ visit: (ContinuousEquationLinearTerm) throws -> Void) throws {
        try constraint.visitContinuousEquationLinearLaw(checkpoint: checkpoint, visit)
    }
    package func visitContinuousEquationStructure(checkpoint: () throws -> Void,
        _ visit: (ContinuousEquationAccess, MNAVariable, Int) throws -> Void) throws {
        try constraint.visitContinuousEquationStructure(checkpoint: checkpoint, visit)
    }
}
