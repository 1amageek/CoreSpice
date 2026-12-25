import CoreSpiceAnalysis
import CoreSpiceDevices
import CoreSpiceEvent

/// A sufficient conditional bound for the actual projected affine rows in reduced SI coordinates.
internal enum NativePrescribedVoltageAlgebraicRows {
    typealias A = NativePrescribedVoltageArithmetic
    typealias E = CompensatedEnclosure
    typealias V = CompensatedValue
    typealias T = NativePrescribedVoltageMassTriplet
    typealias Base = NativePrescribedVoltageValues.Payload
    typealias Status = NativePrescribedVoltageExteriorExclusion.Status

    /// The lower reduction separately admits its three workspace buffers and one lifted result.
    static func workspaceBytes(base: Base) throws -> (local: Int, lift: Int) {
        let k = base.plan.reducedCount, n = base.plan.axisCount
        let vectors = try A.multiply(k, MemoryLayout<Bool>.stride + 2 * MemoryLayout<E>.stride)
        let triplets = try A.multiply(base.terms.count, 2 * MemoryLayout<T>.stride)
        let headers = MemoryLayout<([Bool], [E], [E], [T], [T])>.stride +
            MemoryLayout<(PrescribedVoltageReduction.Plan, [E], [E], [E], any Sendable)>.stride +
            MemoryLayout<(PrescribedVoltageReduction.Plan, [E], any Sendable)>.stride
        return try (A.add(headers, A.add(vectors, triplets)), A.multiply(n, 4 * MemoryLayout<E>.stride))
    }

    static func check(structure: NativePrescribedVoltageInitialStructure, base: Base, dynamic: [E],
        lower: [V], upper: [V], cancellation: CancellationToken,
        tick: (Int) throws -> Void) throws -> (status: Status, radius: Double?) {
        let k = base.plan.reducedCount, zero = try E(center: .zero)
        try tick(try A.multiply(k, 3))
        var isDynamic = [Bool](repeating: false, count: k)
        var coordinates = [E](repeating: zero, count: k)
        var offsets = [E](repeating: zero, count: k)
        for slot in structure.dynamic.indices {
            try tick(1)
            let row = structure.dynamic[slot]
            let (lo, hi) = try A.bounds(dynamic[slot])
            guard A.ordered(lower[row], lo), A.ordered(hi, upper[row]) else {
                return (.inconclusive(.outsideTarget), nil)
            }
            isDynamic[row] = true
            coordinates[row] = dynamic[slot]
        }
        // With every algebraic coordinate zero the actual forest lift gives A_d d0 + E phi(U).
        // It includes floating source offsets, also on columns with a reduced alias.
        let workspace = try base.reduction.makeWorkspace(plan: base.plan, cancellation: cancellation)
        let lift = try base.reduction.lift(workspace: workspace, reducedCoordinates: coordinates,
            sourceValues: base.voltages, cancellation: cancellation)
        let empty = T(row: 0, column: 0, value: zero)
        try tick(try A.multiply(base.terms.count, 2))
        var entries = [T](repeating: empty, count: base.terms.count)
        var scratch = [T](repeating: empty, count: base.terms.count)
        var count = 0
        for term in base.terms {
            try tick(1)
            guard term.plane == .staticResidual,
                  let row = try base.plan.reducedCoordinate(at: term.row), !isDynamic[row] else { continue }
            let coefficient = try E(center: .init(high: Double(bitPattern: term.coefficientBits)))
            let offset = try coefficient.multiplied(by: lift.coordinate(at: term.column))
            offsets[row] = try offsets[row].adding(offset)
            if let column = try base.plan.reducedCoordinate(at: term.column), !isDynamic[column] {
                entries[count] = T(row: row, column: column, value: coefficient)
                count += 1
            }
        }
        for source in base.unselected {
            try tick(1)
            guard case .dc(let voltage) = source.waveform,
                  let row = try base.plan.reducedCoordinate(at: source.branchRow) else {
                throw NativePrescribedVoltageExteriorExclusionFailure.invalidBinding
            }
            offsets[row] = try offsets[row].subtracting(E(center: V(high: voltage)))
        }
        let nonzero = try T.canonicalize(&entries, scratch: &scratch, count: count, checkpoint: { try tick(1) })
        var index = 0, radius = 0.0
        for row in structure.algebraic {
            try tick(1)
            var diagonal = zero, offDiagonal = zero
            while index < nonzero && entries[index].row == row {
                try tick(1)
                let entry = entries[index]
                if entry.column == row { diagonal = entry.value }
                else {
                    let magnitude = entry.value.absoluteUpperBound
                    guard magnitude.isFinite else { throw NumericalStateError.arithmeticOverflow }
                    offDiagonal = try offDiagonal.adding(E(center: V(high: magnitude)))
                }
                index += 1
            }
            let magnitude = diagonal.center.high < 0 ? try diagonal.negated() : diagonal
            let margin = try magnitude.subtracting(offDiagonal)
            let marginLower = try A.bounds(margin).0.bounds.lower
            guard marginLower.isFinite else { throw NumericalStateError.arithmeticOverflow }
            guard marginLower > 0 else { return (.inconclusive(.unprovedMargin), nil) }
            // A positive quotient may round to zero. Its residual must still contribute to the bound.
            let quotient = try offsets[row].divided(by: E(center: V(high: marginLower)))
            let bound = quotient.absoluteUpperBound
            guard bound.isFinite else { throw NumericalStateError.arithmeticOverflow }
            radius = max(radius, bound)
        }
        let endpoint = try V(high: radius)
        for row in structure.algebraic {
            try tick(1)
            guard A.ordered(lower[row], endpoint.negated()), A.ordered(endpoint, upper[row]) else {
                return (.inconclusive(.outsideTarget), radius)
            }
        }
        return (.conditionallyExcluded, radius)
    }
}
