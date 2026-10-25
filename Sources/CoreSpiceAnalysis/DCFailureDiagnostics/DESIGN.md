# DC Failure Diagnostics

## Purpose and Scope

Parent: [Analysis](../DESIGN.md). Children: none. Own only opt-in terminal DC failure observation.

## Related Designs

| Design | Relationship | Contract Used | Summary | Cautions |
|---|---|---|---|---|
| [Analysis](../DESIGN.md) | parent | Existing Newton/DC and cumulative controls | Failure observation composition | No changed numerical acceptance |
| [NumericalState](../../CoreSpiceDevices/NumericalState/DESIGN.md) | depends on | Existing validated frames and layout identity | Reuse immutable state ownership | Frame factory owns byte formula |
| [Native observation](../../CoreSpice/NativeExecution/DCFailureObservation/DESIGN.md) | used by | Terminal matching capture | Adds physical collection and borrowed public view | No early model evaluation |

## Architecture

```text
actual failed NR -> admitted snapshot -> terminal Native observation -> existing cleanup
```

Status: implementing; source preparation is not qualification.
The remaining TT distinction is between the last linear-system accuracy and the
actual nonlinear response. This opt-in observation does not change convergence,
refinement, source/gmin recovery, damping, model calls, limits or scalar events.
[NativeExecution](../../CoreSpice/NativeExecution/DCFailureObservation/DESIGN.md)
owns the public opt-in and terminal physical observation;
[EventInfo](../../CoreSpiceEvent/EventInfo/DESIGN.md#proposed-state-capture-transport-boundary-gq35222)
owns the unchanged event boundary. No Event-to-Devices dependency is introduced.

```text
Native opt-in -> package capture slot -> actual NR entry token + stage inputs
 NR failure -> admitted immutable capture -> normal scalar failure/recovery
 terminal matching convergenceFailure -> Native physical observation -> close
 next NR entry / success / unrelated failure -> invalidate the earlier capture
```

## Responsibilities and Boundaries

`DCFailureStateCapture` is one package-only immutable owner. Its state vectors use
existing `ValidatedSolutionFrame` and the invocation's
`AnalysisSolutionStatePreparation.layout`; it does not introduce a second variable
map or public array DTO. It retains actual previous/current frames and the final
refined absolute candidate. On the ordinary path, `dx` is an absolute solution of
`A*x=b`, while `solution` is the actual post-damping candidate; neither is relabeled
as a correction. Capture is explicitly unavailable for compensated coordinates or
an unfinished limiter update in this bounded first implementation. Missing low
components are never reconstructed as zero or substituted by binary64 replay.

## Contracts and Invariants

The same owner retains final `localMatrix`/`localRHS` as the exact CSR linear system
used by the last primary/refinement calls, and copies the existing final signed
`residualProduct` into one exact-capacity `UniqueArray<Double>`. That vector is the
computed **stage-restamp** residual; it is not Native's independent physical
residual. Context records actual `config.gmin`, the actual source scale passed by
DC orchestration, the independent-source mode, iteration, and one opaque NR-entry
token. Final restamping uses separate residualMatrix/residualRHS and must not
replace the captured linear system. No second solver wrapper is necessary to
reconstruct these already available values; an existing wrapper can cross-check
identity without becoming the state authority.

`DCFailureStateCaptureSlot` is package-only, run-local `Mutex<State>` storage,
shared by the DC orchestration and Native caller. Every NR entry clears/releases
the previous snapshot and records a fresh checked token plus actual stage context.
A complete failure capture can publish only for that token. Every successful NR,
non-convergence-related error, and terminal success invalidates the slot. Native
can take a snapshot only when the escaping terminal error is the corresponding
actual `AnalysisError.convergenceFailure`; equal scalar values are not sufficient
identity. Failure of a later NR before its own capture cannot expose an earlier
snapshot. A separate package run entry returns terminal NR origin through an inout
Bool carried by the existing DC execution stack, independent of capture admission.
DC sets that origin only for a convergence failure while executing its Newton/
recovery/polish phase, and leaves that phase before original-equation certification,
public final validation or completion finalization. Native must require this origin
before taking/notifying a capture: a later public validator/finalizer throwing the
same enum and scalar values is not an NR failure. Metadata-admission refusal still
permits the actual terminal NR failure to report unavailable without a fabricated
snapshot/token. The original error object/value and scalar event sequence are
re-thrown/published unchanged. Extract an obsolete owner under the Mutex and release it after unlocking;
no observer/device call, model evaluation or I/O occurs under the Mutex.

## State, Ownership, and Lifecycle

All counts, capacities, products and additions are checked before retaining a new
COW reference, allocating a buffer or publishing the owner. There is no per-iteration
retention. Capture runs only at an actual NR failure with the Native opt-in enabled.
The existing nonpoisoning `reserveFailureDiagnosticBytes` admits slot/control
metadata before the Native caller constructs those owners. A metadata refusal
keeps the numerical invocation unchanged and yields explicit terminal unavailable
with no invented NR token/context. When the slot is admitted, even a refused state
capture keeps its actual token and stage context correlated.

The package diagnostic validation-control adapter forwards existing frame factory
reservation requests to this same nonpoisoning entry and records admitted bytes and
accepted work. Each original buffer remains covered by its numerical owner while
passed into the factory; the factory reserves before constructing an enduring frame
owner. Temporary COW argument copies do not allocate or outlive that call. CSR,
stage-residual buffer and capture-object metadata are separately admitted before
the immutable capture retains/allocates them. Partial construction failure drops all
local frames and leases. This uses incremental same-owner admission rather than
copying the Devices owner's private metadata formula into a bulk estimate. The
adapter creates no new budget, layout, independent capacity counter or unaccounted
fallback. Known work/storage refusal and cancellation produce typed unavailable;
unexpected admission/validation errors remain typed secondary context, preserving
the primary convergence failure and recovery eligibility.

Let D be the actual dimension; Cm/Cb/Cp/Cj/Cs the actual capacities of matrix values,
RHS, CSR row pointers, CSR columns and structural misses; Cp=D+1 and Cj=E only when
actual capacities equal those counts. Let Cv[0...2] be actual retained high-vector
capacities. The checked logical byte reservation is:

```text
Bcsr = Cm*Double.stride + Cb*Double.stride
     + (Cp+Cj)*Int.stride + Cs*SparseMatrixStructuralMiss.stride
Bframes = sum(existing NumericalStateOwnedVector retention bytes(Cv[k], low:nil)
              + existing ValidatedSolutionFrame metadata bytes, k=0...2)
Bstage = D*Double.stride
Mcapture = Context.stride + Int.stride + Double.stride + SparseMatrix.stride
         + Array<Double>.stride + 3*ValidatedSolutionFrame.stride
         + UniqueArray<Double>.stride + (any Sendable).stride
         + UInt64.stride + Int.stride + 2*UInt.stride
Bcapture = Bcsr + Bframes + Bstage + Mcapture
Mcontrol = Mutex<Usage>.stride + TransientExecutionBudget?.stride
         + (any AnalysisResultStorageAccounting)?.stride
         + CancellationToken.stride + 2*UInt.stride
Bslot = Mutex<State>.stride + (any Sendable)?.stride + 2*UInt.stride + Mcontrol
```

The frame factories own their exact byte formulas, including retained lease and
object metadata; capture does not implement a second estimate. Current capture
retains three newly admitted frame owners and admits the full actual CSR capacity
terms even when the original numerical/plan owners temporarily coexist. Actual
factory reservations are accumulated on the diagnostic control, and only a
completed immutable owner reports those bytes as retained. A refused partial
capture reports cumulative admitted bytes/work separately from current retained
bytes0. Slot admission includes actual Mutex<State>, lifetime anchor, native object
header and one diagnostic control's actual stored-field metadata; it remains leased
through physical collection and the callback via explicit withExtendedLifetime.
These are logical owner bounds, not allocator/RSS measurement. At most one completed capture is retained; clear at
NR entry removes the old owner before constructing a later capture. Construction
failure drops partial frames/buffers and refunds their shared lease exactly once.

Frame validation charges at most 3D through its existing control; copying the
already computed stage residual charges D, and fixed context/publication admits32.
Thus additional work is at most Q*(4D+32) for Q failed NR entries. At D6085/Q23 this
is560556 units, separate from the existing scalar16DQ allowance. A shared validated
frame can reduce actual charge but cannot increase the upper bound. Charge/checks
remain on the same cumulative invocation; refusal never resets earlier charges.
There is no added factorization, RHS solve, restamp or device evaluation in Analysis.

## Verification and Change Impact

Implementation files are `NewtonRaphsonSolver.swift`, `DCAnalysis.swift`, and
this component's capture owner/slot/control. All mutable slot/control usage state
uses the same Mutex on Native/WASM/Embedded, with no conditional implementation.
Read/mutate entry points are slot begin/record/take/invalidate and control
checkpoint/reserveStorage; obsolete owners release after unlocking. There is no
new shutdown/session operation. The component introduces no raw pointer or
unchecked Sendable. Fixed-target behavioral/compile evidence remains required. The ordinary and source-stepping NR construction paths must both forward
actual source scale/gmin/mode and clear/correlate the capture token. Reuse current
frame and failure-storage owners rather than altering device/model capabilities.
Focused tests must compare opt-in/off solution bits, iteration/refinement/RHS counts,
scalar events and primary error; check exact A/b versus the injected solver,
previous/refined/damped values, signed stage residual, stage context, later-entry
stale-snapshot rejection, success/final-validation exclusion, compensated
unavailability, overflow/refusal/cancel/unexpected secondary, and final lease refund.
Native owns terminal contributor, callback and cleanup evidence below its boundary.
No new numerical run, broad performance test or convergence assertion follows from
this design preparation.

### Scoped Span lending implementation

A private immutable UniqueArray field is lent through a static helper accepting
`borrowing UniqueArray<Double>`; the helper lends its Span only during the
nonescaping callback. Its class/lease owner is explicitly kept alive through the
callback. CSR Array views likewise use a borrowed-array helper under the actual
capture owner's lifetime. No pointer, data materialization or unchecked lifetime
conversion is introduced. Copying a borrowed residual into the already admitted
UniqueArray uses indexed reads in original order, not a consuming Array iterator.
These changes preserve element bits, count, allocation capacity and work charges.

### Linear unknown mode

The NR branch records typed absoluteSolution/newtonCorrection from the actual
physicalResidualEvaluator/encloser selection. This mode is independent of the
post-failure Native physical observation. Context carries the mode even when state
capture is explicitly unavailable; initial metadata refusal has no invented mode.
The exact captured A/b is the input to the last linear solve/refinement. In
absoluteSolution mode its unknown is the absolute solution; the saved refined
absolute candidate is that retained solution before damping. In newtonCorrection
mode its unknown is the correction: the solver subsequently executes the original
rounded `dx += previous` before damping. Capture saves that actual absolute value,
not an additional raw correction vector. Rounded absolute-candidate subtraction
cannot recover the original solved correction bits; it is not an exact solved-
variable replay. No reconstruction or post-failure physical capability substitutes
for the recorded mode. Ordinary current always records the actual post-damping
state. Focused cases exercise both branches and check actual retained absolute
candidate bits without claiming inversion of rounded addition.
