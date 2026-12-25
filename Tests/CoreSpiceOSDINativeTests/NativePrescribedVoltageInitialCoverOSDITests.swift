import CircuiteFoundation
import CircuiteFoundationCrypto
import CircuiteFoundationFileSystem
import CircuiteFoundationFoundation
import CoreSpiceAnalysis
import CoreSpiceCompile
import CoreSpiceDevices
import CoreSpiceEvent
import CoreSpiceIR
import CoreSpiceOSDI
import CoreSpiceOSDIContracts
import CoreSpiceParsedIR
import Foundation
import OSDIContracts
import OSDIRuntime
import Testing
@testable import CoreSpice

@Suite("Actual-source conditional initial covers", .timeLimit(.minutes(2)))
struct NativePrescribedVoltageInitialCoverOSDITests {
    typealias E = CompensatedEnclosure
    typealias N = NativePrescribedVoltageInitialCoverProposal.Node
    let helpers = NativePrescribedVoltageInitialCoverTests()
    let w = Node(id: 1)
    struct Polynomial {
        enum FixtureFailure: Error { case imageIdentityMismatch, cleanup(primary: any Error, secondary: any Error) }
        let directory: URL
        let provider: SPICEOSDILocalLibraryProvider
        let reference: ArtifactReference
        enum Law: String {
            case polynomial, hidden = "hidden_root", charge

            var program: String {
                switch self {
                case .polynomial: "c914f4a82cb431ddebc715c7b0f9686b17de9d6c5916bc3d249f413a3d5f04b4"
                case .hidden: "f7a09462e44721e06c46339a4359de70b3338e21c2f9a163ff2fb27cfda0bdfb"
                case .charge: "166c502b35824193efa8ded778295b152c32c35316af1e0f5d2f81bc3d2bda55"
                }
            }
        }
        let law: Law
        init(_ law: Law = .polynomial) throws {
            self.law = law
            let key = law == .hidden ? "HIDDEN" : law.rawValue.uppercased()
            let variable = "CORESPICE_INITIAL_COVER_\(key)_LIBRARY"
            let path = try #require(ProcessInfo.processInfo.environment[variable])
            directory = FileManager.default.temporaryDirectory.appendingPathComponent("initial-cover-polynomial-\(UUID().uuidString)")
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
            do {
                try FileManager.default.copyItem(atPath: path, toPath: directory.appendingPathComponent("polynomial.osdi").path)
                let rootID = try ArtifactRootID(rawValue: UUID().uuidString)
                reference = try LocalArtifactReferencer(digester: SHA256ContentDigester()).reference(
                    ArtifactLocator(location: ArtifactLocation(workspaceRelativePath: "polynomial.osdi"), role: .input, kind: .model, format: .raw), relativeTo: directory)
                let historical: String? = switch law {
                case .polynomial: "566f89175f9b59ee572b7243db48331f3657f80c54f36dd3118738a09782ae7a"
                case .hidden: "0c008dcaaf02ca838c404831921a7f07fa1b06a6dd9f616bab228f49b3376d0d"
                case .charge: nil
                }
                let declaredHash = ProcessInfo.processInfo.environment[variable + "_SHA256"] ?? historical
                guard reference.digest.hexadecimalValue == declaredHash else { throw FixtureFailure.imageIdentityMismatch }
                let intent = try ArtifactAccessIntent(expectedReference: reference,
                    availability: .local(artifactID: reference.id, rootID: rootID, relativePath: ArtifactRelativePath(segments: ["polynomial.osdi"])),
                    operation: .read, budget: .init(maximumPageByteCount: 65_536, maximumTotalByteCount: 16_777_216,
                        maximumPageCount: 4096, maximumWorkUnitCount: 8192, maximumDurationNanoseconds: 5_000_000_000))
                provider = try .init(rootID: rootID, directoryURL: directory, intents: [intent], stagingParentDirectory: directory,
                    digester: SHA256ContentDigester())
            } catch {
                // No failed fixture owner is returned to the caller for later cleanup.
                let primary = error
                do { try FileManager.default.removeItem(at: directory) }
                catch { throw FixtureFailure.cleanup(primary: primary, secondary: error) }
                throw primary
            }
        }
        func close() throws { try FileManager.default.removeItem(at: directory) }
    }
    @Test func declaredPolynomialImageIdentityIsRequiredBeforeModelAcquisition() throws {
        let polynomial = try Polynomial()
        try polynomial.close()
    }
    func enclosure(_ lower: Double, _ upper: Double) throws -> E {
        try .init(center: .init(high: lower / 2 + upper / 2), radius: (upper - lower) / 2)
    }
    func prepare(_ fixture: NativeGlobalChargeOSDIFixture, _ polynomial: Polynomial,
        resources: NativePrescribedVoltageInitialCoverTests.Resources, storage: Bool = false) async throws -> PreparedNativeCircuit {
        let binding = try OSDIModelBinding(modelName: "polynomial", artifact: polynomial.reference, descriptorIndex: 0,
            expectedDescriptorName: "initial_cover_\(polynomial.law.rawValue)", modelParameters: [])
        let instance = try Instance(name: "Npoly", typeName: "osdi", nodes: [w], parameters: [:],
            osdi: .resolved(OSDIResolvedInstance(binding: binding, instanceParameters: [], previousState: [])))
        let runtime = try SPICEOSDIRuntimeInputs(provider: polynomial.provider,
            loadLimits: .init(maximumDescriptors: 4, maximumMetadataBytes: 1_048_576, maximumStorageBytes: 1_048_576),
            evaluationLimits: .init(maximumWorkspaceBytes: 1_048_576, maximumDiagnosticCount: 256,
                maximumDiagnosticBytes: 65_536, maximumStringBytes: 65_536), maximumInstanceCount: 1,
            maximumAdapterBytes: 16_777_216,
            tolerances: .init(temperatureAbsoluteKelvin: 1e-6, thermalResidualAbsoluteWatts: 1e-12))
        var devices = [instance]
        if storage {
            devices.append(.init(name: "C1", typeName: "capacitor", nodes: [w,.ground], parameters: ["c": .real(2)]))
        }
        let owner = try await NativeCircuitPreparer().prepare(ir: CircuitIR(nodes: [.ground,w], branches: [], instances: devices),
            registry: .standard(), operatingConditions: .init(temperatureKelvin: 300.15), limits: fixture.nativeLimits,
            numericalLimits: fixture.numerical, resources: resources, osdi: runtime, constitutive: fixture.snapshot, cancellation: .init())
        do {
            let program = try #require(owner.record.constitutiveBacking?.programs.first)
            try #require(program.modelReference == polynomial.reference)
            let expectedProgram = polynomial.law.program
            try #require(program.programDigest.hexadecimalValue == expectedProgram)
            try #require(program.topology.nodes.count == 1 && program.topology.activeUnknownCount == 1)
        } catch { try owner.close(); throw error }
        return consume owner
    }
    func values(_ owner: borrowing PreparedNativeCircuit, _ fixture: NativeGlobalChargeOSDIFixture,
        d: ClosedRange<Double>, z: ClosedRange<Double>) async throws -> NativePrescribedVoltageValues {
        try await owner.enclosePrescribedVoltageValues(originalDomain: helpers.domain([d.lowerBound],[d.upperBound]), sources: [],
            reducedCoordinates: [enclosure(z.lowerBound,z.upperBound)], capture: fixture.capture,
            limits: helpers.limits(retained: 1_048_576), cancellation: .init())
    }
    func root(_ owner: borrowing PreparedNativeCircuit, _ fixture: NativeGlobalChargeOSDIFixture,
        negative: Bool) async throws -> NativePrescribedVoltageInitialRoot {
        let v = try await values(owner, fixture, d: negative ? -1.75 ... -0.25 : 0.25...1.75,
            z: negative ? -1.5 ... -0.5 : 0.5...1.5)
        let range = OSDISmoothRangeCaptureInputs(preparer: OSDINativePrecisionSessionPreparer(stagingParentDirectory: fixture.directory),
            worker: fixture.capture.worker, source: fixture.capture.source, numericProfile: fixture.capture.numericProfile,
            options: fixture.capture.options)
        return try await owner.certifyPrescribedVoltageInitialRoot(values: v, algebraicRows: [0], dynamicInitialCoordinates: [],
            center: [.init(high: negative ? -1 : 1)], inverse: SparseStructure(dimension: 1, rowPointers: [0,1], columnIndices: [0]),
            inverseValues: [negative ? -0.5 : 0.5], capture: fixture.capture, range: range,
            limits: helpers.chartLimits(), cancellation: .init())
    }
    func check(_ owner: borrowing PreparedNativeCircuit, _ structure: NativePrescribedVoltageInitialStructure,
        lower: Double = -2, upper: Double = 2, nodes: [N]) throws -> NativePrescribedVoltageInitialCover {
        try helpers.check(owner, structure, lower: [lower], upper: [upper], u: [], nodes: nodes)
    }
    @Test func bothSameParameterBranchesAndStrictSourceExclusionsAreRequired() async throws {
        let fixture = try NativeGlobalChargeOSDIFixture(), polynomial = try Polynomial()
        let resources = NativePrescribedVoltageInitialCoverTests.Resources()
        do {
            let owner = try await prepare(fixture, polynomial, resources: resources)
            let full = try await values(owner, fixture, d: -3...3, z: -2.25...2.25)
            let structure = try await owner.preparePrescribedVoltageInitialStructure(values: full, algebraicRows: [0],
                capture: fixture.capture, limits: helpers.chartLimits(), cancellation: .init())
            let minus = try await root(owner, fixture, negative: true), plus = try await root(owner, fixture, negative: false)
            helpers.contains(try minus.image(at: 0), -1); helpers.contains(try plus.image(at: 0), 1)
            let left = try await values(owner, fixture, d: -3...3, z: -2.125 ... -1.1875)
            let middle = try await values(owner, fixture, d: -3...3, z: -0.8125...0.8125)
            let right = try await values(owner, fixture, d: -3...3, z: 1.1875...2.125)
            let nodes: [N] = try [.split(axis: 0, at: helpers.endpoint(0), left: 1, right: 6),
                .split(axis: 0, at: helpers.endpoint(-1.25), left: 2, right: 3),
                .excluded(values: left, component: 0),
                .split(axis: 0, at: helpers.endpoint(-0.75), left: 4, right: 5), .included(minus),
                .excluded(values: middle, component: 0),
                .split(axis: 0, at: helpers.endpoint(0.75), left: 7, right: 8), .excluded(values: middle, component: 0),
                .split(axis: 0, at: helpers.endpoint(1.25), left: 9, right: 10), .included(plus), .excluded(values: right, component: 0)]
            let result = try check(owner, structure, nodes: nodes)
            #expect(result.isComplete && result.includedLeafCount == 2 && result.excludedLeafCount == 4)
            let limits = NativePrescribedVoltageExteriorExclusionLimits(maximumAxes: 32,
                maximumRetainedBytes: 65_536, maximumWorkspaceBytes: 65_536)
            let global = try owner.checkPrescribedVoltageExteriorExclusion(structure: structure,
                reducedLower: [.init(high: -2)], reducedUpper: [.init(high: 2)],
                method: .exteriorCells(dynamicInitialCoordinates: []),
                finiteCover: result, limits: limits, cancellation: .init())
            #expect(global.status == .conditionallyExcluded)
            let entire = try owner.checkPrescribedVoltageExteriorExclusion(structure: structure,
                reducedLower: [.init(high: -2)], reducedUpper: [.init(high: 2)], method: .algebraicHistory,
                finiteCover: result, limits: limits, cancellation: .init())
            #expect(entire.status == .uniformlyEnclosed)
            let complete = try #require(entire.finiteCover)
            var negative = false, positive = false
            for leaf in 0..<complete.leafCount {
                if let witness = try complete.includedRoot(at: leaf) {
                    if witness === minus { negative = true }
                    if witness === plus { positive = true }
                }
            }
            #expect(negative && positive)
            let inner = try check(owner, structure, lower: 0.75, upper: 1.25, nodes: [.included(plus)])
            let refused = try owner.checkPrescribedVoltageExteriorExclusion(structure: structure,
                reducedLower: [.init(high: 0.75)], reducedUpper: [.init(high: 1.25)], method: .algebraicHistory,
                finiteCover: inner, limits: limits, cancellation: .init())
            #expect(refused.status == .inconclusive(.unprovedMargin))
            #expect(refused.finiteCover == nil)
            do {
                _ = try owner.checkPrescribedVoltageExteriorExclusion(structure: structure,
                    reducedLower: [.init(high: -2)], reducedUpper: [.init(high: 2)], method: .algebraicHistory,
                    limits: limits, cancellation: .init())
                Issue.record("Unproved finite cells became history evidence")
            } catch NativePrescribedVoltageExteriorExclusionFailure.invalidBinding {}
            let joined = global.finiteCover === result
            #expect(joined)
            for upper in [0.5, 1.0] {
                let incomplete = try owner.checkPrescribedVoltageExteriorExclusion(structure: structure,
                    reducedLower: [.init(high: -2)], reducedUpper: [.init(high: upper)],
                    method: .exteriorCells(dynamicInitialCoordinates: []),
                    limits: limits, cancellation: .init())
                #expect(incomplete.status == .inconclusive(.unprovedMargin))
            }
            let cancelled = CancellationToken()
            cancelled.cancel()
            let live = resources.live, temporary = resources.temporary
            let tooSmall = NativePrescribedVoltageExteriorExclusionLimits(maximumAxes: 32,
                maximumRetainedBytes: 65_536, maximumWorkspaceBytes: 64)
            for denied in [true, false] {
                do {
                    _ = try owner.checkPrescribedVoltageExteriorExclusion(structure: structure,
                        reducedLower: [.init(high: -2)], reducedUpper: [.init(high: 2)],
                        method: .exteriorCells(dynamicInitialCoordinates: []), finiteCover: result,
                        limits: denied ? tooSmall : limits, cancellation: denied ? .init() : cancelled)
                    Issue.record("A rejected exterior proof was published")
                } catch NativePrescribedVoltageExteriorExclusionFailure.cancelled where !denied {
                } catch NativePrescribedVoltageExteriorExclusionFailure.capacityExceeded where denied {}
                #expect(resources.live == live && resources.temporary == temporary)
            }
            let retry = try owner.checkPrescribedVoltageExteriorExclusion(structure: structure,
                reducedLower: [.init(high: -2)], reducedUpper: [.init(high: 2)],
                method: .exteriorCells(dynamicInitialCoordinates: []), finiteCover: result,
                limits: limits, cancellation: .init())
            #expect(retry.status == .conditionallyExcluded)
            var missing = nodes; missing[4] = .unresolved
            #expect(try !check(owner, structure, nodes: missing).isComplete)
            var wrong = nodes; wrong[4] = .included(plus)
            do { _ = try check(owner, structure, nodes: wrong); Issue.record("Positive root hid the negative root at the same parameter") }
            catch NativePrescribedVoltageInitialCoverFailure.insufficientWitness {}
            do { _ = try check(owner, structure, nodes: [.included(plus)]); Issue.record("A local positive root covered both branches") }
            catch NativePrescribedVoltageInitialCoverFailure.insufficientWitness {}
            let boundary = try check(owner, structure, lower: -1.25, upper: -0.75,
                nodes: [.split(axis: 0, at: helpers.endpoint(-1), left: 1, right: 2), .included(minus), .included(minus)])
            #expect(boundary.isComplete && boundary.includedLeafCount == 2)
            let empty = try check(owner, structure, lower: -0.5, upper: 0.5, nodes: [.excluded(values: middle, component: 0)])
            #expect(empty.isProvedEmpty)
            let zero = try await values(owner, fixture, d: -3...3, z: 1...1)
            do { _ = try check(owner, structure, lower: 1, upper: 1, nodes: [.excluded(values: zero, component: 0)]); Issue.record("Zero source residual was strict exclusion") }
            catch NativePrescribedVoltageInitialCoverFailure.insufficientWitness {}
            try owner.close()
        }
        #expect(resources.live == 0 && resources.temporary == 0)
        try polynomial.close(); try await fixture.close()
    }
    @Test func originalLinearAndParabolaFixturesKeepTheirActualStrongPlaneMeaning() async throws {
        let fixture = try NativeGlobalChargeOSDIFixture(), resources = NativePrescribedVoltageInitialCoverTests.Resources()
        do {
            let linear = try fixture.instance("Nlinear", nodes: [w,.ground], capacitance: 0)
            let owner = try await fixture.prepare([linear], nodes: [.ground,w], resources: resources)
            let v = try await owner.enclosePrescribedVoltageValues(originalDomain: helpers.domain([-3],[3]), sources: [],
                reducedCoordinates: [enclosure(-2,2)], capture: fixture.capture, limits: helpers.limits(), cancellation: .init())
            let structure = try await owner.preparePrescribedVoltageInitialStructure(values: v, algebraicRows: [0],
                capture: fixture.capture, limits: helpers.chartLimits(), cancellation: .init())
            let pending = try check(owner, structure, nodes: [.unresolved])
            #expect(!pending.isComplete)
            try owner.close()
        }
        do {
            let nonlinear = try fixture.instance("Nparabola", nodes: [w,.ground], capacitance: nil)
            let owner = try await fixture.prepare([nonlinear], nodes: [.ground,w], resources: resources)
            let v = try await owner.enclosePrescribedVoltageValues(originalDomain: helpers.domain([-2],[2]), sources: [],
                reducedCoordinates: [enclosure(-1,1)], capture: fixture.capture, limits: helpers.limits(), cancellation: .init())
            do {
                _ = try await owner.preparePrescribedVoltageInitialStructure(values: v, algebraicRows: [0],
                    capture: fixture.capture, limits: helpers.chartLimits(), cancellation: .init())
                Issue.record("Nonzero parabola charge acquired a strong algebraic plane")
            } catch OSDIConstitutiveCaptureFailure.control(let cause) {
                guard case NativePrescribedVoltageChartFailure.unprovedNullRow = cause else { throw cause }
            }
            try owner.close()
        }
        #expect(resources.live == 0 && resources.temporary == 0)
        try await fixture.close()
    }

    @Test func remoteCubicRootIsCertifiedAndNeverExcluded() async throws {
        let fixture = try NativeGlobalChargeOSDIFixture(), polynomial = try Polynomial(.hidden)
        let resources = NativePrescribedVoltageInitialCoverTests.Resources()
        do {
            let owner = try await prepare(fixture, polynomial, resources: resources)
            let local = try await values(owner, fixture, d: -3...3, z: -2.25...2.25)
            let structure = try await owner.preparePrescribedVoltageInitialStructure(values: local, algebraicRows: [0],
                capture: fixture.capture, limits: helpers.chartLimits(), cancellation: .init())
            let remote = try await values(owner, fixture, d: 99...101, z: 99.75...100.25)
            let range = OSDISmoothRangeCaptureInputs(preparer: OSDINativePrecisionSessionPreparer(stagingParentDirectory: fixture.directory),
                worker: fixture.capture.worker, source: fixture.capture.source, numericProfile: fixture.capture.numericProfile,
                options: fixture.capture.options)
            let witness = try await owner.certifyPrescribedVoltageInitialRoot(values: remote, algebraicRows: [0],
                dynamicInitialCoordinates: [], center: [.init(high: 100)],
                inverse: SparseStructure(dimension: 1, rowPointers: [0,1], columnIndices: [0]),
                inverseValues: [1.0 / 9999], capture: fixture.capture, range: range,
                limits: helpers.chartLimits(), cancellation: .init())
            helpers.contains(try witness.image(at: 0), 100)
            for limit in [2.0, 100.0, 101.0] {
                let check = try owner.checkPrescribedVoltageExteriorExclusion(structure: structure,
                    reducedLower: [.init(high: -2)], reducedUpper: [.init(high: limit)],
                    method: .exteriorCells(dynamicInitialCoordinates: []),
                    limits: .init(maximumAxes: 4, maximumRetainedBytes: 65_536, maximumWorkspaceBytes: 65_536),
                    cancellation: .init())
                #expect(check.status == (limit == 101 ? .conditionallyExcluded : .inconclusive(.unprovedMargin)))
            }
            try owner.close()
        }
        #expect(resources.live == 0 && resources.temporary == 0)
        try polynomial.close()
        try await fixture.close()
    }

    @Test func nonlinearStorageUsesInfiniteTimeInBothDirections() async throws {
        let fixture = try NativeGlobalChargeOSDIFixture(), polynomial = try Polynomial()
        let resources = NativePrescribedVoltageInitialCoverTests.Resources()
        do {
            let owner = try await prepare(fixture, polynomial, resources: resources, storage: true)
            // Even a query near +1 must not hide the distinct constant solution -1.
            let local = try await values(owner, fixture, d: 0.5...1.5, z: 0.75...1.25)
            let structure = try await owner.preparePrescribedVoltageInitialStructure(values: local, algebraicRows: [],
                capture: fixture.capture, limits: helpers.chartLimits(), cancellation: .init())
            let limits = NativePrescribedVoltageExteriorExclusionLimits(maximumAxes: 4,
                maximumRetainedBytes: 65_536, maximumWorkspaceBytes: 65_536)
            let inner = try owner.checkPrescribedVoltageExteriorExclusion(structure: structure,
                reducedLower: [.init(high: 0.75)], reducedUpper: [.init(high: 1.25)], method: .diagonalHistory,
                limits: limits, cancellation: .init())
            #expect(inner.status == .inconclusive(.unprovedMargin))
            let entire = try owner.checkPrescribedVoltageExteriorExclusion(structure: structure,
                reducedLower: [.init(high: -2)], reducedUpper: [.init(high: 2)], method: .diagonalHistory,
                limits: limits, cancellation: .init())
            if case .uniform(let checked) = entire.evidence {
                for x in [-1.0, 0, 1] {
                    #expect(try checked.admitsStorage(reduced: [x], signedCharge: [2*x], cancellation: .init()))
                }
                #expect(try !checked.admitsStorage(reduced: [1], signedCharge: [0], cancellation: .init()))
                #expect(try !checked.admitsStorage(reduced: [3], signedCharge: [6], cancellation: .init()))
            } else { Issue.record("The two signed exterior rays did not bound the entire family") }
            try owner.close()
        }
        #expect(resources.live == 0 && resources.temporary == 0)
        try polynomial.close()
        try await fixture.close()
    }

    @Test func nonlinearChargeRequiresSeparatedStorageAndUniformResidual() async throws {
        let fixture = try NativeGlobalChargeOSDIFixture(), image = try Polynomial(.charge)
        let resources = NativePrescribedVoltageInitialCoverTests.Resources()
        do {
            let owner = try await prepare(fixture, image, resources: resources)
            let local = try await values(owner, fixture, d: 0.5...1.5, z: 0.75...1.25)
            let structure = try await owner.preparePrescribedVoltageInitialStructure(values: local, algebraicRows: [],
                capture: fixture.capture, limits: helpers.chartLimits(), cancellation: .init())
            let limits = NativePrescribedVoltageExteriorExclusionLimits(maximumAxes: 4,
                maximumRetainedBytes: 65_536, maximumWorkspaceBytes: 131_072)
            typealias Method = NativePrescribedVoltageExteriorExclusion.Method
            let separated = Method.chargeHistory(lowerCuts: [-2], upperCuts: [2])
            let checked = try owner.checkPrescribedVoltageExteriorExclusion(structure: structure,
                reducedLower: [.init(high: -5)], reducedUpper: [.init(high: 5)], method: separated,
                limits: limits, cancellation: .init())
            #expect(checked.status == .uniformlyEnclosed)
            let overlapping = try owner.checkPrescribedVoltageExteriorExclusion(structure: structure,
                reducedLower: [.init(high: -3)], reducedUpper: [.init(high: 3)], method: separated,
                limits: limits, cancellation: .init())
            #expect(overlapping.status == .inconclusive(.unprovedMargin))
            let atRoot = try owner.checkPrescribedVoltageExteriorExclusion(structure: structure,
                reducedLower: [.init(high: -5)], reducedUpper: [.init(high: 5)],
                method: .chargeHistory(lowerCuts: [-2], upperCuts: [1]), limits: limits, cancellation: .init())
            #expect(atRoot.status == .inconclusive(.unprovedMargin))
            let diagonal = try owner.checkPrescribedVoltageExteriorExclusion(structure: structure,
                reducedLower: [.init(high: -5)], reducedUpper: [.init(high: 5)], method: .diagonalHistory,
                limits: limits, cancellation: .init())
            #expect(diagonal.status != .uniformlyEnclosed)
            do {
                _ = try owner.checkPrescribedVoltageExteriorExclusion(structure: structure,
                    reducedLower: [.init(high: -5)], reducedUpper: [.init(high: 5)],
                    method: .chargeHistory(lowerCuts: [], upperCuts: [2]), limits: limits, cancellation: .init())
                Issue.record("Missing lower cut admitted")
            } catch NativePrescribedVoltageExteriorExclusionFailure.invalidInput {}
            do {
                _ = try owner.checkPrescribedVoltageExteriorExclusion(structure: structure,
                    reducedLower: [.init(high: -5)], reducedUpper: [.init(high: 5)], method: separated,
                    limits: .init(maximumAxes: 4, maximumRetainedBytes: 65_536, maximumWorkspaceBytes: 32),
                    cancellation: .init())
                Issue.record("Missing replay scratch admitted")
            } catch NativePrescribedVoltageExteriorExclusionFailure.capacityExceeded {}
            try owner.close()
        }
        #expect(resources.live == 0 && resources.temporary == 0)
        try image.close()
        try await fixture.close()
    }
}
