import CoreSpiceAnalysis
import CoreSpiceDevices
import CoreSpiceEvent
import CoreSpiceOSDI

/// Half-space cover of the complement of a finite reduced target at fixed dynamic parameters.
internal enum NativePrescribedVoltageExteriorCells {
    typealias R = OSDIExteriorRange
    typealias A = NativePrescribedVoltageArithmetic
    typealias E = CompensatedEnclosure
    typealias V = CompensatedValue
    typealias Status = NativePrescribedVoltageExteriorExclusion.Status
    typealias Failure = NativePrescribedVoltageExteriorExclusionFailure
    typealias Base = NativePrescribedVoltageValues.Payload

    static func workspaceBytes(_ base: Base, tick: (Int) throws -> Void) throws -> (local: Int, lift: Int) {
        let k = base.plan.reducedCount, n = base.plan.axisCount
        var bytes = try A.multiply(k, MemoryLayout<E>.stride + 2 * MemoryLayout<R>.stride + MemoryLayout<Bool>.stride)
        bytes = try A.add(bytes, A.multiply(n, MemoryLayout<R>.stride + MemoryLayout<Bool>.stride))
        bytes = try A.add(bytes, MemoryLayout<([E], [R], [R], [Bool], [R], [Bool])>.stride)
        var peak = 0
        for capture in base.captures {
            try tick(1)
            peak = max(peak, try capture.exteriorWorkspaceBytes())
        }
        return try (A.add(bytes, peak), A.multiply(n, 4 * MemoryLayout<E>.stride))
    }

    enum Scope { case conditional, algebraic, diagonal }

    static func check(structure: NativePrescribedVoltageInitialStructure, base: Base, dynamic: [E],
        lower: [V], upper: [V], scope: Scope, cancellation: CancellationToken, tick: (Int) throws -> Void) throws -> Status {
        let k = base.plan.reducedCount, n = base.plan.axisCount
        guard (scope == .diagonal || dynamic.count == structure.dynamic.count), base.captures.count == base.preparation.osdiPreparationRecords.count
            else { throw Failure.invalidBinding }
        try tick(try A.add(n, A.multiply(k, 4)))
        var domain = [R](repeating: .whole, count: k)
        var global = [R](repeating: .zero, count: n)
        var residual = [R](repeating: .zero, count: k)
        var constantCharge = [Bool](repeating: true, count: k)
        if scope != .conditional {
            if scope == .algebraic {
                guard n == k, base.sources.isEmpty, structure.dynamic.isEmpty, structure.algebraic.count == n
                    else { throw Failure.invalidBinding }
            } else {
                for law in base.laws {
                    try tick(1)
                    let fact = law.sourceFact
                    guard (fact.positiveRow == nil) != (fact.negativeRow == nil) else {
                        return .inconclusive(.missingExteriorLaw)
                    }
                }
                for term in base.terms {
                    try tick(1)
                    if term.plane != .charge { continue }
                    guard term.column == term.row, Double(bitPattern: term.coefficientBits) > 0,
                          let axis = try base.plan.reducedCoordinate(at: term.row),
                          try base.plan.rootRow(at: term.row) == term.row else {
                        return .inconclusive(.missingExteriorLaw)
                    }
                    constantCharge[axis] = false
                }
                for axis in structure.dynamic {
                    try tick(1)
                    if constantCharge[axis] { return .inconclusive(.missingExteriorLaw) }
                }
                for axis in structure.algebraic {
                    try tick(1)
                    guard constantCharge[axis] else { throw Failure.invalidBinding }
                }
            }
            for source in base.unselected {
                try tick(1)
                guard case .dc = source.waveform else { throw Failure.invalidBinding }
            }
            // The strong native plane was checked from exact constant coefficients.
            // Foreign Q must vanish globally, including at every root and across guards.
            for row in global.indices { try tick(1); global[row] = .whole }
            for capture in base.captures {
                try tick(1)
                try capture.checkExterior(global: global, initializing: false, scope: .autonomousAlgebraic,
                    tick: tick) { _, _, _ in try tick(1) }
            }
        }
        for slot in structure.dynamic.indices where scope != .diagonal {
            try tick(1)
            let row = structure.dynamic[slot]
            let (lo, hi) = try A.bounds(dynamic[slot])
            guard A.ordered(lower[row], lo), A.ordered(hi, upper[row]) else { return .inconclusive(.outsideTarget) }
            domain[row] = R(lo.bounds.lower, hi.bounds.upper)
        }
        // A selected branch current is reconstructed only after solving the projected rows.
        var selected = [Bool](repeating: false, count: n)
        for law in base.laws {
            try tick(1)
            let branch = law.sourceFact.branchRow
            guard selected.indices.contains(branch), !selected[branch] else { throw Failure.invalidBinding }
            selected[branch] = true
        }
        let zero = try E(center: .zero)
        let offsets = try base.reduction.lift(workspace: base.reduction.makeWorkspace(plan: base.plan, cancellation: cancellation),
            reducedCoordinates: [E](repeating: zero, count: k), sourceValues: base.voltages, cancellation: cancellation)
        let count = scope == .diagonal ? k : structure.algebraic.count
        for slot in 0..<count {
            let isDynamic = slot >= structure.algebraic.count
            let axis = isDynamic ? structure.dynamic[slot - structure.algebraic.count] : structure.algebraic[slot]
            for side in 0...1 {
                try tick(k)
                // Use a superset of each exterior face, including the shared boundary.
                domain[axis] = side == 0 ? R(-.infinity, lower[axis].bounds.upper) : R(upper[axis].bounds.lower, .infinity)
                for row in 0..<k {
                    residual[row] = .zero
                    constantCharge[row] = true
                }
                for row in 0..<n {
                    try tick(1)
                    if selected[row] { global[row] = .whole; continue }
                    let (lo, hi) = try A.bounds(offsets.coordinate(at: row))
                    let coordinate = try base.plan.reducedCoordinate(at: row)
                    global[row] = R(lo.bounds.lower, hi.bounds.upper) + (coordinate.map { domain[$0] } ?? .zero)
                }
                if scope == .diagonal {
                    // Replace any local phase information by the complete signed rail interval.
                    for index in base.laws.indices {
                        try tick(1)
                        let fact = base.laws[index].sourceFact, input = base.sources[index]
                        let range = R(min(input.zeroVoltage, input.oneVoltage), max(input.zeroVoltage, input.oneVoltage))
                        if let positive = fact.positiveRow { global[positive] = range }
                        else if let negative = fact.negativeRow { global[negative] = -range }
                        else { throw Failure.invalidBinding }
                    }
                }
                for term in base.terms {
                    try tick(1)
                    guard term.plane == .staticResidual, let row = try base.plan.reducedCoordinate(at: term.row) else { continue }
                    let coefficient = Double(bitPattern: term.coefficientBits)
                    residual[row] = residual[row] + R(coefficient, coefficient) * global[term.column]
                }
                for source in base.unselected {
                    try tick(1)
                    guard case .dc(let dc) = source.waveform,
                        let row = try base.plan.reducedCoordinate(at: source.branchRow) else { throw Failure.invalidBinding }
                    residual[row] = residual[row] + R(-dc, -dc)
                }
                for capture in base.captures {
                    try tick(1)
                    try capture.checkExterior(global: global,
                        initializing: base.originalDomain.lowerContext.mode == .transientInitialization, tick: tick) { kind, original, value in
                        try tick(1)
                        guard let row = try base.plan.reducedCoordinate(at: original) else { return }
                        if kind == 1 { residual[row] = residual[row] + value }
                        if kind == 2 && value != .zero { constantCharge[row] = false }
                    }
                }
                // With positive diagonal storage, a strict sign forces escape
                // in forward or backward time for every point strictly outside.
                var excluded = isDynamic && residual[axis].excludesZero
                for row in structure.algebraic {
                    try tick(1)
                    if constantCharge[row] && residual[row].excludesZero { excluded = true; break }
                }
                guard excluded else { return .inconclusive(.unprovedMargin) }
                domain[axis] = .whole
            }
        }
        return scope == .conditional ? .conditionallyExcluded : .uniformlyEnclosed
    }
}
