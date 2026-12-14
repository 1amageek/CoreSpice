import Testing
@testable import CoreSpiceDevices
@testable import CoreSpiceIR

@Suite("Waveform Tests")
struct WaveformTests {

    private func branchContext() -> BindingContext {
        BindingContext(
            variableMap: [
                .nodeVoltage(Node(id: 1)): 0,
                .branchCurrent(Branch(id: 0)): 1,
            ],
            matrixDimension: 2
        )
    }

    // MARK: - DC Waveform Tests

    @Test func dcWaveformValue() throws {
        let waveform = Waveform.dc(5.0)
        #expect(waveform.value(at: 0.0) == 5.0)
        #expect(waveform.value(at: 1.0) == 5.0)
        #expect(waveform.value(at: 100.0) == 5.0)
    }

    @Test func dcWaveformDCValue() throws {
        let waveform = Waveform.dc(3.3)
        #expect(waveform.dcValue == 3.3)
    }

    @Test func dcWaveformBreakpoints() throws {
        let waveform = Waveform.dc(5.0)
        let breakpoints = try waveform.breakpoints(in: 0.0...1.0, maximumCount: 64)
        #expect(breakpoints.isEmpty)
    }

    // MARK: - Pulse Waveform Tests

    @Test func pulseJumpAdmissionChargesExtraSamplesAndPreservesCorners() throws {
        func schedule(rise: Double, fall: Double, width: Double, level: Double = 1,
                      limit: Int = 6) throws -> [Double] {
            let instance = Instance(name: "V1", typeName: "vsource", nodes: [Node(id: 1), .ground],
                parameters: ["v1": .real(0), "v2": .real(level), "td": .real(1), "tr": .real(rise),
                             "tf": .real(fall), "pw": .real(width), "per": .real(10)])
            var context = branchContext()
            let bound = try VoltageSourceDescriptor().bind(instance: instance, context: &context)
            return try bound.breakpoints(in: 0...5, maximumCount: limit)
        }
        let wave = Waveform.pulse(v1: 0, v2: 1, delay: 1, rise: 0, fall: 0, width: 2, period: 10)
        #expect(try wave.breakpoints(in: 0...5, maximumCount: 4) == [1, 1, 3, 3])
        #expect(try schedule(rise: 0, fall: 0, width: 2) == [Double(1).nextDown, 1, 1, Double(3).nextDown, 3, 3])
        #expect(throws: WaveformError.breakpointLimitExceeded(5)) {
            try schedule(rise: 0, fall: 0, width: 2, limit: 5)
        }
        #expect(try schedule(rise: 0, fall: 0, width: 2, level: 0) == [1, 1, 3, 3])
        #expect(try schedule(rise: 0, fall: 0, width: 0) == [1, 1, 1, 1])
        #expect(try schedule(rise: 1, fall: 1, width: 1) == [1, 2, 3, 4])
        #expect(try schedule(rise: 0, fall: 1, width: 2) == [Double(1).nextDown, 1, 1, 3, 4])
        #expect(try schedule(rise: 1, fall: 0, width: 0) == [1, Double(2).nextDown, 2, 2, 2])
    }

    @Test func pulseClockUsesRepresentedEdgesAfterDelay() throws {
        let delay = 1e-3
        let wave = Waveform.pulse(v1: 0, v2: 1, delay: delay, rise: 1e-12,
                                   fall: 1e-12, width: 5e-12, period: 2e-11)
        let edges = try wave.breakpoints(in: 0...(delay + 1e-11), maximumCount: 4)
        #expect(edges == [delay, delay + 1e-12, delay + 6e-12, delay + 7e-12])
        #expect(edges.map { wave.value(at: $0) } == [0, 1, 1, 0])
        let end = delay + 7e-12
        #expect(wave.value(at: end.nextDown) > 0)
        #expect(wave.value(at: end.nextUp) == 0)
        let middle = delay + 0.5e-12
        #expect(wave.value(at: middle) == (middle - delay) / 1e-12)
        let falling = delay + 6.5e-12
        #expect(wave.value(at: falling) == 1 - ((falling - delay) - (1e-12 + 5e-12)) / 1e-12)
    }

    @Test func pulseClockRepeatsWithoutDriftAndSlicesExactly() throws {
        let wave = Waveform.pulse(v1: -2, v2: 3, delay: 0, rise: 0, fall: 0, width: 0.04, period: 0.1)
        let schedule = try wave.breakpoints(in: 0...10, maximumCount: 402)
        try #require(schedule.count == 402)
        for index in 0..<100 {
            let start = Double(index) * 0.1
            let end = start + 0.04
            let offset = 4 * index
            try #require(Array(schedule[offset..<(offset + 4)]) == [start, start, end, end])
            try #require(wave.value(at: start) == 3 && wave.value(at: end) == -2)
            try #require(wave.value(at: start.nextDown) == -2 && wave.value(at: end.nextDown) == 3)
            let slice = try wave.breakpoints(in: start...end, maximumCount: 4)
            try #require(slice == [start, start, end, end])
        }
        #expect(throws: WaveformError.breakpointLimitExceeded(401)) {
            try wave.breakpoints(in: 0...10, maximumCount: 401)
        }
    }

    @Test func pulseClockSharesFullPeriodBoundaryAndRejectsStalls() throws {
        let full = Waveform.pulse(v1: -1, v2: 1, delay: 0.3, rise: 0, fall: 0, width: 0.1, period: 0.1)
        let t = 0.3.addingProduct(5, 0.1)
        let edges = try full.breakpoints(in: t...t, maximumCount: 4)
        #expect(edges == [t, t, t, t])
        #expect(full.value(at: t) == 1)
        let stalled = Waveform.pulse(v1: 0, v2: 1, delay: 1, rise: 0, fall: 0, width: 0, period: 1e-20)
        #expect(throws: WaveformError.nonProgressingCycle) {
            try stalled.breakpoints(in: 0...1, maximumCount: 8)
        }
    }

    @Test func pulseClockSeparatesScalarPhaseFromUnrepresentableSchedule() throws {
        let wave = Waveform.pulse(v1: -1, v2: 1, delay: 0, rise: 0, fall: 0, width: 0.25, period: 1)
        let time = 0x1p53
        #expect(wave.value(at: time) == 1)
        #expect(throws: WaveformError.nonProgressingCycle) {
            try wave.breakpoints(in: time...time, maximumCount: 4)
        }
        #expect(throws: WaveformError.invalidDomain) {
            try Waveform.dc(0).historicalPulseValue(at: 0)
        }
    }

    @Test func pulseWaveformBeforeDelay() throws {
        let waveform = Waveform.pulse(
            v1: 0.0, v2: 5.0, delay: 1e-6,
            rise: 1e-9, fall: 1e-9, width: 1e-6, period: 2e-6
        )
        #expect(waveform.value(at: 0.0) == 0.0)
        #expect(waveform.value(at: 0.5e-6) == 0.0)
    }

    @Test func pulseWaveformRisingEdge() throws {
        let waveform = Waveform.pulse(
            v1: 0.0, v2: 5.0, delay: 0.0,
            rise: 1e-6, fall: 1e-6, width: 2e-6, period: 5e-6
        )
        // At t=0: rising edge starts
        // At t=0.5e-6: halfway through rise
        let midRise = waveform.value(at: 0.5e-6)
        #expect(abs(midRise - 2.5) < 0.01)
    }

    @Test func pulseWaveformHighLevel() throws {
        let waveform = Waveform.pulse(
            v1: 0.0, v2: 5.0, delay: 0.0,
            rise: 1e-9, fall: 1e-9, width: 1e-6, period: 2e-6
        )
        // After rise, during pulse width
        #expect(waveform.value(at: 0.5e-6) == 5.0)
    }

    @Test func pulseWaveformFallingEdge() throws {
        let waveform = Waveform.pulse(
            v1: 0.0, v2: 5.0, delay: 0.0,
            rise: 1e-6, fall: 1e-6, width: 2e-6, period: 5e-6
        )
        // At t = rise + width + fall/2 = 1e-6 + 2e-6 + 0.5e-6 = 3.5e-6
        let midFall = waveform.value(at: 3.5e-6)
        #expect(abs(midFall - 2.5) < 0.01)
    }

    @Test func pulseWaveformPeriodic() throws {
        let waveform = Waveform.pulse(
            v1: 0.0, v2: 5.0, delay: 0.0,
            rise: 0.0, fall: 0.0, width: 1e-6, period: 2e-6
        )
        // First period: high at 0.5e-6
        #expect(waveform.value(at: 0.5e-6) == 5.0)
        // Second period: high at 2.5e-6
        #expect(waveform.value(at: 2.5e-6) == 5.0)
    }

    @Test func pulseWaveformBreakpoints() throws {
        let waveform = Waveform.pulse(
            v1: 0.0, v2: 5.0, delay: 0.0,
            rise: 1e-6, fall: 1e-6, width: 2e-6, period: 5e-6
        )
        let breakpoints = try waveform.breakpoints(in: 0.0...5e-6, maximumCount: 64)
        // Expected breakpoints: 0, rise, rise+width, rise+width+fall
        // = 0, 1e-6, 3e-6, 4e-6
        #expect(breakpoints.count >= 4)
        #expect(breakpoints.contains(0.0))
        #expect(breakpoints.contains(1e-6))
    }

    @Test func pulseWaveformDCValue() throws {
        let waveform = Waveform.pulse(
            v1: 1.0, v2: 5.0, delay: 0.0,
            rise: 0.0, fall: 0.0, width: 1e-6, period: 2e-6
        )
        // DC value is value at t=0, which is during the pulse high
        #expect(waveform.dcValue == 5.0)
    }

    // MARK: - Sine Waveform Tests

    @Test func sineWaveformOffset() throws {
        let waveform = Waveform.sine(
            offset: 2.5, amplitude: 1.0, frequency: 1000.0, delay: 0.0, phase: 0.0
        )
        // At t=0, sin(0) = 0, so value = offset
        #expect(abs(waveform.value(at: 0.0) - 2.5) < 0.01)
    }

    @Test func sineWaveformPeak() throws {
        let waveform = Waveform.sine(
            offset: 0.0, amplitude: 1.0, frequency: 1000.0, delay: 0.0, phase: 0.0
        )
        // Peak at t = T/4 = 0.25ms
        let peak = waveform.value(at: 0.25e-3)
        #expect(abs(peak - 1.0) < 0.01)
    }

    @Test func sineWaveformDelay() throws {
        let waveform = Waveform.sine(
            offset: 2.5, amplitude: 1.0, frequency: 1000.0, delay: 1e-3, phase: 0.0
        )
        // Before delay, output is offset only
        #expect(waveform.value(at: 0.5e-3) == 2.5)
    }

    @Test func sineWaveformPhase() throws {
        let waveform = Waveform.sine(
            offset: 0.0, amplitude: 1.0, frequency: 1000.0, delay: 0.0, phase: 90.0
        )
        // At t=0 with 90° phase, sin(90°) = 1
        let value = waveform.value(at: 0.0)
        #expect(abs(value - 1.0) < 0.01)
    }

    @Test func sineWaveformDCValue() throws {
        let waveform = Waveform.sine(
            offset: 2.5, amplitude: 1.0, frequency: 1000.0, delay: 0.0, phase: 0.0
        )
        #expect(abs(waveform.dcValue - 2.5) < 0.01)
    }

    @Test func sineWaveformNoBreakpoints() throws {
        let waveform = Waveform.sine(
            offset: 0.0, amplitude: 1.0, frequency: 1000.0, delay: 0.0, phase: 0.0
        )
        let breakpoints = try waveform.breakpoints(in: 0.0...1e-3, maximumCount: 64)
        #expect(breakpoints.isEmpty)
    }

    // MARK: - PWL Waveform Tests

    @Test func pwlWaveformInterpolation() throws {
        let waveform = Waveform.pwl(points: [
            PWLPoint(time: 0.0, value: 0.0),
            PWLPoint(time: 1e-3, value: 5.0),
            PWLPoint(time: 2e-3, value: 5.0),
            PWLPoint(time: 3e-3, value: 0.0)
        ])

        // At t=0.5ms, interpolate between (0,0) and (1ms, 5)
        let mid = waveform.value(at: 0.5e-3)
        #expect(abs(mid - 2.5) < 0.01)
    }

    @Test func pwlWaveformHold() throws {
        let waveform = Waveform.pwl(points: [
            PWLPoint(time: 0.0, value: 0.0),
            PWLPoint(time: 1e-3, value: 5.0),
            PWLPoint(time: 2e-3, value: 5.0)
        ])

        // Between 1ms and 2ms, value should be 5V
        #expect(waveform.value(at: 1.5e-3) == 5.0)
    }

    @Test func pwlWaveformBreakpoints() throws {
        let waveform = Waveform.pwl(points: [
            PWLPoint(time: 0.0, value: 0.0),
            PWLPoint(time: 1e-3, value: 5.0),
            PWLPoint(time: 2e-3, value: 5.0)
        ])

        let breakpoints = try waveform.breakpoints(in: 0.0...3e-3, maximumCount: 64)
        #expect(breakpoints.count == 3)
    }

    // MARK: - Voltage Source Waveform Parsing Tests

    @Test func voltageSourceParseDC() throws {
        let descriptor = VoltageSourceDescriptor()
        let instance = Instance(
            name: "V1",
            typeName: "vsource",
            nodes: [Node(id: 1), Node(id: 0)],
            parameters: ["v": .real(5.0)]
        )

        var context = branchContext()
        let bound = try descriptor.bind(instance: instance, context: &context)

        #expect(bound.instance.name == "V1")
        // DC value should be 5.0
        let breakpoints = try bound.breakpoints(in: 0.0...1.0, maximumCount: 64)
        #expect(breakpoints.isEmpty) // DC has no breakpoints
    }

    @Test func voltageSourceParsePulse() throws {
        let descriptor = VoltageSourceDescriptor()
        let instance = Instance(
            name: "V1",
            typeName: "vsource",
            nodes: [Node(id: 1), Node(id: 0)],
            parameters: [
                "v1": .real(0.0),
                "v2": .real(5.0),
                "td": .real(1e-6),
                "tr": .real(1e-9),
                "tf": .real(1e-9),
                "pw": .real(1e-6),
                "per": .real(2e-6)
            ]
        )

        var context = branchContext()
        let bound = try descriptor.bind(instance: instance, context: &context)

        // Should have breakpoints
        let breakpoints = try bound.breakpoints(in: 0.0...5e-6, maximumCount: 64)
        #expect(!breakpoints.isEmpty)
    }

    @Test func voltageSourceParseSine() throws {
        let descriptor = VoltageSourceDescriptor()
        let instance = Instance(
            name: "V1",
            typeName: "vsource",
            nodes: [Node(id: 1), Node(id: 0)],
            parameters: [
                "vo": .real(2.5),
                "va": .real(2.5),
                "freq": .real(1000.0),
                "phase": .real(0.0)
            ]
        )

        var context = branchContext()
        let bound = try descriptor.bind(instance: instance, context: &context)

        #expect(bound.instance.name == "V1")
        // Sine has no breakpoints
        let breakpoints = try bound.breakpoints(in: 0.0...1.0, maximumCount: 64)
        #expect(breakpoints.isEmpty)
    }

    @Test func voltageSourceInvalidPulsePeriod() throws {
        let descriptor = VoltageSourceDescriptor()
        let instance = Instance(
            name: "V1",
            typeName: "vsource",
            nodes: [Node(id: 1), Node(id: 0)],
            parameters: [
                "v1": .real(0.0),
                "v2": .real(5.0),
                "per": .real(0.0)  // Invalid: zero period
            ]
        )

        var context = branchContext()
        #expect(throws: DeviceBindingError.self) {
            _ = try descriptor.bind(instance: instance, context: &context)
        }
    }

    // MARK: - Current Source Waveform Parsing Tests

    @Test func currentSourceParseDC() throws {
        let descriptor = CurrentSourceDescriptor()
        let instance = Instance(
            name: "I1",
            typeName: "isource",
            nodes: [Node(id: 1), Node(id: 0)],
            parameters: ["i": .real(1e-3)]
        )

        var context = branchContext()
        let bound = try descriptor.bind(instance: instance, context: &context)

        #expect(bound.instance.name == "I1")
    }

    @Test func currentSourceParsePulse() throws {
        let descriptor = CurrentSourceDescriptor()
        let instance = Instance(
            name: "I1",
            typeName: "isource",
            nodes: [Node(id: 1), Node(id: 0)],
            parameters: [
                "i1": .real(0.0),
                "i2": .real(1e-3),
                "td": .real(0.0),
                "tr": .real(1e-9),
                "tf": .real(1e-9),
                "pw": .real(1e-6),
                "per": .real(2e-6)
            ]
        )

        var context = branchContext()
        let bound = try descriptor.bind(instance: instance, context: &context)

        #expect(try !bound.breakpoints(in: 0.0...5e-6, maximumCount: 64).isEmpty)
    }

    @Test func currentSourceParseSine() throws {
        let descriptor = CurrentSourceDescriptor()
        let instance = Instance(
            name: "I1",
            typeName: "isource",
            nodes: [Node(id: 1), Node(id: 0)],
            parameters: [
                "io": .real(0.0),
                "ia": .real(1e-3),
                "freq": .real(1000.0)
            ]
        )

        var context = branchContext()
        let bound = try descriptor.bind(instance: instance, context: &context)

        #expect(bound.instance.name == "I1")
    }

    // MARK: - Initial Condition Tests

    @Test func capacitorInitialVoltage() throws {
        let descriptor = CapacitorDescriptor()
        let instance = Instance(
            name: "C1",
            typeName: "capacitor",
            nodes: [Node(id: 1), Node(id: 0)],
            parameters: ["c": .real(1e-6), "ic": .real(2.5)]
        )

        var context = BindingContext(variableMap: [.nodeVoltage(Node(id: 1)): 0], matrixDimension: 1)
        let bound = try descriptor.bind(instance: instance, context: &context)

        if let cap = bound as? BoundCapacitor {
            #expect(cap.initialVoltage == 2.5)
            #expect(cap.hasInitialCondition == true)
        } else {
            #expect(Bool(false), "Expected BoundCapacitor")
        }
    }

    @Test func capacitorNoInitialCondition() throws {
        let descriptor = CapacitorDescriptor()
        let instance = Instance(
            name: "C1",
            typeName: "capacitor",
            nodes: [Node(id: 1), Node(id: 0)],
            parameters: ["c": .real(1e-6)]
        )

        var context = BindingContext(variableMap: [.nodeVoltage(Node(id: 1)): 0], matrixDimension: 1)
        let bound = try descriptor.bind(instance: instance, context: &context)

        if let cap = bound as? BoundCapacitor {
            #expect(cap.initialVoltage == 0.0)
            #expect(cap.hasInitialCondition == false)
        } else {
            #expect(Bool(false), "Expected BoundCapacitor")
        }
    }

    @Test func inductorInitialCurrent() throws {
        let descriptor = InductorDescriptor()
        let instance = Instance(
            name: "L1",
            typeName: "inductor",
            nodes: [Node(id: 1), Node(id: 0)],
            parameters: ["l": .real(1e-3), "ic": .real(0.1)]
        )

        var context = branchContext()
        let bound = try descriptor.bind(instance: instance, context: &context)

        if let ind = bound as? BoundInductor {
            #expect(ind.initialCurrent == 0.1)
            #expect(ind.hasInitialCondition == true)
        } else {
            #expect(Bool(false), "Expected BoundInductor")
        }
    }

    @Test func inductorNoInitialCondition() throws {
        let descriptor = InductorDescriptor()
        let instance = Instance(
            name: "L1",
            typeName: "inductor",
            nodes: [Node(id: 1), Node(id: 0)],
            parameters: ["l": .real(1e-3)]
        )

        var context = branchContext()
        let bound = try descriptor.bind(instance: instance, context: &context)

        if let ind = bound as? BoundInductor {
            #expect(ind.initialCurrent == 0.0)
            #expect(ind.hasInitialCondition == false)
        } else {
            #expect(Bool(false), "Expected BoundInductor")
        }
    }
}
