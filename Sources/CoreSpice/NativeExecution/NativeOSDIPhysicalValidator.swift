import CoreSpiceIR
import CoreSpiceDevices
import CoreSpiceAnalysis
import CoreSpiceOSDI
import CoreSpiceEvent
import CoreSpiceParsedIR

/// Combines original device equations; Newton matrix/RHS never define physical acceptance.
internal struct NativeOSDIPhysicalValidator: DCPhysicalResidualValidating {
    enum Entry: Sendable {
        case voltage(BoundVoltageSource)
        case current(BoundCurrentSource)
        case physical(any DCPhysicalResidualContributing)

        init(device: any BoundDevice) throws {
            if let source = device as? BoundVoltageSource { self = .voltage(source) }
            else if let source = device as? BoundCurrentSource { self = .current(source) }
            else if let contributor = device as? any DCPhysicalResidualContributing {
                self = .physical(contributor)
            } else {
                throw SPICENativeExecutionError.unsupportedCapability("Missing original physical DC equation")
            }
        }

        func accumulate(state: SolutionState, mode: IndependentSourceDCMode, add: (Int, Double) -> Void) throws {
            switch self {
            case .voltage(let source): try source.accumulatePhysicalResidual(state: state, mode: mode, add: add)
            case .current(let source): try source.accumulatePhysicalResidual(state: state, mode: mode, add: add)
            case .physical(let contributor): try contributor.accumulatePhysicalResidual(state: state, add: add)
            }
        }
    }

    let sourceMode: IndependentSourceDCMode
    let contributors: [Entry]
    let rows: [DCEquationRowPolicy]
    let cancellation: CancellationToken
    let workspace: NativePhysicalResidualWorkspace
    var prior: (any DCPhysicalResidualValidating)? = nil

    init(contributors: [Entry], rows: [DCEquationRowPolicy],
         cancellation: CancellationToken, prior: (any DCPhysicalResidualValidating)? = nil,
         sourceMode: IndependentSourceDCMode = .operatingPoint) {
        self.sourceMode = sourceMode
        self.contributors = contributors; self.rows = rows; self.cancellation = cancellation; self.prior = prior
        workspace = NativePhysicalResidualWorkspace(count: rows.count)
    }

    func validate(state: SolutionState) throws {
        try prior?.validate(state: state)
        try Self.validate(state: state, rows: rows, cancellation: cancellation, workspace: workspace) { add in
            for contributor in contributors {
                try NativeCircuitExecution.check(cancellation)
                try contributor.accumulate(state: state, mode: sourceMode, add: add)
            }
        }
    }

    static func validate(state: SolutionState, rows: [DCEquationRowPolicy], cancellation: CancellationToken,
                         workspace: NativePhysicalResidualWorkspace, accumulate: ((Int, Double) -> Void) throws -> Void) throws {
        try withResiduals(state: state, rows: rows, cancellation: cancellation, workspace: workspace,
                          accumulate: accumulate) { index, residual in
            guard abs(residual) <= rows[index].equationAbsoluteTolerance else {
                throw SPICEOSDIPhysicalResidualFailure(row: index, kind: rows[index].kind,
                    residual: residual, absoluteTolerance: rows[index].equationAbsoluteTolerance)
            }
        }
    }

    /// Collects original-source equations only; it never calls the prior user validator.
    func collect(state: SolutionState, maximumContributions: Int,
                 consume: (Int, Double) throws -> Void) throws {
        var count = 0, exceeded = false
        try Self.withResiduals(state: state, rows: rows, cancellation: cancellation, workspace: workspace,
            accumulate: { add in
                for contributor in contributors {
                    try NativeCircuitExecution.check(cancellation)
                    try contributor.accumulate(state: state, mode: sourceMode) { row, value in
                        guard count < maximumContributions else { exceeded = true; return }
                        count += 1; add(row, value)
                    }
                }
                guard !exceeded else {
                    throw DCFailureDiagnosticControl.Failure.unavailable(.invalidCapture)
                }
            }, consume: consume)
    }

    private static func withResiduals(state: SolutionState, rows: [DCEquationRowPolicy],
        cancellation: CancellationToken, workspace: NativePhysicalResidualWorkspace,
        accumulate: ((Int, Double) -> Void) throws -> Void,
        consume: (Int, Double) throws -> Void) throws {
        try NativeCircuitExecution.check(cancellation)
        guard state.variables.count == rows.count else { throw OSDIAdapterFailure.nonfiniteEvaluation }
        if state.validatedCurrentFrame == nil {
            guard state.variables.allSatisfy(\.isFinite) else { throw OSDIAdapterFailure.nonfiniteEvaluation }
        }
        try workspace.withBuffers { buffers in
            var invalid = false
            try accumulate { row, value in
                    guard buffers.sums.indices.contains(row), value.isFinite else { invalid = true; return }
                    let sum = buffers.sums[row], next = sum + value
                    let correction = abs(sum) >= abs(value) ? (sum - next) + value : (value - next) + sum
                    buffers.sums[row] = next; buffers.corrections[row] += correction
                    if !next.isFinite || !buffers.corrections[row].isFinite { invalid = true }
            }
            guard !invalid else { throw OSDIAdapterFailure.nonfiniteEvaluation }
            for index in rows.indices {
                let residual = buffers.sums[index] + buffers.corrections[index]
                guard residual.isFinite else { throw OSDIAdapterFailure.nonfiniteEvaluation }
                try consume(index, residual)
            }
            try NativeCircuitExecution.check(cancellation)
        }
    }

    static func policy(record: NativeCircuitPreparationRecord, config: ConvergenceConfig) throws -> DCEquationPolicy {
        guard let inputs = record.osdiRuntimeInputs else { throw OSDIAdapterFailure.conditionsMismatch }
        var rows = [DCEquationRowPolicy?](repeating: nil, count: record.plan.topology.dimension)
        for (variable, index) in record.plan.topology.variableMap {
            let kind = record.osdiVariableKinds[variable] ?? {
                if case .branchCurrent = variable { return OSDIVariableKind.electricalFlow }
                return OSDIVariableKind.electricalPotential
            }()
            switch kind {
            case .electricalPotential:
                rows[index] = try .init(kind: .electricalPotential, variableAbsoluteTolerance: config.vntol, equationAbsoluteTolerance: config.abstol)
            case .electricalFlow:
                rows[index] = try .init(kind: .electricalFlow, variableAbsoluteTolerance: config.abstol, equationAbsoluteTolerance: config.vntol)
            case .thermalPotential:
                rows[index] = try .init(kind: .thermalPotential, variableAbsoluteTolerance: inputs.tolerances.temperatureAbsoluteKelvin,
                    equationAbsoluteTolerance: inputs.tolerances.thermalResidualAbsoluteWatts)
            }
        }
        return try DCEquationPolicy(rows: rows.map { row in
            guard let row else { throw OSDIAdapterFailure.invalidMatrixMapping }; return row
        })
    }
}
