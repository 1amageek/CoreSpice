import CoreSpiceAnalysis
import Foundation
import Testing
@testable import CoreSpice
@testable import CoreSpiceCLICore

@Suite("CLI original physical equation failure", .timeLimit(.minutes(1)))
struct PhysicalResidualFailureTests {
    @Test func finitePhysicalResidualPreservesRowUnitsAndNativeCauseInJSON() throws {
        for (kind, name, unit) in [
            (DCEquationKind.electricalPotential, "electricalPotential", "A"),
            (.electricalFlow, "electricalFlow", "V"),
            (.thermalPotential, "thermalPotential", "W"),
        ] {
            let physical = SPICEOSDIPhysicalResidualFailure(gate: .staticEquation, row: 7, kind: kind,
                residual: -2.5e-5, absoluteTolerance: 1e-9)
            let direct = CoreSpiceCLIFailure(error: physical)
            let wrapped = CoreSpiceCLIFailure(error: SPICENativeExecutionError.numerical(physical))
            #expect(wrapped == direct)
            #expect(wrapped.status == "failed")
            #expect(wrapped.code == "analysis.physical-residual")
            #expect(wrapped.stage == "analysis")
            let detail = try #require(wrapped.physicalResidual)
            #expect(detail.row == 7 && detail.gate == "staticEquation")
            #expect(detail.unit == unit && detail.kind == name)
            #expect(detail.residual == physical.residual && detail.absoluteTolerance == physical.absoluteTolerance)
            #expect(detail.timeSeconds == nil && detail.timeStepSeconds == nil)
            #expect(detail.method == nil && detail.timeStepLowSeconds == nil)
            #expect(wrapped.message.contains("row 7 (\(name))"))
            #expect(wrapped.message.contains("residual \(physical.residual) \(unit)"))
            #expect(wrapped.message.contains("absolute tolerance \(physical.absoluteTolerance) \(unit)"))
            #expect(try JSONDecoder().decode(CoreSpiceCLIFailure.self, from: JSONEncoder().encode(wrapped)) == wrapped)
        }
    }

    @Test func preservesRejectedTransientTrialAndLegacyRecords() throws {
        let cases: [(SPICEOSDIPhysicalResidualFailure.Gate, String, String)] = [
            (.transientCompanion(.init(method: .backwardEuler, timeStep: 0.25, currentTime: 2,
                timeStepLowComponent: 0x1p-60)), "transientCompanion", "backwardEuler"),
            (.transientCanonical(.init(method: .trapezoidal, timeStep: 0.25, currentTime: 2,
                timeStepLowComponent: 0x1p-60)), "transientCanonical", "trapezoidal"),
        ]
        for (gate, name, method) in cases {
            let cause = SPICEOSDIPhysicalResidualFailure(gate: gate, row: 1, kind: .electricalFlow,
                residual: -1.25e-6, absoluteTolerance: 1e-6)
            let direct = CoreSpiceCLIFailure(error: cause)
            let failure = CoreSpiceCLIFailure(error: SPICENativeExecutionError.numerical(cause))
            let data = try JSONEncoder().encode(failure)
            let decoded = try JSONDecoder().decode(CoreSpiceCLIFailure.self, from: data)
            #expect(decoded == direct)
            let record = try #require(decoded.physicalResidual)
            #expect(record.gate == name && record.method == method)
            #expect(record.timeSeconds == 2 && record.timeStepSeconds == 0.25)
            #expect(record.timeStepLowSeconds == 0x1p-60)
            #expect(record.row == 1 && record.unit == "V" && record.residual == -1.25e-6)
        }
        let legacy = Data(#"{"status":"failed","code":"analysis.physical-residual","message":"prior"}"#.utf8)
        let decoded = try JSONDecoder().decode(CoreSpiceCLIFailure.self, from: legacy)
        #expect(decoded.physicalResidual == nil)
        let cancelled = CoreSpiceCLIFailure(error: CancellationError())
        let encoded = try JSONEncoder().encode(cancelled)
        let fields = try #require(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
        #expect(fields["physicalResidual"] == nil)
    }
}
