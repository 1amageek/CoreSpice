import CoreSpiceIO
import Testing

@Suite
struct SPICEMeasureCrossingTests {
    private let voltage = OutputVariable.voltage(node: "out", reference: nil)
    private let signal = ParsedExpression.functionCall(name: "V", arguments: [.identifier("out")])

    private func measure(
        _ type: MeasureType, _ axis: [Double], _ samples: [Double], dc: Bool = false
    ) throws -> Double {
        let waveform = WaveformData(
            metadata: SimulationMetadata(
                title: "Crossing", analysisType: dc ? .dc : .transient, pointCount: axis.count, variableCount: 1
            ),
            sweepVariable: .time(), sweepValues: axis,
            variables: [.voltage(node: "out", index: 0)], realData: samples.map { [$0] }
        )
        let spec = MeasureSpec(analysisType: dc ? .dc : .transient, resultName: "cross", measureType: type)
        let result = try SPICEMeasureEvaluator().evaluate(measure: spec, waveform: waveform)
        return result.value
    }

    private func when(_ threshold: Double) -> MeasureType {
        .when(condition: .binaryOperation(.equal, signal, .literal(threshold)), target: nil)
    }

    @Test func numericExpressionAndIndexBoundaries() throws {
        let truncated = ParsedExpression.functionCall(name: "int", arguments: [signal])
        let zero = ParsedExpression.binaryOperation(.equal, truncated, .literal(0))
        #expect(try measure(.when(condition: zero, target: nil), [0, 1], [-0x1p64, 0x1p64]) == 0.5)
        let at = ParsedExpression.functionCall(name: "int", arguments: [.literal(1.9)])
        #expect(try measure(.find(variable: voltage, at: .expression(at)), [0, 2], [0, 4]) == 2)
        for function in ["V", "I"] {
            let index = ParsedExpression.functionCall(name: function, arguments: [.literal(0x1p63)])
            let condition = ParsedExpression.binaryOperation(.equal, index, .literal(0))
            #expect(throws: SPICEMeasurementError.self) {
                try measure(.when(condition: condition, target: nil), [0, 1], [0, 1])
            }
        }
    }

    @Test func finiteEndpointsAndCancellation() throws {
        let peak = Double.greatestFiniteMagnitude
        let tiny = Double.leastNonzeroMagnitude
        #expect(try measure(when(0), [0, 1], [-peak, peak]) == 0.5)
        #expect(try measure(when(peak), [0, 1], [-peak, peak]) == 1)
        #expect(try measure(when(1), [-peak, peak], [-peak, peak]) == 1)
        #expect(try measure(when(-1), [-peak, peak], [peak, -peak]) == 1)
        #expect(try measure(when(tiny), [-peak, peak], [-peak, peak]) == tiny)
        #expect(try measure(when(0), [0, 1e300], [-1e-300, 1e300]) == 1e-300)
        let find = MeasureType.find(variable: voltage, at: .numeric(1))
        #expect(try measure(find, [-peak, peak], [-peak, peak]) == 1)
        let target = MeasureType.when(condition: .binaryOperation(.equal, signal, .literal(1)), target: signal)
        #expect(try measure(target, [-peak, peak], [-peak, peak]) == 1)
    }

    @Test func sampledEventUsesTheOriginalSegmentFraction() throws {
        let condition = ParsedExpression.binaryOperation(.equal, signal, .literal(0))
        let target = MeasureType.when(condition: condition, target: signal)
        let peak = Double.greatestFiniteMagnitude
        #expect(try measure(target, [1, 1.nextUp], [-peak, peak]) == 0)
        #expect(try measure(target, [1.nextUp, 1], [-1, 3], dc: true) == 0)
        #expect(try measure(target, [0, .leastNonzeroMagnitude], [-3, 1]) == 0)
        let reference = ParsedExpression.functionCall(name: "V", arguments: [.identifier("ref")])
        let moving = ParsedExpression.binaryOperation(.equal, signal, reference)
        let waveform = WaveformData(
            metadata: SimulationMetadata(title: "Sample", analysisType: .transient, pointCount: 2, variableCount: 3),
            sweepVariable: .time(), sweepValues: [1, 1.nextUp],
            variables: [.voltage(node: "out", index: 0), .voltage(node: "ref", index: 1),
                        .voltage(node: "bad", index: 2)],
            realData: [[-peak, peak, 0], [peak, 0, .nan]]
        )
        let evaluator = SPICEMeasureEvaluator()
        let spec = MeasureSpec(
            analysisType: .transient, resultName: "sample", measureType: .when(condition: moving, target: reference)
        )
        let result = try evaluator.evaluate(measure: spec, waveform: waveform)
        #expect(result.value == peak / 3)
        let bad = ParsedExpression.functionCall(name: "V", arguments: [.identifier("bad")])
        let invalid = MeasureSpec(
            analysisType: .transient, resultName: "invalid", measureType: .when(condition: moving, target: bad)
        )
        #expect(throws: SPICEMeasurementError.self) {
            try evaluator.evaluate(measure: invalid, waveform: waveform)
        }
    }

    @Test func intervalsRoundOnceAfterExactOrdering() throws {
        let rise = MeasureType.riseTime(variable: voltage, lowThreshold: 2, highThreshold: 4)
        let fall = MeasureType.fallTime(variable: voltage, highThreshold: 8, lowThreshold: 6)
        let axis = [1.0, 1.nextUp]
        #expect(try measure(rise, axis, [0, 10]) == Double.ulpOfOne / 5)
        #expect(try measure(fall, axis, [10, 0]) == Double.ulpOfOne / 5)
        #expect(try measure(rise, [0, .leastNonzeroMagnitude], [0, 10]) == 0)
        let peak = Double.greatestFiniteMagnitude
        let wide = MeasureType.riseTime(variable: voltage, lowThreshold: -peak / 2, highThreshold: peak / 2)
        #expect(try measure(wide, [-peak, peak], [-peak, peak]) == peak)
        #expect(throws: SPICEMeasurementError.self) {
            try measure(rise, [-peak, peak], [2, 4])
        }
        let delay = MeasureType.delay(
            variable1: voltage, value1: .numeric(2), variable2: voltage, value2: .numeric(4)
        )
        #expect(try measure(delay, [1, 1.nextUp, 2, 3], [0, 10, 10, 0]) == Double.ulpOfOne / 5)
        #expect(try measure(delay, [0, 1, 2], [2, 2, 4]) == 2)
    }

    @Test func roundingAndDirection() throws {
        let tiny = Double.leastNonzeroMagnitude
        #expect(try measure(when(0), [0, tiny], [-1, 1]) == 0)
        #expect(try measure(when(0), [tiny, 2 * tiny], [-1, 1]) == 2 * tiny)
        #expect(try measure(when(0), [1, 1.nextUp], [-1, 1]) == 1)
        #expect(try measure(when(0), [2, 1], [3, -1], dc: true) == 1.25)
        #expect(try measure(when(0), [2, 3], [0, 0]) == 2)
        let rise = MeasureType.riseTime(variable: voltage, lowThreshold: -5e307, highThreshold: 5e307)
        let fall = MeasureType.fallTime(variable: voltage, highThreshold: 5e307, lowThreshold: -5e307)
        #expect(try measure(rise, [0, 1], [-1e308, 1e308]) == 0.5)
        #expect(try measure(fall, [0, 1], [1e308, -1e308]) == 0.5)
    }

    @Test func twoMovingSignalsAndMismatchedStorage() throws {
        let peak = Double.greatestFiniteMagnitude
        let waveform = WaveformData(
            metadata: SimulationMetadata(
                title: "Moving threshold", analysisType: .transient, pointCount: 2, variableCount: 2
            ),
            sweepVariable: .time(), sweepValues: [1, 7],
            variables: [.voltage(node: "out", index: 0), .voltage(node: "ref", index: 1)],
            realData: [[-peak, peak], [peak, 0]]
        )
        let reference = ParsedExpression.functionCall(name: "V", arguments: [.identifier("ref")])
        let spec = MeasureSpec(
            analysisType: .transient, resultName: "moving",
            measureType: .when(condition: .binaryOperation(.greaterThan, signal, reference), target: nil)
        )
        let result = try SPICEMeasureEvaluator().evaluate(measure: spec, waveform: waveform)
        #expect(result.value == 5)
        #expect(throws: SPICEMeasurementError.self) {
            try measure(when(0), [0, 1, 2], [-1, 1])
        }
    }

    @Test func expressionReadsUseRealComponentsAndLocalColumnOrder() throws {
        let metadata = SimulationMetadata(title: "Operands", analysisType: .transient, pointCount: 2, variableCount: 3)
        let difference = ParsedExpression.functionCall(name: "v", arguments: [.identifier("OUT"), .identifier("ref")])
        let current = ParsedExpression.functionCall(name: "i", arguments: [.identifier("V1")])
        let sum = ParsedExpression.binaryOperation(.add, difference, current)
        let spec = MeasureSpec(
            analysisType: .transient, resultName: "edge",
            measureType: .when(condition: .binaryOperation(.equal, sum, .literal(2)), target: nil)
        )
        let real = try WaveformData(
            validatingMetadata: metadata, sweepVariable: .time(), sweepValues: [0, 4],
            variables: [.voltage(node: "out", index: 0), .voltage(node: "ref", index: 1), .current(device: "v1", index: 2)],
            realRowMajorData: [1, 2, 1, 5, 2, 1], pointCount: 2, variableCount: 3
        )
        let complex = WaveformData(
            metadata: metadata, sweepVariable: .time(), sweepValues: [0, 4],
            variables: [.current(device: "v1", index: 0), .voltage(node: "out", index: 1), .voltage(node: "ref", index: 2)],
            complexData: [[(1, 6), (2, 4), (2, 1)], [(1, 7), (6, 8), (2, 0)]]
        )
        let evaluator = SPICEMeasureEvaluator()
        #expect(try evaluator.evaluate(measure: spec, waveform: real).value == 2)
        #expect(try evaluator.evaluate(measure: spec, waveform: complex).value == 1)
    }

    @Test func selectedBranchChecksTheWholeColumnOnlyOnFirstUse() throws {
        let grounded = ParsedExpression.functionCall(name: "V", arguments: [.identifier("out"), .literal(0)])
        let missing = ParsedExpression.functionCall(name: "I", arguments: [.identifier("absent")])
        let selected = ParsedExpression.conditional(condition: .literal(1), then: grounded, else: missing)
        let condition = ParsedExpression.binaryOperation(.equal, selected, .literal(0))
        #expect(try measure(.when(condition: condition, target: nil), [0, 1], [-1, 1]) == 0.5)
        let firstOnly = ParsedExpression.conditional(condition: .identifier("time"), then: .literal(1), else: signal)
        let spec = MeasureSpec(
            analysisType: .transient, resultName: "edge",
            measureType: .when(condition: .binaryOperation(.equal, firstOnly, .literal(0)), target: nil)
        )
        let ragged = WaveformData(
            metadata: SimulationMetadata(title: "Ragged", analysisType: .transient, pointCount: 2, variableCount: 1),
            sweepVariable: .time(), sweepValues: [0, 1],
            variables: [.voltage(node: "out", index: 0)], realData: [[-1], []]
        )
        do {
            _ = try SPICEMeasureEvaluator().evaluate(measure: spec, waveform: ragged)
            Issue.record("A selected column with missing rows was accepted")
        } catch let SPICEMeasurementError.variableNotFound(name) {
            #expect(name == "V(out)")
        }
    }

    @Test func explicitEventReportsCardinalityAndKeepsTheSampleUnit() throws {
        #expect(MeasurementCrossing(direction: .fall, ordinal: 0) == nil)
        let falling = try #require(MeasurementCrossing(direction: .fall, ordinal: 2))
        let condition = ParsedExpression.binaryOperation(.equal, signal, .literal(0))
        let sample = MeasureType.event(condition: condition, variable: voltage, selection: falling)
        #expect(try measure(sample, [0, 1, 2, 3], [1, -1, 1, -1]) == 0)
        do {
            _ = try measure(sample, [0, 1, 2], [1, -1, 1])
            Issue.record("Unavailable second falling edge returned a sample")
        } catch let SPICEMeasurementError.eventNotFound(name, _, selection, matched) {
            #expect(name == "cross")
            #expect(selection == falling)
            #expect(matched == 1)
        }
    }

    @Test func invalidTailCannotBeHiddenByAnEarlyCrossing() {
        for axis in [[0.0, 1, 1], [0, 1, 0], [0, 1, .infinity]] {
            #expect(throws: SPICEMeasurementError.self) {
                try measure(when(0), axis, [-1, 1, 2])
            }
        }
        #expect(throws: SPICEMeasurementError.self) {
            try measure(when(0), [0, 1, 2], [-1, 1, .nan])
        }
        #expect(throws: SPICEMeasurementError.self) {
            try measure(when(2), [0, 1], [-1, 1])
        }
    }
}
