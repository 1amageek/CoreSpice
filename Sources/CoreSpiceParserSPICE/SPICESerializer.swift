import CoreSpiceParsedIR
import CoreSpiceParser

/// A serializer that outputs SPICE netlist format.
public struct SPICESerializer: NetlistSerializer {

    public let formatIdentifier = "spice"

    public init() {}

    public func serialize(
        _ netlist: ParsedNetlist,
        options: SerializerOptions
    ) -> String {
        var lines: [String] = []

        // Title
        if options.includeTitle {
            lines.append(netlist.title ?? "* Untitled")
        }

        // Global parameters
        if !netlist.parameterDefinitions.isEmpty {
            for definition in netlist.parameterDefinitions {
                lines.append(".param \(definition.name) = \(serializeExpression(definition.value, options))")
            }
            if options.prettyPrint { lines.append("") }
        } else if !netlist.parameters.isEmpty {
            for (name, expr) in sortedIfNeeded(netlist.parameters, options) {
                lines.append(".param \(name) = \(serializeExpression(expr, options))")
            }
            if options.prettyPrint { lines.append("") }
        }

        // Global nodes
        if !netlist.globalNodes.isEmpty {
            lines.append(".global \(netlist.globalNodes.joined(separator: " "))")
            if options.prettyPrint { lines.append("") }
        }

        // Models
        for model in netlist.models {
            lines.append(serializeModel(model, options))
        }
        if !netlist.models.isEmpty && options.prettyPrint {
            lines.append("")
        }

        // Subcircuits
        for subckt in netlist.subcircuits {
            lines.append(contentsOf: serializeSubcircuit(subckt, options))
            if options.prettyPrint { lines.append("") }
        }

        // Components
        let components = options.sortComponents
            ? netlist.components.sorted { $0.name < $1.name }
            : netlist.components

        for component in components {
            lines.append(serializeComponent(component, options))
        }
        if !components.isEmpty && options.prettyPrint {
            lines.append("")
        }

        // Initial conditions
        let controlsProvideInitialConditions = netlist.controls.contains { control in
            if case .initialCondition = control { return true }
            return false
        }
        if !controlsProvideInitialConditions && !netlist.initialConditions.isEmpty {
            let ics = netlist.initialConditions.map { ".ic \($0.key)=\(serializeValue($0.value, options))" }
            lines.append(contentsOf: ics)
        }

        let controlsProvideNodeSets = netlist.controls.contains { control in
            if case .nodeSet = control { return true }
            return false
        }
        if !controlsProvideNodeSets && !netlist.nodeSets.isEmpty {
            let nodeSets = netlist.nodeSets.map { ".nodeset \($0.key)=\(serializeValue($0.value, options))" }
            lines.append(contentsOf: nodeSets)
        }

        // Analyses
        for analysis in netlist.analyses {
            lines.append(serializeAnalysis(analysis, options))
        }

        // Control statements
        for control in netlist.controls {
            if let line = serializeControl(control, options) {
                lines.append(line)
            }
        }

        // End
        if options.includeEnd {
            lines.append(".end")
        }

        return lines.joined(separator: "\n")
    }

    // MARK: - Serialization Helpers

    private func serializeComponent(
        _ component: ParsedComponent,
        _ options: SerializerOptions
    ) -> String {
        if let sourceReferenced = serializeSourceReferencedComponent(component, options) {
            return sourceReferenced
        }

        var parts: [String] = [component.name]

        // Nodes
        parts.append(contentsOf: component.nodes.map { $0.name })

        if component.type == .capacitor, !component.capacitorSourceFields.isEmpty {
            for field in component.capacitorSourceFields {
                switch field.role {
                case .model, .modelCandidate:
                    if case .string(let name) = field.value { parts.append(name) }
                    else { parts.append(serializeValue(field.value, options)) }
                case .positionalValue:
                    parts.append(serializeValue(field.value, options))
                case .parameter(let name):
                    parts.append("\(name)=\(serializeValue(field.value, options))")
                }
            }
            return parts.joined(separator: " ")
        }

        // Model name
        if let model = component.modelName {
            parts.append(model)
        } else if let candidate = component.passiveModelCandidate {
            parts.append(candidate)
        }

        let sourceFields = serializeIndependentSourceParameters(component, options)
        parts.append(contentsOf: sourceFields.parts)

        // Parameters
        for (name, value) in sortedIfNeeded(component.parameters, options)
            where !sourceFields.excluded.contains(name) {
            if let candidate = component.passiveModelCandidate,
               name == (component.type == .capacitor ? "c" : "r"),
               value == .expression(.identifier(candidate)) { continue }
            if name == "pwl", case .numericVector(let values) = value {
                parts.append("PWL(" + values.map { formatNumber($0, options) }.joined(separator: " ") + ")")
            } else {
                parts.append("\(name)=\(serializeValue(value, options))")
            }
        }

        return parts.joined(separator: " ")
    }

    private func serializeIndependentSourceParameters(
        _ component: ParsedComponent, _ options: SerializerOptions
    ) -> (parts: [String], excluded: Set<String>) {
        guard component.type == .voltageSource || component.type == .currentSource else { return ([], []) }
        let current = component.type == .currentSource
        let dcKey = current ? "i" : "v"
        var parts: [String] = []
        var excluded: Set<String> = []
        for (key, label) in [(dcKey, "DC"), ("ac", "AC")] {
            if case .numeric(let value) = component.parameters[key], value.isFinite {
                var field = "\(label) \(formatNumber(value, options))"
                excluded.insert(key)
                if key == "ac", case .numeric(let phase) = component.parameters["acphase"], phase.isFinite {
                    field += " \(formatNumber(phase, options))"
                    excluded.insert("acphase")
                }
                parts.append(field)
            }
        }

        let pulseKeys = current ? ["i1", "i2", "td", "tr", "tf", "pw", "per"]
            : ["v1", "v2", "td", "tr", "tf", "pw", "per"]
        let sineKeys = current ? ["io", "ia", "freq", "td", "theta", "phase"]
            : ["vo", "va", "freq", "td", "theta", "phase"]
        let pulse = pulseKeys.enumerated().contains { $0.offset != 2 && component.parameters[$0.element] != nil }
        let sine = sineKeys.enumerated().contains { $0.offset != 3 && component.parameters[$0.element] != nil }
        let pwl = component.parameters["pwl"] != nil
        guard [pulse, sine, pwl].filter({ $0 }).count == 1 else { return (parts, excluded) }
        if pwl, case .numericVector(let values) = component.parameters["pwl"] {
            parts.append("PWL(" + values.map { formatNumber($0, options) }.joined(separator: " ") + ")")
            excluded.insert("pwl")
        } else if pulse || sine {
            let keys = pulse ? pulseKeys : sineKeys
            let count = pulse ? keys.count : (keys.lastIndex { component.parameters[$0] != nil }.map { $0 + 1 } ?? 0)
            guard count >= (pulse ? 7 : 3) else { return (parts, excluded) }
            var values: [String] = []
            for key in keys.prefix(count) {
                guard case .numeric(let value) = component.parameters[key], value.isFinite else {
                    // Preserve incomplete/programmatic parameter maps without inventing omitted source inputs.
                    return (parts, excluded)
                }
                values.append(formatNumber(value, options))
            }
            parts.append((pulse ? "PULSE(" : "SIN(") + values.joined(separator: " ") + ")")
            excluded.formUnion(keys.prefix(count))
        }
        return (parts, excluded)
    }

    private func serializeSourceReferencedComponent(
        _ component: ParsedComponent,
        _ options: SerializerOptions
    ) -> String? {
        guard let controlSource = sourceReferenceName(for: component) else {
            return nil
        }

        var parts: [String] = [component.name]
        parts.append(contentsOf: component.nodes.map { $0.name })
        parts.append(controlSource)

        var excludedParameters: Set<String> = ["control_source"]

        switch component.type {
        case .cccs:
            guard let gain = component.parameters["f"] else {
                return nil
            }
            parts.append(serializeValue(gain, options))
            excludedParameters.insert("f")
        case .ccvs:
            guard let transresistance = component.parameters["h"] else {
                return nil
            }
            parts.append(serializeValue(transresistance, options))
            excludedParameters.insert("h")
        case .currentSwitch:
            guard let model = component.modelName else {
                return nil
            }
            parts.append(model)
        default:
            return nil
        }

        for (name, value) in sortedIfNeeded(component.parameters, options) where !excludedParameters.contains(name) {
            parts.append("\(name)=\(serializeValue(value, options))")
        }

        return parts.joined(separator: " ")
    }

    private func sourceReferenceName(for component: ParsedComponent) -> String? {
        guard let value = component.parameters["control_source"] else {
            return nil
        }
        switch value {
        case .string(let source):
            return source
        case .expression(.identifier(let source)):
            return source
        default:
            return nil
        }
    }

    private func serializeModel(
        _ model: ParsedModel,
        _ options: SerializerOptions
    ) -> String {
        var parts = [".model", model.name, model.type.rawValue]

        if model.level != nil || !model.parameters.isEmpty {
            parts.append("(")
            if let level = model.level {
                parts.append("level=\(level)")
            }
            for (name, value) in sortedIfNeeded(model.parameters, options) {
                parts.append("\(name)=\(serializeValue(value, options))")
            }
            parts.append(")")
        }

        return parts.joined(separator: " ")
    }

    private func serializeSubcircuit(
        _ subckt: ParsedSubcircuit,
        _ options: SerializerOptions
    ) -> [String] {
        var lines: [String] = []

        var header = ".subckt \(subckt.name) \(subckt.ports.joined(separator: " "))"
        if !subckt.parameters.isEmpty {
            header += " params:"
            for (name, value) in sortedIfNeeded(subckt.parameters, options) {
                header += " \(name)=\(serializeValue(value, options))"
            }
        }
        lines.append(header)

        // Body
        if !subckt.body.parameterDefinitions.isEmpty {
            for definition in subckt.body.parameterDefinitions {
                lines.append(".param \(definition.name) = \(serializeExpression(definition.value, options))")
            }
        } else if !subckt.body.parameters.isEmpty {
            for (name, expr) in sortedIfNeeded(subckt.body.parameters, options) {
                lines.append(".param \(name) = \(serializeExpression(expr, options))")
            }
        }

        for model in subckt.body.models {
            lines.append(serializeModel(model, options))
        }

        for nested in subckt.body.subcircuits {
            lines.append(contentsOf: serializeSubcircuit(nested, options))
        }

        let bodyComponents = options.sortComponents
            ? subckt.body.components.sorted { $0.name < $1.name }
            : subckt.body.components

        for component in bodyComponents {
            lines.append(serializeComponent(component, options))
        }

        for control in subckt.body.controls {
            if let line = serializeControl(control, options) { lines.append(line) }
        }

        lines.append(".ends \(subckt.name)")

        return lines
    }

    private func serializeAnalysis(
        _ analysis: ParsedAnalysisCommand,
        _ options: SerializerOptions
    ) -> String {
        switch analysis {
        case .op:
            return ".op"

        case .dc(let spec):
            var parts = [".dc", spec.source]
            parts.append(serializeValue(spec.startValue, options))
            parts.append(serializeValue(spec.stopValue, options))
            parts.append(serializeValue(spec.stepValue, options))
            if let source = spec.source2 {
                parts.append(source)
                if let start = spec.startValue2 { parts.append(serializeValue(start, options)) }
                if let stop = spec.stopValue2 { parts.append(serializeValue(stop, options)) }
                if let step = spec.stepValue2 { parts.append(serializeValue(step, options)) }
            }
            return parts.joined(separator: " ")

        case .ac(let spec):
            return ".ac \(spec.scaleType.rawValue) \(spec.numberOfPoints) \(serializeValue(spec.startFrequency, options)) \(serializeValue(spec.stopFrequency, options))"

        case .transient(let spec):
            var parts = [".tran"]
            if let step = spec.stepTime {
                parts.append(serializeValue(step, options))
            }
            parts.append(serializeValue(spec.stopTime, options))
            if let start = spec.startTime {
                parts.append(serializeValue(start, options))
            } else if spec.maxStep != nil {
                // Maximum step is the fourth numeric position, after an optional start time.
                parts.append("0")
            }
            if let maximum = spec.maxStep { parts.append(serializeValue(maximum, options)) }
            if spec.useInitialConditions { parts.append("UIC") }
            return parts.joined(separator: " ")

        case .noise(let spec):
            return ".noise v(\(spec.outputNode)) \(spec.inputSource) \(spec.scaleType.rawValue) \(spec.numberOfPoints) \(serializeValue(spec.startFrequency, options)) \(serializeValue(spec.stopFrequency, options))"

        case .transferFunction(let spec):
            return ".tf \(spec.output) \(spec.input)"

        case .sensitivity(let spec):
            return ".sens \(spec.output)"

        case .monteCarlo:
            return "* Monte Carlo analysis (not serialized)"

        case .poleZero:
            return "* Pole-zero analysis (not serialized)"

        case .fourier(let spec):
            return ".four \(serializeValue(spec.frequency, options)) \(spec.outputs.joined(separator: " "))"
        }
    }

    private func serializeControl(
        _ control: ParsedControlStatement,
        _ options: SerializerOptions
    ) -> String? {
        switch control {
        case .include(let path, _):
            return ".include \(serializeText(path))"

        case .library(let path, let section, _):
            if let sec = section {
                return ".lib \(serializeText(path)) \(sec)"
            }
            return ".lib \(serializeText(path))"

        case .option(let name, let value, _):
            if let v = value {
                return ".option \(name)=\(serializeValue(v, options))"
            }
            return ".option \(name)"

        case .temp(let value, _):
            return ".temp \(serializeValue(value, options))"

        case .initialCondition(let node, let voltage, _):
            return ".ic \(node)=\(serializeValue(voltage, options))"

        case .nodeSet(let node, let voltage, _):
            return ".nodeset \(node)=\(serializeValue(voltage, options))"

        case .print(let spec):
            var parts = [".print", spec.analysisType.rawValue]
            parts.append(contentsOf: spec.variables.map { serializeOutputVariable($0) })
            return parts.joined(separator: " ")

        case .plot(let spec):
            var parts = [".plot", spec.analysisType.rawValue]
            parts.append(contentsOf: spec.variables.map { serializeOutputVariable($0) })
            return parts.joined(separator: " ")

        case .save(let variables, _):
            return ".save \(variables.joined(separator: " "))"

        case .probe(let variables, _):
            return ".probe \(variables.joined(separator: " "))"

        case .global(let nodes, _):
            return ".global \(nodes.joined(separator: " "))"

        case .end:
            return ".end"

        case .endControl:
            return ".endc"

        case .measure(let spec):
            return serializeMeasure(spec, options)

        case .alter(let spec):
            return ".alter \(spec.target) \(spec.parameter)=\(serializeValue(spec.value, options))"

        case .function(let name, let parameters, let body, _):
            let argumentList = parameters.joined(separator: ", ")
            return ".func \(name)(\(argumentList)) = {\(serializeExpression(body, options))}"

        case .hdl(let path, _):
            return ".hdl \(serializeText(path))"
        }
    }

    private func serializeMeasure(
        _ spec: MeasureSpec,
        _ options: SerializerOptions
    ) -> String {
        var parts = [".meas", spec.analysisType.rawValue, spec.resultName]
        func appendSelection(_ selection: MeasurementCrossing?) {
            guard let selection else { return }
            let value = selection.ordinal.map(String.init) ?? "last"
            parts.append("\(selection.direction.rawValue)=\(value)")
        }
        func appendEdge(_ keyword: String, _ variable: OutputVariable, _ value: ParsedParameterValue,
                        _ selection: MeasurementCrossing?) {
            parts.append(keyword)
            parts.append(serializeOutputVariable(variable))
            parts.append("val=\(serializeValue(value, options))")
            appendSelection(selection)
        }
        switch spec.measureType {
        case .event(let condition, let variable, let selection):
            if let variable {
                parts.append("find")
                parts.append(serializeOutputVariable(variable))
            }
            parts.append("when")
            parts.append(serializeExpression(condition, options))
            appendSelection(selection)
        case .when(let condition, let target):
            parts.append("when")
            parts.append(serializeExpression(condition, options))
            if let target {
                parts.append("target=\(serializeExpression(target, options))")
            }
        case .find(let variable, let at):
            parts.append("find")
            parts.append(serializeOutputVariable(variable))
            parts.append("at=\(serializeValue(at, options))")
        case .average(let variable, let from, let to):
            parts.append("avg")
            appendMeasureVariableAndRange(variable, from: from, to: to, into: &parts, options: options)
        case .rms(let variable, let from, let to):
            parts.append("rms")
            appendMeasureVariableAndRange(variable, from: from, to: to, into: &parts, options: options)
        case .min(let variable, let from, let to):
            parts.append("min")
            appendMeasureVariableAndRange(variable, from: from, to: to, into: &parts, options: options)
        case .max(let variable, let from, let to):
            parts.append("max")
            appendMeasureVariableAndRange(variable, from: from, to: to, into: &parts, options: options)
        case .peakToPeak(let variable, let from, let to):
            parts.append("pp")
            appendMeasureVariableAndRange(variable, from: from, to: to, into: &parts, options: options)
        case .integral(let variable, let from, let to):
            parts.append("integ")
            appendMeasureVariableAndRange(variable, from: from, to: to, into: &parts, options: options)
        case .riseTime(let variable, let lowThreshold, let highThreshold):
            parts.append("rise_time")
            parts.append(serializeOutputVariable(variable))
            parts.append("low=\(formatNumber(lowThreshold, options))")
            parts.append("high=\(formatNumber(highThreshold, options))")
        case .fallTime(let variable, let highThreshold, let lowThreshold):
            parts.append("fall_time")
            parts.append(serializeOutputVariable(variable))
            parts.append("high=\(formatNumber(highThreshold, options))")
            parts.append("low=\(formatNumber(lowThreshold, options))")
        case .delay(let variable1, let value1, let variable2, let value2):
            appendEdge("trig", variable1, value1, nil)
            appendEdge("targ", variable2, value2, nil)
        case .triggeredDelay(let first, let start, let trigger, let second, let stop, let target):
            appendEdge("trig", first, start, trigger)
            appendEdge("targ", second, stop, target)
        case .unsupported(let keyword, let arguments, let reason):
            return "* Unsupported .meas \(spec.analysisType.rawValue) \(spec.resultName) \(keyword) \(arguments.joined(separator: " ")) -- \(reason)"
        }
        return parts.joined(separator: " ")
    }

    private func appendMeasureVariableAndRange(
        _ variable: OutputVariable,
        from: ParsedParameterValue?,
        to: ParsedParameterValue?,
        into parts: inout [String],
        options: SerializerOptions
    ) {
        parts.append(serializeOutputVariable(variable))
        appendMeasureRange(from: from, to: to, into: &parts, options: options)
    }

    private func appendMeasureRange(
        from: ParsedParameterValue?,
        to: ParsedParameterValue?,
        into parts: inout [String],
        options: SerializerOptions
    ) {
        if let from {
            parts.append("from=\(serializeValue(from, options))")
        }
        if let to {
            parts.append("to=\(serializeValue(to, options))")
        }
    }

    private func serializeValue(
        _ value: ParsedParameterValue,
        _ options: SerializerOptions
    ) -> String {
        switch value {
        case .numeric(let n):
            return formatNumber(n, options)
        case .numericVector(let values):
            return values.map { formatNumber($0, options) }.joined(separator: " ")
        case .string(let s):
            return serializeText(s)
        case .expression(let expr):
            return "{\(serializeExpression(expr, options))}"
        case .boolean(let b):
            return b ? "1" : "0"
        }
    }

    private func serializeText(_ text: String) -> String {
        var result = "\""
        for character in text {
            if character == "\"" || character == "\\" {
                result.append("\\")
            }
            result.append(character)
        }
        result.append("\"")
        return result
    }

    private func serializeExpression(
        _ expr: ParsedExpression,
        _ options: SerializerOptions
    ) -> String {
        switch expr {
        case .literal(let n):
            return formatNumber(n, options)
        case .identifier(let name):
            return name
        case .unaryOperation(let operation, let inner):
            return "\(operation.rawValue)\(serializeExpression(inner, options))"
        case .binaryOperation(let operation, let lhs, let rhs):
            return "(\(serializeExpression(lhs, options)) \(operation.rawValue) \(serializeExpression(rhs, options)))"
        case .functionCall(let name, let args):
            return "\(name)(\(args.map { serializeExpression($0, options) }.joined(separator: ", ")))"
        case .conditional(let cond, let then, let `else`):
            return "(\(serializeExpression(cond, options)) ? \(serializeExpression(then, options)) : \(serializeExpression(`else`, options)))"
        }
    }

    private func serializeOutputVariable(_ variable: OutputVariable) -> String {
        switch variable {
        case .voltage(let node, let ref):
            if let r = ref {
                return "v(\(node),\(r))"
            }
            return "v(\(node))"
        case .current(let device):
            return "i(\(device))"
        case .power(let device):
            return "p(\(device))"
        case .magnitude(let inner):
            return "mag(\(serializeOutputVariable(inner)))"
        case .phase(let inner):
            return "phase(\(serializeOutputVariable(inner)))"
        case .real(let inner):
            return "real(\(serializeOutputVariable(inner)))"
        case .imaginary(let inner):
            return "imag(\(serializeOutputVariable(inner)))"
        case .dB(let inner):
            return "db(\(serializeOutputVariable(inner)))"
        case .expression(let expr):
            return "{\(serializeExpression(expr, SerializerOptions.default))}"
        }
    }

    private func formatNumber(_ n: Double, _ options: SerializerOptions) -> String {
        switch options.numberFormat {
        case .engineering:
            return formatEngineering(n)
        case .scientific:
            return String(format: "%.\(options.lineWidth > 60 ? 6 : 3)e", n)
        case .fixed(let precision):
            return String(format: "%.\(precision)f", n)
        }
    }

    private func formatEngineering(_ n: Double) -> String {
        let absN = abs(n)
        if absN == 0 {
            return n.sign == .minus ? "-0.0" : "0"
        }

        let magnitude: Double
        let suffix: String
        let scale: Double
        if absN >= 1e12 {
            (magnitude, suffix, scale) = (absN / 1e12, "T", 1e12)
        } else if absN >= 1e9 {
            (magnitude, suffix, scale) = (absN / 1e9, "G", 1e9)
        } else if absN >= 1e6 {
            (magnitude, suffix, scale) = (absN / 1e6, "Meg", 1e6)
        } else if absN >= 1e3 {
            (magnitude, suffix, scale) = (absN / 1e3, "k", 1e3)
        } else if absN >= 1 {
            (magnitude, suffix, scale) = (absN, "", 1)
        } else if absN >= 1e-3 {
            (magnitude, suffix, scale) = (absN * 1e3, "m", 1e-3)
        } else if absN >= 1e-6 {
            (magnitude, suffix, scale) = (absN * 1e6, "u", 1e-6)
        } else if absN >= 1e-9 {
            (magnitude, suffix, scale) = (absN * 1e9, "n", 1e-9)
        } else if absN >= 1e-12 {
            (magnitude, suffix, scale) = (absN * 1e12, "p", 1e-12)
        } else if absN >= 1e-15 {
            (magnitude, suffix, scale) = (absN * 1e15, "f", 1e-15)
        } else {
            return String(n)
        }

        let signedMagnitude = n.sign == .minus ? -magnitude : magnitude
        // The SPICE lexer applies this scale after decoding the mantissa.
        guard (signedMagnitude * scale).bitPattern == n.bitPattern else { return String(n) }
        return "\(signedMagnitude)\(suffix)"
    }

    private func sortedIfNeeded<T>(
        _ dict: [String: T],
        _ options: SerializerOptions
    ) -> [(key: String, value: T)] {
        if options.sortComponents {
            return dict.sorted { $0.key < $1.key }
        }
        return Array(dict)
    }
}
