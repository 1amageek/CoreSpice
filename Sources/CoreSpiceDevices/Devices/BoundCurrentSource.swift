import CoreSpiceIR

/// A current source bound to specific circuit nodes.
///
/// SPICE convention: positive current flows from the positive node, through the
/// source, to the negative node, so current is drawn from the positive node and
/// injected into the negative node.
/// No branch variable is needed; only the RHS is stamped.
public struct BoundCurrentSource: BoundDevice, DCPhysicalResidualContributing, Sendable {

    public let instance: Instance
    private let posNode: Node
    private let negNode: Node
    private let dcCurrent: Double
    private let acMagnitude: Double
    private let waveform: Waveform

    /// Pre-resolved matrix index for the positive node (nil for ground).
    private let posIdx: Int?
    /// Pre-resolved matrix index for the negative node (nil for ground).
    private let negIdx: Int?

    init(
        instance: Instance,
        posNode: Node,
        negNode: Node,
        dcCurrent: Double,
        acMagnitude: Double,
        waveform: Waveform,
        posIdx: Int?,
        negIdx: Int?
    ) {
        self.instance = instance
        self.posNode = posNode
        self.negNode = negNode
        self.dcCurrent = dcCurrent
        self.acMagnitude = acMagnitude
        self.waveform = waveform
        self.posIdx = posIdx
        self.negIdx = negIdx
    }

    public func accumulatePhysicalResidual(state: SolutionState, add: (Int, Double) -> Void) throws {
        let positive = try state.checkedVoltage(at: posNode)
        let negative = try state.checkedVoltage(at: negNode)
        if let index = posIdx { _ = try state.checkedBoundValue(at: index, for: .nodeVoltage(posNode)) }
        if let index = negIdx { _ = try state.checkedBoundValue(at: index, for: .nodeVoltage(negNode)) }
        guard positive.isFinite, negative.isFinite, dcCurrent.isFinite else {
            throw DeviceBindingError.invalidParameterValue(device: instance.name,
                parameter: "dcResidual", message: "Physical DC source current is nonfinite")
        }
        if let index = posIdx { add(index, dcCurrent) }
        if let index = negIdx { add(index, -dcCurrent) }
    }

    public func stampDC(into stamper: inout MatrixStamper, state: SolutionState) {
        // SPICE convention: positive current flows from the positive node,
        // through the source, to the negative node. Current is drawn from the
        // positive node and injected into the negative node.
        if let i = posIdx {
            stamper.stampRHS(i, -dcCurrent)
        }
        if let j = negIdx {
            stamper.stampRHS(j, dcCurrent)
        }
    }

    public func stampAC(into stamper: inout ComplexMatrixStamper, state: SolutionState, omega: Double) {
        // Preserve the same SPICE terminal orientation as DC and transient.
        if let posIdx { stamper.stampRHS(posIdx, -acMagnitude, 0) }
        if let negIdx { stamper.stampRHS(negIdx, acMagnitude, 0) }
    }

    public func stampTransient(
        into stamper: inout MatrixStamper,
        state: SolutionState,
        integration: IntegrationState
    ) {
        let current = waveform.value(at: integration.currentTime)
        if let i = posIdx {
            stamper.stampRHS(i, -current)
        }
        if let j = negIdx {
            stamper.stampRHS(j, current)
        }
    }

    public func checkConvergence(state: SolutionState, previousState: SolutionState) -> ConvergenceResult {
        // Linear device always converges.
        .converged
    }

    public func breakpoints(in interval: ClosedRange<Double>, maximumCount: Int) throws -> [Double] {
        try waveform.breakpoints(in: interval, maximumCount: maximumCount)
    }

    /// Stamp with a scaling factor for source stepping convergence aid.
    ///
    /// - Parameters:
    ///   - stamper: The matrix stamper to use.
    ///   - state: The current solution state.
    ///   - factor: Scaling factor (0.0 to 1.0) applied to the source current.
    public func stampDCScaled(into stamper: inout MatrixStamper, state: SolutionState, factor: Double) {
        let scaledCurrent = dcCurrent * factor
        if let i = posIdx {
            stamper.stampRHS(i, -scaledCurrent)
        }
        if let j = negIdx {
            stamper.stampRHS(j, scaledCurrent)
        }
    }
}
