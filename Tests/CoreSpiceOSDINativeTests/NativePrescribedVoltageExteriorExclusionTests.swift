import CoreSpiceAnalysis
import CoreSpiceCompile
import CoreSpiceDevices
import CoreSpiceEvent
import CoreSpiceIR
import Testing
@testable import CoreSpice

@Suite("Source-bound initial exterior proofs", .timeLimit(.minutes(1)))
struct NativePrescribedVoltageExteriorExclusionTests {
    typealias E = CompensatedEnclosure
    typealias V = CompensatedValue
    typealias Proof = NativePrescribedVoltageExteriorExclusion
    typealias Failure = NativePrescribedVoltageExteriorExclusionFailure
    let cover = NativePrescribedVoltageInitialCoverTests()
    let flow = NativePrescribedVoltageFlowTests()
    let limits = NativePrescribedVoltageExteriorExclusionLimits(
        maximumAxes: 64, maximumRetainedBytes: 65_536, maximumWorkspaceBytes: 65_536)

    private func check(_ owner: borrowing PreparedNativeCircuit, _ structure: NativePrescribedVoltageInitialStructure,
        _ method: Proof.Method, radius: Double = 3, finite: NativePrescribedVoltageInitialCover? = nil) throws -> Proof {
        let count = structure.values.reducedCoordinateCount
        return try owner.checkPrescribedVoltageExteriorExclusion(structure: structure,
            reducedLower: Array(repeating: V(high: -radius), count: count),
            reducedUpper: Array(repeating: V(high: radius), count: count), method: method,
            finiteCover: finite, limits: limits, cancellation: .init())
    }

    @Test func actualSourcePreventsForgedZeroContribution() async throws {
        let owner = try flow.fixture()
        let domain = try cover.domain([0,-4,-4,-10], [2,4,4,10])
        let v = try await cover.values(owner, domain, [cover.source(left: 0, right: 0)],
            z: [flow.e(-0.5, 1.5), flow.e(0, 2)])
        let s = try await cover.plane(owner, v)
        let root = try await cover.certify(owner, v, initial: cover.scalar(0), middle: 0)
        let x = try root.image(at: 1)
        try #require(x.center.bounds.lower - x.radius > 0.25)
        let diagonal = Proof.Method.rowDominance(dynamicInitialCoordinates: [try cover.scalar(0)])
        let cells = Proof.Method.exteriorCells(dynamicInitialCoordinates: [try cover.scalar(0)])
        #expect(try check(owner, s, cells).status == .conditionallyExcluded)
        #expect(try check(owner, s, cells, radius: 0.25).status == .inconclusive(.unprovedMargin))
        for method in [diagonal, .affine(root)] {
            let narrow = try check(owner, s, method, radius: 0.25)
            #expect(narrow.status == .inconclusive(.outsideTarget))
            let wide = try check(owner, s, method)
            guard case .conditional(let witness) = wide.evidence else {
                Issue.record("Conditional proof was absent or promoted to a history proof")
                return
            }
            #expect(witness.proof.structure.values === s.values)
            #expect(try wide.reducedUpper(at: 0) == V(high: 3))
            #expect(try wide.reducedLower(at: 1) == V(high: -3))
        }
        let altered = try await cover.values(owner, domain, [cover.source(u: 0.25...0.5)],
            z: [flow.e(-0.5, 1.5), flow.e(0, 2)])
        let otherScope = try await cover.plane(owner, altered)
        do {
            _ = try check(owner, otherScope, .affine(root))
            Issue.record("A root for a different source scope was accepted")
        } catch Failure.invalidBinding {}
        let other = try flow.fixture()
        let otherValues = try await cover.values(other, domain, [cover.source(left: 0, right: 0)],
            z: [flow.e(-0.5, 1.5), flow.e(0, 2)])
        let otherPlane = try await cover.plane(other, otherValues)
        do {
            _ = try check(other, otherPlane, .affine(root))
            Issue.record("A foreign root was accepted")
        } catch Failure.wrongOwner {}
        try other.close()
        try owner.close()
    }

    @Test func changedSelectorsMalformedParametersAndOverflowCannotProduceEvidence() async throws {
        let owner = try flow.fixture()
        let v = try await cover.values(owner, cover.domain([0,-4,-4,-10], [2,4,4,10]),
            [cover.source(left: 0, right: 0)], z: [flow.e(-0.5, 1.5), flow.e(0, 2)])
        let s = try await cover.plane(owner, v)
        let root = try await cover.certify(owner, v, initial: cover.scalar(0), middle: 0)
        let changed = try await cover.plane(owner, v, b: [])
        do {
            _ = try check(owner, changed, .affine(root))
            Issue.record("The root's equation selector was replaced")
        } catch Failure.invalidBinding {}
        do {
            _ = try check(owner, s, .rowDominance(dynamicInitialCoordinates: []))
            Issue.record("A missing dynamic coordinate was accepted")
        } catch Failure.invalidInput {}
        let extreme = try E(center: V(high: .greatestFiniteMagnitude), radius: .greatestFiniteMagnitude)
        do {
            _ = try check(owner, s, .rowDominance(dynamicInitialCoordinates: [extreme]))
            Issue.record("An unrepresentable interval produced a proof result")
        } catch Failure.numerical(.arithmeticOverflow) {}
        try owner.close()
    }

    @Test func anArbitraryConditionalRCStateIsNotAnEntireResponse() async throws {
        let owner = try flow.fixture()
        let v = try await cover.values(owner, cover.domain([0,-4,-4,-10], [2,4,4,10]),
            [cover.source(left: 0, right: 0)], z: [flow.e(3.25,3.75), flow.e(0,2)])
        let s = try await cover.plane(owner, v)
        let initial = try cover.scalar(3.5)
        let root = try await cover.certify(owner, v, initial: initial, middle: 3.5)
        let d = try root.image(at: 0)
        try #require(d.center.bounds.lower - d.radius > 3)
        for method in [Proof.Method.affine(root), .rowDominance(dynamicInitialCoordinates: [initial])] {
            let result = try check(owner, s, method)
            #expect(result.status == .inconclusive(.outsideTarget))
        }
        let history = try check(owner, s, .boundedHistory)
        #expect(history.status == .uniformlyEnclosed)
        let phaseOnly = try check(owner, s, .boundedHistory, radius: 1.1)
        #expect(phaseOnly.status == .inconclusive(.outsideTarget))
        try owner.close()
    }

    @Test func isolatedCapacitor() async throws {
        let owner = try flow.fixture(isolated: true)
        let domain = try cover.domain([0,-4,-4,-10],[2,4,4,10])
        let src = cover.source(left: 0, right: 0)
        let v = try await cover.values(owner, domain, [src], z: [flow.e(3.4,3.6),flow.e(0.8,1.2)])
        let s = try await cover.plane(owner, v)
        let root = try await owner.certifyPrescribedVoltageInitialRoot(values: v, algebraicRows: [1],
            dynamicInitialCoordinates: [cover.scalar(3.5)], center: [.init(high: 3.5), .init(high: 1)],
            inverse: .init(dimension: 2, rowPointers: [0,1,2], columnIndices: [0,1]), inverseValues: [1,4],
            capture: nil, range: nil, limits: cover.chartLimits(), cancellation: .init())
        let d = try root.image(at: 0)
        let x = try root.image(at: 1)
        flow.contains(x, 1)
        try #require(d.center.bounds.lower - d.radius > 3)
        let prop = try SparseStructure(dimension: 2, rowPointers: [0,1,2], columnIndices: [0,1])
        let center = try [V(high: 3.5), V(high: 1)]
        let request = try NativePrescribedVoltageFlowRequest(originalLower: domain.lower, originalUpper: domain.upper,
            startTime: V(high: 0.25), duration: V(high: 0.125), sources: [flow.source()],
            algebraicRows: [1], dynamicInitialCoordinates: [cover.scalar(3.5)],
            initial: .init(coordinates: [flow.e(3.4,3.6),flow.e(0.8,1.2)], center: center, inverse: prop, inverseValues: [1,4]),
            chargeBox: [flow.e(6.5,7.5)],
            window: .init(coordinates: [flow.e(3.1,3.9),flow.e(0.5,1.5)], center: center, inverse: prop, inverseValues: [0.5,4]))
        let slab = try await flow.flow(owner, request)
        let q = try slab.endpointCharge(at: 0)
        let dq = try slab.chargeRateAlmostEverywhere(at: 0)
        flow.contains(q, 7)
        flow.contains(dq, 0)
        try #require(q.center.bounds.lower - q.radius > 6)
        let point = try await cover.values(owner, domain, [src], z: [cover.scalar(3.5),cover.scalar(1)])
        let rates = try [cover.scalar(0),cover.scalar(0)]
        let rec = try await owner.reconstructPrescribedVoltageCurrents(values: point, leftReducedRates: rates,
            rightReducedRates: rates, range: nil, limits: .init(maximumRetainedBytes: 131072,
            maximumWorkspaceBytes: 1048576, precisionBits: 192), cancellation: .init())
        for side in [NativePrescribedVoltageReconstruction.Side.left, .right] {
            for row in 0..<rec.dimension { flow.contains(try rec.originalResidual(at: row, side: side), 0) }
        }
        let conditional = try check(owner, s, .affine(root))
        #expect(conditional.status == .inconclusive(.outsideTarget))
        for radius in [3.0, 1e30] {
            let history = try check(owner, s, .boundedHistory, radius: radius)
            guard case .noncompact(let witness) = history.evidence else {
                Issue.record("An isolated capacitor has no uniform initial bound")
                return
            }
            #expect(witness.proof.finiteCover == nil)
        }
        try owner.close()
    }

    @Test func regularAlgebraicNetworkWithoutStrictRowDominance() async throws {
        let p = Node(id: 1), x = Node(id: 2), y = Node(id: 3)
        let owner = try cover.prepare([cover.voltage(positive: p, negative: .ground),
            .init(name: "R1", typeName: "resistor", nodes: [x, y], parameters: ["r": .real(2)]),
            .init(name: "R2", typeName: "resistor", nodes: [y, p], parameters: ["r": .real(4)])],
            nodes: [.ground,p,x,y])
        let v = try await cover.values(owner, cover.domain([0,-4,-4,-10],[2,4,4,10]),
            [cover.source(left: 0,right: 0)], z: [flow.e(0.5,1.5),flow.e(0.5,1.5)])
        let r = try await owner.certifyPrescribedVoltageInitialRoot(values: v, algebraicRows: [0,1],
            dynamicInitialCoordinates: [], center: [.init(high: 1), .init(high: 1)],
            inverse: .init(dimension: 2, rowPointers: [0,2,4], columnIndices: [0,1,0,1]), inverseValues: [6,4,4,4],
            capture: nil, range: nil, limits: cover.chartLimits(), cancellation: .init())
        #expect(r.normUpperBound < 1)
        flow.contains(try r.image(at: 0), 1)
        flow.contains(try r.image(at: 1), 1)
        let structure = try await cover.plane(owner, v, b: [0,1])
        let diagonal = try check(owner, structure, .rowDominance(dynamicInitialCoordinates: []))
        #expect(diagonal.status == .inconclusive(.unprovedMargin))
        let affine = try check(owner, structure, .affine(r))
        #expect(affine.status == .conditionallyExcluded)
        let missesCheckedFaces = try check(owner, structure, .affine(r), radius: 1.25)
        #expect(missesCheckedFaces.status == .inconclusive(.outsideTarget))
        try owner.close()
    }

    @Test func subnormalDivision() async throws {
        let p = Node(id: 1), x = Node(id: 2)
        let owner = try cover.prepare([cover.voltage(positive: p, negative: .ground),
            .init(name: "Rx", typeName: "resistor", nodes: [x, p], parameters: ["r": .real(1)]),
            .init(name: "Rg", typeName: "resistor", nodes: [x, .ground], parameters: ["r": .real(0.25)])],
            nodes: [.ground, p, x])
        let u = Double.leastNonzeroMagnitude
        let source = NativePrescribedVoltageSource(deviceIndex: 0, zeroVoltage: u, oneVoltage: u, timeOrigin: 0, timeScale: 1, normalized: 0...0, leftSlope: 0...0, rightSlope: 0...0)
        let v = try await cover.values(owner, cover.domain([-1, -1, -10], [1, 1, 10]), [source], z: [E(center: .zero, radius: 0.5)])
        let s = try await cover.plane(owner, v, b: [0])
        let method = Proof.Method.rowDominance(dynamicInitialCoordinates: [])
        let result = try check(owner, s, method, radius: 0)
        #expect(result.status == .inconclusive(.outsideTarget))
        let upper = try #require(result.radiusUpperBound)
        #expect(upper > 0)
        #expect(u / 5 == 0)
        let enclosing = try check(owner, s, method, radius: upper)
        #expect(enclosing.status == .conditionallyExcluded)
        try owner.close()
    }

    @Test func nonlinearOSDIRefusesExteriorProof() async throws {
        let source = NativePrescribedVoltageInitialCoverOSDITests()
        let inputs = try NativeGlobalChargeOSDIFixture()
        let polynomial = try NativePrescribedVoltageInitialCoverOSDITests.Polynomial()
        let resources = NativePrescribedVoltageInitialCoverTests.Resources()
        do {
            let owner = try await source.prepare(inputs, polynomial, resources: resources)
            let values = try await source.values(owner, inputs, d: -3...3, z: -2.25...2.25)
            let structure = try await owner.preparePrescribedVoltageInitialStructure(values: values, algebraicRows: [0],
                capture: inputs.capture, limits: source.helpers.chartLimits(), cancellation: .init())
            let root = try await source.root(owner, inputs, negative: false)
            let local = try root.initialPayload(record: owner.record)
            let localPlane = try await owner.preparePrescribedVoltageInitialStructure(values: local.values,
                algebraicRows: [0], capture: inputs.capture, limits: source.helpers.chartLimits(), cancellation: .init())
            let localOnly = try check(owner, localPlane, .affine(root))
            #expect(localOnly.status == .inconclusive(.missingExteriorLaw))
            for method in [Proof.Method.boundedHistory, .rowDominance(dynamicInitialCoordinates: [])] {
                let result = try check(owner, structure, method)
                #expect(result.status == .inconclusive(.missingExteriorLaw))
            }
            try owner.close()
        }
        #expect(resources.live == 0 && resources.temporary == 0)
        try polynomial.close()
        try await inputs.close()
    }

    @Test func singularAndUnforcedRowsHaveDistinctOutcomes() async throws {
        let p = Node(id: 1), x = Node(id: 2), y = Node(id: 3)
        for grounded in [false, true] {
            let owner = try cover.prepare([cover.voltage(positive: p, negative: .ground),
                .init(name: "Rx", typeName: "resistor", nodes: [x, grounded ? .ground : y],
                    parameters: ["r": .real(2)])], nodes: grounded ? [.ground,p,x] : [.ground,p,x,y])
            let z = try Array(repeating: cover.scalar(0), count: grounded ? 1 : 2)
            let domain = try cover.domain(grounded ? [0,-4,-10] : [0,-4,-4,-10], grounded ? [2,4,10] : [2,4,4,10])
            let values = try await cover.values(owner, domain, [cover.source()], z: z)
            let s = try await cover.plane(owner, values, b: Array(z.indices))
            let result = try check(owner, s, .rowDominance(dynamicInitialCoordinates: []), radius: 0)
            #expect(result.status == (grounded ? .conditionallyExcluded : .inconclusive(.unprovedMargin)))
            if grounded { #expect(result.radiusUpperBound == 0) }
            try owner.close()
        }
    }

    @Test func dynamicCouplingAndFloatingSourceOffsetsCannotBeDropped() async throws {
        let p = Node(id: 1), d = Node(id: 2), x = Node(id: 3)
        let owner = try cover.prepare([cover.voltage(positive: p, negative: .ground),
            .init(name: "C", typeName: "capacitor", nodes: [d, .ground], parameters: ["c": .real(1)]),
            .init(name: "R", typeName: "resistor", nodes: [d, x], parameters: ["r": .real(4)])],
            nodes: [.ground, p, d, x])
        let v = try await cover.values(owner, cover.originalDomain(), [cover.source()],
            z: [cover.scalar(0), cover.scalar(0)])
        let s = try await cover.plane(owner, v)
        let result = try owner.checkPrescribedVoltageExteriorExclusion(structure: s,
            reducedLower: [V(high: -3), V(high: -1)], reducedUpper: [V(high: 3), V(high: 1)],
            method: .rowDominance(dynamicInitialCoordinates: [flow.e(1,2)]), limits: limits, cancellation: .init())
        #expect(result.status == .inconclusive(.outsideTarget))
        #expect(try #require(result.radiusUpperBound) >= 2)
        try owner.close()

        // The source enforces p-d=1. Equal shunts imply p=1/2 and d=-1/2 in either forest gauge.
        let floating = try cover.prepare([cover.voltage(positive: p, negative: d),
            .init(name: "R1", typeName: "resistor", nodes: [p, .ground], parameters: ["r": .real(1)]),
            .init(name: "R2", typeName: "resistor", nodes: [d, .ground], parameters: ["r": .real(1)])],
            nodes: [.ground, p, d])
        let values = try await cover.values(floating, cover.domain([-4,-4,-10], [4,4,10]),
            [cover.source()], z: [cover.scalar(0)])
        let plane = try await cover.plane(floating, values, b: [0])
        let alias = try check(floating, plane, .rowDominance(dynamicInitialCoordinates: []), radius: 0.25)
        #expect(alias.status == .inconclusive(.outsideTarget))
        let bound = try #require(alias.radiusUpperBound)
        #expect(bound >= 0.5 && bound < 0.51)
        try floating.close()
    }

    @Test func finiteCoverJoinRequiresExactDomainAndNoUnresolvedLeaf() async throws {
        let owner = try flow.fixture()
        let v = try await cover.values(owner, cover.domain([-1,-8,-8,-20], [3,8,8,20]),
            [cover.source(u: 0...1)], z: [flow.e(-5,5), flow.e(-5,5)])
        let s = try await cover.plane(owner, v)
        let root = try await cover.certify(owner, v, initial: flow.e(-4,4), middle: 0)
        let complete = try cover.check(owner, s, lower: [-3,-3], upper: [3,3], u: [0...1], nodes: [.included(root)])
        let joined = try check(owner, s, .boundedHistory, finite: complete)
        #expect(joined.status == .uniformlyEnclosed)
        guard case .uniform(let witness) = joined.evidence else {
            Issue.record("Missing uniform containment evidence")
            return
        }
        #expect(witness.proof.finiteCover === complete)
        let pending = try cover.check(owner, s, lower: [-3,-3], upper: [3,3], u: [0...1], nodes: [.unresolved])
        do {
            _ = try check(owner, s, .boundedHistory, finite: pending)
            Issue.record("Unresolved leaf admitted")
        } catch Failure.invalidBinding {}
        do {
            _ = try check(owner, s, .boundedHistory, radius: 4, finite: complete)
            Issue.record("Different finite target admitted")
        } catch Failure.invalidBinding {}
        try owner.close()
    }
}
