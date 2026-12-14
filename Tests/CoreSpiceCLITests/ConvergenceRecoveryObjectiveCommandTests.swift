import CoreSpice
import Foundation
import Testing
@testable import CoreSpiceCLICore

@Suite("CoreSpice convergence recovery objective command")
struct ConvergenceRecoveryObjectiveCommandTests {
    @Test func plansFromTheActualNewtonFailureWithoutParsingItsMessage() throws {
        let root = try makeTemporaryRoot("newton-failure")
        defer { removeTemporaryRoot(root) }
        let failureURL = root.appending(path: "failure.json")
        let optionsURL = root.appending(path: "options.json")
        let output = root.appending(path: "plan.json")
        let cause = AnalysisError.convergenceFailure(iterations: 50, residualNorm: 1.25e-14)
        let failure = CoreSpiceCLIFailure(error: SPICENativeExecutionError.numerical(cause))
        #expect(failure == CoreSpiceCLIFailure(error: cause))
        let bytes = try JSONEncoder().encode(failure)
        var fields = try #require(JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        fields["message"] = "Newton failed"
        let changed = try JSONSerialization.data(withJSONObject: fields)
        try changed.write(to: failureURL)
        try writeJSON(CoreSpiceConvergenceAnalysisOptions(analysisType: "tran", maxIterations: 50), to: optionsURL)
        let command = try CoreSpiceConvergenceRecoveryObjectiveCommand(arguments: [
            "--diagnostic-report", failureURL.path, "--netlist", root.appending(path: "deck.cir").path,
            "--analysis-options", optionsURL.path, "--output", output.path,
        ])
        try command.run()
        let plan = try readJSON(CoreSpiceConvergenceRecoveryPlanningProblem.self, from: output)
        let diagnostic = try #require(plan.diagnostics.first)
        #expect(plan.diagnostics.count == 1 && plan.analysisType == "tran")
        #expect(diagnostic.code == failure.code && diagnostic.message == "Newton failed")
        #expect(diagnostic.iteration == 50 && diagnostic.residualNorm == 1.25e-14)
        #expect(diagnostic.component == nil && diagnostic.time == nil)
        #expect(plan.retryOptions.contains { $0.optionID == "increase-max-iterations" && $0.proposedValue == 100 })
        #expect(plan.sourceRefs.contains { $0.path == failureURL.path })
    }

    @Test func transientInitialFailureOnlyOffersApplicableRetries() async throws {
        let root = try makeTemporaryRoot("initial-dc")
        defer { removeTemporaryRoot(root) }
        let deck = root.appending(path: "deck.cir")
        let csv = root.appending(path: "wave.csv")
        let failureURL = root.appending(path: "failure.json")
        let optionsURL = root.appending(path: "options.json")
        let output = root.appending(path: "plan.json")
        let source = "Startup\n.options itl1=1\nV1 x 0 1\nR1 x 0 1k\n.tran 50p 4n\n.end\n"
        try source.write(to: deck, atomically: true, encoding: .utf8)
        let prepared = CoreSpicePreparedCommand(arguments: [deck.path, "--json", "--csv", csv.path])
        do {
            _ = try await prepared.execute()
            Issue.record("Initial solve unexpectedly succeeded")
            return
        } catch {
            let failure = CoreSpiceCLIFailure(error: error)
            #expect(failure.code == "analysis.convergence-failure")
            #expect(failure.convergence?.iterations == 1)
            try writeJSON(failure, to: failureURL)
        }
        #expect(!FileManager.default.fileExists(atPath: csv.path))
        let command = try CoreSpiceConvergenceRecoveryObjectiveCommand(arguments: [
            "--diagnostic-report", failureURL.path, "--netlist", deck.path,
            "--analysis-options", optionsURL.path, "--output", output.path,
        ])
        try writeJSON(CoreSpiceConvergenceAnalysisOptions(analysisType: "op"), to: optionsURL)
        #expect(throws: CLIError.self) { try command.run() }
        #expect(!FileManager.default.fileExists(atPath: output.path))
        let options = CoreSpiceConvergenceAnalysisOptions(
            analysisType: "tran", maxIterations: 1, timestep: 5e-11, integrationMethod: "trapezoidal")
        try writeJSON(options, to: optionsURL)
        try command.run()
        let plan = try readJSON(CoreSpiceConvergenceRecoveryPlanningProblem.self, from: output)
        #expect(plan.retryOptions.map(\.action) == ["increase-max-iterations"])
        #expect(plan.diagnostics.first?.phase == .transientOperatingPoint)

        var startup = try #require(plan.diagnostics.first)
        startup.message = "The timestep is unrelated to the initial solve"
        var report = CoreSpiceConvergenceDiagnosticReport(analysisType: "tran", diagnostics: [startup])
        try writeJSON(report, to: failureURL)
        try command.run()
        let startupOnly = try readJSON(CoreSpiceConvergenceRecoveryPlanningProblem.self, from: output)
        #expect(startupOnly.retryOptions.map(\.action) == ["increase-max-iterations"])
        report.diagnostics.append(.init(severity: "error", code: "timestep", message: "Step rejection"))
        try writeJSON(report, to: failureURL)
        try command.run()
        let mixed = try readJSON(CoreSpiceConvergenceRecoveryPlanningProblem.self, from: output)
        #expect(mixed.retryOptions.contains { $0.action == "reduce-timestep" })
        #expect(mixed.retryOptions.contains { $0.action == "switch-integration-method" })
    }

    @Test func refusesIncompleteOrAmbiguousFailuresBeforeWritingAPlan() throws {
        let root = try makeTemporaryRoot("rejected-failure")
        defer { removeTemporaryRoot(root) }
        let failureURL = root.appending(path: "failure.json")
        let optionsURL = root.appending(path: "options.json")
        let output = root.appending(path: "plan.json")
        try writeJSON(CoreSpiceConvergenceAnalysisOptions(analysisType: "tran"), to: optionsURL)
        let command = try CoreSpiceConvergenceRecoveryObjectiveCommand(arguments: [
            "--diagnostic-report", failureURL.path, "--netlist", root.appending(path: "deck.cir").path,
            "--analysis-options", optionsURL.path, "--output", output.path,
        ])
        let original: [String: Any] = [
            "status": "failed", "stage": "analysis", "code": "analysis.convergence-failure",
            "message": "Newton failed", "convergence": ["iterations": 50, "residualNorm": 0.1],
        ]
        let mutations: [[String: Any]] = [
            ["convergence": NSNull()], ["stage": "measure"], ["status": "succeeded"],
            ["code": "analysis.cancelled"], ["convergence": ["iterations": 0, "residualNorm": 1]],
            ["convergence": ["iterations": 2, "residualNorm": -1]],
            ["convergence": ["iterations": 2, "residualNorm": 1, "phase": "unknown"]],
            ["analysisType": "tran", "diagnostics": [
                ["severity": "error", "code": "other", "message": "Other failure", "suggestedActions": []]
            ]],
        ]
        for mutation in mutations {
            let fields = original.merging(mutation) { _, value in value }
            let bytes = try JSONSerialization.data(withJSONObject: fields)
            try bytes.write(to: failureURL)
            #expect(throws: CLIError.self) { try command.run() }
            #expect(!FileManager.default.fileExists(atPath: output.path))
        }
    }

    @Test func commandWritesConvergenceRecoveryPlanningProblem() throws {
        let root = try makeTemporaryRoot("convergence-recovery-command")
        defer { removeTemporaryRoot(root) }
        let diagnosticPath = root.appending(path: "diagnostics.json")
        let netlistPath = root.appending(path: "oscillator.cir")
        let optionsPath = root.appending(path: "analysis-options.json")
        let outputPath = root.appending(path: "convergence-recovery-problem.json")

        try Data("* oscillator\n.end\n".utf8).write(to: netlistPath, options: .atomic)
        try writeJSON(
            CoreSpiceConvergenceDiagnosticReport(
                runID: "sim-run-2",
                analysisType: "tran",
                diagnostics: [
                    CoreSpiceConvergenceDiagnostic(
                        severity: "error",
                        code: "timestep-too-small",
                        message: "Transient timestep became too small near an edge.",
                        component: "M1",
                        iteration: 40,
                        residualNorm: 1.2e-3,
                        time: 2.5e-9
                    ),
                ]
            ),
            to: diagnosticPath
        )
        try writeJSON(
            CoreSpiceConvergenceAnalysisOptions(
                analysisType: "tran",
                reltol: 1.0e-4,
                maxIterations: 50,
                gmin: 1.0e-13,
                timestep: 1.0e-10,
                stopTime: 1.0e-6,
                integrationMethod: "trapezoidal"
            ),
            to: optionsPath
        )

        let command = try CoreSpiceConvergenceRecoveryObjectiveCommand(arguments: [
            "--diagnostic-report",
            diagnosticPath.path(percentEncoded: false),
            "--netlist",
            netlistPath.path(percentEncoded: false),
            "--analysis-options",
            optionsPath.path(percentEncoded: false),
            "--output",
            outputPath.path(percentEncoded: false),
            "--problem-id",
            "tran-convergence-recovery",
            "--created-at",
            "2026-06-30T00:00:00Z",
            "--pretty",
        ])
        try command.run()

        let problem = try readJSON(
            CoreSpiceConvergenceRecoveryPlanningProblem.self,
            from: outputPath
        )
        #expect(problem.schemaVersion == 1)
        #expect(problem.problemID == "tran-convergence-recovery")
        #expect(problem.status == "requires-retry")
        #expect(problem.analysisType == "tran")
        #expect(problem.objectives.count == 1)
        let objective = try #require(problem.objectives.first)
        #expect(objective.target == "restore-simulation-convergence")
        #expect(objective.diagnosticCode == "timestep-too-small")
        #expect(objective.component == "M1")
        #expect(problem.retryOptions.contains {
            $0.optionID == "increase-max-iterations"
                && $0.parameterName == "maxIterations"
                && $0.currentValue == 50
                && $0.proposedValue == 100
        })
        #expect(problem.retryOptions.contains {
            $0.optionID == "raise-gmin"
                && $0.parameterName == "gmin"
                && $0.currentValue == 1.0e-13
                && $0.proposedValue == 1.0e-12
        })
        #expect(problem.retryOptions.contains {
            $0.optionID == "reduce-timestep"
                && $0.parameterName == "timestep"
                && $0.currentValue == 1.0e-10
                && $0.proposedValue == 5.0e-11
        })
        #expect(problem.retryOptions.contains {
            $0.optionID == "switch-to-backward-euler"
                && $0.action == "switch-integration-method"
        })
        #expect(problem.sourceRefs.map(\.refID) == [
            "simulation-diagnostic",
            "spice-netlist-ref",
            "analysis-options",
        ])
        #expect(problem.verificationGates.contains("simulation-completed"))
        #expect(problem.verificationGates.contains("artifact-integrity"))
    }

    @Test func builderRejectsInvalidRetryPolicy() throws {
        let request = CoreSpiceConvergenceRecoveryObjectiveRequest(
            problemID: "invalid-policy",
            createdAt: "2026-06-30T00:00:00Z",
            diagnosticReport: CoreSpiceConvergenceDiagnosticReport(
                analysisType: "op",
                diagnostics: [
                    CoreSpiceConvergenceDiagnostic(
                        severity: "error",
                        code: "convergence-stall",
                        message: "Newton residual stalled."
                    ),
                ]
            ),
            netlistRef: CoreSpiceConvergenceSourceRef(
                refID: "spice-netlist-ref",
                path: "input.cir",
                kind: "spice-netlist"
            ),
            analysisOptions: CoreSpiceConvergenceAnalysisOptions(analysisType: "op"),
            retryPolicy: CoreSpiceConvergenceRetryPolicy(timestepScale: 1.2)
        )

        #expect(throws: CoreSpiceConvergenceRecoveryObjectiveError.invalidRetryPolicy(
            "timestepScale must be between 0 and 1"
        )) {
            _ = try CoreSpiceConvergenceRecoveryObjectiveBuilder().makePlanningProblem(request: request)
        }
    }

    @Test func builderRejectsDiagnosticsWithoutMachineReadableCode() throws {
        let request = CoreSpiceConvergenceRecoveryObjectiveRequest(
            problemID: "missing-diagnostic-code",
            createdAt: "2026-06-30T00:00:00Z",
            diagnosticReport: CoreSpiceConvergenceDiagnosticReport(
                analysisType: "tran",
                diagnostics: [
                    CoreSpiceConvergenceDiagnostic(
                        severity: "error",
                        code: " ",
                        message: "Transient timestep became too small."
                    ),
                ]
            ),
            netlistRef: CoreSpiceConvergenceSourceRef(
                refID: "spice-netlist-ref",
                path: "input.cir",
                kind: "spice-netlist"
            ),
            analysisOptions: CoreSpiceConvergenceAnalysisOptions(analysisType: "tran")
        )

        #expect(throws: CoreSpiceConvergenceRecoveryObjectiveError.emptyDiagnosticField(
            index: 1,
            field: "code"
        )) {
            _ = try CoreSpiceConvergenceRecoveryObjectiveBuilder().makePlanningProblem(request: request)
        }
    }

    @Test func builderRejectsAnalysisTypeMismatch() throws {
        let request = CoreSpiceConvergenceRecoveryObjectiveRequest(
            problemID: "analysis-type-mismatch",
            createdAt: "2026-06-30T00:00:00Z",
            diagnosticReport: CoreSpiceConvergenceDiagnosticReport(
                analysisType: "tran",
                diagnostics: [
                    CoreSpiceConvergenceDiagnostic(
                        severity: "error",
                        code: "timestep-too-small",
                        message: "Transient timestep became too small."
                    ),
                ]
            ),
            netlistRef: CoreSpiceConvergenceSourceRef(
                refID: "spice-netlist-ref",
                path: "input.cir",
                kind: "spice-netlist"
            ),
            analysisOptions: CoreSpiceConvergenceAnalysisOptions(analysisType: "op")
        )

        #expect(throws: CoreSpiceConvergenceRecoveryObjectiveError.analysisTypeMismatch(
            report: "tran",
            options: "op"
        )) {
            _ = try CoreSpiceConvergenceRecoveryObjectiveBuilder().makePlanningProblem(request: request)
        }
    }

    @Test func builderKeepsRequiredNetlistRefWhenCustomSourceRefsOmitIt() throws {
        let request = CoreSpiceConvergenceRecoveryObjectiveRequest(
            problemID: "custom-source-refs",
            createdAt: "2026-06-30T00:00:00Z",
            diagnosticReport: CoreSpiceConvergenceDiagnosticReport(
                analysisType: "tran",
                diagnostics: [
                    CoreSpiceConvergenceDiagnostic(
                        severity: "error",
                        code: "timestep-too-small",
                        message: "Transient timestep became too small.",
                        component: " M1 ",
                        suggestedActions: [" ", "reduce-local-timestep"]
                    ),
                ]
            ),
            netlistRef: CoreSpiceConvergenceSourceRef(
                refID: "spice-netlist-ref",
                path: "input.cir",
                kind: "spice-netlist"
            ),
            analysisOptions: CoreSpiceConvergenceAnalysisOptions(
                analysisType: "tran",
                timestep: 1.0e-9
            ),
            sourceRefs: [
                CoreSpiceConvergenceSourceRef(
                    refID: "simulation-diagnostic",
                    path: "diagnostics.json",
                    kind: "simulation-diagnostic"
                ),
            ]
        )

        let problem = try CoreSpiceConvergenceRecoveryObjectiveBuilder().makePlanningProblem(request: request)

        #expect(problem.sourceRefs.map(\.refID) == [
            "simulation-diagnostic",
            "spice-netlist-ref",
        ])
        let diagnostic = try #require(problem.diagnostics.first)
        #expect(diagnostic.component == "M1")
        #expect(diagnostic.suggestedActions == ["reduce-local-timestep"])
    }

    @Test func diagnosticJSONRejectsMissingSuggestedActions() throws {
        let json = """
        {
          "severity": "error",
          "code": "newton-stalled",
          "message": "Newton residual stalled."
        }
        """
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(
                CoreSpiceConvergenceDiagnostic.self,
                from: Data(json.utf8)
            )
        }
    }

    @Test func commandRejectsUnknownArgument() throws {
        #expect(throws: CLIError.self) {
            _ = try CoreSpiceConvergenceRecoveryObjectiveCommand(arguments: ["--unknown"])
        }
    }

    private func makeTemporaryRoot(_ name: String) throws -> URL {
        let root = FileManager.default.temporaryDirectory
            .appending(path: "ConvergenceRecoveryObjectiveCommandTests-\(name)-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        return root
    }

    private func removeTemporaryRoot(_ root: URL) {
        do {
            try FileManager.default.removeItem(at: root)
        } catch {
            Issue.record("Failed to remove temporary root \(root.path(percentEncoded: false)): \(error)")
        }
    }

    private func writeJSON<T: Encodable>(_ value: T, to url: URL) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(value)
        try data.write(to: url, options: .atomic)
    }

    private func readJSON<T: Decodable>(_ type: T.Type, from url: URL) throws -> T {
        let data = try Data(contentsOf: url)
        return try JSONDecoder().decode(type, from: data)
    }
}
