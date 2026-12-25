import CoreSpiceDevices
import CoreSpiceEvent
import CoreSpiceIR
import Testing
@testable import CoreSpice

@Suite("Checked passive entire-history hypotheses", .timeLimit(.minutes(1)))
struct NativePrescribedVoltagePassiveHistoryTests {
    typealias Fixture = NativePrescribedVoltageInitialCoverTests
    typealias E = CompensatedEnclosure
    typealias Status = NativePrescribedVoltageExteriorExclusion.Status

    func resistor(_ name: String, _ positive: Node, _ negative: Node) -> Instance {
        .init(name: name, typeName: "resistor", nodes: [positive, negative], parameters: ["r": .real(2)])
    }

    func capacitor(_ name: String, _ positive: Node, _ negative: Node = .ground) -> Instance {
        .init(name: name, typeName: "capacitor", nodes: [positive, negative], parameters: ["c": .real(2)])
    }

    func source(_ index: Int = 0, zero: Double = 0, one: Double = 2) -> NativePrescribedVoltageSource {
        .init(deviceIndex: index, zeroVoltage: zero, oneVoltage: one, timeOrigin: 0, timeScale: 2,
            normalized: 0.5...0.5, leftSlope: 0...0, rightSlope: 0...0)
    }

    func structure(_ owner: borrowing PreparedNativeCircuit, dimension: Int, reducedCount: Int,
        algebraic: [Int], sources: [NativePrescribedVoltageSource] = []) async throws
        -> NativePrescribedVoltageInitialStructure {
        let fixture = Fixture()
        let d = try fixture.domain([Double](repeating: -32, count: dimension),
            [Double](repeating: 32, count: dimension))
        let box = try E(center: .zero, radius: 20)
        let values = try await fixture.values(owner, d, sources,
            z: [E](repeating: box, count: reducedCount))
        return try await fixture.plane(owner, values, b: algebraic)
    }

    func check(_ owner: borrowing PreparedNativeCircuit, _ structure: NativePrescribedVoltageInitialStructure,
        lower: [Double], upper: [Double],
        method: NativePrescribedVoltageExteriorExclusion.Method = .boundedHistory) throws -> Status {
        try owner.checkPrescribedVoltageExteriorExclusion(structure: structure,
            reducedLower: lower.map { try .init(high: $0) },
            reducedUpper: upper.map { try .init(high: $0) }, method: method,
            limits: .init(maximumAxes: 64, maximumRetainedBytes: 1_048_576, maximumWorkspaceBytes: 1_048_576),
            cancellation: .init()).status
    }

    @Test("A non-dominant chain includes capacitive and harmonic voltages over the full source class")
    func resistorChain() async throws {
        let p = Node(id: 1), d = Node(id: 2), x = Node(id: 3), y = Node(id: 4)
        let fixture = Fixture()
        let owner = try fixture.prepare([
            fixture.voltage(positive: p, negative: .ground), capacitor("C1", d),
            resistor("R1", p, x), resistor("R2", x, d), resistor("R3", d, y)
        ], nodes: [.ground, p, d, x, y])
        let s = try await structure(owner, dimension: 5, reducedCount: 3, algebraic: [1, 2], sources: [source()])
        #expect(try check(owner, s, lower: [0, 0, 0], upper: [2, 2, 2]) == .uniformlyEnclosed)
        #expect(try check(owner, s, lower: [0.5, 0.5, 0.5], upper: [1.5, 1.5, 1.5]) == .inconclusive(.outsideTarget))
        try owner.close()
    }

    @Test("An unanchored capacitive resistor island admits arbitrary constant common voltage")
    func floatingResistorIsland() async throws {
        let p = Node(id: 1), a = Node(id: 2), b = Node(id: 3), x = Node(id: 4)
        let fixture = Fixture()
        let owner = try fixture.prepare([
            fixture.voltage(positive: p, negative: .ground), resistor("Ra", p, x),
            resistor("Rf", a, b), capacitor("Ca", a), capacitor("Cb", b)
        ], nodes: [.ground, p, a, b, x])
        let s = try await structure(owner, dimension: 5, reducedCount: 3, algebraic: [2], sources: [source()])
        #expect(try check(owner, s, lower: [-10, -10, -10], upper: [10, 10, 10]) == .provenNoncompact)
        try owner.close()
    }

    @Test("Ground on the positive source terminal reverses both full-history voltage rails")
    func oppositeSourcePolarity() async throws {
        let p = Node(id: 1), d = Node(id: 2)
        let fixture = Fixture()
        let owner = try fixture.prepare([
            fixture.voltage(positive: .ground, negative: p), resistor("R1", p, d), capacitor("C1", d)
        ], nodes: [.ground, p, d])
        let s = try await structure(owner, dimension: 3, reducedCount: 1, algebraic: [], sources: [source()])
        #expect(try check(owner, s, lower: [-2], upper: [0]) == .uniformlyEnclosed)
        #expect(try check(owner, s, lower: [-3], upper: [1], method: .diagonalHistory) == .uniformlyEnclosed)
        // The retained query is a singleton at -1. The original rails span [-2,0].
        #expect(try check(owner, s, lower: [-1.25], upper: [-0.75], method: .diagonalHistory) == .inconclusive(.unprovedMargin))
        #expect(try check(owner, s, lower: [0], upper: [2]) == .inconclusive(.outsideTarget))
        try owner.close()
    }

    @Test("Disconnected anchored components retain their own exact rails without an invented ground edge")
    func separateBoundaryComponents() async throws {
        let p = Node(id: 1), q = Node(id: 2), x = Node(id: 3), y = Node(id: 4)
        let first = Branch(id: 0), second = Branch(id: 1)
        let fixture = Fixture()
        let owner = try fixture.prepare([
            fixture.voltage("V1", positive: p, negative: .ground, branch: first),
            fixture.voltage("V2", positive: q, negative: .ground, branch: second),
            resistor("R1", p, x), resistor("R2", q, y), capacitor("C1", x), capacitor("C2", y)
        ], nodes: [.ground, p, q, x, y], branches: [first, second])
        let s = try await structure(owner, dimension: 6, reducedCount: 2, algebraic: [],
            sources: [source(0, zero: 10, one: 12), source(1, zero: -2, one: -4)])
        #expect(try check(owner, s, lower: [10, -4], upper: [12, -2]) == .uniformlyEnclosed)
        try owner.close()
    }

    @Test("A retained unselected DC source current is outside the passive voltage theorem")
    func unselectedDCSource() async throws {
        let p = Node(id: 1), d = Node(id: 2)
        let first = Branch(id: 0), second = Branch(id: 1)
        let fixture = Fixture()
        let owner = try fixture.prepare([
            fixture.voltage("V1", positive: p, negative: .ground, branch: first),
            fixture.voltage("V2", positive: d, negative: .ground, branch: second),
            resistor("R1", p, d), capacitor("C1", d)
        ], nodes: [.ground, p, d], branches: [first, second])
        let s = try await structure(owner, dimension: 4, reducedCount: 2, algebraic: [1], sources: [source()])
        #expect(try check(owner, s, lower: [-10, -10], upper: [10, 10]) == .inconclusive(.unsupportedPassiveTopology))
        try owner.close()
    }

    @Test("A differential capacitor does not masquerade as a positive grounded diagonal")
    func differentialCapacitor() async throws {
        let p = Node(id: 1), a = Node(id: 2), b = Node(id: 3)
        let fixture = Fixture()
        let owner = try fixture.prepare([
            fixture.voltage(positive: p, negative: .ground), resistor("R1", p, a),
            resistor("R2", p, b), capacitor("C1", a, b)
        ], nodes: [.ground, p, a, b])
        let s = try await structure(owner, dimension: 4, reducedCount: 2, algebraic: [], sources: [source()])
        #expect(try check(owner, s, lower: [0, 0], upper: [2, 2]) == .inconclusive(.unsupportedPassiveTopology))
        #expect(try check(owner, s, lower: [-6,-6], upper: [8,8], method: .coupledHistory) == .uniformlyEnclosed)
        #expect(try check(owner, s, lower: [-5,-6], upper: [8,8], method: .coupledHistory) == .inconclusive(.outsideTarget))
        try owner.close()
    }

    @Test("A bare ideal short retains its owned current and requires separate history evidence")
    func idealShort() async throws {
        let p = Node(id: 1), d = Node(id: 2)
        let supply = Branch(id: 0), short = Branch(id: 1)
        let fixture = Fixture()
        let owner = try fixture.prepare([
            fixture.voltage(positive: p, negative: .ground, branch: supply),
            .init(name: "R0", typeName: "resistor", nodes: [p, d], parameters: ["r": .real(0)], ownedBranches: [short]),
            capacitor("C1", d)
        ], nodes: [.ground, p, d], branches: [supply, short])
        let s = try await structure(owner, dimension: 4, reducedCount: 2, algebraic: [1], sources: [source()])
        #expect(try check(owner, s, lower: [-10, -10], upper: [10, 10]) == .inconclusive(.unsupportedPassiveTopology))
        try owner.close()
    }

    @Test("L must equal exactly the positive grounded capacitor coordinates")
    func extraZeroChargeSelectorRefuses() async throws {
        let p = Node(id: 1), d = Node(id: 2), x = Node(id: 3)
        let fixture = Fixture()
        let owner = try fixture.prepare([
            fixture.voltage(positive: p, negative: .ground), resistor("R1", p, d),
            resistor("R2", p, x), capacitor("C1", d)
        ], nodes: [.ground, p, d, x])
        // L also contains the zero-charge x coordinate because B is empty.
        let s = try await structure(owner, dimension: 4, reducedCount: 2, algebraic: [], sources: [source()])
        #expect(try check(owner, s, lower: [0, 0], upper: [2, 2]) == .inconclusive(.unsupportedPassiveTopology))
        try owner.close()
    }

    @Test("A source-free anchored RC network has only the zero bounded entire voltage")
    func sourceFreeAnchoredNetwork() async throws {
        let d = Node(id: 1), x = Node(id: 2)
        let fixture = Fixture()
        let owner = try fixture.prepare([
            resistor("R1", d, x), resistor("R2", x, .ground), capacitor("C1", d)
        ], nodes: [.ground, d, x], branches: [])
        let s = try await structure(owner, dimension: 2, reducedCount: 2, algebraic: [1])
        #expect(try check(owner, s, lower: [0, 0], upper: [0, 0]) == .uniformlyEnclosed)
        try owner.close()
    }

    @Test func capacitiveFeedthroughNeedsBothPolarities() async throws {
        let p = Node(id: 1), a = Node(id: 2)
        let owner = try Fixture().prepare([
            Fixture().voltage(positive: p, negative: .ground), resistor("R1", a, .ground),
            capacitor("C1", a, p)
        ], nodes: [.ground, p, a])
        let s = try await structure(owner, dimension: 3, reducedCount: 1, algebraic: [], sources: [source()])
        #expect(try check(owner, s, lower: [0], upper: [2], method: .coupledHistory) == .inconclusive(.outsideTarget))
        #expect(try check(owner, s, lower: [-3], upper: [5], method: .coupledHistory) == .uniformlyEnclosed)
        #expect(try check(owner, s, lower: [-3], upper: [5], method: .diagonalHistory) == .inconclusive(.missingExteriorLaw))
        try owner.close()
    }

    @Test func coupledStorageCannotGroundAnUnanchoredVoltage() async throws {
        let p = Node(id: 1), a = Node(id: 2)
        let owner = try Fixture().prepare([
            Fixture().voltage(positive: p, negative: .ground), capacitor("C1", p, a)
        ], nodes: [.ground, p, a])
        let s = try await structure(owner, dimension: 3, reducedCount: 1, algebraic: [], sources: [source()])
        #expect(try check(owner, s, lower: [-20], upper: [20], method: .coupledHistory) == .provenNoncompact)
        try owner.close()
    }
}
