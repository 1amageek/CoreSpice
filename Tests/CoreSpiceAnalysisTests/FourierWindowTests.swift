import Testing
import CoreSpiceCompile
import CoreSpiceEvent
import CoreSpiceIR
import CoreSpiceDevices
@testable import CoreSpiceAnalysis

@Suite(.timeLimit(.minutes(1)))
struct FourierWindowTests {
    @Test func conflictingBindingsFailBeforeTransient() async throws {
        let (netlist, output) = try CircuitFactory.resistiveDivider(v: 5, r1: 1000, r2: 1000)
        let (plan, devices) = try CircuitFactory.compile(netlist)
        let branch = try #require(plan.ir.branches.first)
        let buffered = try BufferingObserver(capacity: 100)
        let analysis = FourierAnalysis(
            fundamentalFrequency: 1000, harmonicCount: 3,
            outputs: [.init(variable: .nodeVoltage(output), name: "alias"),
                      .init(variable: .branchCurrent(branch), name: "alias")],
            transientConfig: .init(stopTime: 0.002, executionLimits: .validationFixture)
        )
        do {
            _ = try await analysis.run(plan: plan, devices: devices, solver: SparseLUSolver(),
                observer: EventDispatcher(observers: [buffered]), cancellation: CancellationToken())
            Issue.record("Conflicting Fourier bindings overwrote a result")
        } catch let error as AnalysisError {
            guard case .invalidConfiguration(let reason) = error else { throw error }
            #expect(reason.contains("alias"))
        }
        #expect(!buffered.events.contains { event in
            if case .analysisStarted(let info) = event { return info.type == .tran }
            return false
        })
    }

    @Test func ordinarySliceUsesLogicalSampleOrdinals() {
        let times = [0.0, 1, 2, 3]
        let values = [90.0, 0, 10, 20, 30][1...]
        let rows = FourierAnalysis.extractLastPeriod(timePoints: times, values: values, period: 1.5)
        #expect(rows.map(\.time) == [1.5, 2, 3])
        #expect(rows.map(\.value) == [15, 20, 30])
    }

    @Test func invalidWindowNeverProducesPartialSamples() {
        let analysis = FourierAnalysis(
            fundamentalFrequency: 1, harmonicCount: 3, outputNodes: [],
            transientConfig: .init(stopTime: 2, executionLimits: .validationFixture)
        )
        for (times, period) in [
            ([1.5, 2.0], 1.0), ([0, 0, 1], 1), ([0, 1, 0.5, 2], 1),
            ([0, .nan, 2], 1), ([0, 1], 0), ([0, 1], Double.infinity),
            ([0, 1e100], 1)
        ] {
            let values = [Double](repeating: 1, count: times.count)
            let ordinary = FourierAnalysis.extractLastPeriod(timePoints: times, values: values, period: period)
            #expect(ordinary.isEmpty)
            #expect(throws: AnalysisError.self) {
                try analysis.extractPairedLastPeriod(
                    timePoints: times, high: values, low: [Double](repeating: 0, count: values.count),
                    period: period, checkCancellation: {}
                )
            }
        }
        let extra = FourierAnalysis.extractLastPeriod(timePoints: [0, 1], values: [2.0, 3, 4], period: 1)
        #expect(extra.isEmpty)
        let short = FourierAnalysis.extractLastPeriod(timePoints: [0, 1], values: [2.0], period: 1)
        #expect(short.isEmpty)
    }

    @Test func fixedReferenceCancelsOnlyOverACompletePeriod() throws {
        let analysis = FourierAnalysis(
            fundamentalFrequency: 1, harmonicCount: 3, outputNodes: [],
            transientConfig: .init(stopTime: 1, executionLimits: .validationFixture)
        )
        let samples = [0, 0.125, 0.5, 0.93, 1.0].map { (time: $0, value: 2.5) }
        let full = analysis.computeHarmonics(waveform: samples, period: 1)
        #expect(full.count == 4)
        #expect(full.dropFirst().allSatisfy { $0.magnitude == 0 && $0.normalizedMagnitude == 0 })
        #expect(FourierAnalysis.distortionPercent(full, checkCancellation: {}) == 0)
        let partial = analysis.computeHarmonics(waveform: Array(samples.prefix(3)), period: 1)
        let first = try #require(partial.first { $0.harmonic == 1 })
        #expect(abs(first.magnitude - 5 / Double.pi) < 1e-14)
    }

    @Test func triangleAmplitudesRetainHarmonicRatios() throws {
        let analysis = FourierAnalysis(
            fundamentalFrequency: 1, harmonicCount: 3, outputNodes: [],
            transientConfig: .init(stopTime: 1, executionLimits: .validationFixture)
        )
        for amplitude in [1e-200, 1e-40, 1, 1e200] {
            let values = [0.0, amplitude, 0, -amplitude, 0]
            let samples = values.enumerated().map { (time: Double($0.offset) / 4, value: $0.element) }
            let ordinary = analysis.computeHarmonics(waveform: samples, period: 1)
            let paired = try samples.map { (time: $0.time, value: try CompensatedValue(high: $0.value)) }
            let compensated = try analysis.computePairedHarmonics(waveform: paired, period: 1)
            for spectrum in [ordinary, compensated] {
                let first = try #require(spectrum.first { $0.harmonic == 1 })
                let third = try #require(spectrum.first { $0.harmonic == 3 })
                #expect(abs(first.magnitude / amplitude - 8 / (Double.pi * Double.pi)) <= 2e-14)
                #expect(first.normalizedMagnitude == 1)
                let distortion = FourierAnalysis.distortionPercent(spectrum, checkCancellation: {})
                #expect(abs(distortion - 100.0 / 9) <= 2e-12)
                #expect(abs(third.normalizedMagnitude - 1.0 / 9) <= 2e-14)
            }
        }
    }
}
