import CoreSpice
import CoreSpiceIO
import CoreSpiceOSDITestSupport
import Testing

@Suite(.timeLimit(.minutes(1)))
struct NativeGradedGridTests {
    @Test func physicalValidationRetainsInvocationGrid() async throws {
        let fixture = try OSDIAnalysisNativeFixture()
        defer {
            do { try fixture.base.close() }
            catch { Issue.record("OSDI cleanup failed: \(error)") }
        }
        let point = try #require(fixture.manifest.cases.first { $0.id == "analytic-flow-thermal-ac" })
        let input = try await fixture.input(point)
        let owner = try await NativeCircuitPreparer().prepare(ir: input.circuit, registry: .standard(),
            operatingConditions: input.configuration.options.operatingConditions(), limits: fixture.base.limits,
            numericalLimits: input.configuration.numericalLimits, resources: input.resources, osdi: fixture.runtime(point))
        let config = TransientConfig(stopTime: 1e-9, executionLimits: input.configuration.numericalLimits,
            maxTimeStep: 1e-9, initialTimeStep: 1e-9, minTimeStep: 1e-11)
        let run = try await TransientAnalysis(config: config,
            convergenceConfig: input.configuration.options.convergence, gradedGridResolution: 8)
            .run(circuit: owner, solver: SparseLUSolver(), observer: nil, cancellation: .init())
        #expect(run.result.timePoints.first == 0)
        #expect(run.result.timePoints[1] == config.minTimeStep)
        #expect(run.result.timePoints.last == config.stopTime)
        #expect(run.phases.map(\.analysis) == ["op", "tran"])
        #expect(run.phases.map(\.completedPointCount) == [1, run.result.timePoints.count])
    }
}
