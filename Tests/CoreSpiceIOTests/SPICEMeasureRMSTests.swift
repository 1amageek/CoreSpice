import CoreSpiceIO
import Testing

@Suite
struct SPICEMeasureRMSTests {
    private func rms(
        _ points: [Double], _ values: [Double], from: Double? = nil, to: Double? = nil
    ) throws -> Double {
        let waveform = WaveformData(
            metadata: SimulationMetadata(
                title: "RMS", analysisType: .transient, pointCount: points.count, variableCount: 1
            ),
            sweepVariable: .time(), sweepValues: points,
            variables: [.voltage(node: "out", index: 0)], realData: values.map { [$0] }
        )
        let measurement = MeasureSpec(
            analysisType: .transient, resultName: "effective",
            measureType: .rms(
                variable: .voltage(node: "out", reference: nil),
                from: from.map { .numeric($0) }, to: to.map { .numeric($0) }
            )
        )
        let result = try SPICEMeasureEvaluator().evaluate(measure: measurement, waveform: waveform)
        #expect(result.unit == "V")
        return result.value
    }

    @Test func linearSubdivisionAndCrossing() throws {
        let reference = (1.0 / 3).squareRoot()
        for grid in [[0.0, 1], [0, 0.001, 0.25, 0.99, 1]] {
            let ramp = try rms(grid, grid)
            let crossing = try rms(grid, grid.map { 2 * $0 - 1 })
            #expect(abs(ramp - reference) <= 2e-15)
            #expect(abs(crossing - reference) <= 2e-15)
        }
    }

    @Test func clippedUnequalSegments() throws {
        // Two linear segments, with clipped endpoints 1 and 0.
        let value = try rms([0, 1, 5], [0, 2, -2], from: 0.5, to: 3)
        #expect(abs(value - (23.0 / 15).squareRoot()) <= 2e-15)
    }

    @Test func finiteRangeAndTinyDurations() throws {
        for value in [Double.leastNonzeroMagnitude, 1e-200, 1e200, Double.greatestFiniteMagnitude] {
            let result = try rms([0, 1], [-value, -value])
            #expect(result == value)
        }
        let pulse = try rms([0, 1e-300, 1e300], [1e300, 0, 0])
        #expect(abs(pulse - (1.0 / 3).squareRoot()) <= 2e-15)
    }

    @Test func clippedExtremeSlopesAndCoordinates() throws {
        let peak = Double.greatestFiniteMagnitude
        let slope = try rms([0, 1], [-peak, peak], from: 0.25, to: 0.75)
        let wide = try rms([-peak, peak], [-1, 1], from: 0, to: peak)
        #expect(abs(slope / peak - (1.0 / 12).squareRoot()) <= 2e-15)
        #expect(abs(wide - (1.0 / 3).squareRoot()) <= 2e-15)
        let zero = try rms([0, 1, 2], [0, 0, 0])
        #expect(zero == 0)
    }

    @Test func ambiguousAndUnrepresentableInputsFail() {
        #expect(throws: SPICEMeasurementError.self) { try rms([0], [1]) }
        #expect(throws: SPICEMeasurementError.self) { try rms([0, 1, 1], [1, 2, 4]) }
        #expect(throws: SPICEMeasurementError.self) { try rms([0, 2, 1], [1, 2, 4]) }
        #expect(throws: SPICEMeasurementError.self) { try rms([0, 1], [1, .infinity]) }
        #expect(throws: SPICEMeasurementError.self) { try rms([0, 1], [1, 2], from: 1, to: 1) }
        #expect(throws: SPICEMeasurementError.self) { try rms([0, 1], [1, 2], to: 2) }
        #expect(throws: SPICEMeasurementError.self) {
            try rms([0, 1, 10], [.leastNonzeroMagnitude, 0, 0])
        }
    }
}
