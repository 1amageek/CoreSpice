# OSDI Range Composition Boundary

## Purpose and Scope

This component records the unclosed constitutive admission boundary for PR20.
Its parent is [CoreSpiceOSDI](../DESIGN.md); it has no children or callable API.
The pinned SDK is `swift-osdi` 1.0.1. No SDK dependency or release changes here.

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

The smooth operation is sufficient only for an already justified smooth chart.
The released public surface supplies no complete branch guard/equality graph,
one-sided source evaluation, source face charge compatibility, same-charge
post-root relation, root-existence certificate or no-Zeno/complete-limit-flow
certificate. An interval box with no failure is not evidence for those properties.

| Required capability | Owner | Assume-guarantee boundary |
|---|---|---|
| Source branch cover, exact guards/equality values, one-sided F/Q and consistent derivatives | SDK/model arithmetic | Checked exhaustive source graph, not favorable sampled branches |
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

Reviewed released-source paths are SDK `PrecisionEvaluation/DESIGN.md`,
`OSDIPrecisionRangeEvaluationView.swift`, `OSDIPrecisionRangeEvaluating.swift`,
`OSDINativePrecisionEvaluator.swift`, worker `ProgramEvaluation/Program.c`,
and `OSDIPrecisionRangeTests.swift`. The latter contains actual-worker refusal
tests on source switch/equality/domain faces. These establish the local range
boundary only. Before a physical range API can be published, the capability gaps
above require executable exact-model success/failure evidence, exhaustive cover
and continuation proof, all-history tube and physical-event/replay evidence.
