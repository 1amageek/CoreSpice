import CoreSpiceIO
import Testing

@Suite
struct SPICEMeasureAreaTests {
    private func measure(
        _ axis: [Double], _ values: [Double], mean: Bool, from: Double? = nil, to: Double? = nil
    ) throws -> Double {
        let waveform = WaveformData(
            metadata: SimulationMetadata(
                title: "Area", analysisType: .transient, pointCount: axis.count, variableCount: 1
            ),
            sweepVariable: .time(), sweepValues: axis,
            variables: [.voltage(node: "out", index: 0)], realData: values.map { [$0] }
        )
        let variable = OutputVariable.voltage(node: "out", reference: nil)
        let start = from.map { ParsedParameterValue.numeric($0) }
        let end = to.map { ParsedParameterValue.numeric($0) }
        let specification = MeasureSpec(
            analysisType: .transient, resultName: "value",
            measureType: mean
                ? .average(variable: variable, from: start, to: end)
                : .integral(variable: variable, from: start, to: end)
        )
        let result = try SPICEMeasureEvaluator().evaluate(measure: specification, waveform: waveform)
        #expect(result.unit == (mean ? "V" : "V*s"))
        return result.value
    }

    @Test func finiteMeanDespiteUnrepresentableAreaOrWidth() throws {
        let peak = Double.greatestFiniteMagnitude
        #expect(try measure([0, 2], [peak, peak], mean: true) == peak)
        #expect(try measure([-peak, peak], [0.5, 0.5], mean: false) == peak)
        #expect(try measure([-peak, peak], [0.5, 0.5], mean: true) == 0.5)
        #expect(throws: SPICEMeasurementError.self) {
            try measure([0, 2], [peak, peak], mean: false)
        }
    }

    @Test func oneRoundingAfterCancellation() throws {
        let axis = [0.0, 1, 2, 3]
        let values = [1e250, 1, 0, -1e250]
        #expect(try measure(axis, values, mean: false) == 1)
        #expect(try measure(axis, values, mean: true) == 1.0 / 3)
        let tiny = Double.leastNonzeroMagnitude
        #expect(try measure([0, tiny], [0.125, 0.125], mean: true) == 0.125)
        #expect(try measure([0, 2], [0, tiny], mean: false) == tiny)
        #expect(try measure([0, 1], [0, tiny], mean: false) == 0)
        #expect(try measure([0, 1], [tiny, 2 * tiny], mean: false) == 2 * tiny)
    }

    @Test func clippedUnequalSubdivisionsAndInvalidInput() throws {
        for axis in [[0.0, 4], [0, 0.25, 1.75, 3.5, 4]] {
            #expect(try measure(axis, axis, mean: false, from: 1, to: 3) == 4)
            #expect(try measure(axis, axis, mean: true, from: 1, to: 3) == 2)
        }
        for mean in [false, true] {
            for axis in [[0.0, 1, 1, 3], [0, 2, 1, 3], [0, 1, .nan, 3]] {
                #expect(throws: SPICEMeasurementError.self) {
                    try measure(axis, [1, 2, 3, 4], mean: mean, from: 0, to: 0.5)
                }
            }
            #expect(throws: SPICEMeasurementError.self) {
                try measure([0, 1, 2], [1, 2, .infinity], mean: mean, to: 1)
            }
            #expect(throws: SPICEMeasurementError.self) {
                try measure([0, 1], [1, 2], mean: mean, from: 1, to: 1)
            }
        }
    }
}
