# Sparse PEX Qualification

## Purpose and Scope

Qualify Native CPU sparse execution against retained extracted interconnect and
independent numerical references. Parent: [CoreSpice](../../DESIGN.md#true-sparse-pex-qualification).
No children. The external GPL OpenSTA corpus is not vendored here.

## Responsibilities and Boundaries

Own strict source conversion, explicit electrical test boundaries, retained
edge/source/deck identities, cold subprocess measurements, and complete numerical
comparison. Do not claim original logic-cell behavior, foundry qualification,
Metal, WASM, Embedded, or sparse generalized eigensolving.

## Related Designs

| Design | Relationship | Contract Used | Summary | Cautions |
|---|---|---|---|---|
| [Package](../../DESIGN.md) | parent | True Sparse PEX Qualification | Corpus and acceptance boundary | Replicas are scaling fixtures |
| [Factorization](../../Sources/CoreSpiceCompile/SparseFactorization/DESIGN.md) | depends on | Sparse counts and bounded execution | Actual numerical implementation | Managed bytes are not RSS |
| [Sparse execution](../../Sources/CoreSpiceAnalysis/SparseExecution/DESIGN.md) | depends on | Cumulative run budgets | Native execution | Failures remain failures |

## Architecture

```mermaid
flowchart LR
 SPEF[External exact SPEF] --> Prepare[Strict parse and mirrored-cap check]
 Prepare --> Edges[Retained mapped edges and boundary receipt]
 Prepare --> Decks[Identical OP AC transient noise decks]
 Decks --> Old[Frozen baseline subprocess]
 Decks --> New[New subprocess]
 Decks --> Oracle[Independent ngspice]
 Old --> Evidence[Time RSS complete CSV and JSON]
 New --> Evidence
 Oracle --> Compare[All values and original-edge KCL]
 Edges --> Compare
 Evidence --> Compare
```

## Contracts and Invariants

`prepare.py` accepts only SHA-256
`775b511037d1b3bd3ed7fc7b85561e7496bef80ff5ee0f65c46842ce7fa9135b`.
The source is OpenSTA commit `dc5ccd2d6941289a6a7d3c918b10b493f44a7f56`,
`examples/gcd_sky130hd.spef`, GPL licensed. Validate PF/OHM units, 288 nets,
1,478 mapped nodes, 1,190 resistors, 1,478 ground caps, 3,208 coupling records
forming exactly 1,604 equal-valued pairs in the two endpoint-owning nets, and 646 sink connections.
CAP coupling endpoint order does not identify the owning net; CONN, ground caps
and resistor connectivity determine ownership. Preserve exact decimal edge sums and verify each declared net capacitance within
the source's decimal rounding. The exact cell-output/port-input CONN node drives
each net. Every other connection gets an explicit 1 megohm sink termination.
Nonuniform DC sources, one AC aggressor with all other drivers AC zero, and finite
PWL transitions excite interconnect and coupling. PWL sources omit redundant
DC tokens: their first PWL value defines the identical DC bias, matching the
exclusive-waveform binding contract while retaining AC amplitude. `prepare.py --work` selects the
retained deck's numerical-work ceiling and records it in `edges.json`; it changes
admission only, not electrical values, tolerances or sampling. Baseline/new timing
comparisons use the identical exported deck, including that explicit ceiling. Zero-valued source caps remain
in edge evidence but are omitted from SPICE device declarations.

Each replica is electrically disconnected from other replicas and retains the
same topology and source pattern. A replicated network measures scaling, not a
larger independent extracted design. Analytic path/grid fixtures use graph
Laplacian eigenmodes and have a separate closed-form reference.

## Runtime Flows

`cold_run.py` launches each executable in a fresh process group through
`/usr/bin/time -l`, saves exact command/executable/deck identities, stdout, stderr,
return status, wall time and peak RSS. After leader completion, remaining owned
process-group members receive SIGKILL even if the leader exited during SIGTERM.
The leader is reaped with a bounded wait; regression verifies an ignoring descendant
cannot survive that path.
The same retained deck, CSV output and JSON/audit settings are supplied to both
executables. Optional CLI-only `--execution-profile` forwards an explicit absolute
profile path and retains its exact byte count/SHA-256 in the runner receipt. Profile
content drift during execution invalidates completion. Default CLI, probe and
ngspice invocation behavior remains unchanged. A refused/timed-out run is never
assigned fabricated timing/results.
`verify.py` reads every CSV row and complex pair, compares every node against
ngspice against the exact complete expected node-voltage and source-current set.
OP requires one point, AC requires the complete retained sweep grid, and transient
requires the retained start/end and maximum output gap. Comparisons use matching
coordinates (linear interpolation only for adaptive transient grids), and evaluates independent original-edge DC/AC KCL at every non-driver node.
Transient comparison tolerance is explicit and interpolation is reported;
transient KCL is not inferred from interpolated derivatives.

The probe's `--matrix edges.json output.json frequency iterations` mode stamps
retained R/ground-C/coupling-C and ideal-driver MNA directly into CSR, using source
DC values at zero frequency and complex AC values above zero. It factorizes/solves
once cold, then refactorizes the same numeric matrix and solves into the same
caller-owned result for the requested warm iterations. Each measured factor/solve
is followed outside its timing interval by an independent compensated original-CSR
residual check. Original matrix/RHS/solution buffers remain owned by this mode;
solver work/storage admission uses one finite invocation owner. Reports retain
actual kernel fill/capacity/work/cache/pivot/allocation counters at every phase.
Matrix mode excludes Native frontend, device binding and waveform output and is
not end-to-end qualification. Kernel managed payload and external process RSS
remain distinct measurements.

## State, Ownership, and Lifecycle

All outputs go to a caller-selected new directory. Source paths are availability
metadata; content hashes establish identity. Child process groups belong to the
runner until reaped. The Swift probe captures exact source bytes through the
public preparation API, executes a bounded Native run and saves/reloads every
waveform value before publishing its receipt. No global mutable state is added.

## Failure, Concurrency, and Constraints

Malformed topology, ambiguous drivers, mismatched mirrors, missing values,
nonfinite results, invalid subprocess completion and tolerance violations fail
explicitly. The runner is sequential to avoid resource interference. Python
standard library only; the Swift probe uses existing package products. Resource
limits are caller inputs and are reported with measurements.

## Verification and Change Impact

`test_prepare.py` owns malformed-unit/mirror/mapping/driver rejection and original
corpus receipt checks. Native tests own analytic coupled RC DC/AC/transient/noise,
bounded failure and result ownership. Their source-transform admission is 128 MiB:
the existing frontend preflight includes 4,096 bytes per admitted element and
64 times the source bytes; the 20,000-element fixtures requested 82–88 MiB.
The analytic fixture retains a 64 MiB resolution budget for the simultaneous
compiled source, scalar-slot/job tables and evaluator backing, independently of
Native allocation. The large chain/mesh test admits 128 MiB of Native allocation:
current preparation plus two coexisting topology buffers requires 81,004,544 bytes
for 501 nodes / 2,503 devices and 115,271,680 bytes for 529 nodes / 3,611 devices.
The bound follows the preparer's actual local triplet/extent formulas and is
separate from the solver's actual managed-capacity admission. The probe uses one eighth of caller-admitted bytes for each
frontend resolution ledger (256 MiB at a 2 GiB invocation) and reports that
selection; it has no fixed 64 MiB cap. These caller admissions do not change
numerical limits or tolerances. CLI tests own source-driven batch/prepared
CSV and JSON save/reload. Large external-input benchmarks run separately with
explicit process timeouts; their evidence applies only to measured cases.
