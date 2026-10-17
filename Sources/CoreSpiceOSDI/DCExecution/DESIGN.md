# OSDI Equation Execution

## Purpose and Scope
Child of [CoreSpiceOSDI](../DESIGN.md); this existing component owns all native
equation evaluation, shared session lifetime and analysis-specific contributions.

## Responsibilities and Boundaries
Implements its parent's adapter contract without owning physics or solver policy.

## Related Designs
| Design | Relationship | Contract Used | Summary | Cautions |
|---|---|---|---|---|
| [Adapter](../DESIGN.md) | parent | Equation adapter contract | Native-only | Revalidate native consumers |
| [Devices lifecycle](../../CoreSpiceDevices/TransientLifecycle/DESIGN.md) | depends on | Explicit initialization, trial bound, physical residual | Accepted step belongs to Analysis | No history publication by a query |
| [Residual noise](../../CoreSpiceDevices/ResidualNoise/DESIGN.md) | depends on | Canonical source metadata and borrowed PSD | A/V/W residual excitations | Preserve source index and collapsed sources |

## Architecture
```text
setup -> fixed projection -> consuming binding -> exclusive evaluation
```

## Contracts and Invariants
The incidence P maps active circuit values to raw descriptor coordinates. DC uses
`A += P^T G P`, `b += P^T(GPx-F)`. Pure AC uses `P^T(G+j*omega*C)P` with no
device excitation RHS. Noise matrix uses the explicit native noise mode at the
same operating point. No charge is approximated by C*x.

Transient uses raw accepted Q and its accepted derivative Iq. BE defines
`Iq=alpha*(Q-Qaccepted)`, alpha=1/h. TR defines
`Iq=alpha*(Q-Qaccepted)-Iqaccepted`, alpha=2/h. Both stamp
`J=G+alpha*C`, `b=J*Px-F-Iq`; direct physical validation contributes `F+Iq`.
All raw contributions are checked for finite arithmetic before caller mutation.

Initialization is explicit TRAN|IC|STATIC at time zero for either the operating
point or UIC solution origin. It evaluates Q0 and candidate native state from the
supplied initial native slots. Q0 and that candidate become the run baseline.
Iq0=0 is the initial derivative convention, not a derivative inferred from C*x or
an invented prehistory. The first accepted interval must use BE; its exact charge
difference establishes Iq and permits subsequent TR, including variable steps.
These are DAE charge and native-slot transport guarantees, not a generalized
integrator for arbitrary hidden-state dynamics.

Native noise metadata is projected once through raw-to-active-to-canonical
coordinates. Endpoints must have one common admitted residual unit A, V or W;
ground contributes no coordinate and equal endpoints remain as cancelling
sources. Source indices, order and admitted original descriptor names are preserved;
equal names do not merge distinct indices. Immutable runtime string backing is
shared, with retained logical name bytes charged before projection. A synchronous density callback receives the
fresh same-call native PSD span outside all locks. Caller errors are restored and
re-thrown unchanged; no error is converted into zero noise.

`OSDIReactiveResidualProviding.hasReactiveResidual` is immutable descriptor
capability metadata, computed by OR over every admitted raw node's
`hasReactiveResidual` flag. Ground and collapsed raw rows remain in this union.
False means the descriptor advertises no reactive residual storage anywhere;
true is conservative and does not assert a nonzero value at any particular bias.
No sampled C value, Jacobian column or hidden-state inference contributes to this
fact. Native composition owns the whole-circuit LTE policy using this capability.
Manually constructed runtime nodes default conservatively to true.

Preparation bounds count and adapter bytes before allocation; runtime limits bound
native storage/workspace. Foreign evaluation and stamping execute outside locks.

## State, Ownership, and Lifecycle
Prepared owners are noncopyable. Bound references share only an exclusive checkout
owner; explicit close destroys evaluator buffers before unloading its image.

| Data | Owner and update |
|---|---|
| Supplied initial native slots | Immutable session baseline used for DC/AC/noise and each new run |
| Accepted Q/Iq/native slots/time | Session-owned fixed buffers; updated only after initialization or accepted-step fresh evaluation fully validates |
| Trial Q/Iq/native slots | Separate fixed buffers; arbitrary Newton/LTE/query evaluations cannot publish them |
| Accepted maximum timestep | Mutex control state; updated only with accepted history, nil means no bound |
| Ending request | Mutex control state; nonthrowing end clears idle history or requests clearing when the checked-out session returns |

Begin rejects a second run; DC/AC/noise reject an active transient run. A fresh
candidate-bound query evaluates the candidate against the same accepted baseline
and never updates history or the accepted bound. Acceptance re-evaluates the exact
candidate, rejects a bound smaller than h, validates all trial buffers, then swaps
buffers after borrowed native inputs have expired. Rejected steps need no restore
operation. End retains storage for reuse and prevents an in-flight operation from
leaving a run admitted; close remains an explicit busy/retry operation.

## Failure, Concurrency, and Constraints
Typed failure preserves native cleanup owners and primary/secondary errors.
No candidate state is committed by DC evaluation. Invalid integration, missing
run initialization, nonfinite arithmetic, invalid noise units/PSD, missing CSR,
native flags, reentry and use after close fail explicitly. Cancellation closes unpublished
owners; concurrent/reentrant stamp or close returns busy.

## Verification and Change Impact
[Adapter tests](../../../Tests/CoreSpiceOSDITests) verify this child contract.
Parent NativeExecution verifies circuit composition and completed result cleanup.

### Shared-state review matrix

| Target | Storage | Isolation | Read / mutation | Shutdown / owner release |
|---|---|---|---|---|
| Native | `Mutex<State>` holding optional noncopyable Session | Exclusive checkout and busy bit | `checkout` / `restore`; foreign calls use local session outside lock | model close, then image close; retry preserves session |
| Ordinary WASM | Native adapter unavailable | No alternate implementation | No raw-state fallback | Not qualified |
| Embedded WASM | Native adapter unavailable | No alternate implementation | No raw-state fallback | Not qualified |

The immutable execution reference never publishes model/storage pointers. Native
WASM/Embedded loading remains unavailable, with no weaker synchronization branch.
Whole-analysis completion and failure cleanup belong to NativeExecution; nested
operating-point validation must not close these owners.

The OSDI-specific residual protocol refines the generic device-owned
`DCPhysicalResidualContributing` contract with the same method requirement.
This preserves existing adapter callers while allowing native composition to
combine raw model equations and actual R/V/I equations through one public boundary.

S4 tests own AC/noise mode distinction, nonlinear charge BE/TR, one accepted BE
before TR, repeated trials/rejection and native-slot transport, candidate bounds,
noise callback throws and concurrent end/close. Independent same-artifact oracle
cases cover the actual four model families; no source physics is duplicated.

## S4D Compensated Model Composition

Precision is selected only by explicit preparation inputs. Ordinary DC/AC/noise
and nil-precision transient behavior retain the preceding contract. The bound
precise residual protocol refuses a missing precision owner; it never derives a
certificate from ordinary F/G/C. Model arithmetic is solely the lower
[precision runtime](../../../../swift-osdi/Sources/OSDIRuntime/PrecisionExecution/DESIGN.md).
Twofold enclosure operations are solely [Devices NumericalState](../../CoreSpiceDevices/NumericalState/DESIGN.md).

The mapping retains each typed active MNAVariable and its exact bound global
index. Precision gather uses `checkedBoundCompensatedValue(at:for:)` and validates
all paired storage; explicit ground contributes (0,0). Session-owned accepted
active high/low coordinates and their original context survive all rejected
trials. The existing unknown buffer holds candidate high components; three extra
active buffers hold candidate low and accepted high/low. Six extra raw buffers
hold accepted and trial Iq high/low/radius. These addresses/capacities are fixed.

Each model call receives candidate and accepted-reference coordinate pairs with
their own original contexts. Endpoint clocks are exact scheduler binary64 values
with low zero. The integration denominator is the exact normalized twofold
candidate-minus-accepted endpoint difference and must equal the supplied high/low
step pair. G/C midpoints are inexact Newton aids; they carry no acceptance claim.

BE forms enclosed `Iq=deltaQ/h`. TR forms enclosed
`Iq=2*deltaQ/h-IqAccepted`. `CompensatedEnclosure` propagates model radii, division,
TR history and summation rounding. The precise physical contributor supplies the
complete original `F+Iq` high/low/radius at every raw row, projected additively to
the bound global row. It never forms Q from C*x or subtracts rounded native Q.
Stamping uses the same model-owned G/C and a finite inexact alpha for iteration;
Analysis independently replaces the correction RHS and gates unchanged physical
tolerances using the enclosed original equations.

Initialization evaluates both endpoints under explicit native IC at time zero,
retains the represented initial coordinates/context, and establishes Iq0=0.
The first accepted interval must be BE. Every accepted commit freshly evaluates
the selected candidate, validates the bound and all trial enclosures, then swaps
Iq buffers and copies represented accepted coordinates after all borrows end.
Rejected/Newton/LTE/bound/physical queries publish no accepted history. End only
clears run history and preserves reusable owners. Worker errors are terminal,
never solver step-retry advice or ordinary-lane fallback.

```text
Mutex checkout -> paired gather -> helper F/delta-Q/G/C
 -> enclosed BE/TR + original physical contribution
 -> accepted commit only: publish represented coordinates/context/Iq
 -> restore Mutex ownership
close: precision helper -> ordinary model -> library (all I/O outside Mutex)
```

The same exclusive noncopyable Session remains under the existing Mutex checkout
contract; no I/O, callback, helper wait or close occurs while locked. Explicit
close preserves retryable lower cleanup errors. The existing nonthrowing end is
history-only. Tests discriminate sub-ULP coordinates/charge, both step methods,
rejection isolation, exact interval refusal, bound refusal, failure cleanup and
legacy ordinary behavior. Whole Native/API/CLI integration belongs to the parent.

C8 focused behavior is owned by `Tests/CoreSpiceOSDITests/OSDIPrecisionAdapterTests.swift`: real compound source-fold/sub-ULP history, explicit time/IC charge and bound, cold receipt admission, and terminal worker exhaustion. The context fixture is `Tests/CoreSpiceOSDITests/Fixtures/precision_context.va`; generated images remain ignored verification artifacts.
