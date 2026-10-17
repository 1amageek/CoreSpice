import CoreSpiceIR
import CoreSpiceDevices
import CoreSpiceAnalysis
import CoreSpiceOSDI
import CoreSpiceEvent
import CoreSpiceParsedIR

/// Combines original device equations; Newton matrix/RHS never define physical acceptance.
internal struct NativeOSDIPhysicalValidator: DCPhysicalResidualValidating {
    let contributors: [any DCPhysicalResidualContributing]
    let rows: [DCEquationRowPolicy]
    let lifetime: OSDIExecutionLifetime
    let cancellation: CancellationToken
    let reservations: [SPICESourceStorageReservation]

    func validate(state: SolutionState) throws {
        try NativeCircuitExecution.check(cancellation)
        guard state.variables.count == rows.count, state.variables.allSatisfy(\.isFinite) else { throw OSDIAdapterFailure.nonfiniteEvaluation }
        var sums = [Double](repeating: 0, count: rows.count)
        var corrections = [Double](repeating: 0, count: rows.count)
        var invalid = false
        for contributor in contributors {
            try NativeCircuitExecution.check(cancellation)
            try contributor.accumulatePhysicalResidual(state: state) { row, value in
                guard sums.indices.contains(row), value.isFinite else { invalid = true; return }
                let sum = sums[row], next = sum + value
                let correction = abs(sum) >= abs(value) ? (sum - next) + value : (value - next) + sum
                sums[row] = next; corrections[row] += correction
                if !next.isFinite || !corrections[row].isFinite { invalid = true }
            }
        }
        guard !invalid else { throw OSDIAdapterFailure.nonfiniteEvaluation }
        for index in rows.indices {
            let residual = sums[index] + corrections[index]
            guard residual.isFinite else { throw OSDIAdapterFailure.nonfiniteEvaluation }
            guard abs(residual) <= rows[index].equationAbsoluteTolerance else {
                throw SPICEOSDIPhysicalResidualFailure(row: index, kind: rows[index].kind,
                    residual: residual, absoluteTolerance: rows[index].equationAbsoluteTolerance)
            }
        }
        try NativeCircuitExecution.check(cancellation)
        // Analysis publishes accepted state and completed events only after this returns.
        do { try lifetime.close() }
        catch { throw SPICENativeExecutionError.osdiCleanup(.init(primary: error, secondary: error,
            lifetime: lifetime, reservations: reservations)) }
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
