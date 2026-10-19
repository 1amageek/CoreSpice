# OSDI Range Composition Boundary

## Purpose and Scope

This component records the unclosed constitutive admission boundary for PR20.
Its parent is [CoreSpiceOSDI](../DESIGN.md); it has no children or callable API.
The declared and publicly resolved SDK is `swift-osdi` 1.1.0 at
`2c9ee1f620406e7a479ac10a4fddfaa17bc23d6d`, tree
`d2d47ca4e13c0acdb5be160dba5add0d8e850f60`. The previous qualified CoreSpice
pin was public 1.0.1. The manifest/lockfile and isolated public resolution establish
the new dependency graph, while separate central consumer checks must close
behavioral adoption. This document describes
the published lower contracts, not an implemented CoreSpice consumer. Historical
1.0.1 qualification keeps its original source and worker identities.

## Responsibilities and Boundaries

The SDK owns source-program interpretation, exact setup/topology, source branch
semantics and outward constitutive evaluation. CoreSpice must own circuit-level
projection, retained body/internal nodes, algebraic reconstruction, exact external
charge, validated physical transient tubes and source-flow composition. Timing
owns the final source/history/event/replay admission. No finite point trace or
smooth constitutive box substitutes for these proofs.

## Related Designs

| Design | Relationship | Contract Used | Summary | Cautions |
|---|---|---|---|---|
| [CoreSpiceOSDI](../DESIGN.md) | parent | Prepared model and execution lifetime | Owns foreign model binding | Existing point sessions are unchanged |
| [SDK range contract](../../../../swift-osdi/Sources/OSDIContracts/PrecisionEvaluation/DESIGN.md#causal-range-contract) | depends on | Absolute F/Q and raw spatial G/C | Released smooth-box operation | No flow or branch-continuation authority |
| [SDK conditional chart](../../../../swift-osdi/Sources/OSDIContracts/PrecisionEvaluation/DESIGN.md#conditional-chart-contract) | depends on, future consumer | Source decision tape, formula planes and guards | Published protocol 3 | Formula closure is distinct from actual equality values |
| [SDK complete cover](../../../../swift-osdi/Sources/OSDIRuntime/DecisionCover/DESIGN.md) | depends on, future consumer | Independently checked original-box tree and all leaves | Published protocol 4 | Coverage does not prove guard feasibility or circuit roots |
| [SDK conditional identities](../../../../swift-osdi/Sources/OSDIRuntime/ConstitutiveIdentities/DESIGN.md) | depends on, future consumer | Full raw-row exact dyadic relations bound to source and coordinate quotient | Published protocol 5 | D-intersect-E authority requires the circuit to establish E |
| [Timing causal authority](../../../../TimingEngine/Sources/STAEngine/NativeExecution/ConservativeCoupling/DESIGN.md#causal-operating-domain-charge-tube-and-event-admission) | used by, pending composition | Full causal proof obligations | Required admission semantics | Finite traces cannot close PR20 |
| [ValidatedTransient](../../CoreSpiceAnalysis/ValidatedTransient/DESIGN.md) | coordinates with | Conditional scalar barrier | One lower numerical lemma | No physical certificate |

## Architecture

```text
exact official source + compiler + setup + topology + worker identities
    -> SDK same-source F/Q/G/C range and branch/guard authority
    -> complete circuit charge/current and exact algebraic reconstruction
    -> complete operating cover + source-flow continuation + contraction
    -> every allowed external phase/history + infinite-past charge tube
    -> full physical threshold-band and all-post-root event proof
    -> Timing source/receiver/corner and persistence admission
```

## Contracts and Invariants

The released `OSDIPrecisionRangeEvaluating.evaluateRange` returns scoped absolute
F/Q and spatial raw-node G/C bounds for one closed smooth coordinate/time box.
It preserves exact immutable program/setup/worker provenance, uses the existing
exclusive session, refuses demanded nonsmooth dependencies atomically, and does
not support stateful programs. `programHasTimeInput` permits explicit refusal of
time-dependent models; G/C do not provide explicit-time partials.

The smooth operation remains sufficient only for an already justified smooth
chart. Published 1.1.0 additionally exposes the following separate operations;
none is currently called by the CoreSpice adapter.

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
| Published source guards/covers/conditional identities and their actual use | SDK/model arithmetic plus future CoreSpice consumer | Preserve exact source/condition scope and every original leaf; source coverage is not physical seam or root authority |
| Structural charge incidence and all retained body/internal/algebraic rows | SDK topology plus circuit preparation | Prove actual incidence; zero PEX capacitance is insufficient |
| Parametric charge/algebraic inverse and complete chart cover | CoreSpice validated transient | All charge/input/slope parameters, outward existence AND uniqueness or retained complete multibranch cover |
| Source-flow nonvacuity at every genuine exit/input corner | Exact source graph plus CoreSpice composition | All forward-admissible exact post-roots at unchanged full charge/input, root existence, full continuation coverage and progress/limit proof |
| Complete bounded entire-history operating domain | CoreSpice causal composition | Exact-model/source-domain authority or complete outside-cover absorption; no guessed rails or initial voltages |
| Contraction and charge tube | CoreSpice numerical proof plus Timing descriptor authority | Entire domain/slab and independent phase families; initial containment derived from infinite past |
| Threshold admission | Timing physical event owner using CoreSpice reconstructions | Full receiver projection, Qu*u', exclusion outside each band and every admissible reset/branch pair |

The first two rows cannot be fabricated by an upper protocol or Boolean receipt.
For the strict classical route, every reachable demanded face must instead have
a checked unreachable/continuity certificate over the entire operating cover and
tube. A current SDK range refusal cannot silently remove that face/history.

Official model setup must bind the requested PVT, exact primitive/bin/parameter
deck, physical rail, ambient temperature and distinct explicit TNOM facts. The
old Sky130 NFET 98 / PFET HVT 89 BSIM4.5 cards captured in `.verification` are input
captures; they do not calibrate official BSIM-BULK 107.2.1 or admit TT/SS/FF.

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

No new session/state owner is implemented here. A future consumer must retain the
existing request's work/storage/deadline/cancellation accounting and the SDK's
noncopyable session/close contract. Projection and circuit buffers must be admitted
before allocation; library/program identities outlive every range evaluation.

## Failure, Concurrency, and Constraints

Missing source authority or calibration identity blocks physical admission.
No production API, stub, fallback, success receipt, guessed root bound or independent
budget is introduced to hide the gap. Existing `Mutex<State>` session ownership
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
remain historical; new receipts must bind 1.1.0 and their actual worker identities.

A future CoreSpice range/cover/identity consumer additionally needs tests of the
full raw-to-global inventory, ground/alias/flow/nature mapping, source-and-condition
binding, all original leaves, exact coefficient pullback, shared cumulative
resource admission, borrowed lifetime and atomic refusal/cancel/cleanup. Physical
chart, source-flow, all-history and event admission still require the upper proofs
listed above. No such consumer or completion claim is introduced by these docs.
