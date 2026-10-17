import CoreSpiceDevices
import OSDIRuntime
import Synchronization

/// The lock transfers exclusive ownership; foreign code and caller callbacks run unlocked.
package final class OSDIExecutionOwner: Sendable {
    private struct Session: ~Copyable, Sendable {
        var model: OSDIPreparedModel
        let library: OSDILibrary
        var unknowns: [Double]
        let previous: [Double]
        mutating func close() throws(OSDIAdapterFailure) {
            model.close()
            do { try library.close() } catch { throw .runtime(error) }
        }
    }
    private struct State: ~Copyable {
        var session: Session?
        var busy = false
        var closed = false
    }
    package static var logicalStateByteCount: Int { MemoryLayout<Mutex<State>>.stride + 2 * MemoryLayout<Int>.stride }
    private let state: Mutex<State>

    init(model: consuming OSDIPreparedModel, library: OSDILibrary, previous: [Double]) {
        let count = model.topology.activeUnknownCount
        state = Mutex(State(session: Session(model: consume model, library: library,
            unknowns: [Double](repeating: 0, count: count), previous: previous)))
    }

    func stamp(mapping: OSDIBoundMapping, stamper: inout MatrixStamper,
               solution: SolutionState) throws(OSDIAdapterFailure) {
        try withSession { session throws(OSDIAdapterFailure) in
            guard solution.variables.count == mapping.matrixDimension, let stampValue = stamper.stampValue else { throw .invalidMatrixMapping }
            for active in session.unknowns.indices {
                let value = mapping.activeGlobal[active].map { solution.variables[$0] } ?? 0
                guard value.isFinite else { throw .nonfiniteEvaluation }
                session.unknowns[active] = value
            }
            let unknowns = session.unknowns.span
            let previous = session.previous.span
            let evaluationFailure: OSDIAdapterFailure?
            do throws(OSDIError) {
                evaluationFailure = try OSDINativeModelEvaluator().evaluate(model: &session.model,
                    unknowns: unknowns, previousState: previous) { view -> OSDIAdapterFailure? in
                    let count = mapping.rawGlobal.count
                    // Validate the complete contribution before mutating the caller's matrix.
                    for row in 0..<count {
                        guard view.f[row].isFinite else { return .nonfiniteEvaluation }
                        var rhs = -view.f[row]
                        for col in 0..<count {
                            let g = view.g[row * count + col]
                            guard g.isFinite else { return .nonfiniteEvaluation }
                            if let active = mapping.rawActive[col] { rhs += g * unknowns[active] }
                        }
                        guard rhs.isFinite else { return .nonfiniteEvaluation }
                    }
                    for row in 0..<count {
                        guard let globalRow = mapping.rawGlobal[row] else { continue }
                        var rhs = -view.f[row]
                        for col in 0..<count {
                            let g = view.g[row * count + col]
                            if let active = mapping.rawActive[col] { rhs += g * unknowns[active] }
                            if let slot = mapping.csrIndices[row * count + col] {
                                stampValue(slot, g)
                            }
                        }
                        stamper.stampRHS(globalRow, rhs)
                    }
                    return nil
                }
            } catch { throw .runtime(error) }
            if let evaluationFailure { throw evaluationFailure }
        }
    }

    func accumulatePhysicalResidual(mapping: OSDIBoundMapping, solution: SolutionState,
                                    add: (Int, Double) -> Void) throws(OSDIAdapterFailure) {
        try withSession { session throws(OSDIAdapterFailure) in
            guard solution.variables.count == mapping.matrixDimension else { throw .invalidMatrixMapping }
            for active in session.unknowns.indices {
                let value = mapping.activeGlobal[active].map { solution.variables[$0] } ?? 0
                guard value.isFinite else { throw .nonfiniteEvaluation }
                session.unknowns[active] = value
            }
            let failure: OSDIAdapterFailure?
            do throws(OSDIError) {
                failure = try OSDINativeModelEvaluator().evaluate(model: &session.model,
                    unknowns: session.unknowns.span, previousState: session.previous.span) { view -> OSDIAdapterFailure? in
                    for row in mapping.rawGlobal.indices {
                        guard view.f[row].isFinite else { return .nonfiniteEvaluation }
                    }
                    for row in mapping.rawGlobal.indices {
                        if let global = mapping.rawGlobal[row] { add(global, view.f[row]) }
                    }
                    return nil
                }
            } catch { throw .runtime(error) }
            if let failure { throw failure }
        }
    }

    private func withSession(_ body: (inout Session) throws(OSDIAdapterFailure) -> Void) throws(OSDIAdapterFailure) {
        var session = try checkout()
        var failure: OSDIAdapterFailure?
        do { try body(&session) } catch { failure = error }
        restore(consume session)
        if let failure { throw failure }
    }

    private func checkout() throws(OSDIAdapterFailure) -> Session {
        try state.withLock { state throws(OSDIAdapterFailure) in
            guard !state.closed else { throw .closed }
            guard !state.busy else { throw .busy }
            guard let session = state.session.take() else { throw .closed }
            state.busy = true; return consume session
        }
    }
    private func restore(_ session: consuming sending Session) {
        var pending: Session? = consume session
        state.withLock { state in
            state.session = consume pending
            pending = nil
            state.busy = false
        }
    }
    func close() throws(OSDIAdapterFailure) {
        let alreadyClosed = state.withLock { $0.closed }
        if alreadyClosed { return }
        var session = try checkout()
        do { try session.close() }
        catch { restore(consume session); throw error }
        state.withLock { $0.busy = false; $0.closed = true }
    }
}
