# Native DC Failure Observation

## Purpose and Scope

Parent: [NativeExecution](../DESIGN.md). Children: none. Own only opt-in terminal DC failure observation.

## Related Designs

| Design | Relationship | Contract Used | Summary | Cautions |
|---|---|---|---|---|
| [NativeExecution](../DESIGN.md) | parent | Actual validator, preparation and cleanup | Failure observation composition | No changed numerical acceptance |
| [Analysis capture](../../../CoreSpiceAnalysis/DCFailureDiagnostics/DESIGN.md) | depends on | Correlated immutable capture and nonpoisoning control | Same invocation state | Only terminal matching convergenceFailure |
| [Event values](../../../CoreSpiceEvent/EventInfo/DESIGN.md) | coordinates with | Unchanged scalar event transport | No vector Event API | No new Event dependency |

## Architecture

```text
actual failed NR -> admitted snapshot -> terminal Native observation -> existing cleanup
```

Status: implementing; source preparation is not qualification. This observes
the remaining TT failure without changing original circuit/model/tolerances,
refinement, nonlinear/update/physical acceptance, recovery, limits or arithmetic.
[Analysis](../../../CoreSpiceAnalysis/DCFailureDiagnostics/DESIGN.md)
owns the exact failed numerical state and its bound;
[EventInfo](../../../CoreSpiceEvent/EventInfo/DESIGN.md#proposed-state-capture-transport-boundary-gq35222)
owns unchanged scalar transport. Native owns the actual contributor lifetime,
independent original-source residuals, public borrowed view and cleanup.

## Responsibilities and Boundaries

Extend only `DCAnalysis.run(circuit:solver:observer:cancellation:)` with a default-nil
`failureObserver: (any NativeDCFailureObserving)?` argument. The proposed public
protocol has one synchronous nonthrowing requirement,
`observe(_ observation: borrowing NativeDCFailureObservation)`. The observation is
a noncopyable borrowed view; it exposes scalar context and nonescaping Span-based
access to exact CSR A/b, previous/current/refined absolute candidate, signed stage
residual, and original-source physical residuals at previous/current. Typed
availability (including physical evaluation failure) and retained secondary Error context distinguish missing observations.
It exposes no mutable array, raw pointer, model handle, stored device, release method,
solver or independently usable numerical capability. All implementation remains
Pure Swift above the existing OSDI adapter. There is no new facade or CLI command.

Analysis's package-only slot supplies the terminal matching convergence-failure
capture. Keep the existing run reservation, configured validator, contributors,
prepared layout, bound devices, model libraries and execution control alive in the
inner `withTaskCancellationHandler` scope while handling the error from
`analysis.run`. The physical observation runs in that inner terminal catch before
unwinding those owners; the existing outer failure helper then closes the library
and translates/preserves primary plus cleanup as before. An outer catch after
validator/reservation destruction is too late. The opt-in run calls Analysis's
package origin-recording entry and requires its separate terminal-NR origin value;
an error-enum test or absent snapshot is not a substitute. Successful NR followed
by public final validation/finalization throwing convergenceFailure must not invoke
the observer, including when initial capture metadata admission was refused. Snapshot/context or diagnostic
unavailability must match the current NR entry token. Do not invoke this observer
for success, a final physical-validation error, an unrelated model/resource failure,
or a stale earlier recovered NR failure.

```text
original analysis.run + every original recovery call
 -> terminal matching convergenceFailure
 -> capture admission/status
 -> same contributors: original-source F(previous), F(current)
 -> synchronous borrowed observation, same owners/reservation still live
 -> existing close/cleanup/error translation, original primary retained
```

The actual R27 devices have no VoltageLimitingDevice capability. The fixed provider
rejects ENABLE_LIM, seeds exact bias and runs MODEINITSMSIG, so official DEV*lim
branches are not applied. Adaptive damping remains active. This fixture fact does
not grant a general no-limiting guarantee; unsupported compensated/unfinished-update
capture returns explicit unavailable rather than inventing an absolute candidate.
No wrapper replaces bound devices or changes prepared casts/capability tables.

## Contracts and Invariants

Use the existing `NativeOSDIPhysicalValidator.Entry` contributor selection and
Neumaier sum/correction order on the same actual device owners. Add a bounded
collection helper to that owner, not a second residual implementation. It evaluates
previous then current only after the entire original recovery has terminated; no
additional evaluation is interleaved with NR/recovery or used for acceptance. The
original validator still evaluates only at its existing successful-publication
boundary. The diagnostic collection visits every row rather than throwing at the
first tolerance violation, preserves each signed finite value, and reports typed
secondary failure on invalid/nonfinite/device errors. It does not invoke the prior
user validator as an extra callback.

These two physical vectors use original independent-source mode/scale1, no recovery
gmin. The captured stage vector uses the actual terminal sourceScale and gmin.
Store both conditions explicitly: source factor0.1 physical observation is not the
original operating-point equation, and original-source residual is not a stage
convergence test. No subtraction, rescaling or formula replay silently converts one
into the other. Exact original-source V facts and variable/row identities remain
available from existing prepared records. The direct contributor residual and
computed stage restamp may round differently; neither is relabeled as an exact
mathematical residual or a forward-error certificate.

## State, Ownership, and Lifecycle

All diagnostic reservations use the existing nonpoisoning materialization entry
and same live/temporary/SDK owners. The Native reservation and physical-validation
workspace remain live through collection and the borrowed callback. The existing
workspace contains two D-sized sum/correction buffers; it is already included in
physicalValidationCapacity and is not counted twice. Pre-admit two exact-capacity
immutable UniqueArray<Double> outputs and their owner metadata before filling or
copying any result. Their logical new bound is2D*Double.stride plus actual
MemoryLayout of two handles, retained lease, immutable owner fields and object
header. No full physical array is allocated without the opt-in and admission.
The Analysis capture bound and source/plan reservations coexist with these two
outputs and the existing workspace; host serialization is a separate pre-admitted
output bound that must coexist until its callback finishes. It cannot be omitted
from the unchanged6GB live/4GB temporary candidate profile.

The view reports context metadata, completed retained state/physical bytes, and
cumulative admitted bytes/accepted work separately. Failed partial allocation does
not become retained output. Control metadata remains covered by the slot lease;
slot and capture lifetimes extend explicitly through the callback. If initial slot
metadata cannot be admitted, the terminal observer receives unavailable without
fabricated token/gmin/source context. That failure is not a snapshot of an NR.

Let M be actual device count and K an admitted upper bound on accumulate callbacks
per physical traversal. Each traversal charges16K for checked Neumaier contribution
updates,6D for zero/finalize/finite-check/output copy,2M for ordered dispatch and
cancellation, and32 fixed bookkeeping. The two traversals add at most
`2*(16K+6D+2M+32)` to the same cumulative numerical budget; normal SDK/model
point-evaluation charges also continue through the exact retained SDK control and
are recorded separately, never reset or claimed covered by this numerical envelope.
K comes from the shared NativeOSDIPhysicalValidator contribution-limit owner,
not unchecked fixture constants. Concrete
BoundResistor/BoundCapacitor/BoundVoltageSource/BoundCurrentSource/BoundIdealShortResistor contribute
at most4 each. An OSDIPhysicalResidualContributing device must have a prepared
instance whose name/order and raw-node cardinality join the actual Native
preparation record. Its raw row count supplies that component's bound. Native
preparation owns the full receipt/device association; collection does not rescan
all parameters. Unknown contributor shapes, mismatched/unused records and a
callback overrun are typed unavailable. For the existing fixture these actual
records yield K<=56*11+(21497-56)*4=86380. At D6085/M21497 the numerical collection bound is
2923232. Together with Analysis capture560556, the new upper is3483788, in addition
to the existing scalar diagnostic allowance. No factorization/RHS attempt is added.
This is an operation-charge envelope, not a bound on model C operations, elapsed
time or allocation; existing SDK/time/storage controls remain mandatory. The caller
must bind/check the resulting total profile before an actual run, without changing
its6GB/4GB/600s or previous failure ledger.

A cancelled/refused/failed diagnostic records typed unavailable and secondary
context; it does not start new model calls or replace the original convergence
failure. Existing primary cancellation priority before terminal convergence is
unchanged. Unexpected errors are preserved as secondary values, never formatted
into an unbounded string. The observer is intentionally nonthrowing: an artifact
writer records its own bounded output error in caller-owned status, which the
caller checks after the primary failure. Such an output error is never swallowed
or represented as successful capture. No I/O or observer call occurs under an
internal Mutex. The view cannot escape the callback; admitted frame/model/output
owners remain alive through its return, then follow existing exactly-once refund
and close rules. Failure of close retains the existing cleanup obligation.

## Verification and Change Impact

Implementation files: `DCAnalysis+NativeCircuit.swift`, a narrow
`NativeDCFailureObserving.swift`/`NativeDCFailureObservation.swift`, the existing
physical-validator helper and only required workspace/admission glue. Planned
Analysis files and exact frame capture tests are indexed by its design. Event
production files and all device/model formulas remain unchanged. Focused Native
fixtures must establish original opt-in/off result/error/call-order equivalence,
terminal-token/origin correlation, no callback on success/unrelated/final-validator
or finalizer error (including identical convergenceFailure values),
actual contributor identity/source-mode/order, signed full-vector values, bounded
callback borrow, unknown/capacity/work/cancel secondary errors, output failure,
retained capture lifetime and final cleanup/refund. Existing dyadic/injected solver
fixtures bind A/b and absolute-versus-damped candidate bits; real TT is a separate
parent-owned observation, not a new completion claim from these focused tests.

Saved A/b/candidates permit independent exact arithmetic and a separately admitted
correction experiment. Physical response at actual previous/current can then be
compared with the linear prediction under explicitly matching source/gmin
conditions. A material remaining linear correction supports a linear-accuracy
opportunity; a discrepancy between accurate linear prediction and physical response
can isolate nonlinear linearization/Jacobian investigation. A single captured
update cannot distinguish every nonlinear curvature from a Jacobian defect, prove
a limit cycle or certify a solution/convergence. This diagnostic introduces no
automatic correction, tolerance experiment, precision-provider substitution or
numerical acceptance change.

### Scoped Span lending implementation

A private immutable UniqueArray field is lent through a static helper accepting
`borrowing UniqueArray<Double>`; the helper lends its Span only during the
nonescaping callback. Its class/lease owner is explicitly kept alive through the
callback. CSR Array views likewise use a borrowed-array helper under the actual
capture owner's lifetime. No pointer, data materialization or unchecked lifetime
conversion is introduced. Copying a borrowed residual into the already admitted
UniqueArray uses indexed reads in original order, not a consuming Array iterator.
These changes preserve element bits, count, allocation capacity and work charges.

### Linear input interpretation

The borrowed view exposes typed optional linearUnknownMode from the actual NR
branch, not from physicalAvailability. absoluteSolution binds A/b to the retained
refined absolute solution; newtonCorrection binds A/b to the correction unknown
before the original rounded add of previous. Only the actual post-add absolute
candidate and post-damping current are retained. Subtracting previous from that
absolute candidate does not recover exact raw correction bits. Initial unavailable
metadata has no fabricated mode. There is no extra raw-delta buffer or numerical
change. Current original TT ordinary execution has no DC residual evaluator/
encloser selected, so absoluteSolution is the expected observed mode, to be checked
from the actual artifact rather than inferred from post-failure physical success.
