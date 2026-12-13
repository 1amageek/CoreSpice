import CoreSpice
import CoreSpiceIO
import CoreSpiceMOSContracts
import Foundation
import Testing

@testable import CoreSpiceCLICore

/// Regression coverage for the CLI analysis-setup defects found while
/// cross-validating against ngspice:
/// - SPICE engineering suffixes (20p, 50n) were dropped because the CLI used
///   raw `Double(_:)`, silently falling back to a 1 us stop time.
/// - The explicit `--tran` flag fed 0/0 into the transient config, producing a
///   NaN-driven `fatalError`.
@Suite
struct AnalysisSetupTests {

  private func approxEqual(_ value: Double?, _ expected: Double, rel: Double = 1e-12) -> Bool {
    guard let value else { return false }
    return abs(value - expected) <= rel * max(1.0, abs(expected))
  }

  // MARK: SPICE number parsing

  @Test
  func parsesEngineeringSuffixes() {
    #expect(approxEqual(parseSPICENumber("20p"), 20e-12))
    #expect(approxEqual(parseSPICENumber("50n"), 50e-9))
    #expect(approxEqual(parseSPICENumber("4.7k"), 4700))
    #expect(approxEqual(parseSPICENumber("1meg"), 1e6))
    #expect(approxEqual(parseSPICENumber("1e-9"), 1e-9))
  }

  @Test
  func parsesSignedEngineeringSuffixes() {
    #expect(approxEqual(parseSPICENumber("-1"), -1))
    #expect(approxEqual(parseSPICENumber("+2.5m"), 2.5e-3))
    #expect(approxEqual(parseSPICENumber("-20p"), -20e-12))
  }

  @Test
  func rejectsNonNumericInput() {
    #expect(parseSPICENumber("abc") == nil)
    #expect(parseSPICENumber("") == nil)
    #expect(parseSPICENumber("1qq") == nil)
    #expect(parseSPICENumber("1 2") == nil)
    #expect(parseSPICENumber("1e309") == nil)
  }

  // MARK: CLI argument contracts

  @Test
  func batchOptionsRejectOptionTokenAsDeckPath() {
    #expect(throws: CLIError.self) {
      _ = try CoreSpiceBatchOptions(arguments: ["--batch", "--csv", "out.csv"])
    }
  }

  @Test
  func batchOptionsRejectMissingTransientValue() {
    #expect(throws: CLIError.self) {
      _ = try CoreSpiceBatchOptions(arguments: ["--batch", "deck.cir", "--tran", "1n"])
    }
  }

  @Test
  func batchOptionsParseNegativeDCSweepValues() throws {
    let options = try CoreSpiceBatchOptions(
      arguments: ["--batch", "deck.cir", "--dc", "V1", "-1", "1", "0.5"]
    )
    guard case .dcSweep(let source, let start, let stop, let step) = options.overrideAnalysis else {
      Issue.record("expected dc sweep override")
      return
    }
    #expect(source == "V1")
    #expect(approxEqual(start, -1))
    #expect(approxEqual(stop, 1))
    #expect(approxEqual(step, 0.5))
  }

  @Test
  func replRejectsUnknownWriteFormat() {
    #expect(throws: CLIError.self) {
      _ = try CoreSpiceREPLCommand(line: "write bogus out.raw")
    }
  }

  @Test
  func replRejectsUnsupportedACMode() {
    #expect(throws: CLIError.self) {
      _ = try CoreSpiceREPLCommand(line: "ac octave 10 1 1k")
    }
  }

  // MARK: Deck analysis selection

  @Test
  func transientDirectiveWithSuffixesIsResolved() async throws {
    let deck = """
      suffix tran
      V1 vdd 0 dc 1.8
      R1 vdd n1 1k
      C1 n1 0 20f
      .options tranmaxaccepted=250000 tranmaxattempts=1000000 tranmaxiterations=5000000 tranmaxscalars=1000000 tranmaxdimension=256 tranmaxwork=1e15 tranmaxbreakpoints=250000
      .tran 20p 50n
      .end
      """
    var session = try Session(policy: .developerV1())
    try await session.loadNetlist(source: deck, fileName: "suffix.cir")

    let analysis = try #require(session.firstRunnableAnalysis)
    guard case .transient(let spec) = analysis else {
      Issue.record("expected transient analysis, got \(analysis)")
      return
    }
    guard case .numeric(let stop) = spec.stopTime else {
      Issue.record("expected numeric stop time, got \(spec.stopTime)")
      return
    }
    #expect(approxEqual(stop, 50e-9))

    let step = try #require(spec.stepTime)
    guard case .numeric(let stepValue) = step else {
      Issue.record("expected numeric step time, got \(step)")
      return
    }
    #expect(approxEqual(stepValue, 20e-12))
  }

  @Test
  func transientUICAppliesNodeInitialConditionToInitialSample() async throws {
    let deck = """
      uic initial condition deck
      V1 in 0 dc 1.0
      R1 in out 1k
      C1 out 0 1p
      .ic V(out)=0.42
      .options tranmaxaccepted=250000 tranmaxattempts=1000000 tranmaxiterations=5000000 tranmaxscalars=1000000 tranmaxdimension=256 tranmaxwork=1e15 tranmaxbreakpoints=250000
      .tran 1n 1n uic
      .end
      """
    var session = try Session(policy: .developerV1())
    try await session.loadNetlist(source: deck, fileName: "uic.cir")

    let analysis = try #require(session.firstRunnableAnalysis)
    guard case .transient(let spec) = analysis else {
      Issue.record("expected transient analysis, got \(analysis)")
      return
    }
    #expect(spec.useInitialConditions)

    let waveform = try await session.runParsed(analysis)
    let outIndex = try #require(waveform.variables.firstIndex { $0.name == "V(out)" })
    let initialOut = try #require(waveform.realValue(variable: outIndex, point: 0))
    #expect(approxEqual(initialOut, 0.42, rel: 1e-9))
  }

  @Test
  func initialConditionRejectsUnknownNodeAtLoadTime() async throws {
    let deck = """
      bad initial condition node deck
      V1 in 0 dc 1.0
      R1 in 0 1k
      .ic V(missing)=0.42
      .options tranmaxaccepted=250000 tranmaxattempts=1000000 tranmaxiterations=5000000 tranmaxscalars=1000000 tranmaxdimension=256 tranmaxwork=1e15 tranmaxbreakpoints=250000
      .tran 1n 1n uic
      .end
      """
    var session = try Session(policy: .developerV1())
    do {
      try await session.loadNetlist(source: deck, fileName: "missing-ic.cir")
      Issue.record("expected unknown .ic node to fail during load")
    } catch let error as CLIError {
      guard case .invalidArguments(let message) = error else {
        Issue.record("expected invalidArguments, got \(error)")
        return
      }
      #expect(message.contains("unknown node"))
    } catch {
      Issue.record("unexpected error: \(error)")
    }
  }

  @Test
  func operatingPointDirectiveIsSelected() async throws {
    let deck = """
      op deck
      V1 1 0 dc 1
      R1 1 0 1k
      .op
      .end
      """
    var session = try Session(policy: .developerV1())
    try await session.loadNetlist(source: deck, fileName: "op.cir")

    let analysis = try #require(session.firstRunnableAnalysis)
    guard case .op = analysis else {
      Issue.record("expected operating point, got \(analysis)")
      return
    }
  }

  @Test
  func defaultAnalysisRunsNoiseDirectiveInsteadOfFallingBack() async throws {
    let deck = """
      noise deck
      V1 in 0 dc 1
      R1 in out 1k
      R2 out 0 1k
      .noise V(out) V1 dec 10 1 1meg
      .end
      """
    var session = try Session(policy: .developerV1())
    try await session.loadNetlist(source: deck, fileName: "noise.cir")

    let analysis = try #require(session.firstRunnableAnalysis)
    guard case .noise = analysis else {
      Issue.record("expected noise analysis, got \(analysis)")
      return
    }
    let waveform = try await session.runParsed(analysis)
    #expect(waveform.metadata.analysisType == .noise)
    #expect(waveform.pointCount > 1)
  }

  @Test
  func parsedTransferFunctionSensitivityAndPoleZeroAreExecutable() async throws {
    let directives = [
      ".tf V(out) V1",
      ".sens V(out)",
      ".sens V(out) ac dec 2 10 1k",
      ".pz in 0 out 0 vol pz",
    ]

    for directive in directives {
      var session = try Session(policy: .developerV1())
      try await session.loadNetlist(
        source: """
          parsed analysis deck
          V1 in 0 dc 1 ac 1
          R1 in out 1k
          C1 out 0 1u
          \(directive)
          .end
          """,
        fileName: "parsed-analysis.cir"
      )
      let analysis = try session.requiredDefaultRunnableAnalysis()
      let waveform = try await session.runParsed(analysis)
      #expect(waveform.pointCount > 0)
      #expect(waveform.variableCount > 0)
    }
  }

  @Test
  func parsedCurrentInputAndDifferentialOutputPoleZeroAreExecutable() async throws {
    var session = try Session(policy: .developerV1())
    try await session.loadNetlist(
      source: """
        current-input differential-output pole-zero
        I1 in 0 dc 0
        R1 in out 1k
        R2 in 0 2k
        C1 out 0 1u
        .pz in 0 out in cur pz
        .end
        """,
      fileName: "current-differential-pz.cir"
    )
    let analysis = try session.requiredDefaultRunnableAnalysis()
    let waveform = try await session.runParsed(analysis)
    #expect(waveform.metadata.analysisType == .poleZero)
    #expect(waveform.pointCount > 0)
  }

  @Test
  func parsedFourierUsesTransientDirectiveAndSupportsBranchCurrent() async throws {
    var session = try Session(policy: .developerV1())
    try await session.loadNetlist(
      source: """
        Fourier execution deck
        V1 in 0 sin(0 1 1k)
        R1 in out 1k
        C1 out 0 1u
        .options tranmaxaccepted=250000 tranmaxattempts=1000000 tranmaxiterations=5000000 tranmaxscalars=1000000 tranmaxdimension=256 tranmaxwork=1e15 tranmaxbreakpoints=250000
        .tran 10u 2m
        .four 1k V(out) I(V1)
        .end
        """,
      fileName: "fourier.cir"
    )
    let fourier = try #require(session.parsedNetlist?.analyses.first {
      if case .fourier = $0 { return true }
      return false
    })
    let waveform = try await session.runParsed(fourier)
    #expect(waveform.metadata.analysisType == .fourier)
    let columns = waveform.variables
    let current = try #require(columns.first { $0.name.lowercased() == "i(v1)_mag" })
    let voltage = try #require(columns.first { $0.name.lowercased() == "v(out)_mag" })
    let phases = columns.filter { $0.name.hasSuffix("_phase") }
    #expect(current.type == .current && current.unit == .ampere)
    #expect(voltage.type == .voltage && voltage.unit == .volt)
    #expect(phases.count == 2)
    #expect(phases.allSatisfy { $0.type == .phase && $0.unit == .degree })
  }

  @Test
  func defaultAnalysisRejectsMissingDirectiveInsteadOfOperatingPointFallback() async throws {
    let deck = """
      no analysis deck
      V1 1 0 dc 1
      R1 1 0 1k
      .end
      """
    var session = try Session(policy: .developerV1())
    try await session.loadNetlist(source: deck, fileName: "no-analysis.cir")

    #expect(session.firstRunnableAnalysis == nil)
    #expect(try session.defaultRunnableAnalysis() == nil)
    #expect(throws: CLIError.self) {
      _ = try session.requiredDefaultRunnableAnalysis()
    }
    do {
      _ = try await session.run(.op)
    } catch {
      Issue.record("explicit operating point remains supported and should not fail: \(error)")
    }
  }

  @Test
  func requiredDefaultRunnableAnalysisRejectsMissingDirective() async throws {
    var session = try Session(policy: .developerV1())
    try await session.loadNetlist(
      source: """
        no analysis deck
        V1 1 0 dc 1
        R1 1 0 1k
        .end
        """,
      fileName: "no-analysis.cir"
    )

    do {
      _ = try session.requiredDefaultRunnableAnalysis()
      Issue.record("expected missing analysis directive to fail")
    } catch let error as CLIError {
      guard case .missingAnalysisDirective = error else {
        Issue.record("expected missingAnalysisDirective, got \(error)")
        return
      }
    } catch {
      Issue.record("unexpected error: \(error)")
    }
  }

  @Test
  func sessionResolvesOptionsAndOperatingPointMeasurements() async throws {
    let deck = """
      op measure deck
      V1 1 0 dc 2
      R1 1 2 1k
      R2 2 0 1k
      .options reltol=1e-4
      .op
      .meas op vout find V(2) at=0
      .end
      """
    var session = try Session(policy: .developerV1())
    try await session.loadNetlist(source: deck, fileName: "op-measure.cir")

    #expect(approxEqual(session.analysisOptions.convergence.reltol, 1e-4))

    let analysis = try #require(session.firstRunnableAnalysis)
    _ = try await session.runParsed(analysis)

    let measurement = try #require(session.lastMeasurements.first)
    #expect(measurement.analysisType == .op)
    #expect(measurement.name == "vout")
    #expect(approxEqual(measurement.value, 1.0, rel: 1e-9))
    #expect(measurement.unit == "V")
  }

  @Test
  func parsedDCSweepResolvesParameterExpressions() async throws {
    let deck = """
      parameterized dc deck
      .param vstop=1 vstep={vstop/2}
      V1 in 0 dc 0
      R1 in 0 1k
      .dc V1 0 {vstop} {vstep}
      .end
      """
    var session = try Session(policy: .developerV1())
    try await session.loadNetlist(source: deck, fileName: "parameterized-dc.cir")

    let analysis = try #require(session.firstRunnableAnalysis)
    let waveform = try await session.runParsed(analysis)

    #expect(waveform.metadata.analysisType == .dc)
    #expect(waveform.sweepValues.count == 3)
    #expect(approxEqual(waveform.sweepValues[safe: 0], 0.0))
    #expect(approxEqual(waveform.sweepValues[safe: 1], 0.5))
    #expect(approxEqual(waveform.sweepValues[safe: 2], 1.0))
  }

  @Test
  func parsedDCSweepRejectsUnknownSource() async throws {
    let deck = """
      bad dc source deck
      V1 in 0 dc 0
      R1 in 0 1k
      .dc VMISSING 0 1 0.5
      .end
      """
    try await expectParsedRunFailure(
      deck: deck,
      fileName: "missing-dc-source.cir",
      containing: "Missing DC source"
    )
  }

  @Test
  func parsedDCSweepRejectsNonSourceInstance() async throws {
    let deck = """
      bad dc source type deck
      V1 in 0 dc 0
      R1 in 0 1k
      .dc R1 0 1 0.5
      .end
      """
    try await expectParsedRunFailure(
      deck: deck,
      fileName: "non-source-dc.cir",
      containing: "DC sweep requires an independent source"
    )
  }

  @Test
  func parsedDCSweepRejectsUnresolvedExpressions() async throws {
    let deck = """
      unresolved dc expression deck
      V1 in 0 dc 0
      R1 in 0 1k
      .dc V1 0 {missing_stop} 0.5
      .end
      """
    try await expectParsedRunFailure(
      deck: deck,
      fileName: "unresolved-dc-expression.cir",
      containing: "mos.resolution"
    )
  }

  private func expectParsedRunFailure(
    deck: String,
    fileName: String,
    containing expectedMessage: String
  ) async throws {
    var session = try Session(policy: .developerV1())
    try await session.loadNetlist(source: deck, fileName: fileName)
    let analysis = try #require(session.firstRunnableAnalysis)

    do {
      _ = try await session.runParsed(analysis)
      Issue.record("expected parsed analysis to fail")
    } catch {
      let failure = CoreSpiceCLIFailure(error: error)
      if expectedMessage == "mos.resolution" {
        #expect(failure.code == expectedMessage)
      } else {
        #expect(failure.code == "analysis.unsupported-capability")
        #expect(failure.message.contains(expectedMessage))
      }
    }
  }
  @Test
  func frequencyAnalysesApplyNonzeroNodesetToFirstOperatingPointSolve() async throws {
    for mode in ["parsed-ac", "override-ac", "noise"] {
      for useGuess in [true, false] {
        let directive = mode == "noise" ? ".noise V(out) I1 lin 2 1k 10k" : ".ac lin 2 1k 10k"
        let source = """
          frequency initial guess
          I1 0 out 0.001 AC 1
          R1 out 0 1000
          .options gmin=0 itl1=1 tranmaxaccepted=10 tranmaxattempts=10 tranmaxiterations=1 tranmaxscalars=100 tranmaxdimension=10 tranmaxwork=1000000 tranmaxbreakpoints=10
          \(useGuess ? ".nodeset V(out)=1" : "")
          \(directive)
          .end
          """
        var session = try Session(policy: .developerV1())
        try await session.loadNetlist(source: source, fileName: "frequency-nodeset.cir")
        do {
          let waveform: WaveformData
          if mode == "override-ac" {
            waveform = try await session.run(.ac(sweep: .linear(start: 1000, stop: 10000, points: 2)))
          } else {
            waveform = try await session.runParsed(session.requiredDefaultRunnableAnalysis())
          }
          #expect(useGuess, "Frequency OP completed without its required initial guess under a one-iteration budget")
          #expect(waveform.pointCount == 2)
          if mode != "noise" {
            let value = try #require(waveform.complexValue(variable: 0, point: 0))
            #expect(abs(value.real - 1000) < 1e-9 && abs(value.imag) < 1e-9)
          }
        } catch {
          guard !useGuess else { throw error }
          #expect(session.lastWaveform == nil)
        }
      }
    }
  }

}

private extension Array {
  subscript(safe index: Int) -> Element? {
    guard indices.contains(index) else { return nil }
    return self[index]
  }

}
