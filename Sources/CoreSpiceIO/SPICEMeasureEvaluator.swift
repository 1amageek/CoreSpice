import CoreSpiceParsedIR
import CoreSpiceWaveform
import Foundation

/// Evaluates SPICE `.measure` controls against waveform data.
public struct SPICEMeasureEvaluator: Sendable {

    public init() {}

    /// Evaluates all measurements that match the waveform analysis kind.
    public func evaluate(
        measures: [MeasureSpec],
        waveform: WaveformData
    ) throws -> [SPICEMeasurementResult] {
        guard let matchingAnalysis = waveform.metadata.analysisType.outputAnalysisType else {
            return []
        }
        var results: [SPICEMeasurementResult] = []
        results.reserveCapacity(measures.count)

        for measure in measures where measure.analysisType == matchingAnalysis {
            let result = try evaluate(measure: measure, waveform: waveform)
            results.append(result)
        }

        return results
    }

    /// Evaluates a single measurement.
    public func evaluate(
        measure: MeasureSpec,
        waveform: WaveformData
    ) throws -> SPICEMeasurementResult {
        let value: Double
        let unit: String

        guard waveform.sweepValues.count == waveform.pointCount else {
            throw SPICEMeasurementError.incompatibleWaveforms(measure.resultName, "sweep")
        }
        switch measure.measureType {
        case .find(let variable, let at):
            let series = try realSeries(for: variable, waveform: waveform)
            let x = try numericValue(at, field: "at", measure: measure.resultName)
            value = try interpolate(series: series, at: x)
            unit = series.unit.rawValue

        case .average(let variable, let from, let to), .integral(let variable, let from, let to):
            let series = try realSeries(for: variable, waveform: waveform)
            try validateSamples(series, name: measure.resultName)
            let slice = try slicedSeries(series, from: from, to: to, measureName: measure.resultName)
            guard slice.values.count >= 2 else {
                throw SPICEMeasurementError.insufficientPoints(name: measure.resultName)
            }
            let normalized: Bool
            if case .average = measure.measureType {
                normalized = true
                unit = series.unit.rawValue
            } else {
                normalized = false
                unit = "\(series.unit.rawValue)*\(waveform.sweepVariable.unit.rawValue)"
            }
            value = MeasurementInterpolation.trapezoids(
                sweep: slice.sweepValues, values: slice.values, normalized: normalized
            )

        case .rms(let variable, let from, let to):
            let series = try realSeries(for: variable, waveform: waveform)
            try validateSamples(series, name: measure.resultName)
            let slice = try slicedSeries(series, from: from, to: to, measureName: measure.resultName)
            value = try rms(slice: slice, measureName: measure.resultName)
            unit = series.unit.rawValue

        case .min(let variable, let from, let to):
            let series = try realSeries(for: variable, waveform: waveform)
            let slice = try slicedSeries(series, from: from, to: to, measureName: measure.resultName)
            value = try extrema(slice.values, measureName: measure.resultName).min
            unit = series.unit.rawValue

        case .max(let variable, let from, let to):
            let series = try realSeries(for: variable, waveform: waveform)
            let slice = try slicedSeries(series, from: from, to: to, measureName: measure.resultName)
            value = try extrema(slice.values, measureName: measure.resultName).max
            unit = series.unit.rawValue

        case .peakToPeak(let variable, let from, let to):
            let series = try realSeries(for: variable, waveform: waveform)
            let slice = try slicedSeries(series, from: from, to: to, measureName: measure.resultName)
            let extrema = try extrema(slice.values, measureName: measure.resultName)
            value = extrema.max - extrema.min
            unit = series.unit.rawValue

        case .riseTime(let variable, let lowThreshold, let highThreshold):
            let series = try realSeries(for: variable, waveform: waveform)
            value = try transitionTime(
                series: series,
                firstThreshold: lowThreshold,
                secondThreshold: highThreshold,
                direction: .rising,
                measureName: measure.resultName
            )
            unit = waveform.sweepVariable.unit.rawValue

        case .fallTime(let variable, let highThreshold, let lowThreshold):
            let series = try realSeries(for: variable, waveform: waveform)
            value = try transitionTime(
                series: series,
                firstThreshold: highThreshold,
                secondThreshold: lowThreshold,
                direction: .falling,
                measureName: measure.resultName
            )
            unit = waveform.sweepVariable.unit.rawValue

        case .delay(let first, let start, let second, let stop):
            value = try delay(
                first: first, start: start, trigger: nil, second: second, stop: stop, target: nil,
                waveform: waveform, name: measure.resultName
            )
            unit = waveform.sweepVariable.unit.rawValue

        case .triggeredDelay(let first, let start, let trigger, let second, let stop, let target):
            value = try delay(
                first: first, start: start, trigger: trigger, second: second, stop: stop, target: target,
                waveform: waveform, name: measure.resultName
            )
            unit = waveform.sweepVariable.unit.rawValue

        case .when(let condition, let target):
            (value, unit) = try evaluateEvent(
                condition: condition, variable: target.map(OutputVariable.expression), selection: nil,
                measure: measure, waveform: waveform
            )

        case .event(let condition, let variable, let selection):
            (value, unit) = try evaluateEvent(
                condition: condition, variable: variable, selection: selection,
                measure: measure, waveform: waveform
            )

        case .unsupported(_, _, let reason):
            throw SPICEMeasurementError.unsupportedMeasure(
                name: measure.resultName,
                reason: reason
            )
        }

        guard value.isFinite else {
            throw SPICEMeasurementError.nonFiniteResult(
                name: measure.resultName,
                value: value.description,
                reason: "measurement expressions must produce finite numeric results"
            )
        }

        return SPICEMeasurementResult(
            analysisType: measure.analysisType,
            name: measure.resultName,
            value: value,
            unit: unit
        )
    }

    private func realSeries(
        for variable: OutputVariable,
        waveform: WaveformData
    ) throws -> MeasuredSeries {
        switch variable {
        case .voltage(let node, let reference):
            let primary = try waveformSeries(named: "V(\(node))", waveform: waveform)
            guard let reference else {
                return primary
            }
            if Self.isGround(reference) {
                return primary
            }
            let referenceSeries = try waveformSeries(named: "V(\(reference))", waveform: waveform)
            try ensureCompatible(primary, referenceSeries)
            return MeasuredSeries(
                name: "V(\(node),\(reference))",
                unit: .volt,
                sweepValues: primary.sweepValues,
                values: zip(primary.values, referenceSeries.values).map { pair in pair.0 - pair.1 }
            )

        case .current(let device):
            return try waveformSeries(named: "I(\(device))", waveform: waveform)

        case .magnitude(let inner):
            return try transformedComplexSeries(
                inner,
                waveform: waveform,
                suffix: "_mag",
                unit: nil
            ) { real, imag in
                (real * real + imag * imag).squareRoot()
            }

        case .phase(let inner):
            return try transformedComplexSeries(
                inner,
                waveform: waveform,
                suffix: "_phase",
                unit: .degree
            ) { real, imag in
                atan2(imag, real) * 180.0 / .pi
            }

        case .real(let inner):
            return try transformedComplexSeries(
                inner,
                waveform: waveform,
                suffix: "_real",
                unit: .dimensionless
            ) { real, _ in
                real
            }

        case .imaginary(let inner):
            return try transformedComplexSeries(
                inner,
                waveform: waveform,
                suffix: "_imag",
                unit: .dimensionless
            ) { _, imag in
                imag
            }

        case .dB(let inner):
            return try transformedComplexSeries(
                inner,
                waveform: waveform,
                suffix: "_dB",
                unit: .decibel
            ) { real, imag in
                let magnitude = (real * real + imag * imag).squareRoot()
                return 20.0 * log10(max(magnitude, 1e-300))
            }

        case .power(let device):
            throw SPICEMeasurementError.unsupportedVariable(
                description: "P(\(device))",
                reason: "power waveforms are not generated by CoreSpice WaveformData"
            )

        case .expression(let expression):
            return try expressionSeries(
                for: expression,
                waveform: waveform,
                measureName: variable.descriptionForMeasurement
            )
        }
    }

    private func evaluateEvent(
        condition: ParsedExpression, variable: OutputVariable?, selection: MeasurementCrossing?,
        measure: MeasureSpec, waveform: WaveformData
    ) throws -> (Double, String) {
        let input = try conditionCrossingInput(
            for: condition, waveform: waveform, measureName: measure.resultName
        )
        let crossing = try firstCrossing(
            series: input.series, threshold: input.threshold, comparison: input.comparison,
            allowDescending: measure.analysisType == .dc, selection: selection,
            direction: input.direction, after: nil, measureName: measure.resultName
        )
        guard let variable else { return (crossing.point.coordinate, waveform.sweepVariable.unit.rawValue) }
        let series = try realSeries(for: variable, waveform: waveform)
        try validateSamples(series, name: measure.resultName, allowDescending: measure.analysisType == .dc)
        try ensureCompatible(input.series, series)
        // The exact crossing may lie between two adjacent representable coordinates.
        // Sample the target with the same residuals, before rounding the coordinate.
        let i = crossing.segment
        let value = MeasurementInterpolation.value(
            from: series.values[i], to: series.values[i + 1],
            start: (input.series.values[i], input.comparison?[i] ?? input.threshold),
            end: (input.series.values[i + 1], input.comparison?[i + 1] ?? input.threshold)
        )
        return (value, series.unit.rawValue)
    }

    private func delay(
        first: OutputVariable, start: ParsedParameterValue, trigger: MeasurementCrossing?,
        second: OutputVariable, stop: ParsedParameterValue, target: MeasurementCrossing?,
        waveform: WaveformData, name: String
    ) throws -> Double {
        let input = try realSeries(for: first, waveform: waveform)
        let output = try realSeries(for: second, waveform: waveform)
        let startValue = try numericValue(start, field: "value1", measure: name)
        let stopValue = try numericValue(stop, field: "value2", measure: name)
        let triggerTime = try firstCrossing(
            series: input, threshold: startValue, selection: trigger,
            direction: .any, after: nil, measureName: name
        ).point
        let targetTime = try firstCrossing(
            series: output, threshold: stopValue, selection: target,
            direction: .any, after: target == nil ? triggerTime : nil, measureName: name
        ).point
        guard let duration = targetTime.duration(since: triggerTime) else {
            throw SPICEMeasurementError.invalidRange(name: name, from: triggerTime.coordinate, to: targetTime.coordinate)
        }
        return duration
    }

    private func conditionCrossingInput(
        for expression: ParsedExpression,
        waveform: WaveformData,
        measureName: String
    ) throws -> ConditionCrossingInput {
        if case .binaryOperation(let operation, let lhs, let rhs) = expression,
           operation.isComparison,
           operation != .notEqual {
            let lhsSeries = try expressionSeries(for: lhs, waveform: waveform, measureName: measureName)
            let rhsSeries = try expressionSeries(for: rhs, waveform: waveform, measureName: measureName)
            try ensureCompatible(lhsSeries, rhsSeries)
            let left = MeasuredSeries(
                name: expression.description,
                unit: .dimensionless,
                sweepValues: lhsSeries.sweepValues,
                values: lhsSeries.values
            )
            return ConditionCrossingInput(
                series: left,
                comparison: rhsSeries.values,
                threshold: 0,
                direction: operation.conditionCrossingDirection
            )
        }

        let series = try expressionSeries(for: expression, waveform: waveform, measureName: measureName)
        if expression.returnsBoolean {
            return ConditionCrossingInput(series: series, comparison: nil, threshold: 0.5, direction: .rising)
        }
        return ConditionCrossingInput(series: series, comparison: nil, threshold: 0, direction: .any)
    }

    private func expressionSeries(
        for expression: ParsedExpression,
        waveform: WaveformData,
        measureName: String
    ) throws -> MeasuredSeries {
        var input = MeasurementExpressionInput(waveform: waveform)
        var values: [Double] = []
        values.reserveCapacity(waveform.pointCount)
        for point in 0..<waveform.pointCount {
            let value = try expressionValue(
                expression,
                input: &input,
                point: point,
                measureName: measureName
            )
            values.append(value)
        }
        return MeasuredSeries(
            name: expression.description,
            unit: .dimensionless,
            sweepValues: waveform.sweepValues,
            values: values
        )
    }

    private func expressionValue(
        _ expression: ParsedExpression,
        input: inout MeasurementExpressionInput,
        point: Int,
        measureName: String
    ) throws -> Double {
        switch expression {
        case .literal(let value):
            return value
        case .identifier(let name):
            return try identifierValue(
                name,
                waveform: input.waveform,
                point: point,
                measureName: measureName
            )
        case .unaryOperation(let operation, let inner):
            let value = try expressionValue(inner, input: &input, point: point, measureName: measureName)
            switch operation {
            case .negate:
                return -value
            case .not:
                return value == 0 ? 1 : 0
            case .plus:
                return value
            }
        case .binaryOperation(let operation, let lhs, let rhs):
            let left = try expressionValue(lhs, input: &input, point: point, measureName: measureName)
            let right = try expressionValue(rhs, input: &input, point: point, measureName: measureName)
            return try evaluateBinaryOperation(operation, left, right, measureName: measureName)
        case .functionCall(let name, let arguments):
            return try functionValue(
                name: name,
                arguments: arguments,
                input: &input,
                point: point,
                measureName: measureName
            )
        case .conditional(let condition, let then, let `else`):
            let value = try expressionValue(condition, input: &input, point: point, measureName: measureName)
            return try expressionValue(value != 0 ? then : `else`, input: &input, point: point, measureName: measureName)
        }
    }

    private func identifierValue(
        _ name: String,
        waveform: WaveformData,
        point: Int,
        measureName: String
    ) throws -> Double {
        let lowered = name.lowercased()
        if lowered == waveform.sweepVariable.name.lowercased()
            || lowered == "time" && waveform.sweepVariable.unit == .second
            || (lowered == "freq" || lowered == "frequency") && waveform.sweepVariable.unit == .hertz {
            return waveform.sweepValues[point]
        }
        if lowered == "pi" {
            return .pi
        }
        if let descriptor = waveform.variable(namedCaseInsensitive: name),
           let value = waveform.realValue(variable: descriptor.index, point: point) {
            return value
        }
        if let descriptor = waveform.variable(namedCaseInsensitive: "V(\(name))"),
           let value = waveform.realValue(variable: descriptor.index, point: point) {
            return value
        }
        throw SPICEMeasurementError.unsupportedMeasure(
            name: measureName,
            reason: "measurement expression references unknown identifier '\(name)'"
        )
    }

    private func functionValue(
        name: String,
        arguments: [ParsedExpression],
        input: inout MeasurementExpressionInput,
        point: Int,
        measureName: String
    ) throws -> Double {
        let lowered = name.lowercased()
        if lowered == "v" {
            let nodes = try measurementNodeNames(arguments, function: name, measureName: measureName)
            guard nodes.count == 1 || nodes.count == 2 else {
                throw SPICEMeasurementError.unsupportedMeasure(
                    name: measureName,
                    reason: "V(...) measurement expression expects one node or node/reference pair"
                )
            }
            let primary = try input.sample(named: "V(\(nodes[0]))", at: point)
            guard nodes.count == 2, !Self.isGround(nodes[1]) else { return primary }
            let reference = try input.sample(named: "V(\(nodes[1]))", at: point)
            return primary - reference
        }
        if lowered == "i" {
            let devices = try measurementNodeNames(arguments, function: name, measureName: measureName)
            guard devices.count == 1 else {
                throw SPICEMeasurementError.unsupportedMeasure(
                    name: measureName,
                    reason: "I(...) measurement expression expects one device name"
                )
            }
            return try input.sample(named: "I(\(devices[0]))", at: point)
        }

        let values = try arguments.map {
            try expressionValue($0, input: &input, point: point, measureName: measureName)
        }
        return try evaluateFunction(lowered, values, measureName: measureName)
    }

    private func measurementNodeNames(
        _ arguments: [ParsedExpression],
        function: String,
        measureName: String
    ) throws -> [String] {
        try arguments.map { argument in
            switch argument {
            case .identifier(let name):
                return name
            case .literal(let value):
                guard let index = Int(exactly: value) else {
                    throw SPICEMeasurementError.invalidNumericValue(
                        measure: measureName, field: "\(function) index", value: String(value)
                    )
                }
                return String(index)
            default:
                throw SPICEMeasurementError.unsupportedMeasure(
                    name: measureName,
                    reason: "\(function)(...) measurement expression uses a non-node argument '\(argument)'"
                )
            }
        }
    }

    private func transformedComplexSeries(
        _ variable: OutputVariable,
        waveform: WaveformData,
        suffix: String,
        unit: SIUnit?,
        transform: (_ real: Double, _ imag: Double) -> Double
    ) throws -> MeasuredSeries {
        let baseName = variable.measurementVariableName
        guard let descriptor = waveform.variable(namedCaseInsensitive: baseName) else {
            throw SPICEMeasurementError.variableNotFound(baseName)
        }

        var values: [Double] = []
        values.reserveCapacity(waveform.pointCount)
        for point in 0..<waveform.pointCount {
            guard let complex = waveform.complexValue(variable: descriptor.index, point: point) else {
                throw SPICEMeasurementError.variableNotFound(baseName)
            }
            values.append(transform(complex.real, complex.imag))
        }

        return MeasuredSeries(
            name: baseName + suffix,
            unit: unit ?? descriptor.unit,
            sweepValues: waveform.sweepValues,
            values: values
        )
    }

    private func waveformSeries(
        named name: String,
        waveform: WaveformData
    ) throws -> MeasuredSeries {
        guard let descriptor = waveform.variable(namedCaseInsensitive: name) else {
            throw SPICEMeasurementError.variableNotFound(name)
        }

        var values: [Double] = []
        values.reserveCapacity(waveform.pointCount)
        for point in 0..<waveform.pointCount {
            guard let value = waveform.realValue(variable: descriptor.index, point: point) else {
                throw SPICEMeasurementError.variableNotFound(name)
            }
            values.append(value)
        }

        return MeasuredSeries(
            name: descriptor.name,
            unit: descriptor.unit,
            sweepValues: waveform.sweepValues,
            values: values
        )
    }

    private func slicedSeries(
        _ series: MeasuredSeries,
        from: ParsedParameterValue?,
        to: ParsedParameterValue?,
        measureName: String
    ) throws -> MeasuredSeries {
        guard !series.sweepValues.isEmpty, !series.values.isEmpty else {
            throw SPICEMeasurementError.emptyWaveform(measureName)
        }

        let start = try from.map { try numericValue($0, field: "from", measure: measureName) } ?? series.sweepValues[0]
        let end = try to.map { try numericValue($0, field: "to", measure: measureName) } ?? series.sweepValues[series.sweepValues.count - 1]
        guard start <= end else {
            throw SPICEMeasurementError.invalidRange(name: measureName, from: start, to: end)
        }
        guard start >= series.sweepValues[0], end <= series.sweepValues[series.sweepValues.count - 1] else {
            throw SPICEMeasurementError.rangeOutsideWaveform(name: measureName, from: start, to: end)
        }

        var xValues: [Double] = []
        var yValues: [Double] = []

        try appendBoundaryPoint(start, series: series, xValues: &xValues, yValues: &yValues)
        for index in 0..<series.sweepValues.count {
            let x = series.sweepValues[index]
            if x > start && x < end {
                xValues.append(x)
                yValues.append(series.values[index])
            }
        }
        if end != start {
            try appendBoundaryPoint(end, series: series, xValues: &xValues, yValues: &yValues)
        }

        return MeasuredSeries(
            name: series.name,
            unit: series.unit,
            sweepValues: xValues,
            values: yValues
        )
    }

    private func appendBoundaryPoint(
        _ x: Double,
        series: MeasuredSeries,
        xValues: inout [Double],
        yValues: inout [Double]
    ) throws {
        if let last = xValues.last, last == x {
            return
        }
        let value = try Self.interpolateInRange(series: series, at: x)
        xValues.append(x)
        yValues.append(value)
    }

    private func interpolate(series: MeasuredSeries, at target: Double) throws -> Double {
        guard !series.sweepValues.isEmpty else {
            throw SPICEMeasurementError.emptyWaveform(series.name)
        }
        let first = series.sweepValues[0]
        let last = series.sweepValues[series.sweepValues.count - 1]
        guard target >= min(first, last), target <= max(first, last) else {
            throw SPICEMeasurementError.pointOutsideWaveform(name: series.name, point: target)
        }
        return try Self.interpolateInRange(series: series, at: target)
    }

    private static func interpolateInRange(series: MeasuredSeries, at target: Double) throws -> Double {
        for index in series.sweepValues.indices {
            let x0 = series.sweepValues[index]
            if target == x0 { return series.values[index] }
            guard index + 1 < series.sweepValues.count else { break }
            let x1 = series.sweepValues[index + 1]
            guard target > min(x0, x1), target < max(x0, x1) else { continue }
            let left = series.values[index]
            let right = series.values[index + 1]
            guard x0.isFinite, x1.isFinite, left.isFinite, right.isFinite else {
                throw SPICEMeasurementError.invalidNumericValue(
                    measure: series.name, field: "interpolation", value: "nonfinite endpoint"
                )
            }
            return MeasurementInterpolation.value(
                from: left, to: right, start: (x0, target), end: (x1, target)
            )
        }
        throw SPICEMeasurementError.pointOutsideWaveform(name: series.name, point: target)
    }

    private func validateSamples(
        _ series: MeasuredSeries, name: String, allowDescending: Bool = false
    ) throws {
        let axis = series.sweepValues
        guard axis.count == series.values.count else {
            throw SPICEMeasurementError.incompatibleWaveforms(series.name, "sweep")
        }
        let descending = allowDescending && axis.count >= 2 && axis[1] < axis[0]
        for i in axis.indices {
            guard axis[i].isFinite, series.values[i].isFinite else {
                throw SPICEMeasurementError.invalidNumericValue(
                    measure: name, field: "sample \(i)", value: "\(axis[i]), \(series.values[i])"
                )
            }
            if i > 0, descending ? axis[i] >= axis[i - 1] : axis[i] <= axis[i - 1] {
                throw SPICEMeasurementError.invalidRange(name: name, from: axis[i - 1], to: axis[i])
            }
        }
    }

    private func rms(slice: MeasuredSeries, measureName: String) throws -> Double {
        let width = try rangeWidth(slice, measureName: measureName)
        guard width.isFinite else {
            throw SPICEMeasurementError.invalidNumericValue(
                measure: measureName, field: "window width", value: width.description
            )
        }

        // Store mean square as a compensated sum times a common power of two.
        // Individual squares and even the duration ratio may exceed Double's range.
        var power = 0
        var sum = 0.0
        var correction = 0.0
        var peak = 0.0
        for i in 1..<slice.values.count {
            let left = slice.values[i - 1]
            let right = slice.values[i]
            let scale = max(abs(left), abs(right))
            guard scale > 0 else { continue }
            peak = max(peak, scale)
            let duration = slice.sweepValues[i] - slice.sweepValues[i - 1]
            let a = left / scale
            let b = right / scale
            let meanSquare = (a * a + a * b + b * b) / 3
            let term = meanSquare * scale.significand * scale.significand
                * duration.significand / width.significand
            let exponent = 2 * scale.exponent + duration.exponent - width.exponent
            if sum == 0 || exponent > power {
                let shift = power - exponent
                sum = Double(sign: .plus, exponent: shift, significand: sum)
                correction = Double(sign: .plus, exponent: shift, significand: correction)
                power = exponent
            }
            let scaled = Double(sign: .plus, exponent: exponent - power, significand: term)
            let increment = scaled - correction
            let next = sum + increment
            correction = (next - sum) - increment
            sum = next
        }
        guard peak > 0 else { return 0 }

        // Use an even exponent before taking the square root, including negative powers.
        let odd = power & 1
        let root = (sum * (odd == 0 ? 1 : 2)).squareRoot()
        let rootPower = (power - odd) / 2
        // Bound roundoff by the proven peak before restoring a near-maximum exponent.
        let peakAtRootPower = Double(sign: .plus, exponent: -rootPower, significand: peak)
        let result = Double(sign: .plus, exponent: rootPower, significand: min(root, peakAtRootPower))
        guard result > 0 else {
            throw SPICEMeasurementError.invalidNumericValue(
                measure: measureName, field: "RMS", value: "below the representable range"
            )
        }
        return result
    }

    private func rangeWidth(_ slice: MeasuredSeries, measureName: String) throws -> Double {
        guard let first = slice.sweepValues.first, let last = slice.sweepValues.last, last > first else {
            throw SPICEMeasurementError.insufficientPoints(name: measureName)
        }
        return last - first
    }

    private func extrema(
        _ values: [Double],
        measureName: String
    ) throws -> (min: Double, max: Double) {
        guard let first = values.first else {
            throw SPICEMeasurementError.emptyWaveform(measureName)
        }
        var minimum = first
        var maximum = first
        for value in values.dropFirst() {
            minimum = min(minimum, value)
            maximum = max(maximum, value)
        }
        return (minimum, maximum)
    }

    private func transitionTime(
        series: MeasuredSeries,
        firstThreshold: Double,
        secondThreshold: Double,
        direction: CrossingDirection,
        measureName: String
    ) throws -> Double {
        let first = try firstCrossing(
            series: series,
            threshold: firstThreshold,
            direction: direction,
            after: nil,
            measureName: measureName
        ).point
        let second = try firstCrossing(
            series: series,
            threshold: secondThreshold,
            direction: direction,
            after: first,
            measureName: measureName
        ).point
        guard let duration = second.duration(since: first) else {
            throw SPICEMeasurementError.invalidRange(name: measureName, from: first.coordinate, to: second.coordinate)
        }
        return duration
    }

    private func firstCrossing(
        series: MeasuredSeries,
        threshold: Double,
        comparison: [Double]? = nil,
        allowDescending: Bool = false,
        selection: MeasurementCrossing? = nil,
        direction: CrossingDirection,
        after: MeasurementInterpolation.Crossing?,
        measureName: String
    ) throws -> (segment: Int, point: MeasurementInterpolation.Crossing) {
        try validateSamples(series, name: measureName, allowDescending: allowDescending)
        guard threshold.isFinite else {
            throw SPICEMeasurementError.invalidNumericValue(
                measure: measureName, field: "threshold", value: threshold.description
            )
        }
        if let comparison {
            guard comparison.count == series.values.count else {
                throw SPICEMeasurementError.incompatibleWaveforms(series.name, "comparison")
            }
            if let index = comparison.firstIndex(where: { !$0.isFinite }) {
                throw SPICEMeasurementError.invalidNumericValue(
                    measure: measureName, field: "comparison sample \(index)", value: comparison[index].description
                )
            }
        }
        guard series.sweepValues.count >= 2 else {
            throw SPICEMeasurementError.insufficientPoints(name: measureName)
        }

        if let selection {
            var count = 0
            var selected: Int?
            for index in 0..<(series.values.count - 1) {
                let y0 = series.values[index]
                let y1 = series.values[index + 1]
                let start = comparison?[index] ?? threshold
                let end = comparison?[index + 1] ?? threshold
                let rising = y0 < start && y1 >= end && selection.direction != .fall && direction != .falling
                let falling = y0 > start && y1 <= end && selection.direction != .rise && direction != .rising
                guard rising || falling else { continue }
                count += 1
                if let ordinal = selection.ordinal, count != ordinal { continue }
                selected = index
                if selection.ordinal != nil { break }
            }
            guard let index = selected else {
                throw SPICEMeasurementError.eventNotFound(
                    name: measureName, variable: series.name, selection: selection, matched: count
                )
            }
            let point = MeasurementInterpolation.Crossing(
                first: series.sweepValues[index], last: series.sweepValues[index + 1],
                start: (series.values[index], comparison?[index] ?? threshold),
                end: (series.values[index + 1], comparison?[index + 1] ?? threshold)
            )
            return (index, point)
        }

        for index in 0..<(series.sweepValues.count - 1) {
            let x0 = series.sweepValues[index]
            let x1 = series.sweepValues[index + 1]
            if let after, x1 <= after.first {
                continue
            }

            let y0 = series.values[index]
            let y1 = series.values[index + 1]
            let reference0 = comparison?[index] ?? threshold
            let reference1 = comparison?[index + 1] ?? threshold
            guard direction.matches(y0, reference0, y1, reference1) else { continue }
            let crossing = MeasurementInterpolation.Crossing(
                first: x0, last: x1, start: (y0, reference0), end: (y1, reference1)
            )
            if let after, x0 <= after.last, crossing.duration(since: after) == nil {
                continue
            }
            return (index, crossing)
        }

        throw SPICEMeasurementError.thresholdNotCrossed(
            name: measureName,
            variable: series.name,
            threshold: threshold
        )
    }

    private func numericValue(
        _ value: ParsedParameterValue,
        field: String,
        measure: String
    ) throws -> Double {
        switch value {
        case .numeric(let numeric):
            guard numeric.isFinite else {
                throw SPICEMeasurementError.invalidNumericValue(
                    measure: measure,
                    field: field,
                    value: numeric.description
                )
            }
            return numeric
        case .expression(.literal(let numeric)):
            guard numeric.isFinite else {
                throw SPICEMeasurementError.invalidNumericValue(
                    measure: measure,
                    field: field,
                    value: numeric.description
                )
            }
            return numeric
        case .boolean(let flag):
            return flag ? 1.0 : 0.0
        case .numericVector:
            throw SPICEMeasurementError.invalidNumericValue(measure: measure, field: field, value: value.description)
        case .string(let text):
            throw SPICEMeasurementError.invalidNumericValue(
                measure: measure,
                field: field,
                value: text
            )
        case .expression(let expression):
            return try constantExpressionValue(expression, field: field, measure: measure)
        }
    }

    private func constantExpressionValue(
        _ expression: ParsedExpression,
        field: String,
        measure: String
    ) throws -> Double {
        switch expression {
        case .literal(let value):
            guard value.isFinite else {
                throw SPICEMeasurementError.invalidNumericValue(
                    measure: measure,
                    field: field,
                    value: value.description
                )
            }
            return value
        case .identifier(let name) where name.lowercased() == "pi":
            return .pi
        case .identifier(let name):
            throw SPICEMeasurementError.invalidNumericValue(
                measure: measure,
                field: field,
                value: name
            )
        case .unaryOperation(let operation, let inner):
            let value = try constantExpressionValue(inner, field: field, measure: measure)
            switch operation {
            case .negate:
                return -value
            case .not:
                return value == 0 ? 1 : 0
            case .plus:
                return value
            }
        case .binaryOperation(let operation, let lhs, let rhs):
            let left = try constantExpressionValue(lhs, field: field, measure: measure)
            let right = try constantExpressionValue(rhs, field: field, measure: measure)
            return try evaluateBinaryOperation(operation, left, right, measureName: measure)
        case .functionCall(let name, let arguments):
            let values = try arguments.map {
                try constantExpressionValue($0, field: field, measure: measure)
            }
            return try evaluateFunction(name.lowercased(), values, measureName: measure)
        case .conditional(let condition, let then, let `else`):
            let value = try constantExpressionValue(condition, field: field, measure: measure)
            return try constantExpressionValue(value != 0 ? then : `else`, field: field, measure: measure)
        }
    }

    private func evaluateBinaryOperation(
        _ operation: BinaryOperator,
        _ left: Double,
        _ right: Double,
        measureName: String
    ) throws -> Double {
        switch operation {
        case .add:
            return left + right
        case .subtract:
            return left - right
        case .multiply:
            return left * right
        case .divide:
            guard right != 0 else {
                throw SPICEMeasurementError.unsupportedMeasure(name: measureName, reason: "division by zero")
            }
            return left / right
        case .power:
            return pow(left, right)
        case .modulo:
            guard right != 0 else {
                throw SPICEMeasurementError.unsupportedMeasure(name: measureName, reason: "modulo by zero")
            }
            return left.truncatingRemainder(dividingBy: right)
        case .equal:
            return left == right ? 1 : 0
        case .notEqual:
            return left != right ? 1 : 0
        case .lessThan:
            return left < right ? 1 : 0
        case .lessOrEqual:
            return left <= right ? 1 : 0
        case .greaterThan:
            return left > right ? 1 : 0
        case .greaterOrEqual:
            return left >= right ? 1 : 0
        case .and:
            return left != 0 && right != 0 ? 1 : 0
        case .or:
            return left != 0 || right != 0 ? 1 : 0
        }
    }

    private func evaluateFunction(
        _ name: String,
        _ values: [Double],
        measureName: String
    ) throws -> Double {
        switch name {
        case "sin":
            try requireArgumentCount(name, values, 1, measureName: measureName)
            return sin(values[0])
        case "cos":
            try requireArgumentCount(name, values, 1, measureName: measureName)
            return cos(values[0])
        case "tan":
            try requireArgumentCount(name, values, 1, measureName: measureName)
            return tan(values[0])
        case "exp":
            try requireArgumentCount(name, values, 1, measureName: measureName)
            return exp(values[0])
        case "log", "ln":
            try requireArgumentCount(name, values, 1, measureName: measureName)
            return log(values[0])
        case "log10":
            try requireArgumentCount(name, values, 1, measureName: measureName)
            return log10(values[0])
        case "sqrt":
            try requireArgumentCount(name, values, 1, measureName: measureName)
            return sqrt(values[0])
        case "abs":
            try requireArgumentCount(name, values, 1, measureName: measureName)
            return abs(values[0])
        case "floor":
            try requireArgumentCount(name, values, 1, measureName: measureName)
            return floor(values[0])
        case "ceil":
            try requireArgumentCount(name, values, 1, measureName: measureName)
            return ceil(values[0])
        case "round", "nint":
            try requireArgumentCount(name, values, 1, measureName: measureName)
            return round(values[0])
        case "int":
            try requireArgumentCount(name, values, 1, measureName: measureName)
            guard values[0].isFinite else {
                throw SPICEMeasurementError.invalidNumericValue(
                    measure: measureName, field: "int argument", value: String(values[0])
                )
            }
            return values[0].rounded(.towardZero)
        case "pow":
            try requireArgumentCount(name, values, 2, measureName: measureName)
            return pow(values[0], values[1])
        case "min":
            guard values.count >= 2 else { throw argumentCountError(name, expected: 2, got: values.count, measureName: measureName) }
            return values.min() ?? 0
        case "max":
            guard values.count >= 2 else { throw argumentCountError(name, expected: 2, got: values.count, measureName: measureName) }
            return values.max() ?? 0
        case "if":
            try requireArgumentCount(name, values, 3, measureName: measureName)
            return values[0] != 0 ? values[1] : values[2]
        case "limit":
            try requireArgumentCount(name, values, 3, measureName: measureName)
            return Swift.min(Swift.max(values[0], values[1]), values[2])
        case "pwr", "pwrs":
            try requireArgumentCount(name, values, 2, measureName: measureName)
            return pow(abs(values[0]), values[1])
        case "db":
            try requireArgumentCount(name, values, 1, measureName: measureName)
            return 20 * log10(abs(values[0]))
        default:
            throw SPICEMeasurementError.unsupportedMeasure(
                name: measureName,
                reason: "measurement expression uses unsupported function '\(name)'"
            )
        }
    }

    private func requireArgumentCount(
        _ name: String,
        _ values: [Double],
        _ expected: Int,
        measureName: String
    ) throws {
        guard values.count == expected else {
            throw argumentCountError(name, expected: expected, got: values.count, measureName: measureName)
        }
    }

    private func argumentCountError(
        _ name: String,
        expected: Int,
        got: Int,
        measureName: String
    ) -> SPICEMeasurementError {
        SPICEMeasurementError.unsupportedMeasure(
            name: measureName,
            reason: "measurement expression function '\(name)' expected \(expected) arguments, got \(got)"
        )
    }

    private func ensureCompatible(_ lhs: MeasuredSeries, _ rhs: MeasuredSeries) throws {
        guard lhs.sweepValues == rhs.sweepValues, lhs.values.count == rhs.values.count else {
            throw SPICEMeasurementError.incompatibleWaveforms(lhs.name, rhs.name)
        }
    }

    fileprivate static func isGround(_ node: String) -> Bool {
        let normalized = node.lowercased()
        return normalized == "0" || normalized == "gnd" || normalized == "ground"
    }
}

private struct MeasuredSeries: Sendable {
    let name: String
    let unit: SIUnit
    let sweepValues: [Double]
    let values: [Double]
}

private struct ConditionCrossingInput: Sendable {
    let series: MeasuredSeries
    let comparison: [Double]?
    let threshold: Double
    let direction: CrossingDirection
}

private enum CrossingDirection {
    case any
    case rising
    case falling

    func matches(_ y0: Double, _ reference0: Double, _ y1: Double, _ reference1: Double) -> Bool {
        let rising = y0 <= reference0 && y1 >= reference1
        let falling = y0 >= reference0 && y1 <= reference1
        switch self {
        case .any: return rising || falling
        case .rising: return rising && !falling
        case .falling: return falling && !rising
        }
    }
}

private extension BinaryOperator {
    var isComparison: Bool {
        switch self {
        case .equal, .notEqual, .lessThan, .lessOrEqual, .greaterThan, .greaterOrEqual:
            return true
        case .add, .subtract, .multiply, .divide, .power, .modulo, .and, .or:
            return false
        }
    }

    var conditionCrossingDirection: CrossingDirection {
        switch self {
        case .lessThan, .lessOrEqual:
            return .falling
        case .greaterThan, .greaterOrEqual:
            return .rising
        case .equal, .notEqual, .add, .subtract, .multiply, .divide, .power, .modulo, .and, .or:
            return .any
        }
    }
}

private extension ParsedExpression {
    var returnsBoolean: Bool {
        switch self {
        case .unaryOperation(.not, _):
            return true
        case .binaryOperation(let operation, _, _):
            return operation.isComparison || operation == .and || operation == .or
        case .conditional(_, let then, let `else`):
            return then.returnsBoolean && `else`.returnsBoolean
        case .literal, .identifier, .unaryOperation, .functionCall:
            return false
        }
    }
}

extension WaveformData {
    func variable(namedCaseInsensitive name: String) -> VariableDescriptor? {
        let lowered = name.lowercased()
        return variables.first { $0.name.lowercased() == lowered }
    }
}

private extension AnalysisKind {
    var outputAnalysisType: OutputAnalysisType? {
        switch self {
        case .operatingPoint:
            return .op
        case .dc:
            return .dc
        case .ac:
            return .ac
        case .transient:
            return .transient
        case .noise:
            return .noise
        case .transferFunction, .poleZero, .sensitivity, .fourier, .monteCarlo, .networkParameters:
            return nil
        }
    }
}

private extension OutputVariable {
    var measurementVariableName: String {
        switch self {
        case .voltage(let node, let reference):
            if let reference, !SPICEMeasureEvaluator.isGround(reference) {
                return "V(\(node),\(reference))"
            }
            return "V(\(node))"
        case .current(let device):
            return "I(\(device))"
        case .power(let device):
            return "P(\(device))"
        case .magnitude(let inner), .phase(let inner), .real(let inner),
             .imaginary(let inner), .dB(let inner):
            return inner.measurementVariableName
        case .expression(let expression):
            return expression.description
        }
    }

    var descriptionForMeasurement: String {
        measurementVariableName
    }
}
