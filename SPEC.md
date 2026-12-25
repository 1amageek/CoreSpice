# CoreSpice acceptance

[Product requirements](DESIGN.md) govern PR01–PR20. The following regression
applies to source fidelity and prepared execution in PR14.

## DC sweep identity

| Owner | Guarantee | Verification |
|---|---|---|
| [SPICE parser and serializer](Sources/CoreSpiceParserSPICE/DESIGN.md) | A top-level DC card with a second source preserves both names and all six scalar fields through parsing and serialization. Reject partial second sweeps and extra tokens. Preserve single-axis defaults, comments and existing Monte Carlo syntax. | DCSweepSerializationTests and existing sweep grammar tests |
| [IO](Sources/CoreSpiceIO/DESIGN.md) | Report two-axis DC as preserved. Selected preparation refuses it as unsupported before a schedule or result can be published. A valid single-axis sweep remains executable. | SPICESimulationFrontendTests |
| [CLI](Sources/CoreSpiceCLI/DESIGN.md) | Both catalog-backed entry points refuse a nested sweep without a completed CSV. | OSDICLIExecutionTests |

The counterexample is a second sweep over the same source silently becoming
one schedule. The existing parsed fields, scalar slots, resource accounting,
and selected execution policy already represent the required boundary.
No new lifetime, concurrency, state machine or numerical algorithm is involved.

## PR10 waveform RMS

Compute the root mean square of the piecewise-linear measured series over
the requested sweep interval. Uniform and irregular subdivisions of the
same line must agree. Clip both ends by interpolation. A sign change,
finite large or small values and unequal interval widths must retain their
correct contribution. Reject nonfinite samples, ambiguous sweep order,
missing points, invalid windows and nonrepresentable results explicitly.
Post-hoc CSV, prepared and batch measurements share the IO evaluator and
units. Existing files and schema are unchanged.

| Owner | Verification |
|---|---|
| CoreSpiceIO | SPICEMeasureRMSTests, analytic linear and nonuniform cases, range failures and exponent extremes |
| CoreSpiceCLI | MeasureCommandTests, standalone CSV and in-deck checks |

This is stateless scalar quadrature over one waveform. No concurrency,
resource lifetime or solver state changes are required.

## PR10 Fourier window

The final period of a valid time column must be invariant under slicing and
strided storage. Require equal sample counts, strictly increasing finite
coordinates, a finite positive period and a representable complete window.
The nonthrowing extraction helper returns an empty array on invalid input.
Analysis and paired extraction report invalid configuration. Preserve
cancellation and the existing absolute-time phase convention. Exercise
nonzero indices, interpolation, invalid input, actual analysis and callers.

For every representable nonzero fundamental, harmonic ratios and total
harmonic distortion must be invariant under amplitude scaling. Preserve
the existing zero sentinel for DC normalization and a zero fundamental.
Check analytic triangle coefficients at small and large scales for both
ordinary and paired arithmetic.
A constant complete period must not produce normalized harmonics from
integration roundoff. A shorter segment retains its actual contribution.

## PR10 Fourier output identity

An executed spectrum binds each label to one MNA variable before transient
execution. Reject conflicting bindings as invalid configuration. Preserve
the binding when retaining a result. Emit branch magnitudes in amperes,
node magnitudes in volts and phases as angles in degrees across API,
CLI, saved JSON and CSV. Check a mixed circuit and a conflicting alias.
The representation is immutable and adds no state machine or shared state.

## PR11 classic MOS body response

The Level 1 and Level 2 NMOS and PMOS channel current is the source of truth
for the DC, transient and real AC stamps. At a fixed operating point, the
physical body column must match a centered difference of that current on each
smooth branch. At the body potential floor use the constant branch derivative.
Changing terminal order must preserve the effective body bias used for channel
current and Meyer region selection. Keep the existing smooth overdrive and
model equations. No new state, platform or capability is introduced.

| Evidence | Acceptance |
|---|---|
| MOSFETPhysicsTests | Both polarities and orientations, linear and saturated, coordinate and CSR current, body derivative, AC real and intrinsic gate capacitance |
| MOSPreparationTests | Updated native identity and exact receipt validation |
| CLI | Independent DC perturbations and AC drive agree in active and clamped regions |

## PR10 waveform crossings

For a bracketing sample pair, report the nearest binary64 value of the
piecewise-linear crossing coordinate, with ties to even. The operands are
the finite binary64 samples of the two expressions, or a series and a
threshold. Comparing expressions must not lose the sign or magnitude of
a residual through overflow or prior subtraction rounding. Preserve first
eligible segment, comparison direction, equality at the first endpoint,
and strict ordering of the second crossing for rise, fall and delay.
Use the same interpolation for FIND, a WHEN target and clipped boundaries.
For a sampled WHEN target, evaluate its endpoint values at the selected
crossing fraction and round once. This must hold even if the reported
coordinate rounds to a segment endpoint. Test adjacent sweep coordinates,
a moving threshold, descending DC, LAST and an invalid target through
SPICEMeasureCrossingTests and MeasureCommandTests.

| Boundary | Verification |
|---|---|
| Sweep and signal | Reject mismatched sample counts, nonfinite crossing inputs, duplicate or reversing coordinates before a successful crossing. A single descending DC WHEN remains supported. |
| Numerical range | Opposite finite extremes, tiny weights, cancellation, ties at zero, exact endpoints, ordinary and missed crossings |
| Public entry | SPICEMeasureEvaluator and post-hoc CLI with independent rational comparison and typed failure. Retain existing RMS clipping behavior. |

For durations, use the exact event order and single rounding specified in
[PR10 crossing intervals](#pr10-crossing-intervals). Expression evaluation
before the comparison and rounding of the input waveform remain separate
operations.

## PR10 waveform area and mean

AVG and INTEG use the piecewise-linear interpolant on an increasing sweep.
Validate finite samples and strictly increasing coordinates across the input
before clipping to a positive-width interval. Interpolated endpoints use the
crossing contract above. For those binary64 points round the exact area or
the exact area divided by the exact width once to nearest, ties to even.
An unrepresentable large area must fail INTEG without preventing a finite
AVG. Exact cancellation and underflow follow binary64 rounding. Retain the
existing units, CLI error code and absence of partial measurements on failure.

| Owner | Evidence |
|---|---|
| IO | SPICEMeasureAreaTests, independent rational sums, cancellation, subdivision, exponent extremes and invalid sweeps |
| CLI | MeasureCommandTests, batch and prepared runs, post-hoc CSV, invalid chronology and overflow |

## PR10 measurement event selection

The parser, serializer, coverage checker and evaluator must agree on
the entire measurement. Select RISE, FALL or CROSS with a positive integer
ordinal or LAST on WHEN, FIND variable WHEN and independently on TRIG and
TARG. A selection is absolute in sweep order. For equality count a rising
entry from below to equality or above and a falling entry from above to
equality or below. Thus a threshold plateau counts once on arrival. A
directed inequality must agree with the requested direction. Preserve
unqualified first-crossing semantics and the strict later target requirement
for delay. An explicit target at or before the trigger fails. An unqualified
target still takes the first eligible crossing after the trigger.

Refuse missing events, repeated/conflicting qualifiers, invalid counts,
unrecognized trailing arguments, missing FIND locations and malformed
thresholds. Comments remain legal. No failure may publish a completed
measurement or a partial case CSV. Retain the existing public WHEN and
delay forms for callers without explicit selections. Verify parser replay,
direct CSV, batch and prepared evaluation, both delay edges, sampled
targets, invalid decks, and a separate ngspice comparison on linear ramps.

## PR10 and PR14 numeric expressions and symbols

SPICE int(x) truncates finite binary64 arguments toward zero. Its result
is a real value, including beyond the host integer range. This matches
the existing MOS and behavioral evaluators. Reject nonfinite arguments
before a comparison or branch can turn them into an apparent success.
Numeric symbols requiring an integer index use checked conversion.
Keep the existing strict output grammar and ordinary card conventions.

| Owner | Acceptance |
|---|---|
| Parser | Conditional branches select the correct card for large finite values. Nonfinite int arguments and out-of-range numeric symbols produce diagnostics in ordinary and accounted parsing. |
| Lowering | ExpressionEvaluatorTests cover positive and negative truncation, extremes and invalid function input. |
| IO and CLI | MeasureCommandTests and SPICEMeasureCrossingTests exercise waveform and constant expressions. An invalid index or nonfinite argument produces a structured failure with no successful measurements. |

This is a scalar contract. There is no new state, lifetime, concurrency,
resource reservation, syntax, or wire format.

## PR10 and PR17 expression reads

For each expression series, evaluate V and I in sweep order with the same
first case-insensitive match, reference subtraction, ground handling and
real part for complex inputs. Only selected conditional branches resolve
their references. On first use require the entire referenced column to
exist, including rows outside the selected branch. Preserve failure order
and typed errors. Reusing the evaluator for another waveform starts fresh.

The evaluator may retain a checked index per distinct reached reference
for this expression only. Sample reads are bounded by one column check
per such reference and one value per requested operand per point. Do not
allocate a series for each operand at each point. Compare actual CLI
results, elapsed time and peak RSS on the same increasing input sizes
and check storage variants, invalid rows and branch selection in IO tests.

## PR14 missed measurement event

Batch, prepared and post-hoc JSON failures for a missing explicitly
selected crossing expose the same optional missingEvent object. Emit
name, variable, direction, ordinal for a numbered request, and matched
count directly from the evaluator. An absent ordinal within this object
means LAST. Do not infer a count for an unranked search or another error.
Preserve existing messages, status, code, stage and failure exit behavior.
Old records must decode with no event. No success record or partial CSV
is allowed. Check CLI round trips, numbered and LAST refusals, a separate
measurement error, and replay against independently counted transitions.
This is a stateless projection. It never changes the request or the design.

## PR10 crossing intervals

For delay, rise time and fall time, order crossings on the piecewise-linear
segments before rounding. Return the nearest binary64 duration, ties to even.
This includes distinct events whose reported coordinates coincide. Preserve
the first strictly later target for unranked searches and reject equal or
earlier explicit targets. Preserve failure for an overflowing duration and
the existing JSON, parser and event selection contracts. Exercise adjacent
coordinates, equal and reversed events, plateaus, extremes and real waveform
periods against exact rational arithmetic in the IO and CLI paths.

## CLI preparation capacity feedback

The existing JSON failure envelope must identify actionable capacity controls
for a native capacity refusal and for a resolver retained-byte limit. Preserve
the typed owner's code, message, stage, resource-cause precedence and exit status.
A generic refusal cannot identify which individual ceiling failed. Guidance
must distinguish source numerical options from explicit CLI profile controls
without changing execution policy or automatically retrying. Verify both
refusals and successful caller-sized retries on extracted passive networks.

## PR05 ordinary transient startup accuracy

The ordinary binary64 bootstrap must cancel the common voltage before
weighting the independent full, half and quarter trials. Equal finite
trials contribute zero. A change of one representable increment in the
full trial with identical half and quarter trials contributes that
increment in magnitude before the existing 4/3 scale and normalization.
A constant 0.1 V source must survive the minimum step at positive tight
tolerances. Preserve the failure for genuine error at the minimum,
excluded variables, device history and compensated enclosure rules.
Version the [prepared transient and Fourier identity](Sources/CoreSpiceIO/SimulationPreparation/DESIGN.md)
for the changed [ordinary arithmetic](Sources/CoreSpiceAnalysis/DESIGN.md#checked-variable-step-lte-and-startup).

## PR05 graded transient sampling

An explicit direct Swift TransientAnalysis request may impose a graded grid
with nominal resolution N >= 2. The analysis owns this immutable option.
A nil request reproduces the adaptive grid. Reject smaller N before model
execution. Apply the cap before endpoint and breakpoint handling. Never
increase an existing step or loosen an execution, LTE or physical limit.
Honor the same option when Native composes validation. Omitting the option preserves prepared and CLI behavior and historical
configuration identities.

| Input | Admission and propagation |
|---|---|
| Deck | Resolve one optional `.options trangridresolution=N` in the invocation scalar session. Require an exact UInt32 in 2...4294967295. Reject duplicate, missing, nonfinite, fractional and out-of-range values. |
| Swift | Propagate the selection via TransientConfig. An explicit invocation and a configured resolution must agree when both are present. |
| Native and CLI | Bind the resolution to the prepared transient and Fourier configuration and the precision record. Reject altered evidence. Do not change the source budget or the execution profile. |

Check explicit and omitted grids through batch and prepared execution,
including saved-input replay, bounds and failure without waveform publication.
Validate accuracy separately against the independent reference with unchanged
tolerances. The selected grid and caller budgets are distinct inputs.

| Owner | Required checks |
|---|---|
| CoreSpiceAnalysis | TransientGradedGridTests checks rise, later voltage, grid bounds, exact endpoint, default, invalid input, cancellation and execution ceilings. |
| Native | Pass the invocation choice through validator composition. Check the direct circuit entry and existing transient lifecycle tests. |

An explicitly graded transient must also constrain the first proposal
after each accepted positive-time breakpoint. The [Analysis rule](Sources/CoreSpiceAnalysis/DESIGN.md#graded-transient-grid)
bounds the restart of backward Euler history. Verify the first two voltages
after a 1 ps rise on a 100 microsecond RC, the minimum floor, graded identity
and ungraded compatibility. This additional cap can require more steps.
Keep numerical limits, breakpoints, trial rejection and publication unchanged.

When a short ramp starts late, bound the first graded proposal at each
end of the ramp by the adjacent breakpoint spacing as well as elapsed
time. During a bounded segment also limit grid growth using its width
when it is shorter than elapsed time. Respect the minimum step, the advancing clock required for bootstrap
subdivision, and all existing caps. At resolution 4096 verify a 1 us ramp
starting at 1 ms on a 1 ms RC. Check both restarts and require the ramp
endpoint voltage within 1e-9 V of the independent solution. Preserve the
ungraded clock, error and work limits, and version graded transient,
Fourier and precision identities. See TransientGradedGridTests and
SPICESimulationFrontendTests.

In a short graded segment, use representable ordinary trial intervals
when shortening is admissible. The [clock rule](Sources/CoreSpiceAnalysis/DESIGN.md#graded-transient-grid)
must preserve minimum and maximum constraints, forced endpoints, rejection
history and the original ungraded and compensated clocks. For a 1 ps ramp
at 1 ms driving a 1 ps RC at resolution 4096, check the first two BE steps
against the recorded times and circuit equation. Require a first-step
current residual below 1e-15 A. Check the minimum and clock boundaries
and distinguish prior graded receipts. This is an integration consistency
check, independent of the continuous-time accuracy gate.

The nominal count is a spacing parameter. It is not a capacity grant or
a global error certificate. Compare independent observations separately.

### Ordinary transient time scale

The ordinary smooth-history local error for BE and trapezoidal integration
must not accept a violating sample because a power of the time step
underflows or reject a constant because that power overflows. Verify
equal and unequal intervals, branch exclusion, and finite powers of two
spanning subnormal to large normal time units. At a fixed minimum step,
the same rapidly growing voltage sequence must fail at both unit and
short scales. Large-step constant voltage must still complete.
Version the prepared transient and derived Fourier identities together.
See LTEEstimatorTests, BoundedTransientContractTests and
SPICESimulationFrontendTests. Preserve the separate paired estimator.

### Independent pulse clock

A pulse must evaluate at the same binary64 times it publishes to the
transient solver. Use the [Devices clock](Sources/CoreSpiceDevices/Devices/DESIGN.md#pulse-clock)
for voltage and current, including delayed short ramps, repeated cycles,
zero-duration transitions and sliced schedules. Preserve the caller's
breakpoint limit, right-sided transitions and explicit DC bias. Distinguish
the new source semantics in prepared records without rewriting old results.
Check WaveformTests, real transient CLI and prepared replay, including the
1 ps edges after a 1 ms delay, partial ranges and failure on exhausted
capacity or a non-advancing clock.

New saved supply coverage must retain the indexed clock through decoding.
Historical pulse inspection retains the prior phase law. Neither record
authorizes execution on its own. Check PrescribedSupplyCLITests.

### Pulse jump admission

For an independent voltage or current pulse with a zero-duration edge,
bound devices must request both sides of each positive-time jump. Keep
the waveform's public corner list intact. Charge every added time against
the existing breakpoint limit before appending. Preserve all physical,
integration, solution and storage gates. Verify repeated on/off jumps
through ordinary Analysis and both CLI paths, failure before publication
with a short budget, constant and finite-slope controls, and prepared
transient and Fourier identity. See WaveformTests and TransientEndpointGridTests.

### Transient endpoint identity

When a proposal reaches a device breakpoint or the stop time, solve at
that exact stored time. Use the same time for source evaluation, the
accepted integration record, the saved point and observer notification.
In particular, with an initial step of 0.3 and a limit of 0.6, reach
0.801 exactly even though adding the rounded distance crosses the target.
Cover rounding in both directions, a shorter retry, an adjacent event,
and the exact endpoint exception to minimum-step admission. Preserve
device and retry caps. Bind the rule to direct transient and derived
Fourier preparation, including ungraded requests. Check
TransientEndpointGridTests, SPICESimulationFrontendTests and CLI replay.

### Candidate rejection and replay

On a driven RC circuit, a step shortened after trial evaluation must
produce the same accepted time grid, method history, node voltages and
branch currents as applying the same bound before that trial. The extra
solve work and rejection must remain visible. Exercise smooth integration,
the first step after a source breakpoint and the return to smooth
integration. Verify the accepted voltages against the discrete RC equation
and ensure a rejected candidate never advances the device commit count.
See TransientDynamicContractTests.rejectedTrialMatchesPrelimitedRun.

### Graded startup regression

For a 1 ps linear 0 to 1 V ramp into 1 kOhm and 100 nF, verify the
prepared CLI path at resolution 512. An initial proposal below the
default minimum still starts at 1e-18 s. Selecting a minimum of 1e-29 s
must change the configuration identity and reach that first step. Check
the accepted output voltages through the end of the ramp against the
analytical RC response with absolute and relative limits of 1e-9 and a
1e-30 V denominator floor. This is a fixture setting, not a new default.
It makes no claim about linear interpolation between samples or decay
after the ramp. See PreparedCLIExecutionTests.gradedRampStartup.

## PR14 external model artifact failures

When the host receives a direct OSDI artifact digest or byte count
mismatch, the CLI must distinguish the two failures before simulation.
[CLI failure classification](Sources/CoreSpiceCLI/DESIGN.md#model-artifact-identity)
owns the codes and recovery guidance. Verify both through JSON decoding
and actual prepared invocations against a changed catalog reference.
No completed result may be published. Preserve failures involving cleanup
as compound causes. This mapping changes no execution state or lifetime.

## PR05 and PR14 original equation rejection

A rejected original physical equation must identify the actual failing
check, including the trial time, step and integration method for a
transient check. Preserve the signed residual, tolerance, kind, row, unit
and existing error classification. A transient request can fail at its
initial operating point. Inferring the check from the request is invalid.
[Native](Sources/CoreSpice/NativeExecution/DESIGN.md#dual-original-transient-gates)
owns the cause. [CLI](Sources/CoreSpiceCLI/DESIGN.md#original-physical-equation-failure-diagnostics)
owns the optional JSON projection. A candidate that passes the companion
check and fails canonical balance must still fail without promoting state
or publishing a waveform. The mapping adds no state transition.

## PR05 ordinary trapezoidal Newton accuracy

For an ordinary transient with adjacent companion residuals contributing
to one canonical balance, use remaining Newton iterations to reduce a
newly in-tolerance residual above its equal share before final validation.
[Analysis](Sources/CoreSpiceAnalysis/TransientValidation/DESIGN.md#adjacent-residuals)
owns the numerical predicate. [Native](Sources/CoreSpice/NativeExecution/DESIGN.md#dual-original-transient-gates)
selects it for the ordinary dual check. Keep both absolute gates, method,
work and iteration limits, cancellation and commit ordering unchanged.
Verify on adjacent same-sign errors and a switching extracted inverter
with default solver tolerances. Check other methods and single checks
retain their original convergence decisions.

## PR14 convergence recovery input

A typed Newton convergence failure written by the JSON CLI must be usable
directly as the diagnostic input of the advertised recovery objective.
Preserve the performed iteration count and final residual norm without
parsing explanatory text. Retain the structured report input and its
analysis-type check. Reject ambiguous, incomplete or unrelated failures
without writing a plan. [CLI](Sources/CoreSpiceCLI/DESIGN.md#newton-failure-handoff)
owns the distinction between a requested retry target and a failing stage.
A proposed retry never authorizes execution, relaxation or acceptance.

## PR14 transient operating-point recovery

The ordinary binary64 transient initializer with the legacy diagonal
policy must give the original full-source equations a chance to converge
when all three regularized approaches fail to converge. With positive
configured Gmin, make one final zero-Gmin Newton attempt from the original
guess after source stepping fails to converge. Preserve cumulative work,
iteration, solve and cancellation controls. Retain the original source
mode, acceptance gates and failure diagnostics for the actual terminal
attempt. No additional attempt applies to UIC, explicit row policies,
paired precision, standalone DC or an initial direct solve at zero Gmin.
[Analysis](Sources/CoreSpiceAnalysis/DESIGN.md#transient-initialization-after-regularized-nonconvergence)
owns the transition and verification cases.

A prepared or direct CLI transient whose initial operating-point solve throws
a typed convergence failure records `convergence.phase` as
`transient-operating-point`. Preserve the existing status, stage, code,
message and Newton measurements. Keep the phase absent when the boundary
did not establish it. Existing public Analysis and Native calls retain
their original error types and cleanup behavior.

The recovery objective carries the phase into its diagnostic and requires
a transient retry target. An operating-point diagnostic cannot justify
a timestep or integration-method retry. Preserve applicable Newton and
GMIN proposals, legacy inputs, and unrelated diagnostics in mixed reports.
Test a failed initial solve, failure after initialization, UIC, successful
output, original API errors, round-trip planning and incompatible targets.

## PR06 independent precision replay

For the existing flat, ungraded transient qualification profile with no simulation
overrides, admit the current Native precision v5 and SwiftCSC v3 pair alongside
the two historically qualified v3 algorithm pairs. Preserve exact identifiers
in the reconstructed facts and require any outer solver to agree. Reject crossed
pairs, unknown versions, unsupported settings and stale commitments before point
evaluation. Require exact candidate equality across API and CLI and check every
accepted step against its saved equation gates with the independent 512-bit
oracle. Historical records keep their original version and provenance.

When a full transient case is selected, bind its requested interval, initial
and maximum nominal step, initialization, net initial values, device library,
descriptor and prior state before point evaluation. A correct solution to a
different request must fail admission. Retain the adaptive accepted history
and all existing equation limits. Admission without an external case does
not certify a selected schedule.

### SOI 101 preparation and replay on the selected SDK

Keep the historical 1.0.1 preparation entry point and its source layout pinned.
A separate current entry point must bind the public 2.0.0 commit, build tools,
worker, full SDK source set and numeric profile before publishing inputs.
Historical SOI evidence supplies the original model and circuit authority only.
Reproduce the four original decks byte for byte. Allow explicit path relocation
of retained evidence only after verifying each referenced digest. Replay must
bind the selected precision and analysis manifests and actual saved source
bytes to those inputs before numerical evaluation. Each API, batch and
prepared record must report success and agree on source, configuration, model
and solver identities as well as the complete precision execution.

### PR04, PR05, PR07 and PR14 dynamic candidate admission

Independent replay may certify only a successful analysis result of the requested
kind. Bind the result schema, operating point and each AC or transient unknown
to the independent equation identities and units. Bind every noise source to
its index, name and residual unit as well as its contribution. A failed result
or altered metadata must never earn a passing receipt, even with unchanged
numbers. Preserve the existing numerical and resource limits, historical
captures, and Native and CLI result formats.
The receipt must identify the exact manifest and candidate bytes evaluated,
including when the input paths change during replay.
Adaptive transient schedules must cover the requested interval through the
exact stop time. A prefix with valid residuals is incomplete.


## PR08 and PR10 AC sensitivity accuracy

Keep each ordinary AC observation reproducible with the original child deck.
Before differencing, retain the selected complex voltage correction from
the original stamped equations. Keep the actual parameter increment, source
mapping, existing normalization policy and ordinary AC waveform. Test the
real and imaginary components of absolute and normalized sensitivities against
the analytic derivative of a loaded parallel RC branch, including 1 MHz.
Use max(1e-10, 1e-3 times the absolute reference component). Both CLI paths
must preserve this derivation and reject missing or altered contributions.
Keep existing schema 1 sensitivity records readable with their original math.

## PR10 sensitivity replay

Admit a saved source sensitivity only if every absolute and normalized sample
is derivable from the original observations and parameter values. Reproduce
the original presence rule and exact bits, including DC scalar padding and
both AC components. Reject coordinated changes to the evidence and waveform
as well as changes to standalone evidence. Preserve valid schema 1 records
and the analysis algorithm. SensitivityCasePublicationTests exercises the
DC, AC and unavailable paths.

## PR10 AC sensitivity across parameter scales

When an AC caller omits the absolute minimum, use the positive relative
increment for every nonzero nominal value and 1e-12 at zero. Preserve the
explicit floor option, including 1e-12, and the DC policy. Reject a rounded
replacement identical to its input or outside finite range. Divide by the
actual represented change. Verify the component limits above on a shunt RC
at microfarad, picofarad and femtofarad scales through the API and CLI.

## PR09 and PR14 family readback

Each prepared family member must agree with its embedded completion. Check the
ambient temperature of every OSDI receipt against that member's selection and
verify every repeated waveform value in order, including complex components.
Refuse mismatches on construction and on readback without changing the schema.
Exercise loaded model DC sweeps with temperature and seed changes, and AC
and operating-point cases at multiple temperatures.

For an OSDI DC sweep require the saved real waveform to be the exact
binary64 projection of the stored Native result in solver row order. Refuse
a simultaneous change to the two waveform copies and a single-bit change
to the Native high component. The low component remains part of Native state.

## PR19 exact homogeneous constraints during circuit refinement

When the original two-port or multiport circuit fails a backward residual
check and undergoes correction, honor each original homogeneous equation
with exactly one finite nonzero coefficient. Recheck all original equations
at the caller's unchanged tolerance. Preserve tiny nonzero RHS values and
coupled rows. Charge the scan and correction to the existing budget and
retain the existing cancellation, storage and matrix replay contracts.
Exercise a pivoted two-row case and the loaded SOI 101 gate and supply ports.

For every fixed-bias network circuit excitation, correct the branch
currents before projection even if the original backward residual is
small. Use a compensated original-equation residual, the same factors
and existing scratch. Admit every correction as an additional solve.
Keep ordinary AC observations and saved Y-to-S/Z replay unchanged.
Check the impedance of a lightly loaded port against the series solution
of the represented circuit to relative error at most 1e-10, and compare
loaded model ports with independent high-precision stamped solves.

## PR19 network boundary replay

Reject a dependent set of voltage ports on execution and import.
Bind new CLI records to the exact ordered source declarations, input
and configuration identities, analysis index and stored operating point.
Reject a missing binding, a mismatched schema pair and single-field
changes under unchanged evidence. Keep valid historical records readable
for inspection with their original evidence limits. Preserve numerical
replay, cancellation and cumulative admission. Verify prepared and batch
paths and actual model records. A local consistency check cannot prove
authenticity against a replacement of the entire record.

## PR19 pointwise stability near unit reflection

Evaluate K and both mu factors from the represented S matrix. Preserve
the determinant, the strict pointwise K > 1 and |delta| < 1 decision,
unilateral unavailability and finite checks. For the symmetric real
matrix with diagonal 1-e and off-diagonal e/2, e = 2^-20 through 2^-52,
require the analytic K to within 1e-12 and a true pointwise decision.
Check a stronger coupling with a false decision and complex rotations.
Version the saved arithmetic and enforce exact replay of each version.
No broadband or internal stability claim follows from these metrics.
For equal real S entries t, preserve finite K = 1/(2t²) - 1 and
mu = 1/t - 1 at the coupling boundary and through t = 1e100.

## Explicit AC solution refinement

Leave ordinary AC, sensitivity observations and RF transforms unchanged.
Provide an explicit ACAnalysis selection and the source option
`corespice_ac_refine=1` for a single compensated correction of a direct
AC sweep. An omitted option or zero preserves the original solve. Refuse
duplicate, missing, fractional and out-of-range values. Charge one solve
per frequency before correction, reuse the factors and two admitted
vectors, poll cancellation and reject nonfinite candidates or exhausted
resources before publication. Record distinct effective and Native
identities and honor the selection when rerunning captured inputs.
Check a lightly loaded port against its represented series equation to
relative error 1e-10. Use the selected gate and supply drives on the four
loaded models to check all S, Y and Z components with error at most
1e-10 times max(1, reference magnitude) against independent stamped solves.

## PR19 network execution identity

Distinguish the corrected network solve and compensated stability
calculation from historical executions, including when sampled results
coincide. For the same captured input, change the Native configuration
identity for both built-in and OSDI network executions. Propagate it
through prepared families, batch records and the network binding.
Preserve source identity, numerical results, unrelated analyses and
inspection of valid older records. Exercise an actual pointwise decision
reversal and the four loaded model families.

## PR12 and PR17 extracted capacitor program budgets

A capacitor whose only source field is a positional number must not
consume two expression programs for the same input. Preserve the source
field, scalar binding, original binary64 value and per-instance evaluation
identity. Distinct components still count separately. Keep the explicit
program ceiling, ordered expression and mixed charge semantics, other
resource limits and all numerical tolerances. Verify exact admission
and refusal at the program boundary and the original, four-copy and
sixteen-copy extracted DC and AC decks through Native and CLI.

## PR17 static resistor dispatch

For the extracted RC workloads in PR12, the optimized native CPU path must
stamp through BoundDevice without copying the full BoundResistor for every
DC iteration or AC frequency. Preserve the instance, finite-current checks
before writes, compensated voltage evaluation, separate AC conductance and
typed errors. Compare emitted copy requests and complete execution with the
same inputs, build settings and numerical acceptance gates.

## PR17 preparation of absent device families

When the admitted circuit contains neither native MOS nor native diode stages,
Native preparation must retain the immutable instance array received after
any required OSDI substitution through compilation.
A missing family requires no per-instance owner table. Preserve validation and
admission limits, cancellation, device order, typed failures and the exact
receipts and binding of every present family. Exercise passive circuits, each
family alone, mixed circuits and OSDI through the existing public paths.

## PR17 netlist text work

On the host CLI, charge the encoded payload of each retained frontend string
without per-byte synchronization when its complete cost is known and admissible.
Keep the scalar accounting order at every local or shared limit, including the
first rejected kind, consumed prefix and original invocation cause. Preserve
cancellation, UTF-8 byte counts, peak storage, exact receipts, numerical limits
and all existing callbacks for controls that do not opt in. Verify refusal
before publication, successful replay and end-to-end CLI time on the same RC inputs.

### Independent noise power range

For finite solved transfers and nonnegative source densities, return the
representable channel and total PSD, input-referred PSD and band RMS even
when a squared gain or the integrated variance is outside binary64 range.
Distinguish a true zero transfer from a range failure. Reject a positive
published quantity that rounds to zero or infinity with an explicit analysis
error. Validate against resistor thermal noise through an ideal voltage gain,
including a subnormal output and finite input density.

## Waveform CSV numerical replay

[SPICEIO](Sources/CoreSpiceIO/DESIGN.md#waveform-csv-precision) with explicit high precision must retain
every finite binary64 sweep coordinate and projected real or complex
component across CSV save and reload. Adjacent coordinates remain distinct.
Verify signed zero, subnormals, extreme magnitudes and adjacent points
through the public API. Compare CLI batch and prepared --binary64-csv exports against
binary RAW for real and complex sweeps. Keep projection, column order,
units and the existing failure and publication rules. This is a stateless
format selection. It does not recover precision discarded before projection.
Preserve the existing display default and 15-digit boundary regression.
Reject duplicate CSV choices and incompatible tables without publication.

## Initial exterior proof acceptance

[InitialCover](Sources/CoreSpice/NativeExecution/PrescribedVoltageInitialCover/DESIGN.md#exterior-proof-authority)
owns the package boundary. Accept conditional proofs only for their actual
preparation, equations, strong plane, source and dynamic parameters, and exact
reduced target. Untrusted scalar bounds confer no authority. A bounded-entire
initial enclosure requires a separate derived history theorem. Preserve
noncompact families and missing tail evidence as distinct outcomes.

| Invariant | Regression |
|---|---|
| Affine uniqueness, scope, outward enclosure | NativePrescribedVoltageExteriorExclusionTests covers non-dominant resistor chains, a substituted source/owner, omitted roots, singular and subnormal cases |
| History and finite coverage | Grounded RC versus isolated C, actual initial root, current residuals, charge evolution, incomplete and mismatched finite covers |
| Foreign models | Actual polynomial OSDI refuses a global affine or passive certificate |
| Cancellation and lifetime | NativePrescribedVoltageExteriorControlTests interrupts accountant callbacks, checks refusal causes, storage rollback and last-reference release |

The [lifecycle model](validation/InitialExterior/ObservationLifecycle.tla) checks
reservation, cancellation and release under both capacity configurations.
The [Lean lemmas](validation/InitialExterior/ExteriorAlgebra.lean) establish the
conditional algebraic implications. Runtime tests own the checks of actual
equations, floating-point bounds, accountant callbacks and storage lifetimes.

These checks do not replace PR20 full original-equation continuation, all-model
qualification, persistence or public API/CLI acceptance.

## PR20 continuation admission

For the same preparation and checked coordinate, source and charge inclusions,
admit an adjacent pair only at the exact represented real sum of start and
duration. Reject nonzero residuals even within a rounded enclosing interval.
Carry one common input law through the whole chain. A conditional chain may
omit families, but a family cannot change or appear or disappear at a join.
A checked family quantifies restrictions of the same global signal. Concrete
all-phase states at a cut must have matching ramp origin, duration and direction
until the rail is reached. Plateaus can start or end at their rail. A constant
history remains constant. Calendar time and each source root are immutable.

Check the public RC path against hidden positive and negative gaps, a rounded
exact sum, a changed clock phase, nonmatching phase states, missing families,
cancellation, quota refusal and lease rollback. Check the mathematical join
implication and the finite admission lifecycle separately from those tests.

## PR20 source and initial relations

Bind requests through [original case inventory](tools/PR20Verification/SPEC.md#original-case-inventory).
On each actual circuit preserve the compiled variables, all producer terms,
charge and forcing, including current through voltage sources and inductor
flux. Keep independent raw-to-active-to-global mappings and source identities.
Check any proposed reduced description against the complete original one.
An absent equation, altered coefficient or wrong owner invalidates it.

Exterior proof must cover the complement of the closed target under the
same parameters. Include equality faces conservatively. Recheck a strict
residual sign on each cell or keep the full relation on unresolved cells.
A model-local sign is insufficient without the other terms in that row.
The ordinary finite OSDI worker profile remains finite. A mathematical
exterior check has separate admission and no effect on accepted device state.
Check identical operands by register identity with a defined value, never by
matching outer bounds. Follow the admitted worker's zero exponent, signed
integer exponent and nonnegative real power domains. Preserve poles and
undischarged operands as explicit failures when demanded.

Preserve affine families, including inconsistent and free directions, when
solving linear differential-algebraic constraints. Verify source jets on the
specified smooth side, including algebraic and higher-order compatibility.
Report a missing derivative, rank obstruction, unsupported law or budget
failure separately. Confirm isolated capacitor, forced capacitor, lossless
LC, passive RC, pure algebraic, ideal source loops and parallel source
current cases through the prepared circuit. A history conclusion requires
a separate entire-time argument and the original state relation.

An autonomous, purely algebraic response requires no eliminated currents,
no storage derivatives, no native model memory, no time or analysis-mode
dependence and no time-varying forcing. Require a complete finite cover at
the same target and all exterior cells. Every time slice is then a root,
and each certified root gives a constant entire response. Retain every
included root, with its original axes. Reject an inner target missing a
root, including the compiled hidden root at 100. Do not infer this
conclusion for a dynamic model or by choosing one operating point.

For an exact finite continuous PWL history, keep the complete initial
relation immediately before time zero. Verify both infinite constant
tails and every intervening affine segment and knot. A local DC solution
at zero does not override a later incompatibility or unbounded terminal
forcing. Require every left state to admit a right continuation at the
same signed charge and flux. Expose the full pair relation at the origin.
Refuse insufficient work or breakpoint capacity without truncation.

Admit a separate uniform voltage enclosure for resistor-anchored passive
networks with arbitrary positive two-terminal capacitances. Cover all
continuous allowed input histories at the actual rails. Include singular
storage and capacitive feedthrough without assuming a bound from a sampled
slope. Refuse insufficient targets, incorrect storage masks and foreign
laws. Keep the sharper grounded-capacitance test independent.

For diagonal native storage with nonlinear autonomous OSDI residuals, derive
a uniform bound only from two complete exterior tests for every original
free coordinate. Reject a substituted signed charge or a dropped direction.
Require strict separation on the entire ray with other free axes unbounded,
using full prescribed voltage rails. Distinguish this necessary enclosure
from existence, forward coverage or a numerical integration result.

A native registered factory must not substitute the circuit being certified.
Exercise the public controlled preparation with a replacement descriptor
returning a concrete built-in bound device at the original location but
with changed physical parameters. Require explicit refusal by proofs.
Keep ordinary execution and independent SDK device acquisition unchanged.

For autonomous nonlinear OSDI storage check a separate necessary enclosure
of all bounded entire responses. Prove a signed original charge gap and a
strict full residual sign on overlapping half-spaces for each exterior
direction. The same original row must witness both. Do not assume a
positive or invertible charge Jacobian. Reject insufficient separation,
a missed equilibrium, invalid cuts, missing constitutive data or resource
exhaustion. No pointwise stored-charge or existence claim follows.
