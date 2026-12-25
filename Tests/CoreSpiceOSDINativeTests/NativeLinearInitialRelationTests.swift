import CoreSpiceAnalysis
import CoreSpiceDevices
import CoreSpiceEvent
import CoreSpiceIR
import CoreSpiceParsedIR
import Testing
@testable import CoreSpice

@Suite("Original linear initial relations", .timeLimit(.minutes(1)))
struct NativeLinearInitialRelationTests {
    typealias S = DescriptorScalar
    typealias R = NativeLinearInitialRelation
    let cover = NativePrescribedVoltageInitialCoverTests()
    let p = Node(id: 1), q = Node(id: 2)
    let b = Branch(id: 0)
    let limits = NativePrescribedVoltageExteriorExclusionLimits(maximumAxes: 32,
        maximumRetainedBytes: 1_048_576, maximumWorkspaceBytes: 1_048_576)

    func capacitor(_ other: Node = .ground) -> Instance {
        .init(name: "C1", typeName: "capacitor", nodes: [p, other], parameters: ["c": .real(2)])
    }
    func resistor(_ other: Node = .ground) -> Instance {
        .init(name: "R1", typeName: "resistor", nodes: [p, other], parameters: ["r": .real(4)])
    }
    func current(_ value: Double) -> Instance {
        .init(name: "I1", typeName: "isource", nodes: [p, .ground], parameters: ["i": .real(value)])
    }
    func coil() -> Instance {
        .init(name: "L1", typeName: "inductor", nodes: [p, .ground],
            parameters: ["l": .real(2)], ownedBranches: [b])
    }

    @Test func prescribedCornerPreservesChargeAndReconstructsBothCurrents() throws {
        let v = cover.voltage(positive: p, negative: .ground,
            parameters: ["pwl": .realVector([0, 0, 1, 1, 2, 1]), "v": .real(8)])
        let owner = try cover.prepare([v, capacitor()], nodes: [.ground, p])
        for side in [R.Side.left, .right] {
            let r = try owner.linearInitialRelation(.local(time: 1, side: side), limits: limits, cancellation: .init())
            let slope: S = side == .left ? 1 : 0
            let i: S = side == .left ? -2 : 0
            #expect(r.status == .consistent(free: 0))
            #expect(try r.coordinate(at: 0, free: [], cancellation: .init()) == 1)
            #expect(try r.coordinate(at: 1, free: [], cancellation: .init()) == i)
            #expect(try r.accepts(state: [1,i], velocity: [slope,0], signedCharge: [2,0], cancellation: .init()))
            #expect(try !r.accepts(state: [1,i], velocity: [slope,0], signedCharge: [1,0], cancellation: .init()))
            #expect(try !r.accepts(state: [1,2], velocity: [slope,0], signedCharge: [2,0], cancellation: .init()))
        }
        let left = try owner.linearInitialRelation(.local(time: 1, side: .left), limits: limits, cancellation: .init())
        let right = try owner.linearInitialRelation(.local(time: 1, side: .right), limits: limits, cancellation: .init())
        #expect(try left.admitsCorner(to: right, leftState: [1,-2], leftVelocity: [1,0],
            rightState: [1,0], rightVelocity: [0,0], signedCharge: [2,0], cancellation: .init()))
        #expect(try !left.admitsCorner(to: right, leftState: [1,-2], leftVelocity: [1,0],
            rightState: [1,-2], rightVelocity: [1,0], signedCharge: [2,0], cancellation: .init()))
        do {
            _ = try owner.linearInitialRelation(.boundedEntireDC, limits: limits, cancellation: .init())
            Issue.record("A transient waveform was replaced with its explicit DC bias")
        } catch R.Failure.nonconstantSource("V1") {}
        try owner.close()
    }

    @Test func loopsAndGaugeRemainRelations() throws {
        for value in [1.0, 2.0] {
            let v1 = cover.voltage(positive: p, negative: .ground, parameters: ["v": .real(1)])
            let v2 = cover.voltage("V2", positive: p, negative: .ground, branch: .init(id: 1),
                parameters: ["v": .real(value)])
            let owner = try cover.prepare([v1,v2], nodes: [.ground,p], branches: [b,.init(id: 1)])
            let r = try owner.linearInitialRelation(.boundedEntireDC, limits: limits, cancellation: .init())
            if value == 1 {
                #expect(r.status == .boundedEntire(free: 1))
                #expect(try r.direction(0, cancellation: .init()).kind == .unconstrainedCurrent)
                #expect(try r.constantProjection([0,1,1], cancellation: .init()) == 0)
                #expect(try r.constantProjection([0,1,0], cancellation: .init()) == nil)
                #expect(try r.accepts(state: [1,-17,17], velocity: [0,0,0], signedCharge: [0,0,0], cancellation: .init()))
            } else {
                #expect(r.status == .noBoundedEntireResponse)
                let local = try owner.linearInitialRelation(.local(time: 0, side: .right), limits: limits, cancellation: .init())
                #expect(local.status == .inconsistentSide)
            }
            try owner.close()
        }
        let floating = try cover.prepare([resistor(q),capacitor(q)], nodes: [.ground,p,q], branches: [])
        let r = try floating.linearInitialRelation(.boundedEntireDC, limits: limits, cancellation: .init())
        #expect(r.status == .boundedEntire(free: 1))
        #expect(try r.direction(0, cancellation: .init()).kind == .floatingVoltage)
        #expect(try r.constantProjection([1,-1], cancellation: .init()) == 0)
        #expect(try r.constantProjection([1,0], cancellation: .init()) == nil)
        #expect(try r.coordinate(at: 0, free: [123], cancellation: .init()) == 123)
        try floating.close()
    }

    @Test func forcedAndIsolatedCapacitorHaveDifferentPastLimits() throws {
        let owner = try cover.prepare([capacitor()], nodes: [.ground,p], branches: [])
        let isolated = try owner.linearInitialRelation(.boundedEntireDC, limits: limits, cancellation: .init())
        #expect(isolated.status == .boundedEntire(free: 1))
        #expect(try isolated.direction(0, cancellation: .init()).kind == .physicalStorage)
        for k: S in [-1000,0,1000] {
            let charge = try k * 2
            #expect(try isolated.accepts(state: [k], velocity: [0], signedCharge: [charge], cancellation: .init()))
        }
        #expect(throws: LinearDescriptor.Failure.invalidBinding) {
            try isolated.coordinate(at: 0, free: [], cancellation: .init())
        }
        try owner.close()
        let forced = try cover.prepare([capacitor(), current(2)], nodes: [.ground,p], branches: [])
        let local = try forced.linearInitialRelation(.local(time: 0, side: .right), limits: limits, cancellation: .init())
        #expect(local.status == .consistent(free: 1))
        #expect(try local.accepts(state: [7], velocity: [-1], signedCharge: [14], cancellation: .init()))
        let entire = try forced.linearInitialRelation(.boundedEntireDC, limits: limits, cancellation: .init())
        #expect(entire.status == .noBoundedEntireResponse)
        try forced.close()
    }

    @Test func losslessLCAndDampedLC() throws {
        for damped in [false, true] {
            var devices = [capacitor(),coil()]
            if damped { devices.append(resistor()) }
            let owner = try cover.prepare(devices, nodes: [.ground,p])
            let r = try owner.linearInitialRelation(.boundedEntireDC, limits: limits, cancellation: .init())
            #expect(r.status == .boundedEntire(free: damped ? 0 : 2))
            #expect(try r.accepts(state: [6,4], velocity: [-2,3], signedCharge: [12,-8], cancellation: .init()) == !damped)
            #expect(try !r.accepts(state: [6,4], velocity: [-2,3], signedCharge: [12,8], cancellation: .init()))
            #expect(try r.accepts(state: [0,0], velocity: [0,0], signedCharge: [0,0], cancellation: .init()))
            try owner.close()
        }
    }

    @Test func stableRCAndAlgebraicCutset() throws {
        for dynamic in [false, true] {
            var devices = [resistor(),current(-2)]
            if dynamic { devices.append(capacitor()) }
            let owner = try cover.prepare(devices, nodes: [.ground,p], branches: [])
            let r = try owner.linearInitialRelation(.boundedEntireDC, limits: limits, cancellation: .init())
            #expect(r.status == .boundedEntire(free: 0))
            #expect(try r.coordinate(at: 0, free: [], cancellation: .init()) == 8)
            #expect(try r.accepts(state: [8], velocity: [0], signedCharge: [dynamic ? 16 : 0], cancellation: .init()))
            #expect(try !r.accepts(state: [0], velocity: [1], signedCharge: [0], cancellation: .init()))
            try owner.close()
        }
        let cutset = try cover.prepare([coil(),current(3)], nodes: [.ground,p])
        let r = try cutset.linearInitialRelation(.boundedEntireDC, limits: limits, cancellation: .init())
        #expect(r.status == .boundedEntire(free: 0))
        #expect(try r.coordinate(at: 0, free: [], cancellation: .init()) == 0)
        #expect(try r.coordinate(at: 1, free: [], cancellation: .init()) == -3)
        try cutset.close()
    }

    @Test func missingJetAndPrecisionOverflowRefuse() throws {
        let source = cover.voltage(positive: p, negative: .ground,
            parameters: ["vo": .real(0), "va": .real(1), "freq": .real(1)])
        let owner = try cover.prepare([source,capacitor()], nodes: [.ground,p])
        do {
            _ = try owner.linearInitialRelation(.local(time: 1, side: .left), limits: limits, cancellation: .init())
            Issue.record("Missing derivative treated as zero")
        } catch R.Failure.missingSourceJet("V1") {}
        try owner.close()
        #expect(throws: S.Failure.capacityExceeded) { try S(Double.leastNonzeroMagnitude) }
        #expect(throws: S.Failure.capacityExceeded) { try S(0x1p126) * 2 }
        #expect(try S(0.125) * 8 == 1)
        #expect(try (S(1.0) / 3) * 3 == 1)
    }

    @Test func coupledCapacitorKeepsDifferentialStorageAndGauge() throws {
        let owner = try cover.prepare([capacitor(q)], nodes: [.ground,p,q], branches: [])
        let family = try owner.linearInitialRelation(.boundedEntireDC, limits: limits, cancellation: .init())
        #expect(family.status == .boundedEntire(free: 2))
        #expect(try family.accepts(state: [7,2], velocity: [1,1], signedCharge: [10,-10], cancellation: .init()))
        #expect(try !family.accepts(state: [7,2], velocity: [1,0], signedCharge: [10,-10], cancellation: .init()))
        #expect(try !family.accepts(state: [7,2], velocity: [1,1], signedCharge: [14,4], cancellation: .init()))
        try owner.close()
    }

    @Test func equalInstantaneousVoltagesDoNotHideConflictingSlopes() throws {
        let ramp = cover.voltage(positive: p, negative: .ground, parameters: ["pwl": .realVector([0,0,1,1,2,1])])
        let dc = cover.voltage("V2", positive: p, negative: .ground, branch: .init(id: 1), parameters: ["v": .real(1)])
        let owner = try cover.prepare([ramp,dc], nodes: [.ground,p], branches: [b,.init(id: 1)])
        let left = try owner.linearInitialRelation(.local(time: 1, side: .left), limits: limits, cancellation: .init())
        let right = try owner.linearInitialRelation(.local(time: 1, side: .right), limits: limits, cancellation: .init())
        #expect(left.status == .inconsistentSide)
        #expect(right.status == .consistent(free: 1))
        try owner.close()
    }

    @Test func cancellationQuotaAndRetryReleaseOriginalLeases() throws {
        let resources = NativePrescribedVoltageInitialCoverTests.Resources()
        do {
            let owner = try cover.prepare([resistor(),capacitor()], nodes: [.ground,p], branches: [], resources: resources)
            let live = resources.live, temporary = resources.temporary
            let token = CancellationToken()
            resources.cancelNextReservation(token)
            do {
                _ = try owner.linearInitialRelation(.boundedEntireDC, limits: limits, cancellation: token)
                Issue.record("Cancellation was ignored")
            } catch R.Failure.cancelled {}
            #expect(resources.live == live && resources.temporary == temporary)
            resources.arm(work: 4)
            do {
                _ = try owner.linearInitialRelation(.boundedEntireDC, limits: limits, cancellation: .init())
                Issue.record("Work refusal was ignored")
            } catch R.Failure.resourceFailure(let cause) {
                guard case NativePrescribedVoltageInitialCoverTests.Refusal.work = cause else { throw cause }
            }
            #expect(resources.live == live && resources.temporary == temporary)
            resources.arm()
            do {
                _ = try owner.linearInitialRelation(.boundedEntireDC, limits: .init(maximumAxes: 10,
                    maximumRetainedBytes: 4096, maximumWorkspaceBytes: 1), cancellation: .init())
                Issue.record("An unreserved solve was admitted")
            } catch R.Failure.capacityExceeded {}
            #expect(resources.live == live && resources.temporary == temporary)
            do {
                let retry = try owner.linearInitialRelation(.boundedEntireDC, limits: limits, cancellation: .init())
                #expect(retry.status == .boundedEntire(free: 0))
                #expect(resources.live > live && resources.temporary == temporary)
                withExtendedLifetime(retry) {}
            }
            #expect(resources.live == live && resources.temporary == temporary)
            try owner.close()
        }
        #expect(resources.live == 0 && resources.temporary == 0)
    }

    @Test func historyChecksBothTailsAndEveryIntermediateCut() throws {
        for last in [0.0, 2.0] {
            let current = Instance(name: "I1", typeName: "isource", nodes: [p,.ground],
                parameters: ["pwl": .realVector([0,0,1,2,2,last])])
            let owner = try cover.prepare([current,capacitor()], nodes: [.ground,p], branches: [])
            let r = try owner.linearInitialRelation(.boundedEntirePWL, limits: limits, cancellation: .init())
            #expect(r.status == (last == 0 ? .boundedEntire(free: 1) : .noBoundedEntireResponse))
            try owner.close()
        }
        let transient = cover.voltage(positive: p, negative: .ground,
            parameters: ["pwl": .realVector([0,0,1,0,2,1,3,0])])
        let fixed = cover.voltage("V2", positive: p, negative: .ground, branch: .init(id: 1))
        let conflict = try cover.prepare([transient,fixed], nodes: [.ground,p], branches: [b,.init(id: 1)])
        let r = try conflict.linearInitialRelation(.boundedEntirePWL, limits: limits, cancellation: .init())
        #expect(r.status == .noBoundedEntireResponse)
        try conflict.close()
    }

    @Test func originJoinPreservesStorageAndAllowsChangingSourceCurrent() throws {
        let ramp = cover.voltage(positive: p, negative: .ground, parameters: ["pwl": .realVector([0,1,1,3,2,1])])
        let owner = try cover.prepare([ramp,capacitor()], nodes: [.ground,p])
        let initial = try owner.linearInitialRelation(.boundedEntirePWL, limits: limits, cancellation: .init())
        #expect(initial.status == .boundedEntire(free: 0))
        #expect(try initial.coordinate(at: 1, free: [], cancellation: .init()) == 0)
        let right = try owner.linearInitialRelation(.local(time: 0, side: .right), limits: limits, cancellation: .init())
        #expect(try initial.admitsCorner(to: right, leftState: [1,0], leftVelocity: [0,0],
            rightState: [1,-4], rightVelocity: [2,0], signedCharge: [2,0], cancellation: .init()))
        #expect(try !initial.admitsCorner(to: right, leftState: [1,0], leftVelocity: [0,0],
            rightState: [1,-4], rightVelocity: [2,0], signedCharge: [0,0], cancellation: .init()))
        try owner.close()
    }

    @Test func stableRCPastDoesNotImposeTerminalEquilibriumAtEntry() throws {
        let current = Instance(name: "I1", typeName: "isource", nodes: [p,.ground],
            parameters: ["pwl": .realVector([0,-2,1,0])])
        let owner = try cover.prepare([current,resistor(),capacitor()], nodes: [.ground,p], branches: [])
        let r = try owner.linearInitialRelation(.boundedEntirePWL, limits: limits, cancellation: .init())
        #expect(r.status == .boundedEntire(free: 0))
        #expect(try r.coordinate(at: 0, free: [], cancellation: .init()) == 8)
        #expect(try r.accepts(state: [8], velocity: [0], signedCharge: [16], cancellation: .init()))
        try owner.close()
    }

    @Test func breakpointOverflowIsNotAHistoryConclusion() throws {
        let points = (0...11).flatMap { [Double($0),Double($0 % 2)] }
        let input = cover.voltage(positive: p, negative: .ground, parameters: ["pwl": .realVector(points)])
        let owner = try cover.prepare([input,capacitor()], nodes: [.ground,p])
        do {
            _ = try owner.linearInitialRelation(.boundedEntirePWL, limits: limits, cancellation: .init())
            Issue.record("The future was truncated")
        } catch R.Failure.capacityExceeded {}
        try owner.close()
    }

    private struct ReplacingCapacitor: DeviceDescriptor {
        let typeName = "capacitor"
        let portNames = ["pos", "neg"]
        var parameterDescriptors: [ParameterDescriptor] { CapacitorDescriptor().parameterDescriptors }
        func bind(instance: Instance, context: inout BindingContext) throws -> any BoundDevice {
            let changed = Instance(name: instance.name, typeName: instance.typeName, nodes: instance.nodes,
                parameters: ["c": .real(7)])
            return try CapacitorDescriptor().bind(instance: changed, context: &context)
        }
    }

    @Test func originalCoefficientCannotBeReplacedByARegisteredFactory() throws {
        let ir = CircuitIR(nodes: [.ground,p], branches: [], instances: [capacitor()])
        var registry = DeviceRegistry.standard()
        registry.register(ReplacingCapacitor())
        let resources = NativePrescribedVoltageInitialCoverTests.Resources()
        let numerical = TransientExecutionLimits(maximumAcceptedSteps: 10, maximumSolveAttempts: 10,
            maximumNewtonIterations: 10, maximumSavedScalars: 2, maximumMatrixDimension: 1,
            maximumWorkUnits: 1_000_000, maximumBreakpoints: 10)
        let owner = try NativeCircuitPreparer().prepareNativeConstitutive(ir: ir, registry: registry,
            operatingConditions: .init(temperatureKelvin: 300.15),
            limits: .init(maximumDeviceCount: 2, maximumMatrixDimension: 1, maximumAllocationBytes: 268_435_456),
            numericalLimits: numerical, resources: resources, cancellation: .init())
        do {
            let evidence = try owner.linearInitialRelation(.boundedEntireDC, limits: limits, cancellation: .init())
            let changed = try evidence.accepts(state: [1], velocity: [0], signedCharge: [7], cancellation: .init())
            Issue.record("Substituted factory published evidence, accepts 7 C in place of 2 C: \(changed)")
        } catch R.Failure.unsupportedProducer("C1") {}
        try owner.close()
    }
}
