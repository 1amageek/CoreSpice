# CoreSpiceCLICore

## Purpose and Scope

The [ExecutionPolicy component](ExecutionPolicy/DESIGN.md) owns explicit finite
caller admission profiles for both batch and prepared CLI entry points.

This SwiftPM library module owns batch/interactive SPICE execution and reproducible
run records. Parent: [CoreSpice](../../DESIGN.md). It has no child design units.

## Responsibilities and Boundaries

Session loads the production deck gate, resolves analysis options, lowers,
compiles and binds, then calls public analysis APIs. Domain physics belongs to
Devices and its evaluators. This change owns explicit BSIM4 preparation policy
and immutable qualification provenance throughout initial and repeated binding.

## Related Designs

| Design | Relationship | Contract Used | Summary | Cautions |
|---|---|---|---|---|
| [CoreSpice](../../DESIGN.md) | parent | CLI artifacts | Developer execution surface | Success records require actual execution |
| [IO](../CoreSpiceIO/DESIGN.md) | depends on | Resolved SPICEAnalysisOptions | One policy source | No implicit model work budget |
| [Lowering](../CoreSpiceLowering/DESIGN.md) | depends on | CompiledNetlist and exclusive session | Final scalar and circuit values | Profile, seed and limits are mandatory |
| [NativeExecution](../CoreSpice/NativeExecution/DESIGN.md) | depends on | Consuming concrete analysis APIs and completed facts | Executable ownership and preparation | No BoundDevice exposure |
| [Devices BSIM4](../CoreSpiceDevices/BSIM4/DESIGN.md) | depends on | Native registry and diagnostics | Original Level54 | Successful execution does not assert qualification |

Prepared CLI diagnostic adaptation unwraps `SPICESimulationPreparationError`
and preserves its first resource cause, exact-source failure, parser diagnostic
or resolver failure. Finite invocation and IO capacity errors have distinct stable
codes; messages retain configured/required quantities when supplied by their
owner. Text and JSON output use the same classification. `prepared --json`
accepts the ordinary exact catalog and emits only a completed identity/count
summary after numerical execution; failures use the existing failure record and
exit code 2. No resource policy is increased, no partial result is serialized.

## Architecture

`deck explicit option -> resolved options -> lowering + configured registry -> analysis -> run record`

## Contracts and Invariants

### Exclusive source evaluation and native execution

The CLI explicitly selects `CoreSpiceCLIExecutionPolicy.developerV1` or a caller
policy. Profile, seed, resolution limits, native preparation limits and invocation
resources are mandatory Session inputs. The finite developer policy is an
admission policy, not a hardware safety, speed or model qualification claim.
`--mos-profile` selects the input interpretation; `--seed` selects the root seed
(otherwise the named policy selects 1). Source numerical options remain explicit.

```text
Captured source -> CompiledNetlist (reusable immutable snapshot)
  -> new exclusive session per seed
  -> options -> lower -> analysis / IC / nodeset scalar slots -> finish
  -> immutable LoweredCircuit and numeric analysis settings
  -> fresh PreparedNativeCircuit per run -> consuming concrete analysis
  -> completed immutable facts -> observations / case publication
```

Session never retains executable devices or an expression evaluator. Analysis
fields and node assignments consume the same checked scalar slots as lowering,
before the exclusive session finishes. Monte Carlo reuses only the compiled
source snapshot and creates a fresh session and native owner for every seed.
DC sweep changes only the declared independent source inside the common native
owner; it cannot rebind MOS from parameter dictionaries. Completed phase facts
retain actual source values and selected preparation receipts. Preparation
diagnostics become batch evidence only after a concrete run succeeds. Case
publication resolves MOS origins through the compiled snapshot's checked origin
API and serializes receipt-owned final values; it never reevaluates expressions.
Generic MOS sensitivity refuses with `requiresFreshMOSResolution` until its
perturbations have a fresh source-resolution contract. Non-MOS sensitivity and
the existing broad CLI analyses keep their concrete analysis implementations.

The prepared adapter selects its IO transform ceiling from the named developer
temporary-byte ceiling (64 MiB), independently of the 16 MiB frontend retained
ceiling. The IO envelope for 8192 entries already requires 32 MiB before source
text; a smaller transform ceiling would reject every prepared invocation. Actual
IO and frontend reservations still share the finite resource owner, so their
combined temporary storage can fail below either individual envelope. No ceiling
is silently enlarged during execution.

Monte Carlo transient syntax does not support UIC. Successful MC fixtures contain
no unapplied IC intent; same-session IC scalar proof belongs to the direct frontend
fixture, and unsupported MC UIC is a parser failure rather than discarded intent.
The existing ParametricWaveformData contract requires identical axes across runs.
Seed-dependent schedules may resolve correctly yet fail ensemble validation; the
CLI preserves that typed refusal without resampling or claiming variable-axis
ensemble support. Its successful fresh-seed fixture uses expressions over the same
random binding that produce a common schedule, while geometry varies by seed.

A retained simulation output also retains native preparation and result capacity.
A rerun fixture releases that output before preparing again and retains only the
immutable input, explicit native limits and configuration identity. Retaining both
complete runs is subject to the same shared live-byte ceiling; rerun does not reset
or enlarge the original input's accounting owner.

The CLI does not execute build or qualification policy. The common native owner
owns optical graph construction and executable lifetime. Tests must prove fresh
MC values in circuit and analysis, frontend IC slot reuse, completed source-point facts, exact MOS
origins/final values, typed sensitivity refusal, and finite policy failure without
successful publication.

### Required selected-model receipts

Current BSIM4 run records retain instance diagnostics and preparation policy,
but do not provide the complete selected source/model/version binding needed by
[case-bound qualification](../../../ToolQualification/DESIGN.md).
The target record must derive that binding from the actual lowered and bound
instances and verified input sources, retaining effective geometry, temperature,
analysis profile and original result identity. It must not copy requested model
IDs or infer execution from included declarations. Rebinding observations belong
to their own execution phase. The same lexical declaration may resolve different
numeric model parameters in distinct subcircuit scopes; those consumed instances
belong to separate receipts rather than inheriting the first resolved map. Failed preparation or analysis cannot publish a
successful model receipt. Public CLI execution tests own this proof; changing
record structure alone does not establish the contract.

`LoadedSPICEDeck` retains the bytes consumed by parsing and the declaration
origin inventory. For non-MOS devices, `ResolvedDeviceModel.declarationID` carries exact
selected origins for semiconductor resistor and BSIM3/4 physical models.
`Instance.modelConsumption` separately records selected source models for all
flattened families and generated FET/URC elements, without altering physical
model-role maps. Unrecorded consumption is distinct from explicitly model-free
lowering and refuses canonical case emission.

`--case-output <directory> --case-id <id>` publishes captured inputs, actual
executable bytes, canonical model receipts and `execution.json` in one new,
immutable directory. Publication is bounded by the captured-input policy and
finite output byte budget. A failed/partial publication cannot produce a success
envelope; an existing directory is refused. CLI does not issue qualification.

The actual deck option bsim4stressiterations is the caller's positive UInt32 work
budget. Each exclusive Session evaluation resolves one options object used by lowering, native preparation and operating conditions. Each Monte Carlo seed has its own evaluation. The batch
record preserves effective policy separately from physical IR and retains BSIM4
completed-phase preparation diagnostics and immutable maintainer qualification
limitations. Each model record names a completed numerical phase; Monte Carlo seeds retain their own preparation diagnostics.
Missing/invalid policy, unprepared noise topology and invalid noise numerics remain
failed JSON records.

## State, Ownership, and Lifecycle

### Completed analysis phases

DC sweep updates only the independent source, and Monte Carlo resolves each seed in a new session. Preparation alone is not evidence of a completed phase. Session
retains the actual plan, consumed model/instance parameters, operating
conditions and seed/source overrides passed to each successful analysis. Phase
records are appended only after that analysis and its required observations
complete; failure or cancellation cannot publish a successful case envelope.
DC aggregate measurements retain their complete contributing point set. Monte
Carlo retains observations for every reported seed. Each observation binds only
to the completed phase(s) it consumed; source value and seed identity are
recorded in phase identity and effective instance conditions. Sensitivity case
publication refuses until its internal perturbations expose complete receipts.

The direct CLI case-output path consumes ToolQualification's canonical schemas
in the host CLI target only. IR, Parser, Lowering and IO stay independent from
ToolQualification. This path emits explicit case ID, actual executable/input
identities, original observations and phase-bound selected-model receipts; it
does not issue qualification or choose physical acceptance criteria. Captured
input availability and output publication are explicit, immutable and bounded.
Case-output v1 CLI policy admits at most 10,000 phases, 100,000 cumulative bound
instance records, 100,000 observation scalars and a conservative 64 MiB retained
history charge (128 bytes per parameter/observation entry plus UTF-8 identities
and vector storage). DC schedules and Monte Carlo iteration counts are admitted
before phase retention; aggregate histories fail before the next append. These
operational ceilings belong to CLI evidence, apply only when case-output is
requested, and may change with the same finite-budget refusal tests. Duplicate emitted metric identities refuse canonical output rather than replacing
a completed observation. Measurement identities, retained contributor handles and the repeated UTF-8 phase
inventory expansion are charged before insertion; a conservative JSON bound allows
six encoded bytes per UTF-8 byte plus finite numeric/reference envelopes. Publisher
pre-admits receipt input duplication, instance/model numeric maps, execution
metric-to-phase expansion and availability before serialization. Publication
admits at most 256 MiB including exact captured inputs, executable and all outputs.
Serialization materializes at the bounded output boundary. The destination is
published by exclusive atomic rename only after canonical execution/receipts and
availability inventory exist; partial staging cannot be mistaken for a case.
Cancellation is checked per retained instance/output boundary and immediately
before final rename, with staging cleanup on refusal.
Source capture follows the IO contract rather than a second CLI-owned reader.

Public CLI tests must exercise actual static model calculations, DC source updates and
different Monte Carlo seeds, plus failure/cancellation/missing origin and
incomplete output publication. Primary/oracle assessment and direct host/release
consumer migration are separately verified by their owners.

Session is a caller-owned value. Bound model shared state retains its existing
common Mutex owner; CLI introduces no mutable global or platform synchronization
branch. Each public analysis owns cancellation and transient-session cleanup.

## Failure, Concurrency, and Constraints

No unknown version/model failure becomes a successful fallback. CPU SparseLUSolver
and ComplexSparseLUSolver are the actual electrical execution path in Session;
merely importing Backend does not execute Metal. This evidence is host CPU only.

## Verification and Change Impact

CoreSpiceCLITests owns actual batch success/effective-policy records and typed
missing/invalid/version/noise failures. CoreSpiceBSIM4IntegrationTests owns public
analysis/session proof. Revalidate existing options/CLI consumers after convergence.

## BSIM4 Noise Execution Provenance

The same resolved SPICEAnalysisOptions noise-preparation choice reaches lowering
and every bind, and is recorded in the batch execution record. Parsed .noise
executes actual public NoiseAnalysis and publishes output/input densities and
integrated output RMS through the existing waveform conversion. Typed refusal
for late unprepared topology, invalid modes/gains/numerics and cancellation
remains failure. Mode1 qualification metadata is never promoted by execution.

## Prepared Native Command

`prepared` explicitly captures declared catalog files once under finite read,
copy/hash and invocation policies. Include/library route arguments grant exact
lookup availability. Parsing, context, source settings, binding and numerical
dispatch belong directly to the [IO preparation](../CoreSpiceIO/SimulationPreparation/DESIGN.md)
and [NativeExecution](../CoreSpice/NativeExecution/DESIGN.md) owners. The CLI has no
prepared-lane numerical dispatch algorithm and no implicit filesystem include search.
The same retained native owner is executed after preparation; an immutable output
reports computed identities and actual completion counts. Ordinary batch and interactive analyses use the same source evaluation primitives and native preparation owner, while retaining their broader analysis grammar.

The CPU same-owner behavior, real catalog/library parse, and original-file mutation
refusal are verified by
[PreparedCLIExecutionTests](../../Tests/CoreSpiceNativeExecutionTests/PreparedCLIExecutionTests.swift).
The finite CLI developer policy is versioned in the command, enters effective
native configuration identity, and does not claim workload/model qualification.

## Source Diagnostics and Actual Execution Admission

Batch and REPL consume the source-admitted deck defined by
[IO](../CoreSpiceIO/DESIGN.md#source-intake-and-selected-execution-admission), retain
whole-source diagnostics and use actual options/overrides/seed in one lowering and
binding path. Included unsupported declarations remain diagnostic facts and cannot
produce model receipts without actual selected execution. Root blocked controls
continue to fail at intake. Unsupported selected model versions now expose their
actual numerical preparation code; source coverage is not that authority.

Case publication uses the same captured input graph and actual completed phase
instances. A successful ideal circuit with unused Q/C definitions has model-free
receipts; selecting unsupported Q/C must produce no completed case. CLI tests own
these actual execution boundaries and the unsupported-version diagnostic migration.

### Numerical fixture capacity versus policy ceilings

Source `tranmaxscalars` remains the explicit saved-scalar operation ceiling. It
does not request allocation of that many values. The fixed CLI byte ceilings are
unchanged; [native execution](../CoreSpice/NativeExecution/DESIGN.md#incremental-result-capacity-ownership)
admits preparation and actual result capacity separately. The numerical regression
fixture retains its original finite policy and input digests. Complete validation
runs all CoreSpiceCLITests, including the real executable's 31-case regression
corpus, without a numerical-suite exclusion or fixture-cap reduction.

Both ordinary and prepared CLI adapters pass the resolved numerical matrix
dimension ceiling into native preparation. A source override is preserved rather
than hidden behind a second hardcoded 256-row ceiling. The named default remains
256, and every requested topology still has to fit the unchanged native byte
ceiling, temporary ceiling and shared invocation quota. Dimension is counted
using non-ground MNA rows; policy maxima do not allocate a maximum-size matrix.
MOS private rows come from the single prepared receipt before compiler admission;
the preparation byte envelope does not increase logical matrix dimension.

## BSIM4 4.5 Run Diagnostics

Completed phases retain a separate `CoreSpiceCLIBSIM45Record`: phase, instance,
preparation implementation identity and original bounded diagnostics. Native
records are projected to host Codable values only at the artifact boundary. No
Codable dependency enters the portable evaluator. Unsupported original versions
fail schema admission before execution artifacts can be published.

The completed batch record uses schema v3: `bsim45Models`, `diodeModels` and
`diodeResolutionProfile` are required. Empty model arrays explicitly denote runs
without that family. The v3 fixture and actual CLI round-trip tests consume this
shape; missing evidence is a decoding failure. No legacy compatibility decoder
is provided. Prepared completion uses its separate strict schema2.

## D3 Resolution Diagnostic Lifetime

The [diode resolution owner](../CoreSpiceLowering/DiodeResolution/DESIGN.md)
defines bounded source-backed failures. The direct CLI lowering path transfers
its frontend reservation into the IO diode failure wrapper before throwing, so
accounting survives until diagnostic conversion releases its compiled source.
07C supplies the explicit developer/override diode profile and checked numerical
preparation described below.

## 07C Diode and Original Evidence Admission

Parent CLI composes [DiodeEvidence](DiodeEvidence/DESIGN.md) and
[MetricEvidence](MetricEvidence/DESIGN.md); their documents own schema projection
and original metric definitions. developerV1 explicitly selects genericDiodeV1,
with --diode-profile coreDiodeV1|genericDiodeV1 override and a retained finite diode
preparation envelope. Both ordinary/REPL and prepared command pass that profile
into the same source lowering; every numerical operation passes its actual DC/AC/
transient/noise capability union into preparation. No descriptor bypass is restored.

```text
capture/compile -> freeze conditions -> resolve selected profile -> prepare/consume
 -> complete actual analysis -> typed receipts + metric definitions -> atomic publish
```

Generic op/DC/AC/tran/noise/TF/PZ/Fourier/seeded MC retain their existing concrete
algorithms. DC and AC sensitivity create role-qualified checked numeric diode
perturbations and fresh executable owners; original declaration/environment identity
is retained as the basis, while perturbed ordered-source evidence is explicitly
false. The existing source-level MOS sensitivity refusal remains independent.
Case sensitivity remains an explicit refusal until complete perturbation receipts
exist; it never emits a successful original case containing baseline-only receipts.
Unsupported model law/features, limits, cancellation and failed numerical schedules
publish no completed model/case receipt. The prepared-source command retains its
existing op/DC/transient schedule subset, while the common native API supplies the
other existing analyses. No portable numerical or physical qualification is implied.

Verification: DiodeCLIAdmissionTests owns actual ordinary/prepared success and
unsupported/refusal/reload; PreparedDiodeNativeExecutionTests owns exact native
settings digest, typed executed receipts and retained-source rerun; existing case
and CLI suites recheck affected original publication. Actual built binary commands
execute the declared supported analysis matrix and inspect generated/reloaded output.

## S3 OSDI Native CLI Adoption

```text
explicit --osdi-catalog schema1 JSON -> checked host catalog + exact artifacts
 -> explicit typed lowered N instances -> same NativeCircuitPreparer
 -> same DCAnalysis .op -> waveform + completed exact binding records
```

The optional catalog is a host input carrying exact artifact reference/path,
descriptor selection, model/instance-scoped typed assignments, explicit previous
state, and finite loading/preparation/evaluation policy. The native host owner
acquires artifacts without invoking a compiler. Batch and prepared commands
supply the same typed values to source lowering and native preparation; .op is
the only admitted OSDI analysis. Unsupported analysis, unknown catalog schema,
artifact drift, wrong descriptor/type/scope or numerical failure cannot publish
a completed OSDI output.

Completed records derive exact artifact/descriptor/scoped assignments, actual
frozen Kelvin environment and preparation identities from the consumed native
owner. Host JSON projection is separate from portable IR. Saved records are
inspection evidence; rerun requires fresh checked native preparation from the
retained source and catalog. Tests execute both command paths and reload actual
waveform/JSON artifacts; source parsing or record shape alone is insufficient.

### S3 Generic Catalog and Completion Records

Catalog schema1 requires `libraryRootPath`, `stagingParentDirectory`, exact
`artifacts` (reference, relativePath and accessBudget), `instances` (exact normalized
flattened instanceName, modelName, artifact reference, descriptor index/name,
modelParameters, instanceParameters and previousState), loadLimits,
evaluationLimits, maximumInstanceCount, maximumAdapterBytes and tolerances.
Parameter entries explicitly state name, scope, type and value. No device-family
enum or inferred numeric kind is introduced. The named CLI input ceiling is 4 MiB;
all foreign load/workspace bounds remain explicit catalog inputs. Root paths are
absolute availability; artifact relative paths remain capability-scoped.

Batch and prepared accept `--osdi-catalog`; prepared additionally accepts `--csv`
to save its actual completed waveform. Existing non-OSDI output schemas remain
unchanged through optional additive `osdiModels`. Every emitted OSDI model record
has strict schema1 and profile `nativeOSDI.op.v1`, and projects completed native
execution facts: exact artifact/descriptor, typed requested and actual resolved
parameters, explicit previous state, effective Kelvin and raw-node/global-row
mapping with units. Optional `osdiVariables` joins actual compiled rows to observed
source net/branch identity, units and actual finite values from the completed full
waveform before output projection. Saved raw/global candidates therefore do not
depend on CSV display-column order, omitted variables or display-name inference.
Existing `.save`/`.print` selection and ordering remain waveform presentation
semantics. A subset/reorder regression verifies both retained complete values and
the separately selected CSV. Requested catalog entries alone cannot create receipts.
Only actual `.op` is admitted; Monte Carlo and case qualification publication are
outside this initial profile and fail explicitly. Completed records are inspection
evidence; rerun requires fresh digest-checked native acquisition.

Catalog/schema/type/descriptor/artifact/analysis failures occur before waveform
publication. Retained runtime configuration opens and closes a fresh root
capability per load. Tests use bounded subprocess polling and never perform a
redundant blocking `waitUntilExit` after observing termination. Available-family
execution evidence is scoped to its exact artifacts; missing SOI source permission
continues to block an all-four-family qualification claim.

## S4 Complete OSDI Analysis Evidence

This section supersedes the S3 operating-point-only admission. The unchanged
schema1 typed catalog feeds the same NativeCircuitPreparer and existing AC,
Transient and Noise analyses. Prepared dispatch consumes the IO analysis contract;
CLI never computes model equations, integration history or noise transfer.

```text
exact source/catalog -> native analysis -> actual OP + outer completed phases
 -> full pre-projection execution record -> selected CSV + canonical JSON
 -> strict reload -> explicit raw-node/global-row joins
```

Dynamic model records use schema2/profile `nativeOSDI.analysis.v2`; schema1
operating-point records remain readable. Phase and instance jointly identify a
receipt. Dynamic execution schema1 separates compiled row identity from waveform
observable columns. AC stores both complex components at every frequency;
transient stores every actual saved sample and accepted integration context;
noise stores actual OP, source index/name/endpoints/residual unit/raw PSD and
output contribution, input quantity and integrated output noise. Noise observable
indices never stand in for circuit rows. UIC retains no fabricated operating point.
Every value comes from completed results, before `.save`/`.print` projection.
Selected identity CSV columns retain explicit indices into that full waveform.
Existing transformed AC controls retain their actual projected descriptors and
complete computed values separately, without inferring a compiled row from a name. Reload
rejects unknown versions, missing/nonfinite values, mismatched dimensions, duplicate
rows/phases/channels, invalid coordinate order and incomplete model mappings.
Noise coordinates must be positive Hz. Canonical source residual units follow
the actual endpoint row quantity (V to A, K to W, branch A to V); ground-only
channels retain their declared unit. Channel output sums and trapezoidal RMS
integrals must agree with saved totals within 64 machine epsilons per arithmetic
term, allowing accumulation-order roundoff while rejecting changed internal links.
These checks do not replace independent model or physical verification.
Transient time-versus-step consistency follows the authoritative
[TransientResult](../CoreSpiceAnalysis/TransientResult.swift) representation bound:
64 machine epsilons times the larger absolute accepted time or step width.
Subtracting adjacent floating-point timestamps is not an exact reconstruction of
an independently retained adaptive step. The original 677-point BULK trace
contains 152 steps rejected by a relative-step-only comparison despite satisfying
the result owner's time representation contract. Saved coordinates must still
exactly match accepted step times, remain strictly increasing, and have finite
positive step widths. Altered widths/timestamps fail reload; no numerical,
allocation, point-count or integration accuracy tolerance is enlarged.

The versioned CLI evidence envelope permits at most one million scalar components
including coordinates, OP, step contexts, raw noise PSD and extra transformed
projection values. Metadata permits 8192 entries per collection and eight MiB
of UTF-8 names/parameter text; JSON escaping is bounded by six times that text
and 64 bytes per numeric component. Checked admission precedes materialization. Numerical,
source and native resource limits remain independently authoritative. Retaining a
plain inspection record cannot authorize execution. Repeated runs release prior
native outputs and use original input, policy and fresh digest-checked library
acquisition. Cancellation and failed PSD/setup/analysis emit no completion or CSV.

Production persistence remains JSON and CSV. Tests compare actual saved/reloaded
real and complex components, units, complete raw/global mappings, OP, accepted
steps and noise channels against the independent S4 oracle for all four exact
model artifacts. Reverse-bias negative PSD references remain explicit failures.
The unchanged UIC counterexample and affected existing CLI regressions recheck
source-to-analysis behavior. No model-family switch or new RAW reader is added.

### Frequency-analysis initial guesses

Ordinary parsed AC/noise and explicit AC overrides forward the same resolved
`.nodeset` voltages to their nested DC solve as prepared execution. Source guesses
remain initial values, never imposed operating-point results. The behavioral
witness uses a one-node resistor/current-source input with a nonzero exact guess
and an explicit one-Newton-iteration budget: the source succeeds with its guess
and fails without it, proving the initial OP path rather than only a final value.
The existing AnalysisSetupTests owns this small built-in-device regression.

### Nested operating-point observations

A completed OP phase consumes the actual nested DCResult waveform. AC/noise/
transient outer phases consume their own completed waveform. The case collector
never labels an outer final sample as an OP observation. The existing BSIM4 4.5
transient source fixture witnesses the distinct initial and final gate values;
Monte Carlo checks exact OP/outer phase order, per-seed receipt equality and fresh
geometry between seeds. This is an observation binding contract, not a second
analysis or a model calculation.

## S4 Precision Transient CLI Composition

[Precision evidence](PrecisionEvidence/DESIGN.md) owns the versioned canonical
high/low CSV companion; ordinary display CSV retains its existing projection and
precision. CLI composition consumes the Native precision contract and the
validated compensated transient result; it does not evaluate model equations or
reconstruct missing low components.

```text
catalog schema2 + exact captured source + caller execution budget
  -> fresh local artifact source + Native precision preparation
  -> completed transient + actual equation policy + cold model receipts
  -> full precision JSON -> rounded display CSV / canonical paired CSV
  -> bounded strict reload -> source, configuration, row and component-bit checks
```

### Inputs and Authority

Catalog schema1 and its ordinary developer policy remain unchanged. Schema2
requires `transientPrecision`: exact worker reference, capability-relative worker
availability and access budget, semantic and numeric profile digests, all
`OSDIPrecisionOptions` fields and precision bits. It also requires an explicit
`executionBudget` with positive finite UInt64 ceilings:

| Field | Owner and use |
|---|---|
| `maximumNativeAllocationBytes` | Native aggregate admission |
| `maximumLiveOwnedBytes` | Source and retained-output live ownership |
| `maximumTemporaryBytes` | Source transforms and serialization coexistence |
| `maximumHashedBytes` | Host SPICE capture, canonical configuration and CLI output-reference digest work |
| `maximumEvidenceBytes` | Serialized complete JSON and paired companion |

Both batch and prepared apply these caller values before creating their source
resources or Native limits. Existing numerical, work and element limits remain
the existing selected policy. Values are not silently enlarged from developer
defaults. Worker availability uses `SPICEOSDILocalArtifactSource`; the retained
source value owns no open descriptor or root capability. Every acquisition owns
its fresh session and root cleanup. Retained reruns reacquire the original exact
worker and model with the same explicit policies.
The schema2 CLI profile admits source-declared transient analysis only. Batch
uses the same typed prepared composition over its already captured source owners;
it does not reread source paths or recreate Native configuration hashing.

### Durable Precision Record

Precision transient completion uses batch/prepared envelope version4 and
`osdiExecution` version2. Its required `precision` version1 block contains the
following fields; ordinary execution version1 remains readable.

| Field | Meaning and source |
|---|---|
| `configurationSHA256`, `algorithmIdentity`, `solverIdentity` | Actual completed Native configuration, algorithm and solver |
| `legacyBaseDigest` | Native-owned base commitment for cold configuration verification |
| `executionBudget` | The five explicit caller ceilings |
| `sources` | `rootKey`, unique `captures` and ordered actual `occurrences` |
| `settings` | Actual selected analysis, seed, convergence/transient settings, numerical limits, initial conditions and node sets |
| `equationPolicy` | Completed transient rows with kind, variable and equation absolute tolerances |
| `coldModels` | One actual precision preparation receipt per instance |
| `solutionLow`, `highBits`, `lowBits` | Full point-major compiled-row components; existing `real` is high |
| `coordinateBits` | Original binary64 endpoint bits; endpoint low is explicitly zero |

Each source capture has `key`, complete `reference` and exact `bytes`; occurrences
retain source key, occurrence/parent IDs, statement byte offset and ordinal,
dependency kind and selected/parent sections when available. Prepared uses the
actual checked-source owners and occurrence collection. Batch retains the actual
loaded capture owners and dependency events once. Exact source bytes, rather than
inferred R/C/L/source values, allow an independent reader to replay the source.

Each cold model has `instanceName`, `program`, `workerReference`,
`numericProfileSHA256`, `options` and `precisionBits`. `program` contains
`modelReference`, `descriptorIndex`, complete `topology`, `programBytes`,
`setupBytes`, `programSHA256`, `setupSHA256` and `semanticProfileSHA256`.
The existing completed model records provide raw-node/global-row mapping and
units; the precision program topology provides the active/raw mapping. Cold
receipts occur once per instance, not once per phase or accepted point.

`bytes`, `programBytes` and `setupBytes` are typed Data encoded as canonical base64
JSON strings, not arrays of JSON numbers. Reload bounds the encoded and decoded
length before allocation, validates canonical encoding, byte count and SHA-256,
and rejects incomplete or mismatched receipts. Lower-owned arrays remain retained;
one charged Data conversion occurs only at this cold artifact boundary.

Accepted steps retain their existing endpoint, method and high interval fields,
plus `timeStepLowComponent`, `previousTimeStepLowComponent` and the original bit
patterns of every time/interval component. Public compensated-value operations
validate normalized pairs and the exact difference of the selected binary64
endpoints. A high-plus-low sum is never substituted for either component. An
actual ordinary nested OP keeps its declared binary64 representation; no precision
OP or phase count is fabricated. Completed transient equation tolerances come
from `NativeCircuitExecutionFacts.equationPolicy`, not units or defaults.
The first accepted step requires backward Euler with no preceding interval.
The optional previous interval describes available integration history, as defined
by the [Analysis owner](../CoreSpiceAnalysis/DESIGN.md). Later backward Euler may
have no history after a reset; trapezoidal requires it. Whenever supplied, the
complete high/low interval and its bits equal the preceding accepted interval.
The actual preceding interval always remains available in that earlier record.

The completed outer envelope converts its checked source, settings, ordered rows,
equation policy and cold model projection to Native-owned configuration facts and
calls `NativePrecisionConfigurationVerification`, whose commitment is owned by
the [Native contract](../CoreSpice/NativeExecution/DESIGN.md#native-owned-precision-configuration). CLI does not reproduce its
framing or replace it with a JSON checksum. Intrinsic execution-body decoding
checks geometry and local links; only outer decoding with completed model receipts
performs full Native configuration verification. The expected artifact digest
remains the external authenticity boundary. Ordinary Native identities are unchanged.

### Presentation, Ownership and Refusal

Full JSON is authoritative for complete paired coordinates, source, configuration,
model receipts, names, units and accepted history. Existing waveform/CSV output
is explicitly a rounded binary64 presentation. An optional `--paired-csv` companion
stores complete canonical rows by default or an explicit identity-row subset/order.
Display-derived differences, magnitudes and phases do not acquire invented low
components. The companion uses the same configuration digest and explicit row
indices; CLI atomically saves, reads, decodes and checks every component bit,
endpoint and row against full JSON before claiming a completed artifact.

Admission counts retained source bytes, cold program/setup conversion, complete
pair/bit arrays, metadata, JSON escaping/base64, selected companion buffers and
save/readback coexistence before materialization. Native/adapter and source
budgets remain independently enforced. `maximumEvidenceBytes` bounds serialized
evidence, not the process RSS. Inspection reload cannot authorize resumed runtime
state; execution requires fresh checked preparation.
Every source occurrence's repeated key/section metadata contributes to the
serialization bound. Before decoding any numeric plane, aggregate high/low/bit
ownership is admitted together with retained source and cold bytes. Per-plane
limits cannot substitute for this aggregate check.

Unknown versions, missing components or receipts, nonfinite/unnormalized pairs,
bit/value drift, exact-interval mismatch, duplicate/missing rows, source or digest
drift, configuration mismatch, invalid policies, resource exhaustion, cancellation
and worker/setup/cleanup failure cannot emit a completed precision record or paired
companion. Primary and cleanup causes remain observable through Native failures.

### Verification and Change Impact

The OSDI CLI target owns actual batch/prepared executable paths for all four exact
models, full JSON/paired CSV save-read comparisons, source/configuration binding,
sub-ULP and signed-zero components, endpoint/interval audit, selected/reordered
rows, fresh retained-input rerun and repeated-run ownership. Focused corruptions
change each internally linked field and must fail strict reload. Actual worker,
model, capability, budget and cancellation failures must publish no completion.
Independent replay consumes the exact saved sources, actual equation policy,
program/setup, row mappings and complete pairs. Existing ordinary CLI regressions
verify compatibility after source freeze. Changes to Native precision receipts,
compensated result validation or the paired codec require rechecking this
composition; lower numerical qualification is not duplicated here.

The conservative JSON bound includes variable complete-envelope metadata (invocation,
producer, artifact descriptors, measurements and display variable names) before
encoding. Precision records contain no legacy model evidence. Prepared publication
serializes and strictly reloads the complete record before writing companions;
batch serialization failure removes this attempt's published precision outputs.
Compiled row name, kind and unit are mapped directly to Native's ordered
`CompiledRow` facts and verified with the same configuration commitment.

Precision publication preflights resolved local path identities and existing file
identities before writes. Source captures, the catalog, model images and worker
are protected inputs; distinct output roles cannot alias each other. Output data
is staged, charged for digest work on the original shared resource owner, and
referenced in a complete strictly reloaded JSON record before publication. Batch
uses this gate with or without JSON presentation. The Session retains only the
actual prepared input/limits/runtime for a fresh same-analysis Native run; failed
reruns preserve the prior complete observation and its ownership reservations.

The precision profile publishes immutable outputs: an existing destination is a
 typed refusal. Ordinary overwrite behavior is unchanged. Each precision command
uses fresh output paths; an OS no-replace hard-link publication guards the final
check against races and filesystem name aliases. Rollback removes only links
created by that attempt. Staging files remain private siblings until the complete
record has passed serialization and strict reload.

Model and worker acquisition hashes belong to their explicit artifact access
page/byte/work budgets; program/setup hashes belong to precision program/mapping
caps and bounded evidence validation. Those lower APIs do not consume the Host
source-accounting owner, so `maximumHashedBytes` is not a global hash-work claim.
See the [Native execution](../CoreSpice/NativeExecution/DESIGN.md) and
[OSDI adapter](../CoreSpiceOSDI/DESIGN.md) acquisition contracts.

`previousTimeStepSeconds` and its low component describe available integration
history, not an unconditional chronology link. Analysis resets that availability
after a breakpoint and uses checked backward Euler; later BE steps may therefore
carry all previous-interval fields absent. TR requires the complete previous pair,
and any supplied pair must match the preceding accepted interval bit for bit.
The accepted-step endpoint sequence independently retains chronological history.

### Canonical DC persistence

Prepared and batch completion envelopes include `nativeDCResult` for completed
compensated operating-point and source-sweep analyses. Binary64-only records retain
their existing envelope versions; the native stored value is available directly. New envelopes carrying this field use
schema version 5; legacy versions remain readable with their existing binary64
semantics. Version 5 requires the DC field and matching completed analysis/point
counts. The field uses the NativeExecution-owned stored DC contract and preserves
normalized high/low bits independently of waveform projection. Actual batch OP
retains its `DCResult`, and source sweeps retain every point before conversion.
Existing run input/configuration identity owns provenance; the DC value does not
duplicate those identities. No OSDI transient precision receipt is attached to DC.

```text
actual CLI OP / DC sweep -> retained canonical DC -> v5 JSON -> strict reload
                       -> projected waveform -> ordinary CSV (binary64 display)
```

CSV / RAW / waveform summaries contain projected binary64 values; canonical JSON
is required to recover compensated DC state. Roundtrip tests exercise the actual
batch and prepared paths plus malformed pair/dimension rejection and legacy read.

Batch DC coordinates use the [IO preparation](../CoreSpiceIO/SimulationPreparation/DESIGN.md#shared-inclusive-dc-schedule)
shared inclusive numeric schedule. The same source therefore resolves to the
same coordinates in batch and prepared output, including decimal endpoints;
nongrid stops never add an overshooting point.

### Sparse solver execution identity

Actual batch and prepared-command completion summaries emit the real sparse
solver's `CoreSpice.SparseLU.SwiftCSC.v2` identity. The optional additive field
is absent on legacy records and remains nil on reload; explicit unsupported
identities are rejected. A batch summary's solver field does not manufacture
Native source/configuration commitments: ordinary Session batch provenance
continues to bind captured input artifacts and invocation, while the prepared
command retains its actual Native source/configuration identity. Precision replay
requires the new identity in both the Native facts verifier and CLI gate. JSON
capacity framing admits the additional field before encoding.
