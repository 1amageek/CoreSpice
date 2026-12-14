# CoreSpiceAnalysis

## Purpose and Scope

This SwiftPM module owns solver and analysis execution. Parent: [CoreSpice](../../DESIGN.md). The [EquationConvergence](EquationConvergence/DESIGN.md) child owns explicit unit-aware DC convergence policy and the final physical-validation boundary.

Children: [ValidatedParametricRoot](ValidatedParametricRoot/DESIGN.md), [ValidatedMatrixRegularity](ValidatedMatrixRegularity/DESIGN.md), [PrescribedVoltageReduction](PrescribedVoltageReduction/DESIGN.md), [ExactRowAlgebra](ExactRowAlgebra/DESIGN.md), [GeneralizedSchur](GeneralizedSchur/DESIGN.md), [ValidatedTransient](ValidatedTransient/DESIGN.md), [NewtonVoltageLimiting](NewtonVoltageLimiting/DESIGN.md), [CompensatedDC](CompensatedDC/DESIGN.md), [Completion](Completion/DESIGN.md), [TransientValidation](TransientValidation/DESIGN.md), and proposed S4D [CompensatedTransient](CompensatedTransient/DESIGN.md).

The selected execution redesign adds the proposed child
[PreparedExecution](PreparedExecution/DESIGN.md); the existing
[SparseExecution](SparseExecution/DESIGN.md) child owns its solver-control bridge.

## Responsibilities and Boundaries

Analyses own Newton iteration, timestep acceptance, and the lifetime of explicit transient device sessions. Device implementations own their physics/history.

For a retained Native validator that explicitly provides ordinary DC stages,
DCAnalysis uses [EquationConvergence's stage contract](EquationConvergence/DESIGN.md#native-ordinary-dc-stage-composition)
through direct/recovery/polish solves. Other validators and compensated selection
retain their previous algorithm. Native owns actual contributor/source binding and
extra contribution-work admission; Newton owns the unchanged correction and gates.

## Related Designs

| Design | Relationship | Contract Used | Summary | Cautions |
|---|---|---|---|---|
| [CoreSpice](../../DESIGN.md) | parent | Package composition | Owned module boundary | Revalidate direct consumers when contracts change |
| [NetworkParameters](NetworkParameters/DESIGN.md) | child | Fixed-bias voltage-boundary multiport S/Y/Z and conditional two-port metrics | Explicit port/frequency/reference/limit profile | Whole-history, periodic and internal-pole stability are distinct obligations |
| [ValidatedParametricRoot](ValidatedParametricRoot/DESIGN.md) | child | Conditional sparse parametric Krawczyk image and contraction check | Source/chart legitimacy remains with its caller; see child qualification scope |
| [ValidatedTransient](ValidatedTransient/DESIGN.md) | child | Conditional affine barrier and Picard slab numerical checks | Actual field/source-family and history premises remain with callers |
| [GeneralizedSchur](GeneralizedSchur/DESIGN.md) | child | Pure Swift generalized Schur and all homogeneous entries | Original affine PZ pencils | Dense storage and actual bounded work; no B inverse or rank oracle |
| [Transient device lifecycle](../CoreSpiceDevices/TransientLifecycle/DESIGN.md) | depends on | Throwing stamps and accepted/trial session boundary | Native solver composition | All run exits must end acquired sessions |
| [OSDI adapter](../CoreSpiceOSDI/DESIGN.md) | coordinates with | Official-model prepared owners and circuit stamps | Sole compact-model boundary | OSDI physics is external to the Swift analysis algorithms |
| [CompensatedTransient](CompensatedTransient/DESIGN.md) | child | Proposed compensated numerical state and bounded original equations | S4D design gate | Cross-owner D1 freeze precedes implementation |
| [PreparedExecution](PreparedExecution/DESIGN.md) | child, planned | Ordered same-owner capabilities and sealed-frame composition | Measured hot-path redesign | Not implemented or performance-qualified |
| [DCFailureDiagnostics](DCFailureDiagnostics/DESIGN.md) | child | Opt-in terminal state capture | Same numerical/frame/resource owners | No changed numerical acceptance |
| [SparseExecution](SparseExecution/DESIGN.md) | child | Cumulative solver work/storage and invocation lifetime | Controlled LU composition | Cache hits and restart still consume work |
## Architecture

```mermaid
flowchart LR
    Input[Typed inputs] --> Owner[CoreSpiceAnalysis]
    Owner --> Output[Validated outputs or typed failure]
```

## Contracts and Invariants

### Bound selected-origin identity

PreparedCircuit rejects a bound model whose declarationID differs from the plan's
selected model, even if model names/types match. This closes the concrete same-name
wrong-source substitution counterexample; permitted parameter perturbations still
retain their original model identity. Origin consistency proves binding composition,
not actual analysis execution or qualification.


Bound-device stamps and accepted history commits may throw; all actual callers propagate errors. Newton residual re-stamps obey the same throwing contract. Numerical convergence retries handle AnalysisError only, preserving device failures. Noise admission is checked before execution for devices with an explicit unsupported noise contract.

### MOS perturbation authority

IR dictionary perturbation cannot change an immutable MOS resolution or reuse its
prepared receipt. Without an injected SourceResolvingCircuitDeviceBinding,
sensitivity and Monte Carlo refuse any circuit containing a MOS stage with
AnalysisError.requiresFreshMOSResolution before solving or sampling. The source
binding owns a new evaluation session and fresh complete executable owners per
perturbation/sample. The solver and finite-difference algorithms are unchanged.
Focused tests retain refusal for ordinary whole-circuit rebinding even when the
requested perturbation names a non-MOS device.

## State, Ownership, and Lifecycle

A transient run begins sessions once after its initial solution; a scope defer ends every acquired session on success, throw, cancellation, or partial acquisition failure. Mutable device-session admission belongs to the concrete bound owner; rejected concurrent acquisition cannot reset accepted state. Trial stamps never commit history. Accepted steps re-evaluate and commit the accepted candidate through the device lifecycle contract.

## Failure, Concurrency, and Constraints

PreparedCircuit validates physical and auxiliary identities. Sessions remain common Mutex-protected contracts across target compilation; native host CPU is the verified runtime scope. WASM/Embedded and Metal are not qualified by CPU evidence.

## Verification and Change Impact

Analysis and transient lifecycle tests cover repeated run reset, rejected trial history, concurrent admission, cancellation and failure release. The OSDI Native/CLI suites separately exercise the actual four official-model families; classic L1/L2/L3 and affected analysis regressions retain their own numerical scope. Retired native-BSIM integration tests are not current evidence.

## Measured Execution Redesign

Status (2026-10-24): E1-E4 are implemented against the selected contracts and
cumulative runtime verification is in progress. Product and release qualification
require the E5 evidence below. The responsibility
split is below; child documents are the contract authorities, not duplicated
implementation specifications here.

| Boundary | Authority | Analysis guarantee after composition |
|---|---|---|
| Coordinate representation | [NumericalState](../CoreSpiceDevices/NumericalState/DESIGN.md#validated-history-reference-design) | Only sealed frames bypass repeated whole-history scans |
| Device dispatch/session tables | [PreparedExecution](PreparedExecution/DESIGN.md) | Same bound owners, invocation order and trial/accepted lifetime |
| Pivot/fill and factors | [SparseFactorization](../CoreSpiceCompile/SparseFactorization/DESIGN.md#checked-lu-reuse-design) | Only checked factor generations reach solve |
| Work/storage/control lifetime | [SparseExecution](SparseExecution/DESIGN.md#reuse-composition) | One cumulative invocation owner through preparation, nested solves and cleanup |
| Physical and continuous validity | Existing convergence/validation and OSDI range owners | No representation/cache result replaces an equation or proof check |

### Confirmed observations and their scope

The current-source component assessment binds source commit
`fd145c149204ff8d11a6fcd28d2df88a4a6699af`, Swift 6.4.0 and Native arm64 macOS.
Its 90-file diagnostic freeze was unchanged after execution. Local retained
receipts are [DA2](../../.verification/design-factors-20261024-r1/assessment.json)
and [DA1](../../.verification/design-direction-20261024-r1/assessment.json).
These local qualification artifacts are not new public distribution assets.

| Observed behavior | Design consequence | Limit of the evidence |
|---|---|---|
| Fourfold vector length and history-read count produced 15.85 times validation time | Validate each immutable frame once; preserve local identity checks | Test-only once-validated reference is not product acceleration |
| Snapshot initially shares Array backing; later mutation preserves old high/low values | Retain COW ownership before considering unsafe storage | No measured zero-allocation claim |
| One retained-binary transient sample attributed 29.23% of active-worker stacks to casts and 12.92% to snapshots | Prepare ordered capability witnesses and carry sealed references | One eight-second sample of the 2026-10-19 executable, not full-run percentages |
| Same CSR can change pivot; same pivot can change fill | Separate structural, guarded-plan and exact-factor authority | Manufactured G+alpha*C matrices do not measure nonlinear hit rates |
| Current ordering gave 22,558 factor entries versus 483,769 without ordering | Preserve ordering baseline and measure amortized total work | Does not demonstrate a new AMD implementation |
| API run took 52.77 seconds, including 8.82 export and 4.49 reload seconds | Include persistence in performance acceptance | One retained-binary run, not an A/B improvement |

Read concrete production `SolutionState.checkedPreviousSnapshot`,
`PhysicalResidualState.previous`, `PreparedCircuit.validate`, the actual
TransientAnalysis loops and `SparseLUFactorization.factorize` alongside these
observations. Device struct copies can share a Mutex history owner. The design
must preserve that owner instead of manufacturing independently initialized
capability wrappers. Current CSV export already writes row by row; this design
does not assume whole-file materialization or prescribe an unrelated exporter
rewrite.

### Required accuracy and proof boundaries

No sprint changes source waveforms, initial conditions, accepted time endpoints,
integration formula/order, tolerances, compensated low components, physical
residual/enclosure gates, compiler/model identity, PVT domain or proof scope.
Preserve original FMA-based CSR residuals and iterative refinement. Compare
accepted/rejected steps, Newton/recovery behavior and all saved coordinates,
not only a final voltage or successful exit.

| Guarantee | Owner and required evidence | State after this design work |
|---|---|---|
| Finite point accuracy | NumericalState, Compile, EquationConvergence and physical validators; independent references and original-equation checks | Existing scoped evidence retained; new implementation needs regression |
| All admissible phases and histories | [OSDI range composition](../CoreSpiceOSDI/RangeExecution/DESIGN.md), actual circuit-flow proof owners | Full initial-set inclusion, actual roots, continuation and complete allowed histories remain mandatory and unclosed |
| All required corners | Exact source/model/setup/PVT-bound circuit proof composition | Each requested corner must be covered; finite corner samples cannot establish a continuous PVT domain |
| Proof replay/persistence | Existing independent source/checker stages and Native evidence binding | Original complete three-stage replay remains required; bounded fixtures cannot replace it |

The history in a `ValidatedSolutionFrame` is a retained numerical trajectory
sample. It is not the quantified set of all physical histories. LU-plan validation
is point-algorithm validation; an interval/root checker must independently check
any proposed inverse or preconditioner against its original equations/domain.
An execution optimization cannot narrow phase, history, branch or corner coverage,
drop a failing proof leaf, loosen precision, or certify an unproved result.
Cache/plan status is process-local, not a serializable proof token. Decoded data
must re-enter the applicable validators with exact source and condition bindings.

### Implementation sequence and completion evidence

These are the user-authorized implementation sprints. Completion requires the
listed behavioral and integration evidence; declaration presence is insufficient. Fix each sprint's source before one combined review and focused
verification. Subsequent integration tests belong to the final composition.

| Sprint | One responsibility and scope | Prerequisites | Completion evidence |
|---|---|---|---|
| E1 | Sealed layout/frame and all affected history wrappers, including Native/OSDI reconstruction | Current baseline and validated-history contract | Compile proposed Span/ownership boundary on fixed targets; malformed input, paired histories, COW/lifetime/refusal and O(N*F+R) operation counts |
| E2 | Prepared device capability tables and existing session flow | E1 frame contract | Same call order and owners, partial acquisition/commit failure, concurrent session refusal, actual native/OSDI residuals; discovery proportional to preparation only |
| E3 | Exact-value factor reuse and one root solver-control epoch | Existing solver contracts; independent of E1/E2 | Real/complex exact misses/hits, original residuals, nested DC handoff, capacity/cancel/copy/release; unchanged dynamic mode |
| E4 | Guarded reach/pivot/fill reuse with full dynamic restart | E3 control/cache lifetime | Pivot/fill counterexamples, per-column guard tests, fault injection, identical dynamic arithmetic, actual nonlinear hit/restart costs |
| E5 | One fixed-candidate API/CLI qualification and proof replay | E1–E4; existing independent proof prerequisites | Complete artifacts/reload/re-execution, independent accuracy, resource/performance evidence and full required proof checks |

E1/E2 and E3/E4 may be implemented in parallel only with separate file ownership:
the state/device lane owns PreparedExecution and transient state composition;
the LU lane owns Compile and SparseExecution. `TransientAnalysis` and
`NewtonRaphsonSolver` are shared integration owners and are edited serially.
Any lower-level contract change reopens its dependent composition tests; a new
reviewer or repeated unchanged test does not substitute for new evidence.

### Fixed-candidate measurement and release gate

Freeze repository/dependency revisions, exact model/compiler/image identities,
toolchain/target, source decks, PEX data, PVT, tolerances, output formats and
resource policies. Compare baseline and candidate with the same audit settings,
threading, input supply and persistence conditions. Include fresh-process startup
and warm execution; record unrelated load. Determine repetition count from pilot
variance, then fix it before comparison. Report spread as well as median and
distinguish diagnostic sampling from measured phase time.

Required measurements are preparation, model/stamp, validation, factor/guard/
restart, solve/refinement, export, full reload and total wall time; accepted/
rejected steps and iterations; actual allocator/copy instrumentation where a
zero-copy claim is made; managed peak versus process RSS; cancellation response
and final-owner release. Instrumentation overhead is measured under the same
configuration. No stack percentage is multiplied into a promised speedup.

Use actual large PEX and all four required BSIM families with nonlinear matrix
changes, alongside small independent numerical oracles. Disconnected replication
is labeled as such, not presented as a separately extracted large chip. Exercise
API and an actual CLI executable from source through complete save, cold reload
and rerun. Verify all required values, paired state where persisted, identities,
time axis, structured failure and original proof bindings. Preserve each format's
existing documented rounding contract; formatted CSV is not a lossless internal
checkpoint. Test bounded capacity/work refusal, mid-operation cancellation,
interrupted save without partial publication, retry and final resource release.

Adopt a new default only when the fixed required workload set demonstrates lower
whole-run time with no accuracy/behavior regression or unexplained resource
increase, and cache-miss workloads remain bounded. If guards or retention cost
erase the benefit, keep the existing default and report the result. Numerical
proof completion remains an independent release requirement: successful E1–E4
or faster finite traces cannot close the open all-phase/history/corner obligations.
The standalone release gate still requires those proofs and one reproducible
public dependency/source candidate; it does not add placement/routing or STA
implementation to CoreSpice's responsibility.

## Execution backend impact

| Production path | Actual implementation | Changed stamp contract | Evidence owner |
|---|---|---|---|
| CLI electrical analyses | Explicit SparseLUSolver; AC uses ComplexSparseLUSolver | Yes, fallible MNA stamping | OSDI Native/CLI and affected analysis suites |
| Optoelectrical DAG | OpticalNetworkEvaluator uses CPU emitter/receiver/propagate protocols | Electrical fallback stamps are throwing; optical requirements remain nonthrowing | Affected analysis/optical regressions |
| Metal photonic mesh | PhotonicExecutor.execute takes PhotonicMesh512 and PhotonicComputeBackend; dispatches MZI layers | No BoundDevice, MNA or Newton solver path | Existing Metal execution owner, unchanged by this sprint |

MetalBackend is a ComputeBackend/PhotonicComputeBackend, not a LinearSolver. The
electrical analysis path does not delegate MNA solving to the photonic backend.
CPU evidence does not qualify GPU execution; no GPU compact-model capability is advertised.


### Noise ownership and checked failure

NoiseAnalysis consumes fallible NoisyDevice current PSDs after the actual DC
operating point. It validates positive finite frequency and finite nonnegative
PSDs and known nodes before a transfer solve. Coincident source nodes inject
+1 and -1 additively and cancel. A source name/node identity list is fixed by
the first frequency; subsequent identity changes fail rather than misattribute
contributions. OSDI noise sources map through the exact prepared internal-node
topology; retired native-BSIM source catalogs are not used.

CoreSpice integrates sampled output PSD by its existing trapezoidal rule over
exactly [firstFrequency,lastFrequency]. A single frequency has zero bandwidth
and zero integrated RMS; it does not imply an unsampled 0..f band. A validated
NoiseResult is constructed before emitting completed. Device errors and invalid
spectra emit failed and propagate unchanged. The independent oracle supplies
sampled PSDs; its SPICE log-interpolated integral is not the CoreSpice integral.
No new retained state is introduced. Per-device output is bounded by existing
prepared circuit and sampled sweep, and kernel work remains fixed-size.

## Bounded Transient Run Ownership

A transient run owns one Mutex-protected execution budget from initial admission
through DC initialization, DC GMIN/source recovery, transient Newton/GMIN solves,
accepted state publication and terminal events. Solver attempts and Newton
iterations are admitted before their allocations/stamps. Output admission counts
the time scalar and all MNA scalars, including t=0, before reserve/save/publication.
Count/product overflow, budget exhaustion, invalid timestep constraints, nonfinite
LTE and nonprogressing time are typed failures, never nonconvergence retries or
completed partial trajectories. Cancellation remains a cancelled terminal event.
Callbacks and event I/O execute outside the counter lock.

Caller policy specifies accepted steps, solve attempts, Newton iterations, saved
scalars, matrix dimension, breakpoint count and weighted work units. A missing policy fails before execution; callers explicitly supply resource
ceilings. Machine integer capacity is not treated as a practical resource budget. Decoded limits are
validated by the same run admission as constructed values. Statistics include DC
and recovery work and retain the exact accepted time axis. Weighted work is an
operation-count surrogate; sparse stamping and actual controlled factorization/substitution
work are separate. It is not measured FLOPS or a wall-time guarantee.

Sparse numerical storage and work admission are owned by the linked sparse
execution component and actual factor capacities; no matrix-square or cubic
estimate substitutes for that path. Custom bounded solvers must accept its control.
No Metal MNA execution is introduced.
Breakpoint scheduling never enlarges the proposed step and uses representable
relative lookahead rather than a fixed absolute time tolerance. If a breakpoint
is between one and two proposed steps away, the final approach is split into two
steps to avoid a rounding-sized history interval while retaining the exact point.

```mermaid
flowchart TD
  Request[Transient config and caller limits] --> Budget[One run execution budget]
  Budget --> DC[DC and recovery Newton solves]
  DC --> Transient[Transient and GMIN Newton solves]
  Budget --> Transient
  Transient --> Accept[Budget admitted accepted state]
  Accept --> Output[Exact time axis and statistics]
  Budget --> Fail[Typed failure or cancellation]
```

Synchronization review: Native/WASM/Embedded all use the same `Mutex<State>`
storage, read/statistics and mutation admission entry points; the budget owns no
shutdown resource. Runtime evidence is native host CPU only. WASM/Embedded are
unverified; native evidence does not qualify those targets or Metal.

| Target | Storage and isolation | Read / mutation entry points | Owner release | Runtime evidence |
|---|---|---|---|---|
| Native | `Mutex<State>` | `statistics` / admission methods | Run exit releases budget | CPU tested |
| WASM | Same shared source | Same shared source | Same run owner | Unverified |
| Embedded | Same shared source | Same shared source | Same run owner | Unverified |

## Compact-Model Analysis Boundary

Official compact models participate through the prepared OSDI adapter and existing
throwing BoundDevice/session protocols. Model source equations and native storage
remain with swift-osdi; Analysis owns original circuit equations, accepted/rejected
history, integration, complex solves and noise transfer. Removed in-tree BSIM
kernels grant no execution or enclosure capability.

## Correlated Output-Referred Noise

[Output-referred device noise](../CoreSpiceDevices/OutputReferredNoise/DESIGN.md)
is accumulated separately from independent current sources. After actual OP and
original complex AC factorization at each frequency, the analysis solves one unit
injection per unique requested node and forms output-minus-reference transfer.
Ground gain is zero; requested private nodes must be compiled in the variable map.
Factorization and solve buffers are reused; no callback runs under a device lock.

Device-returned channels must remain finite, nonnegative and stable by name.
Validation precedes completed; failure/cancellation propagates and does not emit
a successful waveform. Cancellation is checked during added node solves and
before completion. Public integration remains trapezoidal on output V²/Hz,
with zero bandwidth for one frequency; independent oracle spectra are integrated
with that same documented method, not original ngspice Nintegrate.

### Prepared native DC budget composition

[NativeExecution](../CoreSpice/NativeExecution/DESIGN.md) uses the package-scoped
`TransientExecutionBudget` owner with DCAnalysis. This shares pre-operation
solve/Newton/work/saved-scalar admission across the complete `.op` or `.dc` schedule,
including convergence recovery. The underlying numerical algorithm and public
ordinary DC API are unchanged. The owner retains its common `Mutex<State>` storage;
package visibility does not expose direct mutable counter access.
Native physical residual gates use the package-scoped `chargeWork` admission on
that same budget before their extra source evaluations and vector passes; they
cannot create a second work allowance or mutate the shared limits/counters.

## Native Concrete Operation Budget Transport

Concrete native composition injects one package execution budget into AC, noise,
TF, PZ, sensitivity and AC sensitivity. Embedded DC, its recovery solves and every
sensitivity perturbation retain that same owner. Linear phases admit solve attempts
and stamping/vector work before numeric operations. Controlled sparse factorization
and substitutions charge their own actual work; dense eigen/pencil algorithms
retain separate explicit dense work admission. Saved real/complex
scalars and derivative outputs are admitted before append/reserve. These checks
preserve numerical algorithms and propagate exhaustion without convergence retry.
Raw lower analysis entry points retain their existing optional budget contract.

Fourier shares the injected owner with its transient analysis, then admits actual
completed-sample harmonic work and saved coefficients before column extraction and
integration. The transient result's statistics describe transient work; the native
run's statistics describe the complete operation. Harmonic arrays reserve their
checked component count once.

All concrete native result headers implement the package-only
`AnalysisResultStorageRetaining` contract. Each header privately retains an opaque
Sendable storage owner attached by native composition. Copying the complete result
retains that owner even after its native run/facts are released; the final result
copy releases the reservation. TF/sensitivity/Fourier typed nested results share
that owner, and DC sweep point results retain it before invoking callbacks.
Numerical fields remain immutable and Analysis does not depend on the source
accounting implementation. Extracting individual Array/Dictionary values, creating
new result headers with public initializers or materializing derived waveforms is
a caller-owned value boundary; those values do not inherit an invocation lease.
Common Mutex storage and admission entry points are identical across target source;
this change qualifies native CPU behavior only.

## Native Result Storage Admission Boundary

Package-only `AnalysisResultStorageAccounting` supplies pre-allocation capacity
admission and scoped postprocessing scratch. Native composition injects the
execution-owned implementation defined in [Native execution](../CoreSpice/NativeExecution/DESIGN.md#incremental-result-capacity-ownership).
Analysis owns buffer growth and reports required capacity before allocation; it
does not interpret native byte policy or source accounting. Transient native
storage starts at one point and grows geometrically before either accepted-step
branch mutates device state or publishes a point. Direct lower Analysis calls
retain their existing estimated-capacity behavior. Fourier transports the same
owner into transient execution, and requests scratch for the completed trace
before allocating final-period pairs. Numerical algorithms, scalar/work counters,
cancellation and terminal event behavior are unchanged.

The injected owner is retained by completed transient/nested result headers.
Capacity refusal propagates as failure, not a numerical retry or partial result.
Tests in CoreSpiceNativeExecutionTests verify admission ordering and lifetime; the
full CoreSpiceAnalysisTests target verifies unchanged numerical behavior.

Result-storage retention exposes its optional opaque owner within the package.
[Waveform conversion](../CoreSpiceWaveform/DESIGN.md) transports that lease without
retaining discarded numerical payload arrays or changing admission policy.

## D2 Source Evaluation Guard

StandardCircuitDeviceBinding checks plan.ir evaluationEnvironment against its
OperatingConditions before binding any instances. Monte Carlo/sensitivity retain
the plan and guard through this same binding entry. Source-free typed plans remain
bindable under explicitly supplied conditions.

## 07C Checked Diode Sensitivity Binding

CircuitParameterPerturbation enumerates supplied active diode coefficients and
instance assignments using the [typed diode owner](../CoreSpiceDevices/Diode/DESIGN.md#07c-checked-numeric-perturbations).
Role-qualified parameter names and checked resolved replacements preserve the
original source basis; flat overlays cannot alter a prepared receipt. Existing
StandardCircuitDeviceBinding receives explicit diode limits/capabilities/control,
validates basis and topology against the plan, prepares fresh checked owners and
consumes them. Native wrappers own extra scratch/work admission. Direct callers
must inject the same explicit policy; missing policy fails. Existing raw legacy
fixtures remain test-owned and do not become a production bypass. Current MOS
fresh-source and case sensitivity receipt limitations remain explicit.

## Checked Variable-Step LTE and Startup

Analysis owns local-error estimation, smooth accepted-sample history and step
acceptance. Devices retain their existing trial/accepted-history authority;
numerical tolerances, whole-run quotas and source RC models are unchanged.
The numerical basis is [NIST DLMF 3.5.1](https://dlmf.nist.gov/3.5.E1) and
[divided differences](https://dlmf.nist.gov/3.3#iii). Local estimates are not
rigorous global-error bounds or physical qualification.

```text
Accepted electrical/device/optical state
 -> insufficient smooth history: independent BE quarter, half and full trials
 -> otherwise preferred method candidate plus accepted samples
 -> checked normalized LTE / cumulative execution budget
 -> reject without accepted commit OR commit full candidate once
 -> rotate accepted vectors/actual intervals; breakpoint resets smooth history
```

Trapezoidal uses candidate plus three accepted vectors with their three actual
positive finite intervals. Its raw estimate is `abs(h*h*h*d3/2)`, where `d3` is
the third divided difference on those nonuniform time nodes. Backward Euler
retains `abs(h*h*d2)` from candidate plus two accepted vectors. Both normalize
voltage error by the existing `reltol*abs(current)+vntol`. Existing auxiliary
branch-current exclusion remains unchanged; `abstol` does not participate in
that voltage-only estimator. Missing history, mismatched dimensions and invalid
intervals/tolerances throw typed estimator errors rather than returning zero.
The corresponding next-step exponents remain 1/3 for TRAP and 1/2 for BE.

For ordinary smooth history, express every interval in the same binary
time unit before forming slopes, divided differences or powers. If the
new interval is h, choose the unit 2^floor(log2(h)) from its binary
exponent, without computing a reciprocal. The resulting h is in [1,2).
Dividing the intervals by that unit multiplies the order-j divided
difference by its j-th power. This cancels the change in the corresponding
h^j factor for j=2 and j=3. Positive finite adjacent intervals can be
normalized exactly on the advancing solver clock with bounded step growth.
An unrepresentable normalized history or interval sum in a standalone
estimator call must not turn a nonconstant signal into a false zero.
An excluded row contributes nothing. Finite constant signals have zero
defect independently of spacing. Preserve explicit nonfinite rejection.

The normalization uses at most three scalars per invocation and fixed
work outside the variable loop. It adds no vector, state transition,
session, change of ownership or new integration method. Startup trials,
compensated enclosures and step selection use their existing contracts.

After a step passes LTE, its next adaptive proposal is clamped to
`[minTimeStep, maxTimeStep]`. The safety factor may suggest a smaller step even
when the accepted minimum step meets tolerance; this is not a failed trial.
Analysis owns this minimum and applies stop/max/device constraints before
breakpoint scheduling. The scheduler's only shortening that does not land on a
breakpoint is its optional half-distance approach when the breakpoint is farther
away than the proposal. If that approach falls below the minimum, Analysis keeps
the already constrained proposal: it cannot cross the farther breakpoint or
exceed a stop/max/device bound. A proposal already below the minimum gains no
such exception. Exact stop-time/breakpoint intervals may still be shorter.
A rejected trial at the minimum still fails with `timestepTooSmall`; clamping a
future proposal never accepts a failed trial.

Before taking a full proposal that would leave a positive terminal remainder
below `minTimeStep`, Analysis uses the same half-distance approach as breakpoint
scheduling. It does so only when both halves fit the already constrained proposal
and remain at least the minimum. This preserves the full interval and exact final
time without increasing a max/device bound or snapping the accepted clock. A
genuinely shorter terminal interval retains its existing solve/refusal contract.
The next endpoint is the earlier of the stop and the first source
breakpoint after the accepted time. The breakpoint cursor is advanced
only for the accepted time. Keep this boundary fixed across retries.
If the step equals its rounded distance from the accepted time, use
the boundary itself as the full trial time. Adding a rounded distance
can miss in either direction. A shorter trial uses its own sum. Check
the actual trial time for advancement and use it in both full solves,
device validation and publication. Keep the ordinary step and form
the compensated interval from its two endpoints as before. No accepted
clock is adjusted after solving. This is scalar arithmetic with no
new history, allocation or additional solve.

For a [zero-duration pulse edge](../CoreSpiceDevices/Devices/DESIGN.md#discontinuous-pulse-integration),
the device schedule includes the last representable instant before the
jump. Accepting it restarts history. No representable quarter or half
step exists between it and the edge, so the checked embedded BE/TR
comparison applies. The controller retains the same error coordinates,
retry and original-equation gates. Inability to advance or to satisfy a
gate still fails the run. Extra accepted points consume the ordinary
storage and work budgets. Adjacent samples bound interpolation on the
binary64 axis only, with no continuous-time enclosure claim.

The endpoint clock-grid regression uses 100 successive 100 ps proposals to detect
an avoidable rounding-sized terminal interval.

A Newton rejection above `minTimeStep` clamps its shrunken retry to that minimum,
so a shrink factor cannot skip the last admissible candidate. A failure at the
minimum, or at an admitted shorter exact endpoint, retains the existing failure,
rejection accounting and event path. Each failed attempt still consumes its
Newton/work quota and one rejection; a clamped retry is a fresh uncommitted
half/full trial from the same accepted state. Retry-count exhaustion and
cancellation remain independent limits. `newtonRejectionTriesMinimumBeforeFailing`
uses a test-only device convergence gate to isolate this retry contract from RC
physics, with minimum-success, minimum-failure and short-endpoint-failure cases.

The startup regressions `acceptedProposalRespectsMinimumTimeStep` and
`breakpointApproachRespectsMinimumTimeStep` check analytic RC steps, a short final
interval, and a nearby breakpoint with an unsafe half-distance approach. The
bounded regression `rejectedMinimumStepCannotLoopOrComplete` verifies the
unchanged rejection boundary.

The breaking public `preferredMethod` name replaces `initialMethod`; its default
is trapezoidal. Startup and post-breakpoint bootstrap always use checked BE until
three smooth accepted samples exist, then use the requested preferred method.
An explicit preferred BE stays BE after bootstrap. Each bootstrap computes BE at
h/4, h/2 and h independently from the same accepted electrical/device history and
accepted optical snapshot, using `(4/3)*abs(full-3*half+2*quarter)` as the leading BE
local error. Ordinary binary64 evaluation uses the equivalent signed defect
`(full - half) + 2*(quarter - half)` to remove the common voltage before
weighting. A fused multiply-add avoids overflow in the doubled difference
when the final sum is representable. This uses two differences and one
fused operation per included coordinate with no extra vector storage.
Nonfinite normalized defects still fail. Compensated enclosures and
same-endpoint embedded estimates keep their own arithmetic.
`bootstrapRemovesTheCommonVoltageBeforeWeighting` checks constant, affine
and one-increment cases. `constantVoltageCanStartAtTheMinimumStep` checks
the solver path alongside `rejectedMinimumStepCannotLoopOrComplete`.

Only the full candidate can be accepted/committed/saved. Quarter and half trials
are never committed and are not output samples. All trials' Newton/GMIN work,
retry work, estimator scans and cancellation use the same run budget/control.

During bootstrap the unavailable oldest accepted-vector slot is reusable half
trial scratch; trial stamps read only the current and previous accepted vectors.
The existing accepted-buffer rotation restores the older accepted sample before
smooth history becomes usable. One additional admitted dimension-sized quarter-trial vector is allocated once per run. Valid accepted intervals rotate only on acceptance. Explicit waveform
breakpoints reset smooth history and interval availability, preventing a divided
difference across a derivative discontinuity. Optical trial iteration begins
from the same accepted value snapshot for every half/full/retry; accepted optical
state changes only when the full candidate is accepted.

[Independent polynomial references](../../Tests/CoreSpiceAnalysisTests/LTEPolynomialReferenceTests.swift)
verify quadratic zero, cubic third-order scaling, nonuniform intervals and existing
normalization/exclusion. Estimator, bounded transient, configuration and accuracy
tests and [startup lifecycle regressions](../../Tests/CoreSpiceAnalysisTests/TransientStartupContractTests.swift) verify missing-history rejection, checked startup, breakpoint behavior,
trial versus commit counts, real accepted-bias commits, quotas and cancellation.
Existing integration-order tests remain numerical regressions, not LTE proofs.
Physical clock callers adopt the renamed method explicitly and revalidate actual
CTS separately; this correction alone does not prove its transient horizon or
resource-profile sufficiency.

Adaptive RC threshold regressions enforce their existing absolute waveform and
crossing-time accuracy bounds. Halving only a maximum step does not create nested
meshes because local error and breakpoint bootstrap select actual steps, so it
cannot guarantee pointwise monotonic crossing error. Controlled integration-order
ratios remain owned by `TransientAccuracyTests.convergenceOrder`, independently
of the polynomial estimator and adaptive threshold checks.

## Bounded Linear Refinement

Newton owns improvement of each raw linear solution against its original stamped
matrix/RHS before device limiting and damping. The existing LinearSolver contract
admits repeated RHS solves with one stored factorization. Corrections solve
`A*delta = b-A*x`; a candidate is retained only when the maximum normalized
accurate residual strictly improves. Tolerances remain
`(branch ? vntol : abstol) + reltol*abs(rhs)` (or the explicit equation policy).
A normalized residual at or below1 does not by itself stop refinement: an
ill-conditioned linear system may still admit a material forward correction.
Stop at an actually all-zero computed residual, unchanged candidate bits,
no strict quality improvement, cancellation, a caller budget failure, or
`config.maxIterations` corrections. The all-zero test is performed on the computed
signed residual values during the existing quality scan; normalized quality0 can
underflow and is not used as a zero test. Computed zero is not an exact mathematical
residual certificate. No additional public policy or concrete-solver dependency is added.
The existing nonlinear iteration and post-limiting physical gate remain in force.
The physical gate and terminal failure residual use the same
[accurate residual kernel](../CoreSpiceCompile/DESIGN.md#accurate-newton-residual-kernel).

```text
stamp -> factorize once -> raw solve -> accurate original-system residual
 -> bounded reused-factor correction -> retain only improved raw candidate
 -> existing limiting/damping/update/device checks -> accurate restamped gate
 -> accept OR original Newton failure/retry path
```

Refinement reuses the exclusively mutable `vdspTemp` for correction/candidate and
`residualProduct` for signed residual, before their ordinary iteration roles.
They are not retained by the helper. A candidate swap occurs only after checking
improvement; no new dimension-sized working vector is requested. This is an
ownership/allocation design, not a measured zero-copy or performance claim.

Each correction charges one additional solveAttempts and vector overhead before
dispatch. The controlled sparse solver charges traversal of its actual stored
factors separately. It does not charge a factorization or increment newtonIterations. Each accurate residual and
quality scan charges `40*nnz + 48*n` weighted work before calculation. The one
additional per-row zero comparison/Boolean update is within this existing row
scan envelope; no extra vector traversal, allocation or residual evaluation is
introduced. These are operation-count envelopes for the implemented loops, not measured FLOPs.
Checked arithmetic, original solve/work limits, cancellation between passes and
original failure propagation remain mandatory. Native results expose these actual
charges through their existing statistics; caller remaining allowances subtract
those statistics without a new policy or schema. Physical budgets stay unchanged.

Generic Newton precision rules affect OP, DC and transient preparation identity;
all effective configurations bind a new global numerical-rule marker. Source
identity, tolerances, public result fields, accepted device state and GMIN order
remain unchanged. Anonymous retained D455/D847 systems plus independent rounded
reference solutions define the strict-gate regression. They establish numerical
solve/gate behavior, not new TRAP assembly or full physical horizon success.

## Explicit DC Equation Convergence

[EquationConvergence](EquationConvergence/DESIGN.md) defines the optional per-global-row policy consumed by the existing Newton/SparseLU path. The same immutable policy reaches direct and recovery solves. The optional Sendable physical validator runs before accepted-state commits and completed publication, propagating its original failure. OSDI native composition requires the validator and owns direct residual assembly; Analysis has no OSDI dependency. A nil policy and validator preserve existing electrical profiles.

## S4 Transient Numerical and Lifecycle Contract

UIC preserves the explicit t=0 sample and starts smooth-history count at zero. Bootstrap solves independently from accepted history at h/4, h/2 and h. Its normalized defect is `(4/3)*abs(full-3*half+2*quarter)`: constants and linear terms cancel while the quadratic term matches the existing BE leading error. The extra fixed dimension scratch is admitted before allocation. Accepted history rotates only after LTE, fresh candidate bounds and direct physical validation pass. A bound below the candidate interval rejects it and consumes the existing rejection/retry budget. Accepted-state limits are reread before each step.

Explicit equation policy reaches initial DC, every ordinary Newton and every GMIN recovery solve. Variable-unit tolerances normalize LTE; thermal rows receive K/W tolerances and no electrical GMIN. Nil policy preserves legacy branch-current exclusion and voltage tolerance. Actual nested OP and accepted integration records are retained under existing caller scalar/byte/count ceilings. The initialization phase is passed through the device session requirement.

```text
OP or UIC -> explicit begin -> independent trial(s) -> LTE / candidate bound / physical validator
 -> reject without commit OR commit once -> retain actual integration record
 -> result validation -> end sessions -> completion finalizer -> completed
```

Failure, cancellation and partial session admission release all acquired sessions through the same defer. Finalizer failure emits failed, never completed. The completion barrier and acceptance types are defined by the linked child contracts.

## S4 Frequency and Residual Noise Execution

[FrequencyNoise](FrequencyNoise/DESIGN.md) owns the source transfer/input-quantity boundary.

AC and noise forward optional node guesses, explicit equation policy and pure OP physical validation into their actual nested DC solve. Results retain the actual OP. Explicit row policy restricts gmin to electrical potential rows; noise voltage outputs reject thermal rows while coupled thermal/flow equations remain in the matrix. Optional caller finalization runs after result validation and before outer completed; nested OP does not finalize the operation.

[ResidualNoise](../CoreSpiceDevices/ResidualNoise/DESIGN.md) supplies immutable canonical source metadata and a synchronously borrowed PSD span. Analysis validates source index uniqueness, endpoint units and exact density shape, and accumulates independent `|H|² S` using the existing complex LU. Ground and collapse use additive cancellation. A separate noise matrix hook selects actual noise context; pure AC remains pure. Legacy independent and correlated sources follow one accounting path each. Result storage admission precedes retained spectrum growth and uses the existing native accounting owner; saved-scalar/work admission remains independent.

NoiseResult retains input quantity (voltage or current), actual OP and stable per-source output PSD. Input voltage-source injection uses explicit owned branch identity, preserving the legacy inferred path only when ownership is absent. Voltage output is the supported measurement; thermal outputs fail explicitly under the supplied row policy. Existing trapezoidal integration and single-frequency zero bandwidth remain unchanged. Tests in CoreSpiceAnalysisTests own actual A/V/W transfer, mode, failure, finalization and input-unit behavior; Native/CLI own resource/lifetime and artifact projection.

### Representable full interval with unrepresentable bootstrap subdivisions

When a positive full interval advances absolute time but its quarter/half trial times cannot form distinct positive times before the full endpoint, Analysis uses an explicit embedded BE/TR pair at that same full endpoint only after at least one accepted step has committed valid integration history. An initial UIC interval without such history retains the typed subdivision-advance failure. TR is solved first into the existing quarter scratch; BE is solved last and remains the only accepted candidate. Both start from identical accepted electrical, optical and device history. The normalized `abs(BE-TR)` difference estimates the leading BE local error for valid accepted integration history. It cancels common algebraic jumps without constructing fictitious intermediate absolute times. This is an alternative estimator, not a global-error bound. Devices remain responsible for valid accepted charge/current history for TR; missing history and any stamp/solve/validation failure retain their original typed failure.

Full-time TR and BE work consume the existing cumulative Newton/work quotas. The full interval still passes ordinary advancement, endpoint, model-bound and physical gates. The exact endpoint and actual BE interval are retained. No sample is discarded and no tolerance is changed. Adjacent-Double endpoint RC tests include grounded and non-ground UIC initialization and retained integration records.

### Caller-owned transient error-control variable selection

`TransientAnalysis.errorControlVariables` is an optional set of canonical `MNAVariable` identities. Nil preserves the existing LTE selection. An explicit set selects only those coordinates for bootstrap, smooth-history and embedded BE/TR error estimates; an empty set selects none. Every selected identity must exist in the compiled variable map, so ground and unknown variables fail with a typed admission error before DC, session acquisition or stamping. The caller owns proof that its selection covers all required integration error dependencies. No sampled derivative or variable name is used to infer eligibility.

Selection affects only a heuristic indicator of local state integration error. It is not a certified temporal error bound for every reported coordinate, a global time-error bound, or an interval/all-history guarantee. All compiled rows and variables remain in Newton iteration, GMIN policy, device convergence, original physical validation, accepted state commits, result retention and numerical audit. Native composition owns proof of its selected state coordinates; the proof must retain inductor currents, private flow variables and thermal state and may exclude only structurally independent ideal-voltage-source multiplier currents. Explicit time/native-state charge dependence is not inferred absent from a zero bias derivative. Complete-output time accuracy is verified separately from state-LTE control and strict per-point physical equation residuals.

A focused algebraic step fixture verifies that an explicit empty selection permits a correctly solved and physically validated state jump, while default selection retains its LTE refusal. Unknown and ground selections fail before stamps, and original physical validation still rejects an invalid candidate regardless of selection.

### Derived current time accuracy counterexample

`TransientDerivedCurrentAccuracyTests` binds an actual ideal voltage source and an analytic time-dependent charge fixture `Q(t)=1e-6*t*t`, with zero charge Jacobian with respect to all circuit unknowns. The source clamps a known voltage ramp; its algebraic current is determined by the chosen numerical charge derivative. Every accepted point must pass the unchanged 1e-12 physical equation gate. State-only LTE does not imply that this derived current agrees with the continuous derivative `2e-6*t` to 1e-12.

Independent h, h/2 and h/4 runs compare every saved derived current with that analytic derivative for BE and preferred TR. The BE startup derivative history can leave a first-order alternating current error after transition to TR in this fixture; the test verifies measured convergence without asserting second-order derived-output accuracy. This explicitly separates strict discrete physical consistency from time-discretization error in algebraic outputs.

### Recovery when bootstrap subdivision cannot converge

After at least one accepted step has committed derivative history, a recoverable Newton convergence failure in the independent BE quarter or half trial selects the existing same-full-time TR/BE embedded estimator at the unchanged requested interval. This explicitly recovers an estimator subdivision, not a failed model evaluation: at a small interval, subtracting finite-precision charge values can make a quarter-step residual grid coarser than its strict equation tolerance while the full-time pair still has representable candidates.

The failed subdivision is recorded as a rejected attempt with an unchanged requested interval and an explicit estimator-recovery reason. All spent Newton/work attempts remain charged. TR runs first into the existing quarter scratch and BE runs last; neither changes accepted history until BE passes the unchanged embedded state-LTE, candidate-bound and original physical gates. No new vector or lifetime owner is allocated. The same original equations, units and tolerances apply to both methods. The indicator retains its heuristic local-state scope.

Without accepted derivative history, subdivision failure keeps the ordinary shrink/failure path. Device, original-residual, nonfinite, cancellation and capacity errors propagate. Failure of either full-time solve retains the existing bounded shrink policy; a failed pair never commits a candidate. Full BE failure alone does not trigger the alternative estimator. Focused recoverable-precision and terminal-error fixtures plus the actual CMG self-heating schedule own this path's verification.

## Complete-window Fourier integration

FourierAnalysis integrates the transient waveform's piecewise-linear interpolant
over exactly the final complete fundamental period. If the left boundary lies
between samples, interpolation supplies that boundary; the final sample supplies
the right boundary. DC is the exact linear-segment area divided by the period.
Each harmonic integrates that same interpolant times the absolute-time sine and
cosine basis analytically. A stable small-angle expression avoids cancellation
on short segments. Absolute-time phase is reduced modulo the harmonic period before
angular multiplication; a segment midpoint is formed from the reduced left phase
and half-angle, rather than from a potentially unrepresentable absolute midpoint.
This retains the existing absolute-time phase convention and
public result representation, and does not remove a fitted offset or special-case
constant signals. Insufficient transient duration remains an explicit run failure.

The run owns O(N) selected samples and O(H) coefficients; harmonic work remains
O(H*N) and uses the existing operation budget before integration. The run checks
cancellation after transient completion, during waveform extraction and harmonic
integration, and before publishing completed. A cancelled child completion observer
must produce a cancelled Fourier terminal event, never completed. No shared state,
new target capability, device physics, or transient acceptance rule is introduced.
FourierTests owns nonuniform constant, boundary interpolation, shifted affine
closed-form, large-time phase, short-segment, multitone, insufficient-period and
post-transient cancellation regressions. The
existing transient/Fourier integration and Native API/CLI consumers establish
composition after the scoped numerical changes settle.

The ordinary extraction API takes a Collection with Int indices. Sample
ordinal zero refers to the collection's startIndex. Consume each sample once
through its iterator, retaining only the previous value for interpolation.
Reject missing and surplus values before exposing the result. The paired
path keeps its two random-access columns. Both paths require a finite,
strictly increasing time axis and actual coverage of the requested window.
An invalid ordinary extraction returns no samples, which run translates
to invalidConfiguration. Paired extraction throws directly. Both paths keep
the same allocation and cancellation control. FourierWindowTests owns the
slice, coverage, shape and invalid-grid checks in the PR10 spec.

Use hypot for the ordinary sine/cosine norm as in paired integration.
Normalization uses the actual finite positive fundamental with no fixed
amplitude floor. Accumulate THD as the Euclidean norm of higher harmonic
ratios before percent conversion. This avoids squaring unscaled magnitudes
and keeps the existing coefficient pass, storage and cancellation budget.
Zero fundamental retains the legacy zero sentinel, which provides no
distortion qualification. FourierWindowTests checks scale invariance.

For a complete period the integral of a fixed reference against each
nonzero harmonic vanishes. As in the paired path, use the first sample
as that reference to avoid normalizing DC roundoff as a signal. This
requires neither a fit nor a branch based on the signal's shape. Keep
the actual basis integral for partial segments given to the public helper.
FourierWindowTests covers both domains.

Each executed FourierResult retains the immutable output-name to MNA
variable mapping checked before the transient. Distinct variables cannot
share an output name, even across voltage and current. The retained copy
shares the original mapping and capacity owner. FourierWindowTests checks
the collision before the first transient event. Waveform conversion uses
these bindings independent of presentation spelling.

## Compensated DC and simultaneous voltage limiting

DCPrecisionMode selects automatic, binary64 or compensated execution. Automatic
uses compensated coordinates only when every bound device supplies the device-owned
DC residual enclosure contract and no optical network or voltage limiter requires
a binary64-only model boundary. Explicit compensated mode refuses incompatible
circuits before solving. Binary64 preserves the ordinary device path. The mode
never promotes a rounded assembled matrix into an original physical residual.

Compensated DC reuses the paired Newton kernel and an electrical row policy built
from the caller's unchanged tolerances when no explicit policy exists. Every direct,
Gmin and source-recovery phase binds the same coordinate representation and source
scale as its stamp. Device contributions exclude artificial Gmin. A final zero-Gmin,
full-source solve and original-equation enclosure check precede accepted-state
commit and completed publication. DCResult retains normalized high/low coordinates;
ordinary scalar access remains a display projection, and checked compensated
access preserves small terminal differences. Native output/persistence must retain
the coordinate pair and its representation without reinterpreting transient-only
OSDI precision receipts. Requested unsupported precision fails explicitly.

Voltage limiting remains device-owned. For binary64 Newton, a common step along
the Newton direction is admitted only when independently applying each eligible
limiter to the same proposed vector leaves it unchanged. Sequential limiter writes
must not invalidate an earlier device's constraints. A bounded halving search
reuses existing Newton scratch/candidate buffers, accounts each probe's work and
checks cancellation. Exhaustion is a convergence failure, never acceptance of an
inadmissible candidate or suppression of device evaluation errors. First-iteration
limiter eligibility is unchanged. Compensated mode keeps its existing refusal of
binary64-only limiters. No shared mutable state or target-specific isolation is
introduced.

The DC component owns near-short original-law accuracy, source/Gmin recovery,
mode refusal and paired-result tests. Native/CLI tests own exact paired persistence
and reload. ConvergenceAidTests and limiting tests own coupled-junction admission,
nonfinite failure preservation, bounded work and cancellation. Original tolerances
and the original 1 microohm regression circuit remain unchanged.

Compensated DC consumers preserve the represented state when constructing their
linearization SolutionState. Sensitivity subtracts and divides complete paired
output voltages before publishing its existing binary64 derivative. A compensated
non-UIC transient retains an available paired DC operating point into session
initialization, initial saved state and accepted history. Ordinary transient
explicitly selects its existing binary64 operating-point profile. Tests own the
sub-ULP current sensitivity and nonzero-low OP-to-first-step counterexamples.

## Transient initialization after regularized nonconvergence

A legacy diagonal may perturb a voltage-source equation by Gmin times
its branch current. For a 0.1 V source across 1 ohm, binary64 may have no
voltage satisfying that perturbed equation at the requested tolerance.
The original source equation and current balance admit an exact pair.

| Transition in DCAnalysis | Owner and outcome |
|---|---|
| Direct, Gmin schedule, source ramp | Keep existing order and regularized success followed by zero-Gmin polish. |
| Exhausted source ramp | Only ordinary transient initialization with nil row policy and positive configured Gmin retries a Newton convergence failure. Other errors propagate. |
| Final original solve | Use the initial guess, full transient-initialization source values and zero Gmin. Keep the same solver, budget, cancellation and observation. At most one additional Newton sequence of at most maxIterations, subject to all existing global limits. |
| Publication | A successful final solve is already unregularized. Run the normal validation and commit once. Failure escapes without another ramp, a committed DC state or transient samples. |

The retry does not use the failed ramp's scaled state. Explicit policies
already exclude electrical flow rows from Gmin. Paired precision and
ordinary DC keep their own recovery schedules. No new persistent storage,
device lifetime or concurrency primitive is required. The existing
`DCResult.iterations` counts the successful sequence. Whole-run statistics
and observer events retain work spent on failures. BoundedTransientContractTests
checks both a strict constant source and refusal when the shared budget
runs out. The prepared identity changes for transient and Fourier only.

## True Sparse Run Composition

[Sparse execution](SparseExecution/DESIGN.md) is the child authority for controlled
factorization work/capacity, cancellation, failure propagation and bounded custom
solver admission. It supersedes the historical dense SparseLU envelopes in the
bounded-run sections above. The original equation/refinement contracts remain
with their existing owners; no tolerance or physical acceptance gate changes.

## Original-equation linear response and finite pencils

DC publication in both binary64 and compensated modes requires a final full-source,
zero-Gmin Newton solve whenever a recovery/direct stage used artificial Gmin.
The existing strict residual gate, work quotas, cancellation and failure propagation
remain authoritative. AC, noise and TF factor only the original device matrix;
regularization of the OP must never become a physical shunt in the reported response.

TF/PZ/noise source excitation resolves explicit instance-owned branch identity before
legacy ownership-free inference. Explicit ownership is never reconstructed from device
order or overridden by a display name. Monte Carlo normalizes instance lookup and
override keys consistently while retaining caller spelling in sampled provenance.

PZ's finite G+sC pencil requires explicit device-owned affine applicability. Unknown
custom devices and frequency-dependent delay stamps fail before OP or dense work.
This API does not solve the infinite spectrum of a delay equation. Generalized
eigenvalue computation belongs to the Pure Swift [GeneralizedSchur](GeneralizedSchur/DESIGN.md)
child. Its complete internal homogeneous triples classify beta equal to zero as
infinity, nonzero beta as a finite ratio, and alpha=beta=0 as an indeterminate
pencil that fails. A dimensional absolute beta threshold cannot classify infinity.
The existing finite public result is projected only after all entries are checked.
DC gain uses the original extracted G through the existing controlled CSR Swift LU
and an independent original-matrix residual check; no foreign dense solve is used.

Finite-pencil extraction supplies both coordinate and pre-resolved CSR accumulation
against the same compiled matrix structure. Device-owned CSR slots remain valid
through AC stamping and the subsequent dense G/C projection; an affine device is
not required to reconstruct coordinates or use a second stamping path for PZ.
The direct-slot capacitor regression verifies the resulting analytic RC pole.

TF results classify each port as `PortImpedance.finite` or `.openCircuit`.
Only an exactly zero solved input current establishes an open input; a nonzero
current must have a finite reciprocal or fail numerically. Negative finite values
remain legal for active ports. Result construction rejects nonfinite finite-case
payloads and negative infinity. Existing numeric impedance properties project an
open circuit to positive infinity; typed properties own the classification used
by persistence and finite waveform projection. Tiny-current, open-port and
overflow regressions verify these distinct outcomes.

```text
Original OP -> device matrix -> original AC/noise/TF response
Affine capability -> original OP -> G+sC -> homogeneous finite eigenvalues
Nonaffine/unknown capability -> typed applicability failure
```

ReleaseNumericalRegressionTests owns independent Tohm divider/noise and reordered
branch regressions, deterministic mixed-case sampling, scaled-pencil invariance and
delay/custom-device admission. Existing analysis suites own integration. These
changes introduce no shared state or target-specific synchronization branch.

## Resolver-backed parameter reexecution

`SourceResolvingCircuitDeviceBinding` is the opt-in contract for source-backed
sensitivity and Monte Carlo. Its source owner enumerates supported scalar
parameters with canonical device/parameter names and finite nominal values. Binding
consumes explicit parameter replacements, reevaluates the original captured source
under its retained conditions, prepares fresh device owners for the entire circuit,
and returns their newly compiled plan. Immutable MOS/OSDI receipts are never edited
or reused as a substitute for source evaluation. Ordinary bindings retain their
existing refusal of whole-circuit MOS perturbation.

```text
Source schema -> canonical scalar replacement -> fresh source evaluation/preparation
 -> returned plan + owners -> actual DC/AC/inner analysis -> derivative/sample
```

Each perturbed solve executes the returned plan. Sensitivity maps an original named
output node into the returned source topology; missing or ambiguous mappings fail
before solving. Ground retains its canonical identity. Source errors, cancellation,
and preparation failures propagate. The source binder owns evaluation temperature,
model-selection provenance, preparation limits and retained native owners; Analysis
owns the unchanged derivative/sampling algorithms and cumulative execution quotas.
Generic IR and source-backed parameter enumeration remain separate contracts.

PreparedCircuit optionally retains the source/native preparation owner for the
lifetime of the plan/device pair. Its split-argument analyses borrow those owners
only during execution; durable result provenance is retained by Native composition.
A rebound execution budget is an immutable layout view with actual compiled
dimension/nonzero/device work, sharing the original counter Mutex and unchanged
limits. Constructing a view validates the proposed graph before returning and
cannot replace or reset the existing owner's layout or cumulative counters.

SourceReexecutionAnalysisTests verifies DC/AC analytic derivatives and fixed-seed
sampling when a binder returns changed node IDs, extra coordinates and a new plan;
it also verifies cumulative quota sharing, larger-graph charges, failed-layout
admission and cancellation. The budget's CounterOwner retains one Mutex<State>
on Native, WASM and Embedded shared source; immutable layout views share its
read/mutation entry points and lifetime. No target-specific isolation is introduced.
Native source tests separately own actual MOS resolution and provenance.

## Explicit invocation numerical resources

AnalysisExecutionResources owns immutable invocation numerical ceilings and one
Mutex-protected cumulative solve-attempt/Newton/work/max-dimension usage. Each
explicit budget factory call starts one case-local counter owner; rebound views
share that same case owner and the invocation resource. NativeRun statistics
remain case-local. Resources.usage reports the separate invocation aggregate.
Accepted/rejected steps and saved-scalar ceilings remain case-local; globally
retained output bytes remain owned by the source/publication resource owner.

```text
Explicit invocation resources -> cumulative attempts / Newton / work / max dimension
    -> case A counters + output ceilings -> rebound topology views
    -> case B counters + output ceilings -> rebound topology views
```

Admission holds the case mutex, computes and validates the entire local proposal,
then admits its numerical delta under the invocation mutex. Only after global
admission succeeds does a nonthrowing local commit occur. Lock order is always
case then invocation, with no external callback or I/O under either lock. Failed
admission leaves both owners unchanged. No end-of-case allowance subtraction,
global singleton, or post-identity limit mutation participates in enforcement.
The common owner/isolation contract is identical across shared target source.

## Prepared analysis policy composition

TF and finite-pencil PZ accept an explicit equation policy and pure physical OP
validator, forwarding both into their actual embedded DC analysis. The completed
response is validated before a caller completion finalizer runs; cancellation or
finalizer failure cannot publish outer completed. OP does not finalize the outer
operation. Native owns model-specific policy construction and resource close.

Fourier admits one package-supplied prepared TransientAnalysis value. It reuses that
analysis's original physical/DC/transient/history/error-control contracts, injecting
the same Fourier budget and storage owner. Numerical integration remains unchanged.
The outer Fourier completion finalizer executes after harmonic/result validation;
Native configures the child without final resource close and closes only the full
operation. No solver or device physics is reproduced in this composition boundary.

CircuitDeviceBinding declares an asynchronous bind requirement with cancellation.
Its default invokes the existing synchronous binding contract with pre/post cancel
checks. Async source owners override that requirement; analyses await it through
the protocol existential. This preserves old synchronous binders while allowing
actual asynchronous model preparation and cleanup without extension-only dispatch.

With an explicit row policy, TF voltage outputs and all PZ voltage/current port
endpoints must select electrical-potential rows. Thermal rows remain coupled in
the original matrix and OP validator but cannot represent voltage measurement or
ampere injection. Policy-aware endpoint refusal is separate from affine matrix
applicability and preserves the original row-unit contract.

Fourier consumes a selected compensated transient's complete high/low trace.
Boundary interpolation, reference subtraction, DC area and harmonic accumulation
use CompensatedValue operations. A fixed represented reference is subtracted for
nonzero harmonics because its exact integral over a complete period is zero; the
reference is restored for physical DC. This is algebraically the original integral,
not fitted detrending. Analytic segment weights retain their existing binary64
trigonometric accuracy; this is not a certified global Fourier-error bound. Final
coefficient fields are binary64 projections and the complete paired trace remains
in the result. Paired extraction/integration scratch and work are admitted before
allocation. No selected precision silently falls back to a high-only trace.

## AC sensitivity refinement

| Owner | Input | Guarantee |
|---|---|---|
| ACAnalysis | Original CSR, right hand side and the actual unmodified solution x | Sensitivity uses an additional solve for the selected voltage. Ordinary AC stays unchanged. Explicit full-solution refinement is separate. |
| Sensitivity refinement | Same matrix A and factors | Form b − Ax using compensated products and sums. Solve once for a correction and project it onto the selected voltage, including subtraction roundoff for differential output. |
| ACSensitivityAnalysis | Raw complex voltages and additive corrections | Subtract the original outputs and the corrections in compensated arithmetic before division by the represented increment. Normalize with the recorded original baseline. |
| ACSensitivityResult | Frequency-aligned observations | Generated results retain one correction per selected output and frequency. Manually constructed legacy results may omit both correction sets. |

A solve owns two reusable temporary vectors of matrix dimension and its
temporary lease through the sweep. Retained corrections cost two scalars
per selected point per solve. Admit the combined retained capacity before
execution and each operation's work, refinement attempt and saved scalars
before use. Sparse substitutions charge the same execution account. Poll
cancellation during residual assembly. Reject malformed shapes, nonfinite
corrections, exhausted budgets and solve failures before completion. The
existing synchronous numerical path adds no shared state or lifecycle.
The correction is a numerical estimate for the stamped circuit. It provides
no enclosure of model or truncation error. ACSensitivityTests owns the
analytic, differential, invalid-input and failure checks.

## Completed sensitivity observations

Generated sensitivity results retain the exact baseline selected output and each
actual successful child's selected output, canonical returned output nodes,
represented replacement scalar and exact compensated replacement-minus-nominal
increment. That same effective increment is the derivative denominator; requested
step size is not substituted after scalar rounding. AC child frequencies must
exactly equal the retained result frequency axis before storing their selected
complex values. Complete child MNA arrays are not retained for this evidence.

Native joins these completed observations with its ordered preparation ledger by
parameter identity, actual replacement and returned topology. A preparation record
alone is never execution evidence, and child values cannot be reconstructed from
a rounded derivative. Legacy manually constructed result headers may omit these
optional observations but cannot claim the completed-child evidence contract.

Sensitivity baseline guesses use the caller's original canonical nodes. Every fresh
child maps all required guesses by source node name into its returned plan before
execution; a missing or ambiguous name fails. Unknown guesses are never dropped
or reused by numeric Node ID. Root parameter/temperature invocations own their own
new baseline guesses through source preparation.

SourceResolvingCircuitDeviceBinding declares DC/AC configuration requirements,
whose default preserves the supplied analysis. The source owner may install the
actual plan's row policy, original physical validator and completion finalizer.
Sensitivity invokes this witness-dispatched configuration for baseline and each
fresh child after assigning its cumulative budget/storage and remapped guesses.
Overrides preserve those numerical/resource fields; prepared metadata alone never
substitutes for execution through the physical gate.

Paired Fourier extraction borrows arbitrary RandomAccessCollection high/low columns.
Each column retains its existing backing owner; extraction uses its actual start
index and O(1) offset access, including nonzero-index slices. It does not materialize
the strided SolutionTrace columns into Array. Shape checks and paired interpolation
remain unchanged; CompensatedFourierTests compares actual strided columns and slices
against the analytic low-component boundary.

Transient ordinary/bootstrap/full trial Newton solves start on the original
zero-Gmin equations. Artificial Gmin remains an explicit convergence-recovery
schedule; a recovery must finish with a zero-Gmin solve before its trial can reach
LTE, original physical validation or history commit. Intermediate recoveries and
the final solve retain the same cumulative budget, accepted history, optical
rollback and cancellation path. This avoids an unconditional second solve for
every ordinary trial and never publishes a shunt-loaded trajectory as physical.

DC Newton observer events retain every recovery/polish sequence. A final
zero-Gmin polish may converge in one iteration; nonlinear convergence-order tests
identify the last converged sequence with at least two iterations while retaining
and checking the final physical solve separately. A one-iteration polish does not
erase the preceding nonlinear trace or establish a convergence-order estimate.

Transient trial iteration records include failed initial Newton work followed by
successful Gmin recovery, using the same case counter's before/after delta. Global
resource admission still happens before every operation; this delta is reporting
only and does not subtract or enlarge any allowance.

### Swift Newton vector arithmetic

NewtonRaphsonSolver owns its real-vector reductions, differences and interpolation
in Swift. Raw update magnitude is max(abs(delta)) for compensated coordinates and
max(abs(raw-previous)) for binary64 coordinates. Candidate interpolation evaluates
previous + damping*(raw-previous), in that order, without endpoint shortcuts or an
added fused operation. The accepted candidate high-part update norm is
max(abs(candidate-previous)); compensated convergence retains its existing paired
enclosure check. Existing nonfinite validation, damping decisions, simultaneous
voltage limiting, original-equation convergence and cancellation/work-admission
order remain unchanged.

One solve owns the existing solution, previous, raw-update and scratch arrays;
loops overwrite their initialized storage without per-iteration array
materialization or a retained borrow. Existing pointer swaps and callback
lifetimes are unchanged. No public API, external numerical backend or fallback is
introduced. Scalar runtime facilities are outside this vector-algorithm change.
Measured safe lane access failed the hot-path budget. Private Newton kernels
therefore borrow existing initialized Array storage in synchronous nonescaping
closures, use bounds-proved eight-Double unaligned BitwiseCopyable raw loads/stores
plus a scalar tail, and return no pointer. Array owners/COW establish lifetime,
exclusivity and destination disjointness; no rebind, SIMD-alignment assumption,
allocation, shared state or Sendable transfer is introduced. Complete blocks end at
n-n%8; equal counts and SIMD byte width are checked before access, and empty buffers
return before resolving a base address. Only initialized Double bytes are read or
written; no manual allocation/deallocation is introduced. Separate arithmetic and
all existing numerical/work/cancel gates remain unchanged. Differential
offset/block/tail, sanitizer and scoped allocator/copy/performance evidence qualify
this boundary. The magnitude reduction may use an equal-size value-only bit cast
between SIMD8<Double> and SIMD8<UInt64> to clear IEEE sign bits; it does not cast or
rebind storage. The nonnegative accumulator starts at positive zero and accepts
only ordered greater-or-equal lanes, so NaN cannot enter its balanced horizontal
maximum. Infinity and subnormal magnitudes are preserved. Fixed-layout checks and
IEEE differential cases qualify this value conversion.
The compensated raw-update norm uses a magnitude-bit reduction only: sign-cleared
IEEE binary64 encodings are monotonically ordered for nonnegative finite values
and infinity. Inputs shorter than one complete 32-value group directly use the
original ordered floating eight-value blocks and scalar tail. Larger inputs use four
independent SIMD8<UInt64> accumulators for complete groups of 32 initialized
Doubles, followed by complete eight-value blocks and a scalar tail. Every access
remains within the existing byte-count and borrow boundary;
value-only bit casts do not rebind storage. The unsigned maximum is converted
back to Double when at most the positive-infinity encoding. A larger encoding
proves a NaN was encountered; a bounded second pass then uses the original
ordered floating maximum, preserving NaN-ignore behavior and positive-zero,
infinity and subnormal results exactly. This is an explicit finite Swift
execution path with the same numerical semantics, not a silent semantic fallback.
No additional array, shared state, poll or work-admission operation is introduced;
the worst-case NaN path performs two scans. This norm acts on the refined scalar
delta, not a replacement for the existing high-plus-low update or paired enclosure
convergence. Difference and interpolation kernels retain their existing arithmetic.
Current-Swift versus candidate measurements at 455, 847 and 16384 elements own the
performance decision; historical vDSP timing is reported separately.
NewtonSwiftVectorTests owns
signed-magnitude/adaptive-damping, interpolation-order/overflow, compensated
block/tail and finite-coordinate regressions. Existing Newton
limiting, compensated, physical-residual and refinement suites own composition.
A controlled same-input microbenchmark reports time/allocation evidence
separately; no speedup is claimed from source structure.

## Independent-Source Transient Bias Selection

Status: RL1.18.5.1 adopted contract at interface gate `050a52c`; focused runtime evidence is pending.
[Devices source semantics](../CoreSpiceDevices/Devices/DESIGN.md#rl11851-source-semantics-contract)
owns explicit DC, waveform-at-zero and source-mode selection. Analysis
owns selecting transientInitialization mode only for a transient initial operating-point solve.

| Execution phase | Selected independent-source bias | State/lifetime |
|---|---|---|
| OP, AC/noise/TF/PZ bias, ordinary DC and DC recovery | Descriptor explicit DC, otherwise waveform at zero | Existing bound owner and source scaling |
| Transient/Fourier initial solve without UIC | Waveform at zero, ignoring explicit DC | Invocation-local source mode; same original devices and plan/instance identities |
| UIC | Existing explicit initial-condition construction | No new DC solve or source projection substitutes for IC policy |
| Transient trial and accepted equations | Original waveform at actual candidate time | Original bound devices and existing accepted/trial history |

`TransientAnalysis.run` sets package `DCAnalysis.independentSourceMode` to
transientInitialization for its existing initial DCAnalysis call, including automatic
paired residual selection, source stepping and
final original-equation certification. All non-source devices, including OSDI
execution owners, retain their original object identity. The resulting initial
solution seeds the existing original-device sessions; histories and shutdown order
are unchanged. Caller-provided operatingPointValidator is required to validate this
transient initial-bias state, not ordinary explicit-DC bias.

```text
TransientAnalysis -> source-owned transientInitialization mode
    -> existing DCAnalysis / recovery / original-equation check
        -> initial solution -> original sessions -> original transient devices
```

Existing Newton/recovery stamp loops and the existing
DCDevicePhysicalResidualEncloser contributor array carry the same mode. They keep
source scales and original physical certification consistent without materializing
another device array or rebinding. Only a fixed number of enum fields is added to
invocation-local value structs; there is no allocation proportional to device count.
Result storage, accepted history, trial step admission, work/cancellation checkpoints,
integration methods and numerical tolerances remain unchanged.

Focused behavioral tests use explicit DC unequal to a phased waveform at zero for
voltage and current sources: ordinary OP remains at explicit DC, non-UIC transient
initial solution and first saved point match waveform zero, UIC remains distinct,
and final physical/paired residual checks accept the correct candidate while
rejecting the wrong bias. Cover source stepping, cancellation/storage refusal and
original-owner reuse; Native owns the actual OSDI composition fixture.

## Newton Failure Diagnostics

NewtonRaphsonSolver owns optional failure-only scalar observations published through
[CoreSpiceEvent](../CoreSpiceEvent/DESIGN.md). The existing gate, arithmetic order,
refinement acceptance, limits and exception paths remain authoritative. A final
ordinary update scan is performed only after an actual convergence failure and only
when an observer exists. It reads existing previous/candidate arrays without copying.
Compensated coordinates and an unfinished limited update are explicitly not applicable;
no binary64 reconstruction is substituted.

The scan uses the exact selected variable-tolerance expression (unit-aware policy or
legacy branch-current policy), retains the lowest-index maximum normalized change,
and records the original final update-gate result. Existing refinement values are
tracked only with an observer: qBefore, last actually evaluated qTrial, retained
qAccepted, additional RHS count and the actual zeroResidual/unchanged/noImprovement/limit
exit. No extra residual, factorization, solve, limiter or device-convergence call is made.
Only the failure event exposes these values; observer-free execution retains no snapshot.

Before the additional scan, the same executionBudget admits16D weighted work: per row,
subtraction/absolute change, absolute candidate, multiply/add tolerance, normalized
ratio, comparison/index selection and fixed scalar capture fit this envelope. At most
one scan per failed NR is admitted. Diagnostic-only work refusal is caught only for
the typed workUnits limit and reported as typed unavailable, preserving the primary
convergenceFailure; other unexpected errors propagate. Cancellation is observed as
unavailable and does not introduce a new throw at the original failure-event boundary.
Storage admission separately retains an unexpected error on the failure event rather than changing DC recovery eligibility. No work counter is reset. A whole-OP profile allowing Q failures must add at most16DQ
work (2239280 at D6085/Q23) when this diagnostic is enabled. No charge or scan is added
without an observer; no numerical storage plane or full vector is allocated.

The fixed-size Sendable scalar snapshots are local values; existing event observers
own retained storage using the actual event stride. There is no new mutable shared
state, lock, actor, async boundary or platform conditional. Primary solver/device/
resource errors before the convergence-failure boundary emit no synthetic failure.
The focused NewtonFailureDiagnosticsTests compare observed/unobserved exact solution
bits, iteration counts and primary failures; dyadic systems exercise genuine tolerance
mismatch, refinement stop reasons, diagnostic work refusal and JSON propagation.


### Subthreshold correction counterexample

The retained offline exact check
`.verification/guarantee-completion-20261025/cli-pvt-integration/offline-tail-r26/exact-correction-check.json`
shows material attainable corrections despite normalized residuals below1, on two
saved actual TT linear systems. It does not establish full nonlinear convergence.
NewtonLinearRefinementTests adds an exact dyadic `A=2^-40` injected system whose
initial computed quality is below1 but whose correction changes the coordinate
materially. The previous tolerance-only exit refuses this opportunity; the new
rule retains only strictly improved residual quality under the existing bound.
Initial subthreshold quality, true computed zero, underflowed quality with nonzero
residual, unchanged/nonimproving candidates, cap/cancel/refusal, and diagnostic
observer equivalence are focused completion evidence. Additional solves may run
up to the unchanged per-NR refinement bound; actual attempts/work remain charged.
No smaller tolerance, different LU, nonlinear-update convergence surrogate or
quota increase is introduced. Actual current TT/Native replay is a separate gate.

The fixed R27 source passed 14 focused methods / 20 executed cases. The existing
1766-variable PEX fixture also completed through both Native API and production
CLI, with exact per-entry-point save/cold-reload agreement. Separate strict
ngspice reference schedules covered each candidate's actual 3944 times without
interpolation: all 6,965,104 compared values per candidate passed the existing
fixture bounds (voltage absolute1e-7, current absolute1e-10, relative1e-5).
These are fixture-specific comparisons, not continuous-time or entire-history
proofs. Evidence is recorded in
`.verification/guarantee-completion-20261025/normal-pex-refinement-r27/exact-time-oracle-r1/qualification-summary.json`.

Additional refinement is an accuracy cost, not a demonstrated speed improvement.
The matched PEX run added 13180 budgeted refinement attempts and 46.82% weighted
work, with approximately3.6% more retired instructions. Wall times under shared
host load differed by API+2.08% and CLI-10.71%; those opposing signs do not establish
acceleration. Measured API memory was unchanged and CLI physical footprint was
slightly lower; the single CLI RSS increase was not attributed to an allocation
or ownership defect. No zero-allocation claim follows from that measurement.
The actual 56-device TT circuit still fails the unchanged update gate, after
451 versus722 actual RHS calls (263 versus522 budget solveAttempts). Its final
physical-validation path and other-corner qualification remain open; the earlier
subthreshold exit was not the complete cause of that circuit's nonconvergence.


### Terminal DC Failure Observation (GQ.3.5.2.2.2)

Child: [DC Failure Diagnostics](DCFailureDiagnostics/DESIGN.md). The child owns opt-in
state/physical capture, capacity, lifecycle and failure correlation. Existing numerical
acceptance and scalar events remain unchanged. Status: implementing.

### Graded transient grid

For an explicit direct or configured grid the proposal owner limits the step after
device constraints and before endpoint and breakpoint admission. For elapsed
time t, stop T, minimum m and nominal resolution N, the cap is
max(m, T * (2 / N) * sqrt(t / T)). It starts at m. This distributes more
samples near startup without inspecting any target waveform or device type.
The first proposal after a positive breakpoint also uses
max(m, t * (2 / N)). Retain the smaller of both caps. The global grade
scales as the geometric mean of elapsed and total time. At an early slope
change, that can dominate elapsed time during the backward Euler restart.
Apply the same normalized initial spacing to the elapsed span itself.

For a late, short ramp, elapsed time can exceed its width by orders of
magnitude. Let d be the smaller distance from the accepted breakpoint t
to its immediate neighbors, using zero as the left boundary and ignoring
a missing right neighbor. Also cap this first proposal by

    max(m, 4 * ulp(nextUp(t)), d * (2 / N))

The left neighbor protects the end of a ramp and the right protects its
start. For the first positive event with no closer neighbor, d = t.
The clock term protects a quarter step even across a binade boundary.
It affects only the new cap. The minimum with all previous caps still
applies, so shorter forced intervals retain existing admission checks.
On subsequent proposals inside two consecutive breakpoints a and b,
use min(t, b - a) in place of t under the square root. If b - a < t,
the added limit is bounded below by the same clock term. The global cap
can be smaller than this floor at very early times and always wins.
The restart limit already bounds this local grade since the right span
is at most T. A terminal interval without a right breakpoint retains the
global grade. This adds no target-waveform dependence. The new constraint
may add samples or exhaust the original budget on event-dense inputs.

Ordinary binary64 stamping uses the proposed step. The waveform source
uses the rounded absolute endpoint. At large times a short proposed step
can differ appreciably from the elapsed time visible to the source.
During an explicitly graded short segment (span below elapsed time), or
when the adjacent event reduces the elapsed restart cap, apply an
additional clock constraint before each ordinary trial. Compensated
integration already forms an interval from both endpoints.

For a free proposal h smaller than the positive accepted time t, choose
the largest represented endpoint at or below t+h in real arithmetic.
Subtract t to get the step. During bootstrap do this first for h/4,
scaling back by four only if the half and full offsets are exact too.
When that subdivision cannot fit, use the full-step rule. Keep the
original proposal when alignment cannot advance within the minimum,
when it hits a forced endpoint, or when a subdivision would leave a
new subminimum remainder. The operation never enlarges the proposal.
Subtraction of two represented times within a factor of two is exact.
This arithmetic uses constant local storage and no new accepted state.
Rejections retry from the same accepted time with the same bounds.
TransientGradedGridTests checks the represented BE equation, minimum
and binade boundaries. The clock rule does not remove BE truncation error.

The start of a short ramp uses first-order Euler. The later trapezoidal
steps can otherwise grow to a large fraction of the ramp width and undo
the reduction in endpoint error. Scaling the grid this way limits the
maximum interval relative to that segment without resetting the clock.
A small absolute error starting from zero
does not guarantee a small relative error in the first Euler steps.

The invocation's sorted, unique schedule advances past the same accepted
time before reading either neighbor. A second advance at the same time
is idempotent. The cursor still moves at most once per breakpoint and the
neighbor lookup needs two indexed reads and no allocations. No rejected
candidate moves the cursor. TransientGradedGridTests covers a delayed
ramp, a tight pair across a binade boundary and repeated admission.
This is a resolution choice, not a bound on physical or integration error.

An absent previous accepted interval at positive time already distinguishes
restart from startup, including UIC. Only accepted breakpoints clear that
interval. Trial rejection stays in the reduction loop and cannot discard
or advance history. For 2 <= N <= UInt32.max and 0 < t <= T, 2/N is in
(0,1], so 0 < t(2/N) <= t <= sqrt(tT) in real arithmetic. Rounding is
bounded by explicitly retaining the original cap and the floor m. This
adds no state, transition, unbounded operation or device-specific knowledge.
TransientGradedGridTests compares against the exact ramp and decay solution
and checks re-entry and the floor. The invocation retains the configured grid unless the direct argument
supplies it. Two explicit choices must match before solver execution.
Native validator composition preserves the choices and the same check.
No state is retained across invocations and the default path does no extra
floating-point work.

For N >= 2, t in [0,T] and T finite and positive, both dimensionless factors
are in [0,1]. Their product with T cannot overflow. Underflow is bounded
by m. Taking the minimum with the existing proposal cannot increase it.
Subsequent clipping, representability checks, rejection, work and storage
admission and accepted-state commit retain their existing owners. The bound
takes constant time and space per proposal. The continuous integral of
the reciprocal global step before local constraints gives N. Discrete startup, the minimum step,
device events and LTE can change the actual count. No new transition or
shared mutable state is involved. See the PR05 sampling contract in SPEC.md.

## Transient failure origin

The package caller may request attribution at the initial `runPrepared`
call. Wrap only an AnalysisError convergence failure thrown by that call.
Preserve the original cause. The public entry point opts out. UIC skips
the call. Step failures, cancellation, validation outside that call,
and other errors retain their original path. This describes the DC
subanalysis, without asserting a specific solver or device inside it.
A per-call argument and an immutable error carry the information. There
is no event listener, new mutable state, vector copy or extra evaluation.

### AC perturbation selection

The initializer without an absolute minimum selects relative steps. With
nominal x and finite positive fraction f, use abs(x) * f for nonzero x.
A universal absolute floor can exceed the entire capacitance. At zero keep
the prior 1e-12 step. Passing minimumPerturbation explicitly selects the
original max(abs(x) * f, minimumPerturbation) rule, as does DC. The analysis
exposes which policy applies. CircuitParameterPerturbation owns this pure
choice for ordinary, diode and source inputs before the existing checks for
finite distinct replacements and computation of the represented difference.
No retries, extra solves or changes to storage or synchronization are needed.
ACSensitivityTests covers the analytic derivative, zero, the explicit
floor and an unrepresentable step. Source execution preserves raw units.

[SparseExecution](SparseExecution/DESIGN.md) evaluates the compensated
complex equation defect for both AC sensitivity and network extraction.
Each caller retains its own admission, correction and output policy.

### Explicit direct AC refinement

ACAnalysis owns the opt-in full solution. A raw accepted substitution x
is corrected once by solving A d = b - A x with the same LU. Publish the
finite binary64 x + d at every variable. Full correction and sensitivity
offset selection are mutually exclusive, so no offset can be applied twice.
The default, source sensitivity and RF paths keep their own policies.

For series conductance g and intermediate diagonal h, the unit-drive
inward current is g(h-g)/h. A small raw current error is amplified by
inversion even when absolute residuals are small. The selected mode
estimates a solution of the stamped equations. It does not bound
device error, conditioning or rounding of the original coefficients.
