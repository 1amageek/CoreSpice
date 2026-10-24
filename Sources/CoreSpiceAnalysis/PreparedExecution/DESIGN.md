# Prepared Analysis Execution

## Purpose and Scope

The implementation removes repeated history scans and device capability
discovery while preserving the actual numerical execution order. Focused
NumericalState evidence is recorded by its owner; cumulative analysis and
device-family qualification remain separate verification gates.
Parent: [CoreSpiceAnalysis](../DESIGN.md). No children. This component owns
invocation preparation and its run-local execution tables. `PreparedCircuit`
remains the public composition boundary; no additional simulator facade is added.

The [parent integration contract](../DESIGN.md#measured-execution-redesign)
owns measurement provenance, implementation order and product acceptance.

## Responsibilities and Boundaries

Own the ordered capability tables, analysis-profile admission, prepared layout,
trial/accepted frame references and acquired-session list. Device implementations
retain model physics and mutable histories. NumericalState owns representation
validation; Compile owns LU plans. The existing Newton/time integrator owns
updates, convergence, LTE, rejection and acceptance. Preparation does not grant
model, circuit or full-history proof authority.

## Related Designs

| Design | Relationship | Contract Used | Summary | Cautions |
|---|---|---|---|---|
| [Analysis](../DESIGN.md) | parent | PreparedCircuit, Newton and accepted-step publication | Existing API and analysis owners | Preserve legacy split-entry validation |
| [NumericalState](../../CoreSpiceDevices/NumericalState/DESIGN.md#validated-history-reference-design) | depends on | Sealed frames and layout | Validate coordinates once per frame | A valid frame is not an accepted physical solution |
| [TransientLifecycle](../../CoreSpiceDevices/TransientLifecycle/DESIGN.md) | depends on | Sessions, trial queries and accepted commit | Same bound owner across all views | Concurrent acquisition must fail before history reset |
| [SparseExecution](../SparseExecution/DESIGN.md) | coordinates with | One cumulative run control | Shared work/capacity/cancellation | Preparation cannot start a new budget |
| [OSDI](../../CoreSpiceOSDI/DESIGN.md) | used by | Bound instance, library and trial/accepted state owners | Keep official-model execution in the existing adapter | Capability discovery cannot clone or initialize a model |

## Architecture

```mermaid
flowchart TD
    Circuit[Validated PreparedCircuit] --> Prepare[Prepare profile and ordered capability views]
    Control[Existing run budget and capacity owner] --> Prepare
    Prepare --> Tables[Immutable PreparedTransientExecution]
    Tables --> Run[One exclusive transient invocation]
    Run --> Trial[Newton trial and validated frame]
    Trial --> Checks[Original equations, LTE and trial constraints]
    Checks -->|reject| Discard[Discard trial, retain accepted references]
    Checks -->|accept| Commit[Commit devices in original order]
    Commit --> Rotate[Rotate accepted and two-previous references]
    Run --> Exit[End acquired sessions in reverse order]
```

## Contracts and Invariants

### Interfaces and placement

Use the existing `BoundDevice`, optical, physical-residual, enclosed-residual,
equation-decomposition, timestep-constraint, committing and session protocol
requirements as dispatch boundaries. Do not combine them into a new mandatory
super-protocol or synthesize precise capability from ordinary conformance.

Package-only concrete `PreparedTransientExecution: Sendable` retains the
`PreparedCircuit` and immutable ordered entry tables. The invocation's
`AnalysisSolutionStatePreparation` retains its single validated layout and
concrete control. Table construction uses that existing control and reserves
entries before allocation. Precision admission runs before device session
acquisition. External users continue to call existing analysis APIs;
their raw plan/device entry points first pass `PreparedCircuit.validate`.

`PreparedExecutionTable` is an immutable `RandomAccessCollection` view of one
checked-Sendable reference owner. That owner stores a `let UniqueArray<Element>`
and the same run's storage lease. Swift 6.4.0's public `UniqueArray(capacity:)`
uses exact logical capacity rather than allocator-rounded `Array.capacity`.
Before constructing each table, admit `capacity * Element.stride`, its unique
buffer handle, lease field and reference-owner metadata with overflow checks.
Construction receives only the fixed-capacity safe `OutputSpan`; append cannot
grow its storage. Only its initialized prefix is published and read. Throwing
construction destroys that initialized prefix and refunds its lease. Immutable
view copies retain the one owner and reservation until the final copy releases
it. No raw pointer, custom unsafe Sendable conformance or post-allocation
capacity adjustment is introduced. Allocator/RSS rounding is distinct from the
exact logical buffer capacity owned by this contract.

Entries are prepared in original device order. The limiter table reads the
already selected witnesses in a second bounded, work-charged entry pass; it
does not repeat capability discovery. Optical ordering is unchanged.

### Scoped Borrowed Traversal

EX.7.1 adopted correction: retain the exact table owner, capacity, admission and
public collection compatibility while supplying a scoped borrowing traversal for
hot execution. The actual r3 transient stamp closure contains calls to the
2,120-byte Entry copy witness; exposing a collection alone does not eliminate
whole-entry materialization. A nonescaping callback accepting `borrowing Element`
can read each initialized element through the owner's safe `UniqueArray.span`.
The immutable owner and its existing lease remain alive through the callback.
The safe span is scoped inside a helper receiving a `borrowing UniqueArray`,
so its lifetime is tied to that borrow rather than escaping a stored-property read.
No pointer, new state, reservation, cached device result or weaker capability is
introduced. Traversal preserves ordinal order and stops at the original thrown
failure. A caller may deliberately retain a copy under the existing value and
resource contracts.

The fixed-r3 original CLI stack sample observes Entry copy/destroy work on the
actual repeated execution path. All repeated entry traversals use scoped
borrowing; indexed reverse cleanup uses the same scoped borrow. Source-backed
copy evidence does not establish the eventual end-to-end speedup or RSS cause;
the coordinated execution/resource qualification still owns that measurement.
Numerical operations, physical checks and accounting remain unchanged.

### Compact Independent-Source References

The fixed-toolchain source value strides are 1,664 bytes for a bound voltage
source and 1,576 bytes for a bound current source. Inline source alternatives
therefore inflated every original Stamp to 1,664 bytes and every Entry to 2,120
bytes, including passive devices. Source alternatives now retain an immutable
`PreparedSourceReference` for the original bound source value. Ordinary electrical
and optical alternatives retain their existing protocol witnesses. Source scale,
source mode and transient waveform are still evaluated by that same bound value.
No source, model, session or physical equation is regenerated.

Each source reference's factory admits its padded source payload, lease field,
reference and object header before allocating the owner. Field offsets and the
final object extent are rounded to their alignments with checked addition.
These per-actual-source leases use the same invocation control as table storage. A table initialization
failure releases already initialized source references and their leases. Copying
or extracting a source entry retains the same reference and reservation until
its final release. The source field is destroyed while its reservation remains
held. Source references and table backing have separate leases for distinct
allocations; no existing backing receives a second reservation. All source
references are immutable and checked Sendable, with no pointer or target-specific
synchronization implementation.

The fixed Swift 6.4.0 macOS probe compiles, links and executes these table/source
types (the existing package-only DC source dispatch is excluded from that
standalone probe and remains covered by the Analysis test target). It observes
Stamp stride 48, Entry stride 504, voltage-owner admission 1,720 and current-owner
admission 1,632 bytes. For the fixed PEX input's 4,746 devices, including 288
voltage and zero current sources, the three tables admit 2,582,064 bytes and
source owners admit 495,360 bytes: total 3,077,424 versus r3's 10,251,600 bytes.
These are retained managed admission values, not process RSS or speedup.
`PreparedTransientExecutionTests` covers borrowed order/throw prefix, deliberate
retention, source DC mode/scale and transient waveform differential behavior,
optical precedence, partial source construction/refusal, and final source/lease
release. Existing session-prefix and finalizer tests exercise the borrowed
lifecycle callers without changing their success/failure order.

| Prepared entry | Stored view and invocation |
|---|---|
| Stamp entry, one per device ordinal | Enum selecting the existing electrical or optical protocol witness; invoke in original device order |
| Independent DC source entry | Original voltage/current source value; evaluate current source scale and initialization mode at each stamp |
| Ordinary physical residual | Optional exact existing contributing witness plus ordinal; profile requires complete coverage when requested |
| Enclosed residual and F/DeltaQ decomposition | Independently admitted exact witnesses; retain both when required, never infer one from the other |
| Session entry | Existing `any TransientSessionDevice` plus ordinal |
| Commit entry | Existing `any TransientStateCommittingDevice` plus ordinal |
| Accepted/trial constraint entry | Existing constraint witnesses plus ordinal; query with fresh state/integration on every required step |

Optional contribution witnesses remain independent. A caller-supplied whole-circuit
residual evaluator need not be implemented by every bound device; its public
contract is unchanged. Native device-contribution profiles own their complete
coverage admission before constructing that whole-circuit evaluator. Ordinary
conformance never grants enclosed residual or decomposition capability.

Capability discovery occurs once per prepared invocation/profile, not once per
Newton iteration or residual evaluation. Tables are contiguous, bounded by the
bound-device count, and ordered by the original index. They do not change
floating-point accumulation order by grouping device types. Optical network
evaluation and the electrical/optical branch preserve the existing precedence.
Typed existentials are resolved from the already-bound values, retaining their
original storage and session owners. No descriptor rebind, model reinitialization,
new history store or second model instance may be created to fill a table.

Protocol conformance is static; returned values are not. Time-dependent source
laws, nonlinear stamps, allowable timestep, trial checks and commit contents are
recomputed at the same times as today. Preparing a list does not cache those
results. Profile, bound instance, model setup/temperature, source mode or topology
changes require a fresh prepared invocation. Sensitivity/Monte Carlo retain their
existing fresh model-resolution requirement.

### Frame composition

Analysis validates each newly published trial once and composes the original
`SolutionState` argument from current/previous/two-previous sealed frames.
Accepted frames are carried by reference through residual and enclosure wrappers.
Raw public callers remain on checked compatibility paths. At the boundary where
an existing raw result enters this execution, validate it once under the prepared
layout; never cache raw validation using a pointer, vector length or timestamp.

Before returning to mutation, release trial-scoped state wrappers that no longer
serve a consumer. Admit COW if another owner retains the previous backing.
Do not retain every Newton frame or every accepted history in the execution plan.
Only the integrator's required current/two historical references remain, apart
from separately admitted saved output and deliberate caller retention.

## Runtime Flows

1. Validate circuit identities and selected profile, reserve tables/layout and
   charge discovery work through the existing invocation controls.
2. Compute the existing initial state. Validate its representation. Acquire
   sessions in ordinal order and advance an invocation-local successful-entry
   prefix only after the optional session begin succeeds; nil-session entries
   advance that prefix without acquiring a resource.
3. Evaluate trial stamps, original residuals, enclosures and timestep constraints
   using the prepared witnesses and original invocation order.
4. On numerical rejection, discard trial frames and use the existing device
   trial restoration contract. Accepted native history is unchanged.
5. After the existing acceptance checks, commit in ordinal order. Rotate frame
   references and publish the output only after all required commits succeed.
6. On every exit, end only acquired sessions in reverse order, exactly once.

Session cleanup is registered before acquisition begins. It traverses only the
successful-entry prefix in reverse order, ending nonnil sessions exactly once.
A failed begin cannot enter the prefix or reset another active run. No separate
session array or capacity proportional to device count is allocated.
Successful numerical completion ends that prefix before invoking the completion
finalizer and resets it to zero. A finalizer throw or normal return therefore
leaves the scope defer with no sessions to end again.
If commit fails after an earlier device committed, the run terminates and cleans
up all acquired sessions; it cannot retry or resume from that partially committed
state. This preserves the existing failure boundary without claiming a new
transactional rollback capability. No partially accepted output is published.

## State, Ownership, and Lifecycle

| State | Owner/isolation | Lifetime and release |
|---|---|---|
| Circuit and capability tables | Immutable prepared value | Invocation; retain original devices, library and existing storage owners |
| Successful-entry prefix | One run, exclusive integer | Scope cleanup through immutable entries; reverse exactly-once end |
| Device history | Existing concrete Mutex/session owner | Begin through end; table copies do not create independent sessions |
| Trial/accepted frame references | One run, exclusive rotation | Old references remain valid; trial failure releases only trial ownership |
| Validation and preparation counters | Existing budget/capacity owner | Shared with DC, recovery, Newton, LU, output and cleanup |

The existing eight-vector precision workspace reservation remains conservative
COW headroom while reusable raw Analysis arrays coexist with immutable frame
owners. Frame leases admit their retained backing and metadata; identical frame
references are charged once. Reservations and measured allocations are separate:
shared backing is not counted twice as actual allocation, and unused reserved
workspace is not reported as allocated payload. The same live-byte admission
limit covers both frame retention and conservative workspace/COW headroom. A
future owner migration may tighten reservations only after accounting for every
raw buffer and retained alias.

A `Sendable` prepared value can be copied, but a copy does not authorize concurrent
use of its stateful instances. Concrete session admission remains mandatory.
Two independent runs require independently bound mutable model instances. Tests
must exercise copying a capacitor-containing circuit and actual OSDI session
contention, not merely two circuits with unrelated state.

Native, WASM and Embedded use the same immutable tables, Sendable requirements,
Mutex history owners and access methods. This design adds no target-dependent
synchronization. Foreign OSDI availability remains an explicit platform
capability, and Native evidence is not portable runtime qualification.

## Failure, Concurrency, and Constraints

| Failure | Required result |
|---|---|
| Invalid circuit/profile or missing required capability | Typed admission failure before any session begins |
| Invalid frame/layout | NumericalState or state-access failure; no Newton/timestep recovery |
| Device stamp, constraint, physical check or commit error | Preserve original cause; no success, guessed zero contribution or downgraded precision |
| Capacity, work or cancellation refusal | Preserve existing typed cause; clean acquired resources; no new budget on retry |
| Concurrent session acquisition | Reject before mutation of the existing run; clean only this attempt's acquired sessions |

Count/byte overflow, table backing and existential/reference slots are admitted
before allocation. Preparation checkpoints have bounded work batches and a final
check before publication. Device computation retains its existing internal
checkpoint contract; an outer table loop does not establish cancellation inside
an unbounded device callback. No external callback or I/O executes under a budget
or device-history lock.

## Verification and Change Impact

`CoreSpiceAnalysisTests` owns `PreparedTransientExecutionTests` and the root-epoch
cases in `AnalysisLinearSolverControlTests`; device and OSDI suites own the
concrete session-state behavior. Use recording conformers to
compare the current and prepared sequences including call arguments, ordinals,
exceptions and exactly-once cleanup. Exercise optional capability combinations,
precision refusal, optical precedence, initial DC/UIC, rejected steps, commit
failure after partial commit, duplicate/copy admission, cancellation, capacity
refusal, retry with a fresh run and final library/session release.

Instrument discovery count as device-count times preparation-count, independent
of Newton/step count. Measure retained existential storage and allocation/copy
instead of claiming static dispatch eliminates all cost. Actual native devices
and all four required OSDI families must then execute through API and CLI at the
same fixed candidate with the parent accuracy, persistence and resource gates.
The device-call order and original physical equations must agree with the
baseline; a mock recording test alone cannot establish numerical correctness.

The exact-capacity regression uses 4,746 actual bound devices, where rounded
Array storage previously exceeded its prior reservation. It checks table
capacity, exact admission and one-byte-short refusal, then extracts an entry
table and releases the enclosing execution to prove that its lease survives.
Separate construction tests observe admission before initializing elements and
prove initialized-prefix destruction/refund on a thrown initializer. Session
tests include nil-session gaps followed by a failed begin, requiring only the
successful prefix to end in reverse order.
