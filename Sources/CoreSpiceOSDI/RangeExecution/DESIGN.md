# OSDI Range Composition Boundary

## Purpose and Scope

This component owns model-local conditional identity capture and records the
unclosed physical constitutive composition boundary for PR20. Its parent is
[CoreSpiceOSDI](../DESIGN.md); it has no children. Controlled actual-bound capture
is qualified by the finite Native tests below. Native already consumes these
captures through its conditional chart/root and public finite-flow composition;
that implementation is owned by [PrescribedVoltageFlow](../../CoreSpice/NativeExecution/PrescribedVoltageFlow/DESIGN.md).
The captures and finite consumers do not establish complete admissible initial
sets, nonempty full input-function families, continuation or all-history authority.

The declared public SDK dependency is `swift-osdi` 2.0.0 at
`d8b79384183781efee4e91458e5d0ab71d837e43`. Swift API and wire contracts are
unchanged by that SDK composition release. Frozen qualification helpers remain
bound to their original 1.2.0 worker/source/profile; a rebuilt 2.0.0 worker needs
its own explicit qualification receipt and is not substituted into old evidence.
The exact public pin and ordinary consumer adoption are owned by the parent design. Earlier 1.0.1/1.1.0 evidence
retains its original source, worker and finite input scope.

## Responsibilities and Boundaries

The SDK owns source-program interpretation, exact setup/topology, source branch
semantics and outward constitutive evaluation. CoreSpice must own circuit-level
projection, retained body/internal nodes, algebraic reconstruction, exact external
charge, validated physical transient tubes, complete initial-set authority and
source-flow/existence/continuation composition for all requested phases, histories
and corners. CoreSpice owns admission and replay of that numerical guarantee.
Timing separately consumes it for source/receiver threshold events and STA
admission. No finite point trace or smooth constitutive box substitutes for
these proofs.

## Related Designs

| Design | Relationship | Contract Used | Summary | Cautions |
|---|---|---|---|---|
| [CoreSpiceOSDI](../DESIGN.md) | parent | Prepared model and execution lifetime | Owns foreign model binding | Existing point sessions are unchanged |
| [SDK range contract](../../../../../Foundation/swift-osdi/Sources/OSDIContracts/PrecisionEvaluation/DESIGN.md#causal-range-contract) | depends on | Absolute F/Q and raw spatial G/C | Released smooth-box operation | No flow or branch-continuation authority |
| [SDK conditional chart](../../../../../Foundation/swift-osdi/Sources/OSDIContracts/PrecisionEvaluation/DESIGN.md#conditional-chart-contract) | depends on | Source decision tape, formula planes and guards | Published protocol 3 | Formula closure is distinct from actual equality values |
| [SDK complete cover](../../../../../Foundation/swift-osdi/Sources/OSDIRuntime/DecisionCover/DESIGN.md) | depends on | Independently checked original-box tree and all leaves | Published protocol 4 | Coverage does not prove guard feasibility or circuit roots |
| [SDK conditional identities](../../../../../Foundation/swift-osdi/Sources/OSDIRuntime/ConstitutiveIdentities/DESIGN.md) | depends on | Full raw-row exact dyadic relations bound to source and coordinate quotient | Published protocol 5 | D-intersect-E authority requires the circuit to establish E |
| [SDK controlled snapshot](../../../../../Foundation/swift-osdi/Sources/OSDIRuntime/SnapshotConstruction/DESIGN.md) | depends on | Controlled immutable source/setup construction | Same request work/storage owner | Public byte-array extraction is separate caller-owned storage |
| [Timing causal authority](../../../../TimingEngine/Sources/STAEngine/NativeExecution/ConservativeCoupling/DESIGN.md#causal-operating-domain-charge-tube-and-event-admission) | used by, pending downstream composition | Core numerical tubes and exact source/PVT identity | Separate threshold/event/STA admission | Timing completion is independent of standalone Core release; finite traces cannot close either guarantee |
| [ValidatedTransient](../../CoreSpiceAnalysis/ValidatedTransient/DESIGN.md) | coordinates with | Conditional scalar barrier | One lower numerical lemma | No physical certificate |
| [NativeExecution intake](../../CoreSpice/NativeExecution/DESIGN.md#additive-public-controlled-intake) | used by | Same-owner controlled preparation and public policy intake | Existing Native owner composes these internal captures | Public policy or error visibility does not publish a certificate factory |

## Architecture

```text
exact official source + compiler + setup + topology + worker identities
    -> SDK same-source F/Q/G/C range and branch/guard authority
    -> complete circuit charge/current and exact algebraic reconstruction
    -> complete operating cover + source-flow continuation + contraction
    -> every allowed external phase/history + infinite-past charge tube
    -> CoreSpice numerical admission and exact API/CLI persistence
    -> optional downstream Timing threshold-band/all-post-root event proof
    -> separately owned Timing source/receiver/corner admission
```

## Contracts and Invariants

The released `OSDIPrecisionRangeEvaluating.evaluateRange` returns scoped absolute
F/Q and spatial raw-node G/C bounds for one closed smooth coordinate/time box.
It preserves exact immutable program/setup/worker provenance, uses the existing
exclusive session, refuses demanded nonsmooth dependencies atomically, and does
not support stateful programs. `programHasTimeInput` permits explicit refusal of
time-dependent models; G/C do not provide explicit-time partials.

The smooth operation remains sufficient only for an already justified smooth
chart. Published SDK contracts additionally expose the following separate
operations; protocol 5 has the qualified model-local package capture below.

| Published SDK operation | Lower authority | Remaining consumer obligation |
|---|---|---|
| Protocol 3 conditional chart | Exact source/setup/topology binding, decision tape, actual guard conjunction and finite F/Q/G/C formula planes | Guard nonemptiness, equality versus formula closure, seam derivatives and charge compatibility |
| Protocol 4 complete decision cover | Independently checked finite tree and every terminal formula over the unchanged original coordinate/time box D | Feasible charts, complete circuit roots, physical continuation and model calibration |
| Protocol 5 constitutive identities | Independently source-checked exact dyadic relations over every original raw F/Q row, common to every original-cover terminal, conditional on D intersect E | Circuit proof of E, correct raw-to-global pullback and full original-equation equivalence before any row removal |

Protocol 5 requires an explicit immutable `OSDIPrecisionCoordinateQuotient`,
including an explicit identity table for unconditional-coordinate use. Preparation
checks the actual topology, complete units, unknown/residual natures and isFlow;
new equality or ground conditions cannot merge or ground flow coordinates.
`OSDIPrecisionConstitutiveBinding` joins the exact source ChartBinding and that
condition. A copied claim must retain both, not merely cover.binding. The original
cover remains a cover of all D; E cannot remove a formula failure or inconvenient
leaf. Empty D-intersect-E conditions refuse rather than proving vacuous identities.
The source-linear representation does not establish all nonlinear identities,
physical rank or independent charge coordinates.

These published contracts provide no root-existence, same-charge post-root,
physical source-flow, no-Zeno/complete-limit-flow or entire-history certificate.
One-sided physical source jets and seam charge compatibility remain distinct
obligations. An interval box, complete source cover or exact row identity alone
does not discharge them.

| Required capability | Owner | Assume-guarantee boundary |
|---|---|---|
| Published source guards/covers/conditional identities and their actual use | SDK/model arithmetic plus CoreSpice scoped consumers | Preserve exact source/condition scope and every original leaf; source coverage is not physical seam or root authority |
| Structural charge incidence and all retained body/internal/algebraic rows | SDK topology plus circuit preparation | Prove actual incidence; zero PEX capacitance is insufficient |
| Parametric charge/algebraic inverse and complete chart cover | CoreSpice validated transient | All charge/input/slope parameters, outward existence AND uniqueness or retained complete multibranch cover |
| Source-flow nonvacuity at every genuine exit/input corner | Exact source graph plus CoreSpice composition | All forward-admissible exact post-roots at unchanged full charge/input, root existence, full continuation coverage and progress/limit proof |
| Complete bounded entire-history operating domain | CoreSpice causal composition | Exact-model/source-domain authority or complete outside-cover absorption; no guessed rails or initial voltages |
| Contraction and charge tube | CoreSpice numerical proof and exact typed source-condition authority | Entire domain/slab and independent phase families; initial containment derived from infinite past |
| Downstream threshold admission | Timing physical event owner using CoreSpice reconstructions | Separate consumer guarantee: full receiver projection, Qu*u', exclusion outside each band and every admissible reset/branch pair |

The first two rows cannot be fabricated by an upper protocol or Boolean receipt.
For the strict classical route, every reachable demanded face must instead have
a checked unreachable/continuity certificate over the entire operating cover and
tube. A current SDK range refusal cannot silently remove that face/history.

Official model setup must bind the requested PVT, exact primitive/bin/parameter
deck, physical rail, ambient temperature and distinct explicit TNOM facts. The
old Sky130 NFET 98 / PFET HVT 89 BSIM4.5 cards captured in `.verification` are input
captures; they do not calibrate official BSIM-BULK 107.2.1 or admit TT/SS/FF.

### Bounded Entire-Response Contract

This section is CoreSpice's canonical PR20 history contract and owns its
assume-guarantee relation to the existing public finite flow. Core explicitly
adopts the bounded entire-response interpretation of the
[existing Timing operating-history profile](../../../../TimingEngine/Sources/STAEngine/NativeExecution/ConservativeCoupling/DESIGN.md#responsibilities-and-boundaries).
For each exact model/setup/PVT condition and allowed complete input history, an
admissible response is defined over the entire real operating-time axis, obeys
the complete original circuit equations and causal branch/continuation law, and
remains bounded over that axis in its physical state. Boundedness is a property
of each response; the definition supplies no common bound over all responses.
The guarantee covers every such response and every admitted continuation, not
a selected root, phase, settled initial state or finite warm-up result.

The response class excludes backward-unbounded homogeneous modes by this
explicit contract, not by an inferred physical voltage clamp. For a passive RC
with zero forcing, `v(t) = K * exp(-t/(R*C))` with nonzero K is not a bounded
entire response even though it is finite at every finite mathematical time.
Model-validity or power-domain restrictions must separately follow from exact
model/source authority. A caller's finite constitutive query box D, finite
arithmetic capacity, source value bound or observed trace supplies no such
physical restriction.

Individual boundedness does not establish a uniform initial enclosure. An
isolated ideal capacitor with zero current has `v(t) = K` for every real K;
each response is bounded, but their initial values have no finite common box.
Core must derive any uniform initial containment from the bound model/PVT/input
conditions, using a justified dissipation/storage theorem or complete model-domain
and outside-state evidence. An invariant inner box alone is insufficient.
Likewise, forward absorption from each finite initial state does not imply a
uniform bound at the requested initial time. An outside ranking or noncompact
proof must cover every admissible outside response and justify the entire-history
conclusion; it cannot discard outside states because a finite cover omits them.
If the admissible initial family is noncompact, retain that fact and its full
coverage obligation rather than inventing a finite enclosure.

| Composition boundary | Assumption or guarantee owned here |
|---|---|
| Existing [public finite flow](../../CoreSpice/NativeExecution/PrescribedVoltageFlow/DESIGN.md) | Retains its conditional finite initial-root, same-source window-chart, full current/rate reconstruction and Picard guarantees on its checked domains. Optional input-family admission supplies only its declared finite-slab input evidence. |
| Core entire-history composition | Binds the actual full circuit, source/model/setup/worker identities, exact PVT and allowed input histories; derives complete initial containment; and establishes circuit-root existence, gap-free continuation and coverage of all admissible branches and source seams. |
| Complete response admission | Proves a nonempty complete bounded response family for every allowed input history and requested condition, together with forward completeness and no-Zeno or complete limit-flow evidence. Nonuniqueness requires coverage of all admitted choices. |
| Promotion to PR20 evidence | Requires every preceding premise and full original-equation replay. Finite Flow success, complete cover of a caller-specified finite target, saved inspection data or a finite trace does not establish entire-history admission. |

This contract changes no finite-flow API, numerical algorithm or model semantics.
Its adoption resolves the admissible-history meaning; uniform initial containment,
existence/continuation and all-branch proofs for the requested actual circuits and
corners remain implementation and qualification obligations.

### Equation Transformation Is Not a Physical Chart

Exact null-charge rows L and an invertible equation-row transformation [B; L]
are lower facts only. They do not prove that `(B*Q(x)-q, L*F(x,u))=0` has a
unique inverse in the full MNA coordinate vector. The actual compiler retains
voltage-source branch currents. For a capacitor parallel to a grounded prescribed
voltage source, x=(v,i), Q=(C*v,0), F=(i,v-u), L=(0,1) and B=(1,0).
The row transform is the identity, yet `(C*v-q,v-u)` is independent of i.
The original DAE instead determines i=-C*u'. A source-current equation cannot be
silently removed or replaced by an independent local `F=0` assertion.

Physical reconstruction therefore requires a separate exact reduction of
prescribed-voltage constraints, a justified independent charge coordinate set,
and reconstruction of all original branch currents from the complete KCL and
input derivatives. Its chain rule includes `Q_u*u'`, with one-sided derivatives
and charge compatibility at source seams. Ideal-source loops, missing derivative
authority and unresolved algebraic branches must remain explicit refusals or
complete retained branches. Neither a sampled Jacobian rank nor successful exact
row completion closes this obligation.

The falsifier follows the production `MatrixTopology`, `BoundVoltageSource` and
`BoundCapacitor` paths. Future physical-chart tests must include this circuit,
nonconstant prescribed input, full original KCL replay and source seam behavior.

## State, Ownership, and Lifecycle

The package-only capture owner described below retains the existing request's
work/storage/deadline/cancellation accounting and the SDK's noncopyable
session/close contract. Snapshot-only preparation uses the SDK controlled snapshot requirement with the
same caller execution owner. The finite qualification below covers that join. Projection and circuit buffers must be admitted
before allocation; library/program identities outlive every range evaluation.

## Failure, Concurrency, and Constraints

Missing source authority or calibration identity blocks physical admission.
No physical success receipt, guessed root bound or independent budget hides the
gap. The package snapshot-only preparation propagates SDK controlled construction
failures, retaining the original caller error under the SDK host error. Existing `Mutex<State>` session ownership
and platform capability refusal remain unchanged.

## Verification and Change Impact

The published lower authorities are the linked precision, cover and constitutive
designs and their actual public protocol implementations. Existing SDK point,
range/chart/cover and identity/quotient lanes, the public consumer and the four
original actual-model singleton identity joins may be reused only for their
recorded inputs/platforms/source/worker/proof scopes. They do not become CoreSpice
execution or non-singleton physical-domain evidence by changing a dependency pin.

The narrow dependency-adoption checks are: resolve the public exact tag/commit
without an edited or local override; compile the existing ordinary/compensated
point consumer; then exercise the existing four-family API/CLI point paths with
their exact model/compiler/settings inputs, complete saved/cold-reloaded results,
typed failures and lifecycle cleanup. The central owner selects affected existing
tests rather than repeating unrelated numerical qualification. Old 1.0.1 receipts
remain historical; new receipts bind the selected public dependency and their actual worker identities.

The qualified model-local capture tests cover full raw-to-global inventory,
ground/alias/flow/nature mapping, source-and-condition binding, original leaves,
shared cumulative resource admission, borrowed lifetime and refusal/cancel/cleanup.
The upper caller still owns exact global coefficient pullback and physical chart,
source-flow, all-history and event admission through the proofs listed above.
No physical completion claim follows from the local capture tests.

## Approved Actual-Bound Identity Capture Sprint

This section owns the package-internal model-local capture contract qualified by
the finite Native tests below. It does not claim a physical chart is complete. The public
ordinary preparation protocol and SDK wire formats remain unchanged. The new
leaf belongs to the prescribed-source composition work and grants only local
conditional source-linear identities.

### Preparation and Actual Binding

A package `OSDIConstitutiveSnapshotInputs` selects snapshot-only preparation with
an explicit snapshot preparer, semantic profile, precision options and mandatory
caller execution control. `OSDIConstitutiveCircuitPreparing` declares the package
factory requirement, implemented by `OSDICircuitPreparer`; the public ordinary
protocol remains unchanged. The factory passes the actual prepared model and exact
native preparation options to the SDK controlled snapshot requirement before
transferring the native model to its ordinary owner. No point helper is opened.

The snapshot input also retains explicit immutable `simulationParameters` (default
empty). These are passed to the SAME actual native preparation options and the
controlled snapshot, never patched only into serialized facts. Names and values
remain source-owned; Core performs no defaulting/coercion. In particular the
original SOI fixture explicitly supplies REAL gmin=0.0. The caller owns the input
array/string storage before the call; snapshot input/preparation copies share
that immutable backing rather than materializing it again. Before the host preparation constructor's simulation-name validation, Core admits
its temporary Set table using the parent adapter's bucket/generation rule and
charges an ASCII name walk plus the worst-case bounded pairwise String comparison
payload. Non-ASCII names refuse this controlled profile before the constructor.
No input name/value payload is copied. This temporary lease ends after validation;
SDK construction accounts its own serialization/copy/hash scratch. The public nil ordinary/point
lane keeps its existing empty simulation-parameter array.

A stateless Sendable bridge converts SDK UInt64 work/byte counts to Int exactly
and delegates to the same `LinearSolverExecutionControlling`; unrepresentable
counts fail before forwarding. The SDK admits and meters its own actual P/U
construction, lookup, hashing and retained backing. Core neither estimates SDK
private layouts nor extracts public `programBytes`/`setupBytes` Arrays. Cheap
`programByteCount` and `setupByteCount` validate the returned declared bounds.
The program value retains its original SDK reservations through all prepared,
bound, capture and retained-claim copies; no second program allocation is charged.

If point precision and constitutive capture are requested together, semantic
profile and precision options must match before loading. The point helper uses
the same controlled program. The preexisting nil-capture point path retains its
original snapshot call. Snapshot failure closes the unpublished native model
before its library; SDK host errors preserve the exact underlying control failure.

The immutable snapshot transfers through `OSDIPreparedDevice` into the actual
`BoundOSDIDevice`. A package-only preparation witness on that concrete device
checks the actual model artifact, descriptor, setup topology and bound mapping
before opening an identity capture. A matching existing point snapshot may be
shared only when its complete snapshot request matches; a point session is never
converted into an identity session. Missing snapshot authority refuses explicitly.

For each active coordinate, the condition uses the smallest active index mapped
to the same actual global coordinate; mapped ground uses `UInt32.max`. Independent
internal flows remain distinct. The SDK validates the quotient against the actual
complete topology, including units, both natures and flow ownership. The capture
retains the complete raw-to-active-to-global inventory, including ground entries,
raw aliases and body/thermal/internal-flow axes. No sampled values, numerical rank
or name-based reconstruction participate in this join.

### Capture API and Borrow Boundary

`OSDIConstitutiveCaptureInputs` supplies explicit worker intent, artifact source,
numeric profile, runtime options, cover and identity limits. The mandatory
`LinearSolverExecutionControlling` comes from the actual retained snapshot, not
from this input value. CoreOSDI already consumes CoreSpiceCompile, so the existing
control contract is reused without an Analysis dependency or another budget owner.

### Additive Public Policy and Cleanup Boundary

Status: the finite additive public policy and cleanup boundary is implemented
and qualified by the separate-module evidence indexed in the
[NativeExecution intake contract](../../CoreSpice/NativeExecution/DESIGN.md#additive-public-controlled-intake).
The existing input and failure values are public for Native composition while
executing capture helpers remain package-only.

| Existing type | Public boundary | Internal authority retained |
|---|---|---|
| `OSDIConstitutiveCaptureInputs` | Concrete `OSDINativePrecisionSessionPreparer`, worker/source, numeric profile, options, cover and identity limits | Constructor fixes `OSDINativePrecisionEvaluator`; arbitrary preparer/evaluator initializer remains a trusted package fixture seam |
| `OSDISmoothRangeCaptureInputs` | Concrete `OSDINativePrecisionSessionPreparer`, worker/source, numeric profile and options | Arbitrary preparer initializer remains a trusted package fixture seam; actual evaluation already uses the fixed concrete SDK evaluator |
| `OSDIConstitutiveCaptureFailure` / `OSDISmoothRangeFailure` | Existing typed cases, full primary/secondary causes and `cleanupPending` owner | Wrapping, pending-owner extraction and other helper methods stay nonpublic |
| `OSDIConstitutiveCaptureCleanup` | Existing retained owner and fallible `close()` retry | Constructor, logical-state accounting, pending SDK owner, lease and synchronization remain nonpublic |

No public constructor accepts an evaluator, callback certificate or replacement
execution control. The concrete factory creates the required immutable SDK
operation from the retained program; existing preparation/result binding checks
remain mandatory. Worker/profile acquisition and the original capacity policies
are unchanged. Public input construction does not establish a source identity,
smooth box or circuit proof by itself.

Both failure enums preserve their existing cleanup authority. A caller receiving
`cleanupPending` retains its exact owner and retries `close()`; a failed retry
retains the pending SDK cleanup and affected helper lease, and successful retries
remain idempotent. The existing unconditional Mutex protects only short state
transitions, with actual cleanup and final lease destruction outside its lock.
Publishing these existing types introduces no second cleanup state or wrapper.

Qualification separates public accessibility from owner execution. A separate
client module without package/test access constructs concrete inputs, uses actual
Native preparation, pattern-matches both public failure enums' pending-cleanup
cases and type-checks calls to the exact owner's fallible `close()`. An arbitrary
SDK preparer/evaluator constructor call must fail to compile from that identity.
Focused existing pending-cleanup, cancellation and last-owner refund tests check
the actual owner implementation in the same compiled product. Unchanged inputs
and logic preserve earlier source-binding and smooth-refusal premises. A public
flow failure followed by external retry is not claimed by this accessibility
proof. The qualified external conditional Flow success does not inject a pending
cleanup failure; actual pending-cleanup/cancel/refund runtime remains the existing
owner evidence on the same compiled implementation. No public failure-injection
helper or executing capture API is added solely to qualify visibility.

A noncopyable `OSDIConstitutiveCapture` owns one operation-5 SDK session and fixed
source/instance/mapping/condition facts. It offers synchronous checked-identity
borrows over caller-supplied four coordinate planes and two contexts, followed by
explicit close. All boxes for that capture use the same session and cumulative
SDK counters. There is no per-box session recreation or hidden worker acquisition.

The borrow exposes the SDK source-and-condition binding together with the actual
instance and full inventory. The original D, contexts and every original cover
terminal remain unchanged. Empty D-intersect-E, wrong source/mapping and failed
proofs publish no successful view. Callers must keep that complete scope with any
copied claims. Source coverage and exact local row relations are not physical
rank, root, forward-flow or history authority.

The upper Core caller imports each coefficient's sign, least-significant-first
numerator limbs and denominator power into its exact algebra during the
synchronous borrow. Its existing request control admits retained storage before
copying. SDK views cannot escape or cross await. CoreOSDI does not import
CoreSpiceAnalysis or manufacture a global row basis.

### Resource Admission and Cleanup

All captures of all instances share the caller's existing request control. Host
walks and copies use bounded, precharged batches and cancellation checkpoints.
The SDK controlled snapshot admits its actual program/setup and construction
peak before allocation through the same bridge. No heuristic snapshot multiplier or byte-only
work estimate is implemented in CoreSpice. Before helper startup, checked
admission covers the additional process mapping, arena, identity workspace and
capture inventory/quotient peak. Shared program/setup backing is retained under
its original lease and is not counted again as a separate allocation. A capture
inventory copied for independent ownership is admitted once as distinct backing;
it is reused across boxes rather than rematerialized per evaluation. Existing
preparation mapping backing must not outlive its original admission owner through
an unleased COW copy.

Before each identity session is created, its full explicit
`options.maximumWorkUnits` is charged once to the same request control as a
conservative scheduled upper allowance. SDK cumulative work limits cover every
box and failed attempt in that session. This allowance is not an actual-consumed
work measurement and is not refunded on failure or close. Host traversal/copy
work is charged separately. Multiple sessions therefore cannot reset or bypass
the request-wide ceiling. No post-execution subtraction is used for admission.

The capture owns helper cleanup separately from the ordinary point model owner;
no foreign call, wait or callback runs under the latter's Mutex. Normal, failed
and cancelled paths close the helper before releasing its storage leases. If
cleanup cannot complete, a cleanup-only owner retains the exact SDK retryable
cleanup authority and all affected leases, following the adapter's existing
`cleanupPending` pattern. The error preserves the primary failure and cleanup
failure. Closing or failing an identity capture does not commit or mutate native
accepted point/transient state. The upper request closes captures before closing
its ordinary model lifetime.

### Focused Verification Ownership

New RangeExecution adapter tests own snapshot-only preparation without point
helper creation, actual D=S and ground quotients, distinct internal flows, complete
body/thermal/raw inventories, wrong snapshot/setup/mapping refusals, unchanged
original D/all terminals, empty-condition refusal, repeated-box cumulative limits,
multiple-instance shared admission, cancellation, retained coefficient-copy leases
and retryable cleanup. Fixtures use real public snapshots of their actual prepared
models; a fabricated program or worker reference is not evidence of this join.
The global caller separately owns signed pullback membership and every native
R/C/V contribution. Per-instance local membership is a sound sufficient condition
only; cross-instance source cancellation is not exposed by the SDK zero-relation
API and no complete global-kernel claim follows.

The dedicated `OSDIConstitutiveActualModelCaptureTests` gate requires the original
four-family manifest and independent C proof pins. It prepares actual bound
BULK/CMG/IMG/SOI instances with their original parameters, temperatures and
simulation facts; asserts controlled program/setup digests, full raw/active/global
inventory and identity quotient; then checks every exact coefficient against the
independent result on the unchanged singleton coordinate/time/precision request.
Two evaluations share each session; all four sessions share one caller control.
The test's explicit construction/session quotas are distinct from original
request semantics. This is not the legacy Sky130 OfficialC pipeline or a
non-singleton physical-domain/root qualification.

### Retained Copy Boundary

The borrowed inventory additionally exposes an immutable
`OSDIConstitutiveCaptureRetention`. It retains the actual snapshot and inventory
under their original leases, including COW metadata retained by a copied SDK
binding. A retained upper claim keeps this value alongside its independently
admitted coefficient copy. It grants no authority without that claim's actual
original D/context, which the caller must copy from the borrowed result under its
own admission. The retention value alone is not a query-domain certificate.


### Controlled Snapshot Dependency and Qualification

The implementation uses the public SDK controlled snapshot API through exact
2.0.0; its historical 1.2.0 adoption remains bound to
`e17d3bcca1224c8ab9ccfaddea7a47580b29b748`. It retains the controlled snapshot
requirement and immutable managed backing. Earlier 1.1 legacy construction has
no caller admission hook and is not a fallback. Qualification uses the public
exact dependency, without a local override.

Central `build-osdi-capture-r5` compiled the unchanged implementation successfully;
`osdi-capture-runtime-r2` passed all 19 tests in three suites with zero skips.
The actual-model test completed all four original model cases and eight total
same-session requests. It preserved their exact setup/program hashes,
source/simulation facts, singleton coordinates, contexts, precision and independently
checked coefficient results. Remaining tests exercised controlled cold preparation,
shared quotas, caller cancellation, actual alias/ground/full inventory, borrowed
retention, profile-request joins, external qualification falsifiers and cleanup.
The managed-control/cleanup review is represented by the matrix below. Exact
before/after hashes and removal-only equivalence of the qualification comments
are retained in `comment-equivalence-r5.json` under the local qualification evidence.
These receipts are finite Native adapter evidence, not global rank, roots, forward
flow, all phases, all corners or all histories.

### Capture State Review Matrix

| Logical state | Native storage/isolation | Access and release | Portable claim |
|---|---|---|---|
| Capture session and helper lease | Noncopyable value plus private unconditional Mutex checkout owner; SDK handle keeps its existing Mutex | Synchronous borrow, explicit close, SDK cleanup transfer on failure | CoreOSDI is Native-only; no WASM/Embedded runtime claim |
| Retryable cleanup and affected lease | Unconditional `Mutex<State>` in `OSDIConstitutiveCaptureCleanup` | Set closing under lock, perform SDK close outside lock, release retained fields only after completion | No conditional raw state or unchecked Sendable |
| Snapshot, inventory and retention token | Immutable Sendable values and admitted immutable array backing | Shared leases survive copied tokens; last token releases backing | No new mutable portable state |
| Ordinary model/history owner | Existing unconditional `OSDIExecutionOwner` Mutex checkout | Availability check only; capture evaluation never mutates native history | Existing Native-only contract unchanged |

The capture helper reservation includes one retained capture record and one
cleanup Mutex-state payload using `MemoryLayout`, in addition to the shared
process mapping and separate worker arena. The identity workspace is allocated
inside that arena by the SDK source algorithm and is not added a second time.
Inventory admission includes the five owned array payloads, two temporary SDK
quotient-validation dictionaries with the parent's declared table-generation
bound, array/control headers and the retained-token record. Source metadata
strings and topology backing remain shared under the snapshot's original lease.
These are managed logical payload reservations, not allocator-header or RSS
measurements.

Capture's private storage keeps the optional SDK session and helper lease together
in an unconditional `Mutex<State>`. Exclusive checkout moves the session out before
evaluation, client callbacks or cleanup. Explicit close and last-owner destruction
use the same cleanup-before-lease-release path; stored-field destruction order is
not a resource guarantee. A failed close transfers retryable cleanup plus its lease
to the cleanup-only owner. The noncopyable public package value still requires
mutating access for evaluation, and its private shared state never bypasses Mutex.

The caller must qualify the exact worker artifact and canonical numeric-profile
artifact together before constructing capture inputs. The SDK
[PrecisionExecution contract](../../../../../Foundation/swift-osdi/Sources/OSDIRuntime/PrecisionExecution/DESIGN.md)
retains that declared qualified-profile assumption; it does not attest a compiled
worker profile from the caller's digest. The Core join checks the returned
session's explicit facts against the qualified request and is not an independent
numeric-profile qualifier. Positive adapter fixtures hash the public profile,
actual worker and qualification/build receipts before use; negative fixtures
reject changed profile/worker assertions at that external qualification boundary.
The returned-session mismatch test requests qualified profile A and makes its
injected factory return an actual native session declaring forged profile zero.
The existing Core join must reject and close that session without refunding its
scheduled allowance. The earlier test incorrectly expected SDK profile attestation
that the lower contract explicitly excludes.

The retained value additionally records the actual session's worker artifact,
numeric profile, process options and cover/identity limits. Capture startup checks
those session facts against the explicit request before publishing its owner;
source ChartBinding alone does not identify the numerical execution. Original
query coordinates/contexts and used precision remain part of the borrowed result
and the upper retained record, not inferred from the retention token.


### Sealed Native Device Access

The package Native composition may request an immutable snapshot program, support
visitation, or conditional capture through `OSDIConstitutiveBoundDeviceAccess`.
This boundary accepts a bound-device existential but checks the internal concrete
`BoundOSDIDevice` before any operation. An external conformance to the package
capture protocol is not actual-producer authority. Program copies retain their
original controlled backing without retaining a closed ordinary model owner.
The Native caller still owns complete axis/instance association, cumulative work
and storage admission, and original-domain retention. This access adds no global
kernel, rank, root or flow claim and does not change SDK evaluation or accounting.


For simultaneous controlled point/capture preparation, the ordinary precision
adapter envelope counts state arrays and receipts, while private program/setup
backing remains under its one controlled SDK reservation. The separate point
process mapping/arena still requires its full existing Native admission. Both
point and identity session maximum-work allowances are charged before startup to
the same request control. Stored byte-count inspection does not materialize the
SDK's caller-owned public Array copies. Actual copied output data remains a
separate preadmitted consumer boundary.

## Actual-Bound Smooth Spatial Range Bridge

`OSDISmoothRangeCaptureInputs` supplies the range-session preparation policy,
worker/source, qualified numeric profile and exact runtime options under the
[public policy boundary](#additive-public-policy-and-cleanup-boundary). It supplies
no evaluator. `OSDIConstitutiveBoundDeviceAccess.prepareSmoothRangeCapture` admits
only the internal concrete bound OSDI producer and its controlled immutable
snapshot. Preparation checks the actual receipt artifact/descriptor/topology,
options and ordinary-owner availability. The returned session must match the
snapshot's complete SDK ChartBinding, worker, profile and options; protocol-3/4/5
sessions are not substitutes. The runtime worker/profile qualification assumption
above remains unchanged: the bridge checks request/session equality, not a new
worker attestation.

```text
actual bound device + controlled snapshot + same request control
    -> SDK prepareRange (operation 2) + checked immutable session provenance
    -> exclusive synchronous concrete evaluateRange on complete lifted box/time
    -> atomic smooth F/Q/G/C + original inventory + admitted immutable scope
    -> Native raw C directional action, both one-sided rates, all original rows
```

`OSDISmoothRangeCapture.withCheckedRange` uses only the concrete SDK native
range evaluator on the checked exclusive session. The SDK's binding-less v2 spans
never independently establish provenance. Only an atomic successful smooth-box
operation, with complete finite ordered F/Q and raw-row-major G/C planes, reaches
the caller. Demanded nonsmooth/domain/undefined/seam failures propagate without a
point, chart or derivative fallback. `programHasTimeInput` causes the distinct
`explicitTimeInput` refusal before publication because no explicit-time Q partial
is available. No caller flag can assert Qt=0. Spatial C here is the SDK v2
same-source derivative; formula-root planes from operations 3/4/5 are not promoted.

The immutable `OSDISmoothRangeScope` retains the complete source ChartBinding,
worker/profile/options, actual snapshot/inventory, all four exact twofold query
coordinate planes, both original contexts and actual precision. Its scoped
coordinate/inventory access supports Native's bit-exact scope join before C is
applied. The upper owner independently admits any copied result plane/action and
keeps this scope with it. Raw rows and columns are never dropped by the bridge:
Native must sum every raw alias row and column, use zero ground rates and retain
body, thermal and internal-flow equations. This is spatial derivative/value
scope only, not a root, state dimension, continuation, physical current, or
history certificate.

Every helper charges its full scheduled SDK maximum-work allowance to the same
original request control before startup. The existing controlled snapshot backing
is shared under its original lease. Checked preadmission covers the mapping,
arena, capture/Mutex/cleanup payload, copied inventory and each retained four-plane
query. Query initialization/copy, shape/order validation and all output scans
charge host work before the corresponding operation; zero-work checkpoints bound
cancellation at callbacks. These are managed payload bounds, not allocator/RSS
claims. Borrowed SDK spans cannot escape the synchronous callback or cross await;
explicit query copies are necessary for a retained next-stage scope and never
retain source pointers.

A noncopyable capture and unconditional Mutex storage enforce exclusive checkout.
No evaluation, callback, foreign close or waiting occurs under that Mutex. All
success, failure, callback throw and cancellation paths restore or close the same
session before helper-lease refund. Retryable cleanup preserves the primary cause
and exact pending cleanup authority under the existing cleanup-only owner; the
ordinary model's accepted history is never changed. Scope copies keep admission
until the last copy is released, including after capture/model close.

Qualified `OSDISmoothRangeCaptureTests` owns actual source linear/parabola C planes,
full raw alias/ground inventory, retained exact query/source scope, repeated-box
cumulative work, wrong returned source/setup/profile/options, non-OSDI owner,
missing snapshot, actual time-input/nonsmooth atomic refusal,
shared work/storage/cancel and cleanup/refund. Existing linear/parabola/time
images and the public SDK 1.2 worker are reused without recompilation. The new
test-only `Q=abs(V(p,n))` fixture was compiled once with the existing exact qualified
compiler; its source/image/export identities remain bound to that separate receipt.
Native owns complete directional products and original KCL/current containment
integration; no adapter test alone closes that upper contract.

The finite qualification comprises eight bridge declarations with zero skips:
five unchanged successes in `runtime-bridge-r3` plus the three corrected test
cases in `runtime-bridge-r4`, under `.verification/prescribed-voltage-reconstruction-20261020/`.
The three actual-OSDI Native reconstruction tests also passed, including both
one-sided chain-rule actions, full original KCL, raw alias/ground aggregation and
strict reconstructed-current containment. The one comprehensive 24-file review
closed without a concrete finding. These receipts establish only the checked
closed-smooth, time-independent conditional spatial scope described above; they
do not establish roots, flow, source histories or event/STA admission.

The time-refusal test uses the existing analysis-input-normalized image
`0264f0d0e35850efb1626bcf64710522e3a75686d03b1d86a9b1439266f9d56d`,
original source `8bb36e3b7e8558a0533c369e9cb595d6bdda56a0cdaf7b697b5c03e2a370c08c`,
compiler `0de15d26d8f328f62a61c9b5b9b3b4905dce983b74572cf7e317e5042b17e7b8`
and program `eea8d2ce12b0bbf5395b084cd73263fabcb7d8f9c554adc4e48ab949e817df28`.
Their existing source/compiler receipt is retained in the SDK's
`.verification/s4-compiler-precision/analysis-bridge-artifacts/receipt.json`.
The historical image `a9edeafa4ea91c55f8dde0e17d2bb43e088e2033df3fe952d27f154a8a3b3491`
was correctly refused before evaluation for an invalid BOOL-to-BOOL IBCAST; its
red receipt remains unchanged. That refusal is not Qt evidence. Identical source
does not imply identical compiler, generated image, program or ABI validity.

The resource tests distinguish the 8,552-byte immutable inventory still owned by
a closed-but-live capture from its already-refunded helper lease. The fixture's
mapping plus arena payload is 33,554,432 bytes (32 MiB), with capture/Mutex/cleanup
records additionally admitted. Exact original-baseline comparisons occur after
the capture's final scope release; retained result scopes independently keep
their admitted source/query facts alive. No budget, lifetime or production
behavior changed to make those test assertions pass.

### Canonical runtime/snapshot selection

Snapshot simulation selection is optional so omission is distinct from an explicit
empty assertion. The [preparation owner](../Preparation/DESIGN.md#canonical-simulation-inputs)
resolves it with ordinary runtime selection before loading a model. Snapshot and
point factories receive the exact same actual model/options; existing SDK setup
digests bind those ordered simulation facts. The previous empty ordinary path is
unchanged, and no model-visible nominal-temperature value is invented.

### Consuming reduced initial containment

[InitialCover](../../CoreSpice/NativeExecution/PrescribedVoltageInitialCover/DESIGN.md#exterior-proof-authority)
distinguishes conditional affine containment, bounded-entire passive voltage
containment and a proved unbounded family of initial states. A complete finite
cover joined to those bounds still requires full original-domain and history
evidence here. A foreign model requires independent tail evidence.

## Cold exterior proof boundary

An additional cold proof operation uses a retained successful constitutive
capture and SDK 2.0.0 public snapshot. Normal preparation and finite range
evaluation still never request array copies. Only this proof operation may
read the two public pointer-free OSDIPR1 and setup records after reserving
both exact lengths and scratch. The SDK owns validation, binding, parameter
semantics and normal evaluation. A separate proof checks interval extensions
of the admitted operations, including branch decisions, simultaneous phi
selection and demanded root validity. It consumes no model pointers. A
non-finite endpoint denotes a ray, never a floating-point input to the SDK.
Strict signs use outward bounds and analytic inequalities. A partial
domain, unknown decision or missing rule yields no exclusion. Iterate all
three stages with cumulative work, bounded control steps and cancellation.
Release all copies on exit. A certificate stays tied to the capture's exact
snapshot, quotient, setup, worker, options and numerical profile.

For an autonomous algebraic history check, read the validated header and
input kinds and reject native state, explicit time and analysis or integration
flags. Evaluate over all coordinates and require every emitted Q contribution
to vanish identically. These additional premises are separate from the
conditional sign check on an exterior cell.

String controls use the exact byte slices of the owning public record.
Constants and primitive defaults use the program pool. Given and inherited
values use the setup pool. Preserve bytes through prior roots, phi,
barrier and lazy selection. Compare length and bytes with no decoding,
normalization or case conversion. These slices never leave the metered
operation. Charge for the larger typed registers and for compared bytes.
Check empty, unequal, equal-offset/different-pool, malformed and poisoned
selection cases in OSDIExteriorRangeTests.

The cold evaluator follows the pinned worker's real power domain. A
defined base to a singleton zero exponent is one. For signed 64-bit
integer exponents first take a reciprocal for negative powers only on a
zero-free interval. Use at most 64 iterations of repeated squaring, at most
127 interval products and one reciprocal. Even powers retain nonnegativity.
For positive bases and variable exponents split at base one and exponent
zero. Zero bases allow strictly positive exponents. Monotonicity of real
powers on each side gives closed bounds, including unbounded inputs.

A validated instruction reading the same defined real register twice
has an exact diagonal input relation. Preserve reflexive comparisons,
cancellation, squares and zero-free quotients. Equal enclosures of
different registers do not establish the premise. Bound natural logarithms
by 1 − 1/x and x − 1, and log10 by division by ln(10) in [2, 3].
These constant-work inequalities use only outward binary operations.
Check the worker-domain edges and the distinction between identical and
independent operands in OSDIExteriorRangeTests.

Cold autonomous storage evaluation enforces the same stateless and
time-independent input inventory as autonomous algebraic evaluation.
It delivers all signed Q rows to a separate charge separation proof.
The algebraic and native diagonal methods still require zero raw Q.

For the tangent domain choose a candidate integral multiple of π by
rounded division, then independently check that the entire outward reduced
interval lies strictly between −π/2 and π/2. A wrong candidate can only
cause refusal. The binary64 interval [0x1.921fb54442d18p1, 0x1.921fb54442d19p1]
contains π. This follows by applying the alternating arctangent series
through terms 15 and 16 (zero based) to 16 atan(1/5) − 4 atan(1/239).
On this branch tan(t) − t is increasing and zero at zero. For |t| ≤ 1
also use |sin(t)| ≤ 1 and cos(t) ≥ 1 − t²/2. Check translated intervals
with both signs, uncertain pole faces, wide and unbounded domains in
OSDIExteriorRangeTests. Rounding uncertainty at a pole remains a refusal.
