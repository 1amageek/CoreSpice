import CoreSpice
import CoreSpiceIO
import CoreSpiceDiodeContracts
import Foundation
import Testing

@Suite("Hierarchical source multiplicity numerical execution", .timeLimit(.minutes(1)))
struct HierarchicalMultiplicityExecutionTests {
    private func execute(_ text: String, diode: Bool = false) async throws -> SPICENativeSimulationOutput {
        let input = try await PreparedNativeExecutionTests().input(text,
            diodeProfile: diode ? .genericDiodeV1 : nil, profile: .pinnedNgspiceNormalV1)
        let native = SPICENativeSimulation()
        let diodeLimits: DiodePreparationLimits?
        if diode {
            diodeLimits = try .init(maximumRetainedBytes: 65536, maximumTemporaryBytes: 4096, maximumWorkUnits: 1024)
        } else { diodeLimits = nil }
        return try await native.execute(native.prepare(input, limits: .init(maximumDeviceCount: 32,
            maximumMatrixDimension: 32, maximumAllocationBytes: 16 * 1024 * 1024,
            diodePreparationLimits: diodeLimits, diodeAnalyses: diode ? [.dc, .ac] : nil)), cancellation: .init())
    }

    @Test func orderedCapacitorFirstMAndMissingMReachNativeACAndTransientAfterSerialization() async throws {
        let cases: [(String, Double)] = [
            ("q={1n*v(out)} m=7 m=11", 7),
            ("q={1n*v(out)}", 3),
            ("c={1n+0*v(out)} m=7 m=11", 7),
            ("c={1n+0*v(out)}", 3),
            ("1n m=7", 3),
            ("m={7} q={1n*v(out)}", 0),
        ]
        for (tail, multiplier) in cases {
            for transient in [false, true] {
                let drive = transient ? "PWL(0 1 1u 2)" : "dc 1 ac 1"
                let analysis = transient ? ".tran 20n 1u" : ".ac lin 1 1k 1k"
                let source = """
                capacitor hierarchy
                .subckt cell out
                C1 out 0 \(tail)
                .ends
                Vdrive out 0 \(drive)
                X1 out cell m=3
                \(analysis)
                .end
                """
                let parsed = try await SPICEIO.parse(source).get()
                for text in [source, SPICESerializer().serialize(parsed)] {
                    let output = try await execute(text)
                    let row = try #require(output.waveform.variables.firstIndex { $0.name.lowercased() == "i(vdrive)" })
                    if transient {
                        let point = output.waveform.pointCount - 1
                        #expect(output.waveform.sweepValues[point] == 1e-6)
                        let current = try #require(output.waveform.realValue(variable: row, point: point))
                        #expect(abs(current + multiplier * 1e-3) < 1e-9, "Capacitor: \(tail)")
                    } else {
                        let current = try #require(output.waveform.complexValue(variable: row, point: 0))
                        #expect(abs(current.imag + 2 * Double.pi * 1000 * 1e-9 * multiplier) < 1e-12,
                            "Capacitor: \(tail)")
                    }
                }
            }
        }
    }

    @Test func sourceDiodeMultiplicityUsesActualPreparationAndPreservesModelGrading() async throws {
        var currents: [(Double, Double)] = []
        for multiplier in [1, 3] {
            let output = try await execute("""
            diode hierarchy
            .options gmin=0
            .model dm D is=1e-14 m=.4 cjo=1n tt=1n
            .subckt leaf out
            D1 out 0 dm m={missing}
            .ends
            .subckt outer out
            Xinner out leaf m=99
            .ends
            Vdrive out 0 dc .2 ac 1
            X1 out outer m=\(multiplier)
            .ac lin 1 1k 1k
            .end
            """, diode: true)
            let receipt = try #require(output.executedModels.first { $0.deviceType == "diode" }?.diodePreparation)
            #expect(receipt.identity.resolved.model.input.value(for: .gradingCoefficient) == 0.4)
            #expect(receipt.identity.resolved.input.multiplicity.value == Double(multiplier))
            #expect(receipt.coldSetupCount == 1)
            let row = try #require(output.waveform.variables.firstIndex { $0.name.lowercased() == "i(vdrive)" })
            let current = try #require(output.waveform.complexValue(variable: row, point: 0))
            currents.append((current.real, current.imag))
        }
        #expect(currents[0].0 < 0 && currents[0].1 < 0)
        #expect(abs(currents[1].0 - 3 * currents[0].0) < 1e-14)
        #expect(abs(currents[1].1 - 3 * currents[0].1) < 1e-12)
    }
}
