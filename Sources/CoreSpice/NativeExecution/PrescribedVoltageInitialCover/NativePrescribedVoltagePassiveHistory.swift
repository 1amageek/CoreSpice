import CoreSpiceAnalysis
import CoreSpiceDevices
import CoreSpiceIR

/// Checks the positive-network hypotheses of the bounded entire response theorem.
internal enum NativePrescribedVoltagePassiveHistory {
    typealias A = NativePrescribedVoltageArithmetic
    typealias V = CompensatedValue
    typealias Status = NativePrescribedVoltageExteriorExclusion.Status
    typealias Failure = NativePrescribedVoltageExteriorExclusionFailure

    /// Accounts for all graph arrays before the caller admits their storage.
    static func workspaceBytes(axisCount: Int) throws -> Int {
        let vertices = try A.add(axisCount, 1)
        let integerBytes = try A.multiply(A.add(A.multiply(vertices, 2), axisCount), MemoryLayout<Int>.stride)
        let flagBytes = try A.multiply(A.multiply(vertices, 6), MemoryLayout<Bool>.stride)
        let valueBytes = try A.multiply(A.multiply(vertices, 4), MemoryLayout<V>.stride)
        let headers = try A.add(A.multiply(3, MemoryLayout<[Int]>.stride),
            A.add(A.multiply(6, MemoryLayout<[Bool]>.stride), A.multiply(4, MemoryLayout<[V]>.stride)))
        return try A.add(headers, A.add(integerBytes, A.add(flagBytes, valueBytes)))
    }

    /// Uses the actual concrete producers, without sampling trajectories or restricting initial charge.
    static func check(devices: [any BoundDevice], structure: NativePrescribedVoltageInitialStructure,
        base: NativePrescribedVoltageValues.Payload, lower: [V], upper: [V],
        tick: (Int) throws -> Void) throws -> Status {
        let n = base.plan.axisCount, k = base.plan.reducedCount
        let vertices = try A.add(n, 1)
        guard lower.count == k, upper.count == k, base.laws.count == base.sources.count else {
            throw Failure.invalidBinding
        }
        let unsupported = Status.inconclusive(.unsupportedPassiveTopology)
        guard base.captures.isEmpty, base.unselected.isEmpty else { return unsupported }
        try tick(try A.multiply(vertices, 13))
        var parent = [Int](repeating: 0, count: vertices)
        var size = [Int](repeating: 1, count: vertices)
        var reduced = [Int](repeating: -1, count: n)
        var dynamic = [Bool](repeating: false, count: vertices)
        var selectedBranch = [Bool](repeating: false, count: vertices)
        for coordinate in structure.dynamic { try tick(1); dynamic[coordinate] = true }
        var voltage = [Bool](repeating: false, count: vertices)
        var capacitor = [Bool](repeating: false, count: vertices)
        var boundary = [Bool](repeating: false, count: vertices)
        var anchored = [Bool](repeating: false, count: vertices)
        var boundaryLower = [V](repeating: .zero, count: vertices)
        var boundaryUpper = [V](repeating: .zero, count: vertices)
        var componentLower = [V](repeating: .zero, count: vertices)
        var componentUpper = [V](repeating: .zero, count: vertices)
        for row in 0..<vertices { try tick(1); parent[row] = row }
        voltage[n] = true; boundary[n] = true

        func root(_ row: Int) throws -> Int {
            var result = row
            while parent[result] != result { try tick(1); result = parent[result] }
            return result
        }
        func join(_ a: Int, _ b: Int) throws {
            var first = try root(a), second = try root(b)
            if first == second { return }
            if size[first] < size[second] { swap(&first, &second) }
            parent[second] = first
            size[first] = try A.add(size[first], size[second])
        }
        let map = base.preparation.plan.topology.variableMap
        for (variable, row) in map {
            try tick(1)
            guard (0..<n).contains(row) else { throw Failure.invalidBinding }
            if case .nodeVoltage = variable {
                guard try base.plan.nature(at: row) == .electricalPotential else { return unsupported }
                voltage[row] = true
            }
        }

        // Every admitted source fixes one actual node against ground. Its complete
        // [0,1] law applies even when the retained finite query uses a narrower phase.
        for index in base.laws.indices {
            try tick(1)
            let law = base.laws[index], fact = law.sourceFact
            let deviceIndex = base.sources[index].deviceIndex
            guard devices.indices.contains(deviceIndex), let actual = devices[deviceIndex] as? BoundVoltageSource else {
                throw Failure.invalidBinding
            }
            let actualFact = try actual.independentVoltageSourceFact()
            try actualFact.validateJoin(variableMap: map)
            guard actualFact.branchRow == fact.branchRow, actualFact.positiveRow == fact.positiveRow,
                  actualFact.negativeRow == fact.negativeRow else { throw Failure.invalidBinding }
            let row: Int, sign: Int
            if let positive = fact.positiveRow, fact.negativeRow == nil { row = positive; sign = 1 }
            else if let negative = fact.negativeRow, fact.positiveRow == nil { row = negative; sign = -1 }
            else { return unsupported }
            guard voltage[row], !boundary[row], try base.plan.reducedCoordinate(at: row) == nil,
                  try base.plan.sourceEdge(at: row) == index,
                  try base.plan.sourceSign(at: row) == sign else { return unsupported }
            // Assembly creates this retained law from these exact binary64
            // endpoints. Affinity gives its complete image without point rounding.
            let zero = try V(high: base.sources[index].zeroVoltage)
            let one = try V(high: base.sources[index].oneVoltage)
            let zeroVoltage = sign > 0 ? zero : zero.negated()
            let oneVoltage = sign > 0 ? one : one.negated()
            boundaryLower[row] = A.ordered(zeroVoltage, oneVoltage) ? zeroVoltage : oneVoltage
            boundaryUpper[row] = A.ordered(zeroVoltage, oneVoltage) ? oneVoltage : zeroVoltage
            boundary[row] = true
            selectedBranch[fact.branchRow] = true
        }

        for row in 0..<n {
            try tick(1)
            if let coordinate = try base.plan.reducedCoordinate(at: row) {
                // With only grounded selected sources, every reduced axis is one
                // unchanged free voltage. Retained currents or affine groups refuse.
                guard voltage[row], !boundary[row], try base.plan.rootRow(at: row) == row,
                      try base.plan.sourceEdge(at: row) == nil else { return unsupported }
                reduced[row] = coordinate
            } else if voltage[row], !boundary[row] { return unsupported }
            else if !voltage[row], !selectedBranch[row] { return unsupported }
        }

        for device in devices {
            try tick(1)
            if let resistor = device as? BoundResistor {
                // Read the temperature-adjusted, multiplier-adjusted conductance
                // from its actual producer, rather than instance parameter guesses.
                var first = -1, second = -1, diagonals = 0, terms = 0
                var conductance = 0.0, valid = true
                try resistor.visitContinuousEquationLinearLaw(checkpoint: { try tick(1) }) { term in
                    try tick(1)
                    try term.validateJoin(variableMap: map, device: device.instance.name)
                    let value = Double(bitPattern: term.coefficientBits)
                    guard term.plane == .staticResidual, voltage[term.row], voltage[term.column],
                          value.isFinite else { valid = false; return }
                    terms += 1
                    if term.row == term.column {
                        guard value > 0, diagonals < 2 else { valid = false; return }
                        if diagonals == 0 { first = term.row; conductance = value }
                        else { second = term.row; if value != conductance { valid = false } }
                        diagonals += 1
                    } else if value >= 0 { valid = false }
                }
                guard valid, diagonals == 1 || diagonals == 2,
                      terms == (diagonals == 1 ? 1 : 4) else { return unsupported }
                if diagonals == 1 { second = n }
                guard first != second else { return unsupported }
                // Verify each signed incidence, including both off-diagonal terms.
                try resistor.visitContinuousEquationLinearLaw(checkpoint: { try tick(1) }) { term in
                    try tick(1)
                    let value = Double(bitPattern: term.coefficientBits)
                    let expected = term.row == term.column ? conductance : -conductance
                    guard (term.row == first || term.row == second),
                          (term.column == first || term.column == second), value == expected else {
                        valid = false; return
                    }
                }
                guard valid else { return unsupported }
                try join(first, second)
            } else if let cap = device as? BoundCapacitor {
                guard (cap.positiveNode == .ground) != (cap.negativeNode == .ground) else { return unsupported }
                var count = 0, valid = true
                try cap.visitContinuousEquationLinearLaw(checkpoint: { try tick(1) }) { term in
                    try tick(1)
                    try term.validateJoin(variableMap: map, device: device.instance.name)
                    let value = Double(bitPattern: term.coefficientBits)
                    guard term.plane == .charge, term.row == term.column, voltage[term.row],
                          reduced[term.row] >= 0, value.isFinite, value > 0 else { valid = false; return }
                    count += 1; capacitor[term.row] = true
                }
                guard valid, count == 1 else { return unsupported }
            } else if !(device is BoundVoltageSource) {
                return unsupported
            }
            // Values rejects duplicate selections and retains every unselected voltage source.
            // The empty unselected inventory above makes the checked source table exhaustive.
        }

        // Every grounded selected component has one fixed voltage node. Each remaining
        // coordinate identifies exactly one free voltage, so the mask is a bijective check.
        for row in 0..<n {
            try tick(1)
            if reduced[row] >= 0, capacitor[row] != dynamic[reduced[row]] { return unsupported }
        }

        for row in 0..<vertices {
            try tick(1)
            guard boundary[row] else { continue }
            let component = try root(row)
            if !anchored[component] {
                componentLower[component] = boundaryLower[row]
                componentUpper[component] = boundaryUpper[row]
                anchored[component] = true
            } else {
                if A.ordered(boundaryLower[row], componentLower[component]) {
                    componentLower[component] = boundaryLower[row]
                }
                if A.ordered(componentUpper[component], boundaryUpper[row]) {
                    componentUpper[component] = boundaryUpper[row]
                }
            }
        }
        // Check noncompactness before the requested finite target: any unanchored
        // component admits every constant common voltage K, with zero resistor drops.
        for row in 0..<n {
            try tick(1)
            guard reduced[row] >= 0 else { continue }
            if !anchored[try root(row)] { return .provenNoncompact }
        }
        for row in 0..<n {
            try tick(1)
            guard reduced[row] >= 0 else { continue }
            let component = try root(row), coordinate = reduced[row]
            guard A.ordered(lower[coordinate], componentLower[component]),
                  A.ordered(componentUpper[component], upper[coordinate]) else {
                return .inconclusive(.outsideTarget)
            }
        }
        try tick(0)
        return .uniformlyEnclosed
    }
}
