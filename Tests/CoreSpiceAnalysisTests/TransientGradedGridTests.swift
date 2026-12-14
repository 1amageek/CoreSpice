import CoreSpiceCompile
import CoreSpiceDevices
import CoreSpiceEvent
import CoreSpiceIR
import Foundation
import Testing
@testable import CoreSpiceAnalysis

@Suite(.timeLimit(.minutes(1)))
struct TransientGradedGridTests {
    private func run(_ resolution: UInt32?, scale: Double = 1, configured: UInt32? = nil,
                     delay: Double = 0, rise: Double = 1e-12, capacitance: Double = 1e-6,
                     stop: Double = 0.005, minimum: Double = 1e-18,
                     limits: TransientExecutionLimits = .validationFixture,
                     token: CancellationToken = .init()) async throws -> (TransientResult, Node) {
        var netlist = Netlist()
        _ = netlist.node("in")
        let out = netlist.node("out")
        _ = netlist.branch()
        try netlist.addInstance(name: "V1", typeName: "vsource", nodes: ["in", "0"],
            parameters: ["v1": .real(0), "v2": .real(1), "td": .real(delay * scale),
                         "tr": .real(rise * scale), "tf": .real(1e-12 * scale),
                         "pw": .real(scale), "per": .real(2 * scale)])
        try netlist.addInstance(name: "R1", typeName: "resistor", nodes: ["in", "out"],
            parameters: ["r": .real(1000)])
        try netlist.addInstance(name: "C1", typeName: "capacitor", nodes: ["out", "0"],
            parameters: ["c": .real(capacitance * scale)])
        let plan = try StandardCompiler().compile(ir: netlist.build())
        let circuit = try StandardCircuitDeviceBinding().bind(plan: plan, instances: plan.ir.instances)
        let config = TransientConfig(stopTime: stop * scale, executionLimits: limits,
            maxTimeStep: 0.001 * scale, minTimeStep: minimum * scale, gradedGridResolution: configured)
        let analysis = TransientAnalysis(config: config, gradedGridResolution: resolution)
        let result = try await analysis.run(plan: plan, devices: circuit.devices, solver: SparseLUSolver(),
            observer: nil, cancellation: token)
        return (result, out)
    }

    @Test(arguments: [0.25, 1.0, 8.0])
    func rampAndDecay(_ scale: Double) async throws {
        let n: UInt32 = 4096
        let (result, out) = try await run(n, scale: scale)
        let stop = 0.005 * scale
        let minimum = 1e-18 * scale
        #expect(result.timePoints[1] == minimum)
        #expect(result.timePoints.last == stop)
        let index = try #require(result.timePoints.firstIndex(of: 1e-12 * scale))
        // Integrate the linear ramp with rise / RC = 1e-9. The next term is below 5e-29 V.
        let ramp = 5e-10 - 1e-18 / 6
        let measured = try result.voltage(at: out, timeIndex: index)
        #expect(abs(measured - ramp) <= 1e-9 * ramp)
        let last = try result.voltage(at: out, timeIndex: result.timePoints.count - 1)
        let expected = 1 - (1 - ramp) * exp(-5 + 1e-9)
        #expect(abs(last - expected) < 1e-7)
        for (index, step) in result.acceptedSteps.enumerated() {
            let t = result.timePoints[index]
            let cap = max(minimum, stop * (2 / Double(n)) * sqrt(t / stop))
            if !(step.timeStep > 0 && step.timeStep <= cap && step.timeStep <= 0.001 * scale) {
                Issue.record("Step outside grid at index \(index)")
                return
            }
        }
    }

    @Test func restartUsesElapsedSpanAndPreservesTheMinimum() async throws {
        let resolution: UInt32 = 4096
        let rise = 1e-12
        let minimum = 1e-18
        let tau = 1e-4
        let (result, out) = try await run(resolution, capacitance: 1e-7, stop: 0.0005)
        let edge = try #require(result.timePoints.firstIndex(of: rise))
        let restart = result.acceptedSteps[edge]
        #expect(restart.previousTimeStep == nil)
        #expect(restart.timeStep == max(minimum, rise * (2 / Double(resolution))))
        let a = rise / tau
        let initial = a * (0.5 - a / 6 + a * a / 24)
        for index in [edge + 1, edge + 2] {
            let elapsed = result.timePoints[index] - rise
            let expected = initial - (1 - initial) * expm1(-elapsed / tau)
            let actual = try result.voltage(at: out, timeIndex: index)
            #expect(abs(actual - expected) <= 1e-9 * expected)
        }
        let (limited, _) = try await run(128, stop: 8e-12, minimum: 2e-14)
        let limitedEdge = try #require(limited.timePoints.firstIndex(of: rise))
        #expect(limited.acceptedSteps[limitedEdge].timeStep == 2e-14)
    }

    @Test func delayedRampLimitsBothRestarts() async throws {
        let delay = 1e-3
        let rise = 1e-6
        let end = delay + rise
        let fraction = 2.0 / 4096
        let width = end - delay
        let (result, out) = try await run(4096, delay: delay, rise: rise)
        for time in [delay, end] {
            let index = try #require(result.timePoints.firstIndex(of: time))
            let restart = result.acceptedSteps[index]
            #expect(restart.previousTimeStep == nil)
            #expect(restart.timeStep > 0 && restart.timeStep <= width * fraction)
        }
        let first = try #require(result.timePoints.firstIndex(of: delay))
        let last = try #require(result.timePoints.firstIndex(of: end))
        let localCap = 0.005 * fraction * sqrt(width / 0.005)
        let largest = try #require(result.acceptedSteps[first..<last].map(\.timeStep).max())
        #expect(largest <= localCap)
        let observed = try result.voltage(at: out, timeIndex: last)
        let ratio = rise / 1e-3
        let expected = 1 + expm1(-ratio) / ratio
        #expect(abs(observed - expected) <= 1e-9)
    }

    @Test func shortRampUsesRecordedTimeForEulerCurrent() async throws {
        let delay = 1e-3
        let rise = 1e-12
        let capacitance = 1e-15
        let (result, out) = try await run(4096, delay: delay, rise: rise,
            capacitance: capacitance, stop: delay + 2 * rise, minimum: 1e-22)
        let edge = try #require(result.timePoints.firstIndex(of: delay))
        for index in edge..<(edge + 2) {
            let step = result.acceptedSteps[index]
            let time = result.timePoints[index]
            let end = result.timePoints[index + 1]
            let elapsed = end - time
            #expect(step.method == .backwardEuler)
            #expect(step.timeStep == elapsed)
            #expect(time + elapsed / 4 - time == elapsed / 4)
            #expect(time + elapsed / 2 - time == elapsed / 2)
            let initial = try result.voltage(at: out, timeIndex: index)
            let voltage = try result.voltage(at: out, timeIndex: index + 1)
            let source = (end - delay) / rise
            let current = capacitance * (voltage - initial) / elapsed
            #expect(abs((source - voltage) / 1000 - current) < 1e-15)
        }
        #expect(result.timePoints.contains(delay + rise))
        #expect(result.timePoints.last == delay + 2 * rise)
    }

    @Test func clockAlignmentPreservesCapsAndForcedEndpoints() {
        let base = 1.0
        let tick = base.ulp
        let end = base + 11 * tick
        var schedule = BreakpointManager()
        schedule.addBreakpoints([base, end])
        _ = schedule.constrainTimeStep(currentTime: base, proposedStep: tick)
        func aligned(_ ticks: Double, minimum: Double = 1, stop: Double = 2, bootstrap: Bool = true) -> Double {
            schedule.clockAlignedStep(at: base, proposedStep: ticks * tick,
                minimum: minimum * tick, stop: stop, bootstrap: bootstrap)
        }
        #expect(aligned(7.75) == 4 * tick)
        #expect(aligned(7.75, bootstrap: false) == 7 * tick)
        #expect(aligned(7.75, minimum: 5) == 7 * tick)
        #expect(aligned(7.75, minimum: 7.5) == 7.75 * tick)
        #expect(aligned(11) == end - base)
        #expect(aligned(7, stop: base + 7 * tick) == 7 * tick)

        let crossing = BreakpointManager()
        let time = base.nextDown
        let step = crossing.clockAlignedStep(at: time, proposedStep: 8 * tick,
            minimum: tick, stop: 2, bootstrap: true)
        #expect(step == 7.5 * tick)
        #expect(time + step - time == step)
    }

    @Test func shortRampProtectsQuarterStep() {
        let boundary = 1.0
        for time in [boundary.nextDown, boundary, boundary.nextUp] {
            var schedule = BreakpointManager()
            let end = time + 32 * time.ulp
            schedule.addBreakpoints([end, time, time, 0.0])
            let fraction = 2 / Double(UInt32.max)
            let step = schedule.gradedRestartLimit(at: time, fraction: fraction)
            #expect(time < time + step / 4)
            #expect(time + step / 4 < time + step / 2)
            #expect(time + step / 2 < time + step)
            #expect(time + step <= end)
            let repeated = schedule.gradedRestartLimit(at: time, fraction: fraction)
            #expect(repeated == step)
            let clipped = schedule.constrainTimeStep(currentTime: time, proposedStep: 1)
            #expect(clipped == end - time)
        }
    }

    @Test func configuredAndExplicitGridsAgreeOrFail() async throws {
        let direct = try await run(512)
        let configured = try await run(nil, configured: 512)
        let both = try await run(512, configured: 512)
        #expect(direct.0.timePoints == configured.0.timePoints)
        #expect(direct.0.timePoints == both.0.timePoints)
        for value: UInt32 in [1, 513] {
            do {
                _ = try await run(512, configured: value)
                Issue.record("Invalid grid selection completed")
            } catch AnalysisError.invalidConfiguration(let message) {
                #expect(message.contains("gradedGridResolution"))
            }
        }
    }

    @Test func defaultStillUsesTheFirstBreakpoint() async throws {
        let (result, _) = try await run(nil)
        #expect(result.timePoints[1] == 1e-12)
    }

    @Test(arguments: [UInt32(0), 1])
    func invalidResolution(_ value: UInt32) async throws {
        do {
            _ = try await run(value)
            Issue.record("Invalid grid admitted")
        } catch AnalysisError.invalidConfiguration(let reason) {
            #expect(reason.contains("gradedGridResolution"))
        }
    }

    @Test func respectsLimitsAndCancellation() async throws {
        var limits = TransientExecutionLimits.validationFixture
        limits.maximumAcceptedSteps = 1
        do {
            _ = try await run(4096, limits: limits)
            Issue.record("Accepted too many steps")
        } catch TransientExecutionError.limitExceeded(let resource, let limit, let requested) {
            #expect(resource == "acceptedSteps" && limit == 1 && requested == 2)
        }
        let token = CancellationToken()
        token.cancel()
        do {
            _ = try await run(4096, token: token)
            Issue.record("Cancelled grid completed")
        } catch AnalysisError.cancelled {}
    }
}
