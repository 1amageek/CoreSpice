import Testing
@testable import CoreSpiceAnalysis
import CoreSpiceCompile
import CoreSpiceDevices
import CoreSpiceIR
import CoreSpiceEvent

@Suite struct NoisePowerTests {
    private func analyze(gain: Double) async throws -> NoiseResult {
        var netlist = Netlist()
        _ = netlist.node("in")
        _ = netlist.node("mid")
        let out = netlist.node("out")
        _ = netlist.branch()
        _ = netlist.branch()
        try netlist.addInstance(name: "V1", typeName: "vsource", nodes: ["in", "0"],
                                parameters: ["v": .real(0)])
        try netlist.addInstance(name: "R1", typeName: "resistor", nodes: ["in", "mid"],
                                parameters: ["r": .real(1000)])
        try netlist.addInstance(name: "E1", typeName: "vcvs", nodes: ["out", "0", "mid", "0"],
                                parameters: ["e": .real(gain)])
        let (plan, devices) = try CircuitFactory.compile(netlist)
        let analysis = NoiseAnalysis(outputNode: out, inputSourceName: "V1",
                                     sweep: .linear(start: 1, stop: 2, points: 2))
        return try await analysis.run(plan: plan, devices: devices, solver: SparseLUSolver(),
                                      observer: nil, cancellation: CancellationToken())
    }

    @Test(arguments: [1.0, 1e154, 1e155, 1e160, 1e-150])
    func thermalNoise(gain: Double) async throws {
        let result = try await analyze(gain: gain)
        let density = 4 * 1.380649e-23 * OperatingConditions.nominal.temperatureKelvin * 1000
        let expected = density * gain * gain
        #expect(result.outputNoiseDensity.count == 2)
        for value in result.outputNoiseDensity {
            #expect(value > 0 && abs(value / expected - 1) < 1e-13)
        }
        for value in result.inputReferredNoiseDensity {
            #expect(abs(value / density - 1) < 1e-13)
        }
        #expect(abs(result.integratedOutputNoise / expected.squareRoot() - 1) < 1e-13)
    }

    @Test(arguments: [0.0, 1e-160, 1e164])
    func invalidTransfer(gain: Double) async throws {
        do {
            _ = try await analyze(gain: gain)
            Issue.record("Expected a noise analysis failure")
        } catch AnalysisError.invalidConfiguration(let message) {
            #expect(message.contains(gain == 0 ? "zero transfer" : "noise power range"))
        }
    }

    @Test func complexTransfersAndInputRange() throws {
        var sum = NoisePower()
        let large = try sum.addTransferred(density: 1e-300, real: -1e200, imaginary: 1e200)
        #expect(abs(large / 2e100 - 1) < 1e-14)
        let small = try sum.addTransferred(density: 1e300, real: 0, imaginary: -1e-200)
        #expect(abs(small / 1e-100 - 1) < 1e-14)
        try sum.addOutput(2e100)
        let input = try sum.referred(real: 1e200, imaginary: -1e200)
        #expect(abs(input / 2e-300 - 1) < 1e-14)
        #expect(throws: AnalysisError.self) { try sum.referred(real: 1e-200, imaginary: 0) }
        #expect(throws: AnalysisError.self) { try sum.referred(real: 1e300, imaginary: 0) }
        #expect(throws: AnalysisError.self) {
            try sum.addTransferred(density: 0, real: .infinity, imaginary: 0)
        }
    }

    @Test func bandPowerRange() throws {
        let high = try NoisePower.integratedRMS(frequencies: [1, 5], noiseDensity: [1e308, 1e308])
        #expect(high == 2e154)
        let tiny = Double.leastNonzeroMagnitude
        let low = try NoisePower.integratedRMS(frequencies: [0, tiny], noiseDensity: [tiny, tiny])
        #expect(low == tiny)
        let single = try NoisePower.integratedRMS(frequencies: [1], noiseDensity: [1e308])
        #expect(single == 0)
        let zero = try NoisePower.integratedRMS(frequencies: [1, 2], noiseDensity: [0, 0])
        #expect(zero == 0)
        #expect(throws: AnalysisError.self) {
            try NoisePower.integratedRMS(frequencies: [2, 1], noiseDensity: [1, 1])
        }
    }
}
