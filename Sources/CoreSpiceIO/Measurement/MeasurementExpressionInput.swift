import CoreSpiceWaveform

/// One expression over one immutable waveform. Resolve only branches that run.
struct MeasurementExpressionInput {
    let waveform: WaveformData
    private var checkedColumns: [String: Int] = [:]

    init(waveform: WaveformData) {
        self.waveform = waveform
    }

    mutating func sample(named name: String, at point: Int) throws -> Double {
        let key = name.lowercased()
        let index: Int
        if let cached = checkedColumns[key] {
            index = cached
        } else {
            guard let descriptor = waveform.variable(namedCaseInsensitive: name) else {
                throw SPICEMeasurementError.variableNotFound(name)
            }
            index = descriptor.index
            // Unchecked waveform constructors can admit ragged rows. Preserve
            // the original whole-column failure even on a single branch visit.
            for row in 0..<waveform.pointCount {
                guard waveform.realValue(variable: index, point: row) != nil else {
                    throw SPICEMeasurementError.variableNotFound(name)
                }
            }
            checkedColumns[key] = index
        }
        guard let value = waveform.realValue(variable: index, point: point) else {
            throw SPICEMeasurementError.variableNotFound(name)
        }
        return value
    }
}
