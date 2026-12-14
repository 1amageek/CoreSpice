@testable import CoreSpice
import CoreSpiceIO
import Testing

extension PreparedNativeExecutionTests {
    @Test func passivePreparationSharesInstancesAndReleasesStorage() async throws {
        let source = try await input("passive\nV1 x 0 1\nR1 x y 1k\nR2 y 0 1k\nC1 y 0 1n\n.op\n.end\n")
        let resources = SourceBoundaryTestResources()
        let limits = try mosLimits()
        let conditions = try source.configuration.options.operatingConditions()
        do {
            let owner = try NativeCircuitPreparer().prepare(ir: source.circuit, registry: .standard(),
                operatingConditions: conditions, limits: limits, numericalLimits: source.configuration.numericalLimits,
                resources: resources)
            #expect(owner.plan.ir.instances.count == 4)
            #expect(owner.plan.ir.instances.isTriviallyIdentical(to: source.circuit.instances))
            #expect(owner.record.mosPreparationReceipts.isEmpty)
            #expect(owner.record.diodePreparationReceipts.isEmpty)
            let node = try #require(owner.plan.ir.nodeNames.first { $0.value == "y" }?.key)
            let result = try await DCAnalysis().run(circuit: owner, solver: SparseLUSolver(),
                observer: nil, cancellation: .init())
            let voltage = try result.result.voltage(at: node)
            #expect(abs(voltage - 0.5) < 1e-8)
        }
        #expect(resources.used(.liveOwnedBytes) == 0)
        #expect(resources.used(.temporaryBytes) == 0)
    }
}
