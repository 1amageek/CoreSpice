import CircuiteFoundation
import Foundation
import Testing

@testable import CoreSpiceCLICore

/// Coverage for the `corespice measure` post-hoc waveform measurement verb:
/// - FIND ... AT and MAX evaluated against an inline waveform CSV
/// - structured failure record for a missing variable
/// - typed error record for a malformed CSV
/// - text-mode `name=value [unit]` output format
/// - analysis-domain mismatch is a failure, not a skip
/// - exit codes follow the JSON record convention (0 / 2 json / 1 text)
@Suite
struct MeasureCommandTests {

  // MARK: Helpers

  private func makeTemporaryDirectory() throws -> URL {
    let url = FileManager.default.temporaryDirectory
      .appendingPathComponent("corespice-measure-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    return url
  }

  private func removeDirectory(_ url: URL) {
    do {
      try FileManager.default.removeItem(at: url)
    } catch {
      Issue.record("failed to remove temporary directory \(url.path): \(error)")
    }
  }

  private func writeCSV(_ content: String, in directory: URL) throws -> String {
    let url = directory.appendingPathComponent("waveform.csv")
    try content.write(to: url, atomically: true, encoding: .utf8)
    return url.path
  }

  /// A linear ramp: V(out) rises 0 -> 1 V over 0 -> 10 us; I(v1) falls 2 -> 0 A.
  private let rampCSV = """
    time [s],V(out) [V],I(v1) [A]
    0,0,2
    5e-06,0.5,1
    1e-05,1,0
    """

  private func executeMeasure(
    waveform: String,
    specs: [String]
  ) async throws -> CoreSpiceCLIMeasurementRunRecord {
    var arguments = ["--waveform", waveform]
    for spec in specs {
      arguments += ["--measure", spec]
    }
    let options = try CoreSpiceMeasureOptions(arguments: arguments)
    return try await CoreSpiceMeasureCommand(options: options).execute()
  }

  private func measureFailure(
    waveform: String,
    specs: [String]
  ) async throws -> CoreSpiceCLIFailure {
    do {
      _ = try await executeMeasure(waveform: waveform, specs: specs)
    } catch {
      return CoreSpiceCLIFailure(error: error)
    }
    throw CLIError.state("expected measure run to fail for specs: \(specs)")
  }

  // MARK: FIND ... AT

  @Test func integerExpressionsRetainLargeValuesAndRejectInvalidInputs() async throws {
    let directory = try makeTemporaryDirectory()
    defer { removeDirectory(directory) }
    let path = try writeCSV(rampCSV, in: directory)
    let valid = try await executeMeasure(waveform: path, specs: ["tran t WHEN int(1e30)=1e30"])
    #expect(valid.measurements.map(\.value) == [0])
    for spec in ["WHEN V(1e30)=1", "WHEN int(sqrt(-1))=1", "WHEN int(exp(1000))=1"] {
      let failure = try await measureFailure(waveform: path, specs: ["tran t " + spec])
      #expect(failure.code == "measure.evaluation")
    }
    let invalid = try await measureFailure(waveform: path, specs: ["tran t FIND V(1e30) AT=1u"])
    #expect(invalid.message.contains("representable integer range"))
  }

  @Test
  func findAtEvaluatesStoredWaveform() async throws {
    let directory = try makeTemporaryDirectory()
    defer { removeDirectory(directory) }
    let csvPath = try writeCSV(rampCSV, in: directory)

    let summary = try await executeMeasure(
      waveform: csvPath,
      specs: ["tran vmid FIND V(out) AT=2.5u"]
    )

    #expect(summary.status == "succeeded")
    #expect(summary.invocation.mode == .externalProcess)
    #expect(summary.invocation.executable == "corespice")
    #expect(summary.invocation.arguments.first == "measure")
    #expect(summary.inputArtifact.descriptor.role == .input)
    #expect(summary.inputArtifact.descriptor.kind == .waveform)
    #expect(summary.inputArtifact.descriptor.format == .csv)
    #expect(summary.inputArtifact.digest.algorithm == .sha256)
    #expect(summary.inputArtifact.digest.hexadecimalValue.count == 64)
    #expect(summary.inputArtifact.byteCount == UInt64(Data(rampCSV.utf8).count))
    #expect(summary.waveform.points == 3)
    #expect(summary.waveform.variables == ["V(out)", "I(v1)"])
    let measurement = try #require(summary.measurements.first)
    #expect(measurement.analysis == "tran")
    #expect(measurement.name == "vmid")
    #expect(abs(measurement.value - 0.25) < 1e-12)
    #expect(measurement.unit == "V")
  }

  // MARK: Aggregates

  @Test
  func rmsIntegratesTheInterpolatedSignal() async throws {
    let directory = try makeTemporaryDirectory()
    defer { removeDirectory(directory) }
    let csvPath = try writeCSV(rampCSV, in: directory)
    let summary = try await executeMeasure(
      waveform: csvPath,
      specs: ["tran vrms RMS V(out)", "tran irms RMS I(v1) FROM=2.5u TO=7.5u"]
    )
    let voltage = try #require(summary.measurements.first)
    let current = try #require(summary.measurements.last)
    #expect(summary.measurements.count == 2)
    #expect(voltage.unit == "V")
    #expect(current.unit == "A")
    #expect(abs(voltage.value - (1.0 / 3).squareRoot()) <= 2e-15)
    #expect(abs(current.value - (13.0 / 12).squareRoot()) <= 2e-15)
    let failure = try await measureFailure(
      waveform: csvPath,
      specs: ["tran invalid RMS V(out) FROM=5u TO=5u"]
    )
    #expect(failure.code == "measure.evaluation")
  }

  @Test
  func crossingPreservesFiniteRangeAndRejectsReversedTime() async throws {
    let directory = try makeTemporaryDirectory()
    defer { removeDirectory(directory) }
    let path = try writeCSV("time [s],V(out) [V]\n0,-1e308\n1,1e308\n", in: directory)
    let specs = ["tran cross WHEN V(out)=5e307"]
    let summary = try await executeMeasure(waveform: path, specs: specs)
    #expect(summary.measurements.first?.value == 0.75)
    let badPath = try writeCSV("time [s],V(out) [V]\n0,-1e308\n1,1e308\n0,0\n", in: directory)
    let failure = try await measureFailure(waveform: badPath, specs: specs)
    #expect(failure.code == "measure.evaluation")
  }

  @Test
  func areaAndMeanRetainCancellation() async throws {
    let directory = try makeTemporaryDirectory()
    defer { removeDirectory(directory) }
    let csv = try writeCSV("time [s],V(out) [V]\n0,1e250\n1,1\n2,0\n3,-1e250\n", in: directory)
    let specs = ["tran mean AVG V(out)", "tran area INTEG V(out)"]
    let summary = try await executeMeasure(waveform: csv, specs: specs)
    #expect(summary.measurements.map(\.value) == [1.0 / 3, 1])
    #expect(summary.measurements.map(\.unit) == ["V", "V*s"])
    let large = try writeCSV("time [s],V(out) [V]\n0,1e308\n2,1e308\n", in: directory)
    let failure = try await measureFailure(waveform: large, specs: specs)
    #expect(failure.code == "measure.evaluation")
  }

  @Test
  func sampledEventIsIndependentOfCoordinateRounding() async throws {
    let directory = try makeTemporaryDirectory()
    defer { removeDirectory(directory) }
    let path = try writeCSV("""
      time [s],V(a) [V],V(b) [V]
      0,1,-10
      1,-1,0
      1.0000000000000002,1,10
      """, in: directory)
    let summary = try await executeMeasure(waveform: path, specs: [
      "tran timepoint WHEN V(a)=0 RISE=1",
      "tran sample FIND V(b) WHEN V(a)=0 RISE=1",
      "tran last FIND V(b) WHEN V(a)=0 CROSS=LAST",
      "tran first FIND V(b) WHEN V(a)=0",
    ])
    #expect(summary.measurements.map(\.value) == [1, 5, 5, -5])
    #expect(summary.measurements.map(\.unit) == ["s", "V", "V", "V"])
  }

  @Test
  func delayOrdersExactEventsEvenWhenTheCoordinatesRoundTogether() async throws {
    let directory = try makeTemporaryDirectory()
    defer { removeDirectory(directory) }
    let path = try writeCSV("""
      time [s],V(a) [V],V(b) [V]
      1,0,0
      1.0000000000000002,10,20
      """, in: directory)
    let trigger = "tran dt TRIG V(a) VAL=2 RISE=1 TARG V(b)"
    let summary = try await executeMeasure(waveform: path, specs: [trigger + " VAL=8 RISE=LAST"])
    #expect(summary.measurements.map(\.value) == [Double.ulpOfOne / 5])
    for stop in [4, 2] {
      let failure = try await measureFailure(waveform: path, specs: [trigger + " VAL=\(stop) RISE=1"])
      #expect(failure.code == "measure.evaluation")
      #expect(failure.message.contains("invalid range"))
    }
  }

  @Test
  func selectedEventsRespectOrderDirectionAndPlateaus() async throws {
    let directory = try makeTemporaryDirectory()
    defer { removeDirectory(directory) }
    let csv = try writeCSV("""
      time [s],V(out) [V],V(ramp) [V]
      0,-1,0
      1,0,1
      2,0,2
      3,1,3
      4,-1,4
      5,1,5
      6,-1,6
      7,1,7
      """, in: directory)
    let specs = [
      "tran second WHEN V(out)=0 RISE=2", "tran falling WHEN V(out)=0 FALL=1",
      "tran first WHEN V(out)=0 CROSS=1", "tran last WHEN V(out)=0 CROSS=LAST",
      "tran sample FIND V(ramp) WHEN V(out)=0 FALL=2",
      "tran elapsed TRIG V(out) VAL=0 RISE=2 TARG V(out) VAL=0 FALL=2",
    ]
    let summary = try await executeMeasure(waveform: csv, specs: specs)
    #expect(summary.measurements.map(\.value) == [4.5, 3.5, 1, 6.5, 5.5, 1])
    #expect(summary.measurements.map(\.unit) == ["s", "s", "s", "s", "V", "s"])
    let missing = try await measureFailure(waveform: csv, specs: ["tran missing WHEN V(out)=0 RISE=4"])
    #expect(missing.code == "measure.evaluation")
    #expect(missing.message.contains("rise=4"))
    #expect(missing.message.contains("matched 3"))
    let detail = try #require(missing.missingEvent)
    #expect(detail.name == "missing")
    #expect(detail.variable.lowercased().contains("v(out)"))
    #expect(detail.direction == "rise")
    #expect(detail.ordinal == 4)
    #expect(detail.matched == 3)
    #expect(missing.suggestedActions?.isEmpty == false)
    let encoded = try JSONEncoder().encode(missing)
    let decoded = try JSONDecoder().decode(CoreSpiceCLIFailure.self, from: encoded)
    #expect(decoded == missing)
    let last = try await measureFailure(waveform: csv, specs: ["tran absent WHEN V(out)=2 FALL=LAST"])
    let lastEvent = try #require(last.missingEvent)
    #expect(lastEvent.direction == "fall")
    #expect(lastEvent.ordinal == nil)
    #expect(lastEvent.matched == 0)
    let unranked = try await measureFailure(waveform: csv, specs: ["tran absent WHEN V(out)=2"])
    #expect(unranked.missingEvent == nil)
    #expect(unranked.suggestedActions == nil)
    let legacy = Data(#"{"status":"failed","code":"measure.evaluation","message":"legacy","stage":"measure"}"#.utf8)
    let previous = try JSONDecoder().decode(CoreSpiceCLIFailure.self, from: legacy)
    #expect(previous.missingEvent == nil)
    for spec in [
      "tran absent WHEN V(out)=0 CROSS=6",
      "tran early TRIG V(out) VAL=0 RISE=2 TARG V(out) VAL=0 FALL=1",
      "tran wrong WHEN V(out)>0 FALL=1"
    ] {
      let error = try await measureFailure(waveform: csv, specs: [spec])
      #expect(error.code == "measure.evaluation")
    }
  }

  @Test
  func maxAndAverageAggregatesEvaluate() async throws {
    let directory = try makeTemporaryDirectory()
    defer { removeDirectory(directory) }
    let csvPath = try writeCSV(rampCSV, in: directory)

    let summary = try await executeMeasure(
      waveform: csvPath,
      specs: [
        "tran vpeak MAX V(out)",
        "tran imean AVG I(v1) FROM=0 TO=10u",
      ]
    )

    #expect(summary.measurements.count == 2)
    let peak = summary.measurements[0]
    #expect(peak.name == "vpeak")
    #expect(abs(peak.value - 1.0) < 1e-12)
    #expect(peak.unit == "V")

    let mean = summary.measurements[1]
    #expect(mean.name == "imean")
    #expect(abs(mean.value - 1.0) < 1e-12)
    #expect(mean.unit == "A")
  }

  // MARK: Structured failures

  @Test
  func missingVariableProducesStructuredFailure() async throws {
    let directory = try makeTemporaryDirectory()
    defer { removeDirectory(directory) }
    let csvPath = try writeCSV(rampCSV, in: directory)

    let envelope = try await measureFailure(
      waveform: csvPath,
      specs: ["tran vghost FIND V(nope) AT=5u"]
    )

    #expect(envelope.status == "failed")
    #expect(envelope.code == "measure.evaluation")
    #expect(envelope.stage == "measure")
    #expect(envelope.message.contains("vghost"))
    #expect(envelope.message.contains("V(nope)"))
  }

  @Test
  func timeOutsideWaveformProducesStructuredFailure() async throws {
    let directory = try makeTemporaryDirectory()
    defer { removeDirectory(directory) }
    let csvPath = try writeCSV(rampCSV, in: directory)

    let envelope = try await measureFailure(
      waveform: csvPath,
      specs: ["tran vlate FIND V(out) AT=1m"]
    )

    #expect(envelope.code == "measure.evaluation")
    #expect(envelope.stage == "measure")
    #expect(envelope.message.contains("vlate"))
  }

  @Test
  func analysisDomainMismatchIsFailureNotSkip() async throws {
    let directory = try makeTemporaryDirectory()
    defer { removeDirectory(directory) }
    let csvPath = try writeCSV(rampCSV, in: directory)

    let envelope = try await measureFailure(
      waveform: csvPath,
      specs: ["ac gpeak MAX V(out)"]
    )

    #expect(envelope.code == "measure.analysis-mismatch")
    #expect(envelope.stage == "measure")
    #expect(envelope.message.contains("gpeak"))
  }

  @Test
  func unparsableSpecProducesSpecParseFailure() async throws {
    let directory = try makeTemporaryDirectory()
    defer { removeDirectory(directory) }
    let csvPath = try writeCSV(rampCSV, in: directory)

    let envelope = try await measureFailure(
      waveform: csvPath,
      specs: ["vfinal FIND V(out) AT=5u"]
    )

    #expect(envelope.code == "measure.spec-parse")
    #expect(envelope.stage == "parse")
  }

  // MARK: Malformed CSV

  @Test
  func malformedCSVProducesTypedErrorEnvelope() async throws {
    let directory = try makeTemporaryDirectory()
    defer { removeDirectory(directory) }
    let csvPath = try writeCSV(
      """
      time [s],V(out) [V]
      0,not-a-number
      """,
      in: directory
    )

    let envelope = try await measureFailure(
      waveform: csvPath,
      specs: ["tran vfinal FIND V(out) AT=0"]
    )

    #expect(envelope.status == "failed")
    #expect(envelope.code == "waveform.csv-read")
    #expect(envelope.stage == "load")
    #expect(envelope.message.contains("not-a-number"))
  }

  @Test
  func rowWidthMismatchProducesTypedErrorEnvelope() async throws {
    let directory = try makeTemporaryDirectory()
    defer { removeDirectory(directory) }
    let csvPath = try writeCSV(
      """
      time [s],V(out) [V]
      0,1,7
      """,
      in: directory
    )

    let envelope = try await measureFailure(
      waveform: csvPath,
      specs: ["tran vfinal FIND V(out) AT=0"]
    )

    #expect(envelope.code == "waveform.csv-read")
    #expect(envelope.stage == "load")
  }

  // MARK: Text mode

  @Test
  func textModeFormatsNameValueUnit() async throws {
    let directory = try makeTemporaryDirectory()
    defer { removeDirectory(directory) }
    // Binary-exact time values so the interpolated result is exactly 0.5.
    let csvPath = try writeCSV(
      """
      time [s],V(out) [V]
      0,0
      2,1
      """,
      in: directory
    )

    let summary = try await executeMeasure(
      waveform: csvPath,
      specs: ["tran vmid FIND V(out) AT=1"]
    )

    let lines = CoreSpiceMeasureCommand.textLines(for: summary.measurements)
    #expect(lines == ["vmid=0.5 V"])
  }

  @Test
  func textModeOmitsEmptyUnit() {
    let measurements = [
      CoreSpiceCLIMeasurement(
        analysis: "tran", name: "ratio", value: 2.0, unit: nil)
    ]
    #expect(CoreSpiceMeasureCommand.textLines(for: measurements) == ["ratio=2.0"])
  }

  // MARK: JSON record shape

  @Test
  func measurementRecordEncodesStableArtifactShape() async throws {
    let directory = try makeTemporaryDirectory()
    defer { removeDirectory(directory) }
    let csvPath = try writeCSV(rampCSV, in: directory)

    let summary = try await executeMeasure(
      waveform: csvPath,
      specs: ["tran vmid FIND V(out) AT=5u"]
    )
    let object = try JSONSerialization.jsonObject(
      with: Data(CoreSpiceCLIJSON.encode(summary).utf8))
    let json = try #require(object as? [String: Any])

    #expect(json["status"] as? String == "succeeded")
    let inputArtifact = try #require(json["inputArtifact"] as? [String: Any])
    let descriptor = try #require(inputArtifact["descriptor"] as? [String: Any])
    #expect(descriptor["role"] as? String == "input")
    #expect(descriptor["kind"] as? String == "waveform")
    #expect(descriptor["format"] as? String == "csv")
    #expect(inputArtifact["id"] as? String == summary.inputArtifact.id.description)
    #expect(summary.inputArtifact.byteCount == UInt64(try Data(contentsOf: URL(fileURLWithPath: csvPath)).count))
    #expect(summary.inputArtifact.digest.algorithm == .sha256)
    #expect(summary.inputArtifact.digest.hexadecimalValue.count == 64)
    let measurements = try #require(json["measurements"] as? [[String: Any]])
    #expect(measurements.count == 1)
    #expect(measurements[0]["name"] as? String == "vmid")
    #expect(measurements[0]["unit"] as? String == "V")
    let waveform = try #require(json["waveform"] as? [String: Any])
    #expect(waveform["points"] as? Int == 3)
  }

  // MARK: Exit codes

  @Test
  func exitCodesFollowJSONRecordConvention() async throws {
    let directory = try makeTemporaryDirectory()
    defer { removeDirectory(directory) }
    let csvPath = try writeCSV(rampCSV, in: directory)

    let success = await CoreSpiceCLI.run(arguments: [
      "measure", "--waveform", csvPath,
      "--measure", "tran vmid FIND V(out) AT=5u", "--json",
    ])
    #expect(success == 0)

    let jsonFailure = await CoreSpiceCLI.run(arguments: [
      "measure", "--waveform", csvPath,
      "--measure", "tran vghost FIND V(nope) AT=5u", "--json",
    ])
    #expect(jsonFailure == 2)

    let textFailure = await CoreSpiceCLI.run(arguments: [
      "measure", "--waveform", csvPath,
      "--measure", "tran vghost FIND V(nope) AT=5u",
    ])
    #expect(textFailure == 1)
  }
}
