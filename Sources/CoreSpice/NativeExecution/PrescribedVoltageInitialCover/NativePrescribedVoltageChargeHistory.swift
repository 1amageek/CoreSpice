import CoreSpiceAnalysis
import CoreSpiceOSDI

/// Separates exterior charge levels using the complete original equations.
internal enum NativePrescribedVoltageChargeHistory {
    typealias Base = NativePrescribedVoltageValues.Payload
    typealias A = NativePrescribedVoltageArithmetic
    typealias R = OSDIExteriorRange
    typealias Status = NativePrescribedVoltageExteriorExclusion.Status
    typealias Failure = NativePrescribedVoltageExteriorExclusionFailure

    /// Reserves one original input, three row sums and one sequential foreign replay.
    static func workspaceBytes(_ base: Base, tick: (Int) throws -> Void) throws -> Int {
        let vectors = try A.multiply(base.plan.axisCount, 4 * MemoryLayout<R>.stride)
        let headers = MemoryLayout<([R], [R], [R], [R])>.stride
        var peak = 0
        for capture in base.captures {
            try tick(1)
            peak = max(peak, try capture.exteriorWorkspaceBytes())
        }
        return try A.add(peak, A.add(vectors, headers))
    }

    /// Checks both directions of every free coordinate without choosing a branch.
    static func check(_ base: Base, lower: [CompensatedValue], upper: [CompensatedValue],
        left: [Double], right: [Double], tick: (Int) throws -> Void) throws -> Status {
        let n = base.plan.axisCount
        guard base.captures.count == base.preparation.osdiPreparationRecords.count,
              base.laws.count == base.sources.count else { throw Failure.invalidBinding }
        try tick(try A.multiply(n, 4))
        var global = [R](repeating: .whole, count: n)
        var tail = [R](repeating: .zero, count: n)
        var complement = [R](repeating: .zero, count: n)
        var residual = [R](repeating: .zero, count: n)
        // Only grounded source eliminations leave every free row and coordinate unchanged.
        for j in base.laws.indices {
            try tick(1)
            let fact = base.laws[j].sourceFact
            let input = base.sources[j]
            let rail = R(min(input.zeroVoltage, input.oneVoltage), max(input.zeroVoltage, input.oneVoltage))
            switch (fact.positiveRow, fact.negativeRow) {
            case (let p?, nil): global[p] = rail
            case (nil, let m?): global[m] = -rail
            default: return .inconclusive(.missingExteriorLaw)
            }
        }
        do {
            for row in 0..<n {
                try tick(1)
                guard let axis = try base.plan.reducedCoordinate(at: row) else { continue }
                guard try base.plan.rootRow(at: row) == row else { throw Failure.invalidBinding }
                for upperSide in [false, true] {
                    let cut = upperSide ? right[axis] : left[axis]
                    global[row] = upperSide ? R(upper[axis].bounds.lower, .infinity) : R(-.infinity, lower[axis].bounds.upper)
                    try sum(base, global: global, charge: true, into: &tail, tick: tick)
                    global[row] = upperSide ? R(-.infinity, cut) : R(cut, .infinity)
                    try sum(base, global: global, charge: true, into: &complement, tick: tick)
                    global[row] = upperSide ? R(cut, .infinity) : R(-.infinity, cut)
                    try sum(base, global: global, charge: false, into: &residual, tick: tick)
                    global[row] = .whole
                    var separated = false
                    for witness in 0..<n {
                        try tick(1)
                        guard try base.plan.reducedCoordinate(at: witness) != nil,
                              residual[witness].excludesZero else { continue }
                        let a = tail[witness], b = complement[witness]
                        if a.upper < b.lower || b.upper < a.lower {
                            separated = true
                            break
                        }
                    }
                    guard separated else { return .inconclusive(.unprovedMargin) }
                }
            }
            return .uniformlyEnclosed
        } catch OSDIExteriorFailure.unprovedGuard, OSDIExteriorFailure.unprovedDomain,
                OSDIExteriorFailure.modelStatus {
            return .inconclusive(.missingExteriorLaw)
        }
    }

    /// Evaluates signed row totals on an entire half-space with other free axes unrestricted.
    private static func sum(_ base: Base, global: borrowing [R], charge: Bool,
        into result: inout [R], tick: (Int) throws -> Void) throws {
        try tick(result.count)
        for row in result.indices { result[row] = .zero }
        for term in base.terms {
            try tick(1)
            guard (term.plane == .charge) == charge else { continue }
            let value = Double(bitPattern: term.coefficientBits)
            result[term.row] = result[term.row] + R(value, value) * global[term.column]
        }
        if !charge {
            for source in base.unselected {
                try tick(1)
                guard case .dc(let dc) = source.waveform else { throw Failure.invalidBinding }
                result[source.branchRow] = result[source.branchRow] + R(-dc, -dc)
            }
        }
        for capture in base.captures {
            try tick(1)
            try capture.checkExterior(global: global, initializing: false, scope: .autonomousStorage, tick: tick) {
                kind, row, value in
                try tick(1)
                if (kind == 2) == charge { result[row] = result[row] + value }
            }
        }
    }
}
