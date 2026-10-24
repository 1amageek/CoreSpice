# Execution reuse qualification

This records the finite Native CPU implementation and qualification of E1–E5. The [Analysis design](../Sources/CoreSpiceAnalysis/DESIGN.md#fixed-candidate-measurement-and-release-gate) owns acceptance. Numerical preservation, performance adoption, complete source projection, and physical proof are separate gates. All-phase/history/corner and standalone release qualification remain open.

The [fixed r5 stabilization outcome](../.verification/execution-reuse-repair-20261024/stabilization-outcome-r5.json) binds the candidate, completed source projection, API/CLI persistence and performance receipts without merging their qualification scopes. Its release decision is negative.

The prepared-storage repair is `cee61027feaf573a0ef3e16ebdc6d29dc3cf12c7` (r4). The r5 stabilization retains that repair and selects disabled LU reuse in ordinary Native execution. Its focused evidence and completed same-backend comparisons are recorded separately below; historical r4 performance is not r5 performance. The r5 disabled policy is slower than the r4 checked policy on this PEX workload. Direct r3/r5 measurements now cover twelve completed PEX workflows with one retained interrupted attempt and twenty-four four-family CLI invocations. At r5, numerical persistence passed while performance adoption remained unqualified. The later EX.9 decision below adopts exact-value Native reuse on its own fixed evidence. R76 completes the original three-stage source projection within the original limits; the earlier failed checkers remain recorded. The [previous r3 index](../.verification/execution-reuse-20261024/e5/final-evidence-r3.json) retains the pre-repair observations.

## Fixed implementation and inputs

| Item | Identity |
|---|---|
| Historical pre-reuse control for r4 measurements | `95245b19d7da41364f8bc62d368409218c42e914` |
| User-selected r3 comparison baseline | `1daa0409ade2dbc8f4f1952fbc310d12946918c0` |
| Disabled-policy control commit (r5) | `873e498942dea1d480b2ffbbd18d2871d0b6ee4c` |
| Prepared-storage repair (r4) | `cee61027feaf573a0ef3e16ebdc6d29dc3cf12c7` |
| Fixed r4 source manifest SHA-256 | `bd31f37c924ee6f8b21deebf5a68c5f9e428125278e7654e57420bb6a187760b` |
| Fixed r4 API qualification executable SHA-256 | `12b6c4fc5c849feed97fa12eda027a930eb3fd4be4058623fbc41099cb3802f9` |
| Fixed r4 CLI SHA-256 | `7b4782a6a5744cfa20bdd602089239d1162d389fa58f386ffc0d5b6f21ab945e` |
| Toolchain / execution | Swift 6.4.0 release / Native arm64 CPU / release optimization |
| Dependencies | Public exact swift-osdi 2.0.0, CircuiteFoundation and ToolQualification 26.1021.1, SignoffToolSupport 26.1018.0 |

The [source-to-commit binding](../.verification/execution-reuse-repair-20261024/git-source-r4-binding.json) checks all 1,745 non-progress files against the frozen source and Git commit. The shader header symlink is materialized to the identical committed target bytes in the build snapshot. Later progress/report edits are not numerical source changes. No dependency override or external numerical solver is introduced.

The component owners remain [NumericalState](../Sources/CoreSpiceDevices/NumericalState/DESIGN.md), [PreparedExecution](../Sources/CoreSpiceAnalysis/PreparedExecution/DESIGN.md), and [SparseFactorization](../Sources/CoreSpiceCompile/SparseFactorization/DESIGN.md). The simulator remains Pure Swift; official model evaluation stays behind swift-osdi.

## Ordinary Native policy stabilization (r5)

At r5, [Native composition](../Sources/CoreSpice/NativeExecution/DESIGN.md#ordinary-solver-policy) selected `disabled` pending workload adoption. The EX.9 exact-value selection and its separate finite adoption decision are recorded below. Historical `1daa040` and fixed r3 remain references; r5 retains all verified r4 prepared-storage changes. No automatic policy selection, numerical algorithm, tolerance, arithmetic order, state semantics, output schema or dependency changes are introduced.

The [fixed-source focused qualification](../.verification/execution-reuse-repair-20261024/native-default-r5/qualification-summary.json) binds source manifest `117749dd420acef833bd84d8086c65dfcda1b0a89b287b2ba06676c1acdb87e4`, new Native test bundle `43c02af4e3affeb2551894abe6e573d8db53b6e6078d9bc5b8e89ce9e3cc4e9b`, and actual CLI `befbf5c7e74d9b5207846bcc5595e0dcfe5ec8531655f6ad8d3a77db6681d195`. Both use Swift 6.4.0 release optimization; the test bundle additionally enables testing, while CLI flags match the original product build.

| Execution | Observed result | Scope |
|---|---|---|
| Prepared Native suite | 48 passing test functions | Actual ordered preparation, execution and failure/lifetime paths |
| Sparse Native PEX suite | 4 passing test functions | Source DC/AC/transient/noise, numerical checks, resource refusal and fresh retry |
| Actual r5 CLI smoke | 1 passing test function | Available four-family commands and JSON failure exit |

The prepared-suite harness expected six functions but discovered 48 because extension tests share the suite. Its original nonzero harness receipt is retained. A separate disposition verifies that all six intended test IDs passed within the 48 successful functions; no test was rerun or original receipt rewritten. The other two invocations have matching counts. There are zero product test failures, zero retries and zero surviving owned processes. Frozen source and products remain unchanged. The retained r4 CLI test bundle is only an external driver/decoder for the new executable; it is not evidence of r5 API behavior.

This closes the ordinary-policy dispatch regression. It does not establish r5 whole-workflow performance, complete four-family precision qualification, the original three-stage checker, or global physical guarantees. These remain separate acceptance gates.

The subsequent [fixed-r5 OSDI regression](../.verification/execution-reuse-repair-20261024/native-default-r5/osdi-regression-r1/runtime-summary.json) passes all 14 preselected existing filters after fresh testing-enabled Native and CLI target builds. Native checks cover original DC circuits, ordinary AC/noise/transient schedules, latest SOI 101 AC/noise, failure/cancellation cleanup and four complete precision-history schedules. CLI checks cover four-family batch/prepared persistence, strict reload/fresh-rerun/cancellation and the latest SOI 101 complete N-PD schedule. Historical SOI precision fixtures are explicitly distinguished from the latest SOI test.

Latest SOI completes in 364.928 seconds under its original 1,250-second outer and 600-second CLI limits. All 14 filters complete in 502.823 seconds with no retries, changed source, surviving owned process or staged-file residue. These are correctness runs, not performance samples. The existing independent 6,988-point C evidence retains its original scope: no new C replay or complete new-wire equality admission was performed, so this test count does not promote it into new independent numerical or global physical proof.

The [r5 resource completion](../.verification/execution-reuse-repair-20261024/resource-r5/completion.json) uses the same original extracted PEX deck and fixed r5 objects. Native capacity refusal and a full 3,944-point retry pass. The original helper's explicit checked-policy cancellation is retained as such; an additional two-line-derived, cancellation-only helper verifies the ordinary disabled policy at eight accepted steps without repeating the complete retry. The three-phase helper releases all 735,071 reservations, and the disabled-only helper releases all 231,193 reservations. Both finish with zero live/temporary bytes, no invalid release, unchanged fixed inputs and no surviving owned processes. Full retry reports 3,943 accepted and four rejected steps, 7,923 Newton iterations and 3,973 solve attempts. These are resource/correctness observations, not formal timing samples.

### Same-backend policy comparison

The [immutable plan](../.verification/execution-reuse-repair-20261024/native-default-r5/policy-comparison/plan.json) specifies six fresh workflows per variant in three B-C-C-B blocks, identical Swift 6.4.0 SwiftBuild ordinary-release flags, the original 1,766-unknown PEX deck, original limits, save/reload and a complete cold decode. The original r4 native-backend binary was not used as the control. The [result and call-path interpretation](../.verification/execution-reuse-repair-20261024/native-default-r5/policy-comparison/interpretation-receipt.json) bind the new r4 control and r5 products without changing the original plan or raw result.

| Measurement, six samples each | r4 checked | r5 disabled |
|---|---:|---:|
| Native API mean wall seconds | 37.7747 | 49.3308 |
| Native API median wall seconds | 37.5051 | 46.4379 |
| Native API wall range seconds | 34.4889–43.6266 | 43.4589–67.9532 |
| Native API wall sample standard deviation | 3.2828 | 9.2407 |
| Native API mean CPU seconds | 37.2567 | 48.3833 |
| Native API mean process RSS MiB | 526.68 | 516.61 |
| Native API work units, identical in each variant | 7,138,315,334 | 10,426,664,702 |
| Unchanged-policy CLI mean wall seconds | 45.3804 | 44.2225 |
| Unchanged-policy CLI median wall seconds | 43.9866 | 43.5843 |
| Unchanged-policy CLI wall range seconds | 38.7043–54.0954 | 40.2492–50.7091 |

The Native API changes policy and becomes 30.592% slower by mean wall time; all six adjacent comparisons are slower, with changes from 7.46% to 78.53%. Mean retired instructions increase from 648.889 to 847.624 billion, while iteration/acceptance/solve counts are unchanged. Thus disabling reuse is a conservative default-selection change, not a speed improvement. This workload supports an explicitly selected checked policy; it does not qualify that policy across the required model workloads.

The original PEX CLI uses `runDeclaredAnalyses` → `runParsed` → ordinary `execute` with `SparseLUSolver()` in both variants. Its policy is already disabled, so its difference measures regression/load variability, not the Native policy effect. Prepared/precision CLI paths use Native composition and require their own r5 tests. Process RSS is distinct from managed reservations, aggregate worker RSS and physical memory. Concurrent external work remained active; one-minute load ranged from 5.171 to 8.581, and no slow sample was removed.

All 24 CSV files match the original digest. Each of 12 cold reloads checks all 3,944 points, 1,766 variables and 6,965,104 waveform values. All workflows pass with zero retries, unchanged source/input seals and no surviving owned processes. Total measurement time is 1,134.780 seconds; cold validation wall time totals 59.901 seconds. Numerical equality remains finite-fixture evidence.


## Implemented behavior

| Work item | Change | Behavioral evidence |
|---|---|---|
| E1 | Immutable validated layout/frame owners retain paired current/previous/two-previous state; scalar reads avoid whole-vector revalidation | Malformed pairs, binding mismatch, history retention, capacity refusal, cancellation and final-owner release |
| E2 | Invocation-owned capability tables retain the original ordered devices; an acquired-entry prefix owns reverse exactly-once session cleanup | Fresh stamp inputs, optical precedence, partial begin/commit, copied-owner contention, finalizer return/throw and release ordering |
| E3 | Completed factors are reused only for fully bit-identical finite matrix entries and the exact structure/epoch | Signed zero/complex component keys, invalidation before failure, stale-solve rejection, copied solver ownership |
| E4 | Complete reach order is reused only while each prior pivot and ordered fill guard matches; a recorded mismatch restarts the same dynamic algorithm | Independent real/complex references, new/disappearing fill, pivot changes, bounded refusal and cancellation |

E5 found two concrete prepared-execution costs: repeated copies of the large device entry in ordered loops, and a 2,120-byte entry stride. The repaired implementation borrows the exact-capacity `UniqueArray` through a scoped `Span`, including indexed reverse cleanup. A checked-`Sendable` immutable owner retains the original source and its admitted lease. The entry stride becomes 504 bytes. It does not introduce another device session, change order, or alter arithmetic, error propagation, optical precedence or successful-prefix cleanup.

The [r4 component summary](../.verification/execution-reuse-repair-20261024/component-r4-summary.json) contains 114 passing tests: 10 history, 100 Analysis and 4 Native PEX. Borrow order, throwing callbacks, extracted-owner retention and resource unwind are covered. The 46 LU tests retain their evidence because their source and premises are unchanged. These checks do not establish a zero-allocation or zero-copy claim for the whole simulator.

## API, CLI and independent numerical checks

The [r4 model qualification](../.verification/execution-reuse-repair-20261024/model-r4/qualification-final.json) records the following distinct outcomes:

| Path | Outcome |
|---|---|
| Native, original fixed inputs | 43 tests pass across 18 invocations |
| CLI, original whole tests | 17 pass; NDD reaches the 1,200-second test limit; PDD reaches the 1,250-second outer limit |
| NDD retained prefix plus one fresh compiled continuation | All missing behavior passes in 482.8 seconds |
| PDD retained prefix plus one fresh compiled continuation | All missing behavior passes in 540.7 seconds |
| Full persisted trajectories | 16 cases have checked commitments and complete mathematical-input equality |
| Independent C evidence | 6,988 previously computed actual-C points reused only after exact input and proof-chain binding; zero new C calls |
| Final lifecycle check | No live matching incarnation among 7,265 saved process records; no remaining OSDI staging |

The continuations start fresh product sessions from the same fixed executable, inputs and policies. Complete retained prefix witnesses bind the earlier saved numerical/history values; no simulator state is transferred between processes. Both continuations exercise full API/CLI persistence and cold reload, pre-cancellation, bounded refusal, fresh retry and final release. These composed behavior checks do **not** turn either original whole-test timeout into a passing deadline result.

Forced termination left two generated staging files in each original failed run. Harness recovery removed only those files after process-incarnation and exact-original-copy checks. This post-abort cleanup is distinct from successful product cancellation/release evidence. The failed receipts and partial outputs are retained. A cold-reload harness path-normalization failure is also retained alongside its corrected check, without rerunning the product or changing numerical gates.

The independent C residual checker is an external oracle, not the primary solver. Reuse requires equality of every mathematical input and a fresh artifact commitment; no execution fields are excluded. Finite trajectory equality does not establish continuous-time or all-history proof.

## Resource and lifecycle evidence

The [r4 resource execution](../.verification/execution-reuse-repair-20261024/resource-r4/summary.json) uses the original extracted PEX fixture through the actual Native path:

| Path | Result |
|---|---|
| Bounded storage refusal | Typed refusal, no success publication |
| Cancellation after eight accepted steps | Cancellation propagated; resources released |
| Fresh complete retry | 3,944 saved points, 3,943 accepted steps, 4 rejected steps, 7,923 Newton iterations |
| Final owner release | 789,739 reservations matched by 789,739 releases; live and temporary accounting zero; no invalid release |
| Owned process cleanup | Zero survivors |

Peak admitted live payload was 1,483,245,041 bytes and temporary payload 593,613,059 bytes. The probe observed process RSS of 192,266,240 bytes; this correctness run is not the repeated performance comparison. Managed reservations, allocator capacity and process RSS are different quantities. Sparse admission includes logical slots and explicit capacity/COW overlap; it does not claim a hidden allocator or RSS hard ceiling.

For the 1,766-variable / 4,746-device PEX fixture, repaired E2 admission is 3,077,424 bytes: 2,582,064 bytes for tables and 495,360 bytes for retained source owners. Previously it was 10,251,600 bytes. This establishes a 70.0% decrease in that admitted payload, not the same decrease in process RSS. E1/E3/E4 ownership and numerical contracts remain unchanged.

## Numerical reuse cost and adoption

[Four-family policy diagnostics](../.verification/execution-reuse-20261024/e5/lu-nonlinear/three-policy-summary.json) compare disabled, identical-value and checked policies over complete original nonlinear schedules. All saved high/low/time values, accepted histories and operating points are bit-identical. This demonstrates finite numerical preservation, not a universal speedup.

| Family | Exact-hit count | Checked restarts | Checked factor work versus disabled |
|---|---:|---:|---:|
| BULK | 2 | 1 | +43.26% |
| CMG | 2 | 1 | +41.56% |
| IMG | 0 | 8 | +36.95% |
| SOI | 0 | 45 | +28.73% |

These small matrices can spend more work on comparison and guards than they save in reach traversal. Phase timers from concurrent diagnostic runs are identified as diagnostic; their percentages are not converted into a speedup claim. Guard/restart work counts are not wall times. The public solver constructor retains `disabled`; ordinary Native also selects `disabled` in r5. The checked policy remains available through existing solver injection for explicit qualification.

### Direct user-selected r3-to-r5 comparison

The [fixed direct comparison](../.verification/execution-reuse-repair-20261024/native-default-r5/direct-r3-r5/plan.json) binds the `1daa040`/r3 source to newly built ordinary-release SwiftBuild controls and compares the existing fixed r5 products. Both use the same backend/toolchain; historical native-backend measurements are not relabeled. The predeclared B,C,C,B sequence repeated three times requires six complete workflows per variant, including full saved-value cold readback. API/CLI limits remain 300 seconds each, the workflow limit 660 seconds, startup disk 8.5 GiB and live disk 5 GiB.

The [terminal record](../.verification/execution-reuse-repair-20261024/native-default-r5/direct-r3-r5/execution-r1/final-receipt.json) is **failed**: nine workflows complete (five r3, four r5), and workflow ten reaches the live disk floor during CLI execution. Its API result is saved, but its complete cold workflow is unfinished; workflows eleven and twelve are unstarted. The nine completed workflows have eighteen byte-identical CSVs and full cold readback of 3,944 points by 1,766 variables, with zero numerical difference. All 59 recorded process incarnations are absent, sealed inputs/source remain unchanged and no retry occurs. Total elapsed time is 1,315.061 seconds. The [limited interpretation](../.verification/execution-reuse-repair-20261024/native-default-r5/direct-r3-r5/execution-r1/incomplete-interpretation.json) retains every slow observation and separates incomplete results. Recorded one-minute load ranges from 4.70 to 62.17. This interrupted plan supplies neither the planned twelve-workflow mean nor a successful performance-adoption verdict.

At workflow ten, startup free space is 8,654,450,688 bytes with projected output of 914,388,632 bytes; terminal free space is 5,211,271,168 bytes. A subsequent fresh observation rises above 16 GB, with `statvfs` available/free and `shutil.disk_usage` agreeing on the same volume. The cause of the intervening fluctuation is not established. Separately, [post-terminal cache cleanup](../.verification/execution-reuse-repair-20261024/native-default-r5/direct-r3-r5/post-terminal-cache-cleanup.json) removes 426,336,256 allocated bytes of inactive generated caches/intermediate objects in 0.781 seconds. All 641 protected product/metadata/evidence seals match; source, models, unique results and required products remain available. This cleanup is outside timing and cannot explain the entire free-space change.

The explicitly approved [three-slot continuation](../.verification/execution-reuse-repair-20261024/native-default-r5/direct-r3-r5/continuation-execution-r1/final-receipt.json) completes C,C,B under the original individual limits in 284.745 seconds. The original nine complete workflows and failed tenth attempt remain unchanged. The resulting corpus has thirteen attempts, twelve complete workflows, one retry and no uninterrupted-pass claim. All 24 completed CSVs and complete cold readbacks match; all 77 recorded old/new process incarnations are absent and source/input identities are unchanged. The [limited composite interpretation](../.verification/execution-reuse-repair-20261024/native-default-r5/direct-r3-r5/continuation-execution-r1/interpretation-receipt.json) preserves all observations and the 2,576.833-second gap between pair five's two sessions.

| Composite metric | r3 | r5 | Interpretation |
|---|---:|---:|---|
| API mean wall seconds | 57.331 | 47.574 | Large load variance; same-session pairs have mixed signs |
| API wall standard deviation | 23.473 | 5.477 | Means do not establish a causal speedup |
| API mean RSS, MiB | 453.68 | 524.67 | 15.65% increase remains a qualification concern |
| API mean footprint, MiB | 428.54 | 464.33 | 8.35% increase, distinct from RSS |
| API mean instructions, billions | 684.376 | 847.746 | 23.87% increase; do not infer reduced computation from wall time |
| CLI mean wall seconds | 76.552 | 44.842 | Descriptive composite, including changing foreign load |
| CLI mean RSS, MiB | 262.21 | 299.05 | 14.05% increase |
| CLI mean footprint, MiB | 236.68 | 236.55 | Approximately unchanged |

The five within-session API changes are +11.70%, +8.58%, -19.66%, -3.08% and +3.59%. The remaining pair crosses the interruption and is not used for causal attribution. Original elapsed time including the failed attempt is 1,315.061 seconds; continuation entry time is 285.314 seconds. Their sum excludes the waiting gap. This completes the explicitly interrupted measurement, not the performance-adoption gate.

### Repaired PEX measurements under continuing external load

The [aggregate validation](../.verification/execution-reuse-repair-20261024/performance/repeated-performance-r4/aggregate-validation-r4.json) binds 12 pairs, six samples per variant, in the predeclared B,C,C,B sequence repeated three times. All 24 executables succeed. Each saved CSV has the exact reference bytes, and all 12 independent full cold reloads agree on 3,944 points by 1,766 variables, with zero numerical error. API timing includes product reload; workflow timing includes both executables and the independent full readback.

| Path | Baseline mean / median (range), seconds | Repaired mean / median (range), seconds |
|---|---:|---:|
| API | 68.85 / 62.05 (52.15–111.47) | 49.12 / 44.62 (35.15–80.11) |
| CLI | 65.15 / 59.90 (49.46–86.84) | 54.87 / 46.06 (41.78–79.28) |
| Complete workflow, mean | 139.86 | 111.26 |

| Mean resource observation | Baseline | Repaired |
|---|---:|---:|
| API CPU seconds | 67.255 | 46.945 |
| CLI CPU seconds | 63.275 | 53.543 |
| API process RSS, bytes | 490,676,224 | 481,621,333 |
| CLI process RSS, bytes | 260,516,523 | 286,537,045 |
| API peak physical footprint, bytes | 548,933,275 | 449,138,315 |
| CLI peak physical footprint, bytes | 324,879,236 | 251,328,609 |

Mean wall time is 28.65% lower for API and 15.78% lower for CLI in these samples. Task-owned heavy tests were serialized, while unrelated work continued as requested. The recorded spread remains substantial; repetition does not recreate a globally idle machine. Instruction and cycle counts are retained separately in the receipt, rather than treating environment effects as an established cause.

CLI mean process RSS is 26,020,523 bytes (9.99%) higher, despite lower admitted prepared storage and physical footprint. This remains an unexplained adoption issue. A bounded three-case child-rusage probe refuted the hypothesis that the measurement simply inherited the Python parent's approximately 121 MB CSV-read high-water mark: the parent grew to approximately 143 MB, while the child remained approximately 1.16–1.18 MB. That experiment does not identify the cause of the actual simulator's RSS change. The frozen candidate has not been changed to make the measurement pass.

A separate [instrumented memory pair](../.verification/execution-reuse-repair-20261024/performance/rss-attribution-r4/run-r1/summary.json) captured the actual fixed CLI process at pre-export, early export and half export. Both full CSVs match and both process groups are reaped. These observations are excluded from formal timing. At the two matched export boundaries, live malloc allocated is approximately 108.1–108.2 M for baseline and 108.2 M for candidate, in the tools' displayed units; the difference is below 0.2 M at that display precision. Candidate reclaimable pages are 51,068,928 bytes versus baseline 131,072–1,097,728 bytes; baseline's combined swapped/compressed quantity grows more during export. The observed RSS difference at those boundaries is predominantly allocator residency, rather than a corresponding live payload increase or a large read-only-library increase. Tool accounting categories are not equated with each other.

The pre-export observations occur at different accepted steps and cannot establish an owned-allocation delta. Three snapshots also cannot decompose the formal runs' entire peak-RSS mean difference. Therefore this diagnostic narrows the cause but does not establish a whole-execution no-RSS-increase guarantee. Exactly admitted E2 payload and complete lease release remain separately verified.

The [subsequent read-only memory interpretation](../.verification/execution-reuse-repair-20261024/native-default-r5/policy-comparison/memory-interpretation-r1.json) corrects the comparison lineage: the quoted 9.99% is the original pre-reuse control versus r4, not r3 versus r4. The separate historical r3-to-r4 group means differ by 2.847% in RSS and 0.470% in footprint; these are not matched new measurements. In the current unchanged-policy CLI comparison, mean RSS is 298.216 versus 293.359 MiB and mean footprint is 239.339 versus 236.688 MiB. Within the same r5 executable, two runs differ by −53.625 MiB RSS while footprint changes by +6.062 MiB, with nearly identical retired instructions and identical CSV output. RSS cannot therefore be equated with retained payload. These observations do not identify every contributor to the historical increase, and the full causal memory-attribution gate remains open. No extra experiment or optimization is inferred from this aggregate alone.


### Repaired four-family measurements under continuing external load

The [fixed 24-run receipt](../.verification/execution-reuse-repair-20261024/model-r4/performance/controlled-model-pairs-r2/final-receipt.json) records three pairs per family in B,C / C,B / B,C order. All 24 CLI invocations finish within the unchanged 600-second limit, with no retries. All 332,238 numerical JSON leaves and complete display/paired CSV values agree; all 23 fixed input/binary seals remain unchanged. Cold comparison takes 1.558 seconds in total. All 72 recorded owned process incarnations are gone and staging is empty.

| Family | Baseline mean / median (range), seconds | Repaired mean / median (range), seconds | Baseline / repaired mean raw CPU, seconds |
|---|---:|---:|---:|
| BULK | 45.81 / 39.84 (36.55–61.05) | 42.68 / 41.35 (40.05–46.64) | 43.65 / 41.89 |
| CMG | 6.48 / 6.39 (6.06–6.98) | 6.90 / 7.18 (6.11–7.42) | 6.26 / 6.62 |
| IMG | 15.82 / 15.51 (14.07–17.87) | 16.57 / 17.82 (13.34–18.56) | 15.36 / 16.23 |
| SOI101 | 66.75 / 66.60 (66.51–67.15) | 116.07 / 117.59 (75.62–155.00) | 66.36 / 94.48 |

Process RSS is identical across all six samples of each family: BULK 71,303,168 bytes, CMG 71,892,992 bytes, IMG 70,729,728 bytes and SOI101 277,987,328 bytes. These rusage values are not a simultaneous sum of CLI and precision-worker resident memory. Individual worker CPU and complete lifetimes were not measured, so aggregate CPU/counters cannot be assigned to an individual worker.

The repaired candidate is slower on CMG, IMG and especially SOI101 in these observations. SOI101 mean wall time rises 73.88%, with raw mean CPU rising from 66.36 to 94.48 seconds and retired instructions from approximately 5.96 to 6.83 billion. Its three slow candidate samples are retained. The 48 recorded boundary load averages range from 7.82 to 136.67; external contention remains a possible contribution, not an established complete explanation. No causal or universal speedup is claimed. Individual model API performance remains unmeasured; its behavior, persistence and lifecycle are covered by the separate tests above. These outcomes do not satisfy workload-wide default adoption.

A separate [SOI CPU attribution pair](../.verification/execution-reuse-repair-20261024/model-r4/performance/soi-attribution-r4/result-summary.json) runs the same fixed B then C once. Wall time is 109.116 versus 167.879 seconds; raw whole-command CPU is 103.83 versus 138.06 seconds. At at most 1 Hz, observed own-process CPU lower bounds are 1.46 versus 2.08 seconds for CLI and 101.00 versus 135.02 seconds for the sole precision worker. These are lower bounds, not exact final worker totals or a subtraction-based decomposition of wait4. The candidate worker's observed CPU alone exceeds baseline's whole wait4 CPU; the observed slowdown therefore includes worker CPU consumption rather than only additional wall waiting. Evaluation counts, internal mathematical work and CPU/memory-contention contributions remain unmeasured, so this does not establish their cause. The [exact worker boundary](../.verification/execution-reuse-repair-20261024/model-r4/performance/soi-attribution-r4/worker-counter-boundary.json) establishes blocking pipe waits, rather than busy-waiting. Its request sequence is monotonic, while completed work is reset for each request; sampling that work field would not yield cumulative work. The mapped control region is immediately unlinked and is not available through a retained pathname. A separately admitted diagnostic worker retains the thirteen exact numerical source/header blobs and adds bounded completion counters; it is not a production change or a formal timing replacement.

All 49,312 numerical JSON leaves, 10,275 string leaves, 8,980 display CSV cells and 72,682 paired CSV cells agree, with complete cold validation in 0.291 seconds. Fixed inputs are unchanged, both command/staging cleanup checks pass and no owned process survives. Both retain RSS 277,987,328 bytes. The diagnostic is excluded from the formal 24-run means and has no hidden retry. The separately admitted work-counter invocation below is a different diagnostic.

The [work-counter preparation](../.verification/execution-reuse-repair-20261024/model-r4/performance/soi-work-counters-r1/preparation.json) passes focused counter arithmetic, overflow, exclusive-file creation, incomplete publication, post-kill snapshot and missing-record checks. The SDK closes workers using SIGKILL, so the diagnostic publishes to a fixed 4 KiB file-backed mapping (16 KiB host VM page) before each original response. Collection occurs only after owned-process reap and binds a newly created report to the worker PID/start/image. The incremental preparation uses 1,728,512 allocated bytes and takes 2.400 seconds. Diagnostic mapping/counter overhead is outside the unchanged product budget and is not a production zero-copy claim.

The [single work-counter attempt](../.verification/execution-reuse-repair-20261024/model-r4/performance/soi-work-counters-r1/run-r1/final-receipt.json) starts with 8,092,524,544 free bytes, passing its 5 GiB admission after projected output. Baseline alone is stopped after 472.303 seconds when free storage falls to 3,656,851,456 bytes, below the unchanged 3.5 GiB floor. Candidate is never started, no retry occurs and full saved-value comparison is not run. The retained prefix contains 6,789 completed requests, 37,556,167,096 work units, maximum request work 5,535,088, no failed requests and no overflow. It is explicitly incomplete, not exact whole-run evidence. Observed CPU lower bounds are 5.77 seconds for CLI and 133.12 seconds for worker. All owned processes disappear and sealed inputs remain unchanged; the two staging directories left by the external stop are removed by a [separate harness cleanup](../.verification/execution-reuse-repair-20261024/model-r4/performance/soi-work-counters-r1/run-r1/forced-harness-cleanup.json) after exact source-copy and open-reference checks (9,237,904 logical bytes). The original failed receipt is preserved; this is not product cancellation-cleanup evidence. This failed diagnostic cannot establish a B/C work difference or attribute the performance regression.

### Same-backend fixed r3 versus r5 four-family measurements

The [fixed r3/r5 result](../.verification/execution-reuse-repair-20261024/native-default-r5/model-performance-r1/final-receipt.json) completes twelve pairs and twenty-four actual CLI invocations using the original decks, model/worker identities, numerical comparisons and per-invocation limits. Each family uses B,C / C,B / B,C order. All 332,238 numerical JSON leaves, 109,029 string leaves and complete display/paired CSV comparisons agree. The supervisor finishes in 820.534 seconds; all 321 recorded process incarnations are absent, all twenty-four staging areas are empty, sealed inputs are unchanged and retry count is zero.

| Family | r3 mean CLI, seconds | r5 mean CLI, seconds | Change |
|---|---:|---:|---:|
| BULK | 32.7007 | 32.3978 | -0.93% |
| CMG | 5.9757 | 6.0761 | +1.68% |
| IMG | 13.6786 | 13.9889 | +2.27% |
| SOI 101 | 77.0653 | 90.0574 | +16.86% |

Raw CPU, RSS, instruction/cycle counters, footprint, samples and forty-eight load snapshots are retained. One-minute boundary load ranges from 4.47 to 15.73; unrelated work remains active. SOI process RSS is unchanged at 277,987,328 bytes, while its raw command CPU mean increases from 76.03 to 86.48 seconds. These counters do not independently attribute worker requests, evaluations or final worker CPU, and RSS is not a simultaneous process-tree total. Cold comparison is outside CLI wall time and inside recorded workflow time. Individual model API performance was not measured in this comparison. The measured regressions leave performance adoption unqualified; three samples per variant do not establish a universal speedup or cause. No additional run or diagnostic is substituted for this result.

### EX.8: separating SOI work and PEX residency

This follow-up keeps the exact r3/r5 SwiftBuild products and original inputs, schedules, numerical checks and limits. No production numerical source, solver policy or dependency changes. The historical interrupted PEX comparison and four-family slowdown remain retained; new observations are not pooled into those means.

The [bounded PEX phase diagnostic](../.verification/execution-reuse-repair-20261024/ex8-pex-rss-r1/interpretation.json) finishes both original waveforms and all owned processes. At matched export-start and half-export boundaries, `heap` reports `108.2M` allocated in both processes at its display precision. Resident bytes differ (`109.7M` versus `169.5M`), as do swapped bytes (`49.8M` versus zero). Peak physical footprint is 243,286,856 versus 242,500,448 bytes, although `time -l` RSS is 307,478,528 versus 320,438,272 bytes. This directly distinguishes residency from live allocation at the sampled boundaries. It does not reconstruct every historical peak. The common CSV reader/export implementations are byte-identical, and no new retained-owner defect was reproduced. These intrusive diagnostic runs are excluded from formal timing means.

A separate [three-pair formal repeat](../.verification/execution-reuse-repair-20261024/ex8-pex-repeat-r1/execution-r1/interpretation-receipt.json) uses the predeclared B-C, C-B, B-C order, fresh processes and the original 1,766-unknown circuit. All six workflows finish without retry in 517.418 seconds; all twelve saved CSV files and complete cold decodes match the original 3,944-point waveform. Source and inputs are unchanged, and all 36 recorded process incarnations are absent after completion. External work remains active; saved one-minute load ranges from 2.76 to 6.23.

| Mean of three observations | r3 | r5 |
|---|---:|---:|
| API process wall, seconds | 38.753 | 41.283 |
| API RSS, MiB | 521.91 | 507.68 |
| API peak physical footprint, MiB | 464.96 | 464.63 |
| CLI process wall, seconds | 42.908 | 38.330 |
| CLI RSS, MiB | 294.10 | 289.80 |
| CLI peak physical footprint, MiB | 248.44 | 236.19 |
| Complete API + CLI + cold-read workflow, seconds | 86.795 | 84.997 |

These descriptive measurements do not reproduce the previous mean RSS growth. API process time includes its export and product reload; the independent full cold comparison runs after API and CLI and is separately recorded. CLI process wall does not include that separate readback. API execution grows from 25.201 to 27.827 seconds while export/reload remain approximately unchanged. The API follows `prepare` → `execute` → `SPICENativeSimulation`; frozen r3 selects `checkedRefactorization` and r5 selects `disabled`. The factorization implementation itself is byte-identical. Work rises from 7,138,315,334 to 10,426,664,702 units while 7,923 Newton iterations, 3,973 solve attempts, 3,943 accepted and four rejected steps remain identical. This is the known conservative-policy cost, not an API speedup. Ordinary PEX CLI uses disabled reuse in both variants. The complete-workflow time includes both processes, receipt/hash handling and the independent cold read; later verified duplicate-file cloning is outside that timer.

The [SOI completed-work diagnostic](../.verification/execution-reuse-repair-20261024/native-default-r5/soi-work-counters-r2/run-r1/final-receipt.json) uses the already qualified exact-math counter worker. Both lanes complete 7,941 requests and 43,932,508,608 work units, with no failed request, overflow, source change, retry or surviving worker. CLI wall is 67.073 versus 64.920 seconds; raw command CPU is 66.31 versus 64.77 seconds. This pair has identical completed evaluation amount and full numerical/CSV results. It does not establish the cause of the earlier formal SOI slowdown, nor exact equality of every request payload. Instrumented timings are excluded from formal means. The original formal mean slowdown remains 16.86%; its command CPU includes reaped children, while the saved hardware counters describe the CLI PID. Worker instruction/cycle totals were not recorded, so those counters cannot retrospectively distinguish worker execution throughput from extra process work.

The diagnostic originally reported a metadata mismatch because each lane uses a distinct staging catalog. The [saved-output adjudicator](../.verification/execution-reuse-repair-20261024/native-default-r5/soi-work-counters-r2/adjudicate_catalog_identity.py) authenticates each complete catalog artifact ID from exact bytes, digest and byte count, verifies role/format and the sealed invocation, and proves that only the staging directory differs. Its [receipt](../.verification/execution-reuse-repair-20261024/native-default-r5/soi-work-counters-r2/run-r1/catalog-identity-adjudication.json) rejects all twelve mutated-identity controls. This corrects the classification of that saved pair without weakening numerical comparison or rewriting its original failed receipt. No SOI rerun was used to hide that failure.

The fresh [SOI 101 full-NPD regression](../.verification/execution-reuse-repair-20261024/ex8-soi101-fullnpd-final-r1/runtime-summary.json) passes its original complete test in 367.795 seconds. It exercises prepared/direct Native API, batch/prepared CLI, all compensated values, JSON and paired-CSV readback, pre-cancellation, worker-budget refusal, fresh retry and release. The original 1,250-second helper and 600-second CLI limits remain unchanged; source, bundle and production CLI identities match afterward, with no surviving owned process or staging residue. This is correctness/lifecycle evidence, not isolated API performance.

The fresh [PEX resource completion](../.verification/execution-reuse-repair-20261024/resource-ex8-r1/completion.json) reuses the sealed r5 probes. Native capacity refusal, explicit checked-policy cancellation at eight accepted steps, and the complete 3,944-point Native retry pass with 735,071 cumulative reservations/releases. The separate ordinary disabled-policy cancellation passes with 231,193 balanced reservations/releases. Both finish with zero live/temporary bytes and no invalid release; cumulative work is not reset between the three-phase attempts. This is resource correctness, separate from the formal performance measurements.

The first [fresh CLI failure-path run](../.verification/execution-reuse-repair-20261024/cli-resource-ex8-resume-r1/runtime-summary.json) passes both cooperative-cancellation/publication tests and temporary-byte admission, but fails two assertions in the large-profile test. Exclusive frontend storage now charges actual growth instead of repeated historical COW capacity; the old ten-billion-work refusal expectation is obsolete. The actual completed record also correctly contains solver identity `SwiftCSC.v3`, while the test expects `v2`. These failures are retained. The test correction preserves the former ceiling as a successful full-waveform case and separately forces a real source-byte work refusal before reading, with the original typed cause and absence of a published CSV. Numerical source and caller defaults remain unchanged.

The [test-only successor](../.verification/execution-reuse-repair-20261024/cli-resource-ex8-testfix-r1/link-continuation-summary.json) passes the corrected large-profile test in 3.647 seconds and the strengthened cumulative-owner test in 0.651 seconds, exactly one matched test each. The former ten-billion-unit case completes with all 4,500 values at 1 V within the existing tolerance and exact profile/reference persistence. A separate one-unit fixture ceiling refuses the larger actual source before reading, reports `workLimit` / `invocation.work-limit` / `admission`, and publishes no CSV. The original high-profile prepared execution and strict reload checks remain intact. The other three unchanged cancellation/temporary-admission filters retain their preceding successful execution; these checks establish cooperative Session/Task cancellation, not OS-signal behavior.

Only the test file changes in this successor. All 1,746 original r5 source facts, 36 linked production objects, module inputs and fixed API/CLI products remain bound unchanged. The source-only test compilation initially omitted the successful SwiftBuild command's TestingMacros plugin path; the first standalone link also omitted its generated test entry object. Both control failures, including the zero-matched-test refusal, remain in the attempt history. Reusing the exact existing plugin and generated entry corrects the controls without numerical recompilation. Separately, the earlier user interruption ended build supervision; the original build's exit status remains unknown, and one 3.866-second same-target incremental invocation confirmed exit zero within the original 900-second deadline. No failed attempt is relabeled as a successful test.

No speculative product memory or SOI performance patch follows from these observations. The former RSS means cannot alone establish a live-retention regression, and the historical SOI timing cause remains unclosed. Finite numerical and lifecycle preservation, performance adoption, and the mandatory physical proof obligations remain separate.

### Retained pre-repair PEX measurements

The [six-run result](../.verification/execution-reuse-20261024/e5/repeated-performance-r3/summary.json) follows the predeclared B,C,C,B,B,C order with three fresh processes per variant for each API/CLI path. All 6,965,104 waveform scalars, all saved CSV bytes and six independent cold decodes agree. API time includes its product reload; the independent full JSON/CSV readback runs after both processes and is recorded separately. The fixture is an extracted OpenSTA gcd passive network with artificial sources and 1 MOhm loads; it is not a full-chip logic or foundry signoff qualification.

| Path | Baseline median (range), seconds | Candidate median (range), seconds | Observation |
|---|---:|---:|---|
| API through save and product reload | 52.91 (51.09–132.13) | 39.96 (39.65–42.92) | Median 24.48% lower |
| Actual CLI through exit | 48.93 (47.73–93.57) | 53.07 (44.81–106.79) | Median 8.45% higher |
| Both processes plus independent full readback | 106.54 (103.51–230.62) | 98.20 (89.13–163.91) | Includes separate readback of 4.00–13.22 seconds |

| Process RSS | Baseline median (range), MiB | Candidate median (range), MiB |
|---|---:|---:|
| API | 330.8 (284.5–517.2) | 523.0 (404.9–524.1) |
| CLI | 244.1 (215.9–258.8) | 286.5 (214.3–296.2) |

Task-owned heavy verification was stopped before timing. Unrelated Swift compilation and browser load remained and was recorded before each sample; the large variance prevents a general causal speedup claim. The unchanged inputs and bit-identical outputs demonstrate numerical preservation under these runs. The CLI median and unexplained process-RSS increase do not satisfy the default-adoption gate. Managed reservations and measured RSS remain distinct; no zero-allocation/copy claim is made.

### Retained pre-repair four-family measurements

The [fixed comparison plan](../.verification/execution-reuse-20261024/e5/cli-models-r3/controlled-model-pairs-plan.json) runs each representative baseline/candidate pair once, sequentially. The [final receipt](../.verification/execution-reuse-20261024/e5/cli-models-r3/controlled-model-pairs/final-receipt.json) retains all eight invocations and zero retries. These are observations, not a statistically established speedup. The model decks, parameter/precision policies, time schedules, catalogs and worker identities are unchanged. Individual model API performance was not measured; its numerical behavior and persistence are covered by the separate Native/product tests.

| Model | Baseline CLI, seconds | Candidate CLI, seconds | Baseline / candidate process RSS, MiB |
|---|---:|---:|---:|
| BULK | 32.94 | 32.58 | 68.00 / 68.00 |
| CMG | 6.09 | 5.87 | 68.55 / 68.56 |
| IMG | 13.23 | 13.05 | 67.45 / 67.45 |
| SOI 101 | 66.17 | 69.29 | 265.11 / 265.11 |

All 110,746 numerical JSON leaves, display CSV cells, paired CSV cells, accepted histories and row mappings agree. Cold readback/comparison ran in a separate process after the timed CLI invocations and took 0.076–0.128 seconds. All 24 recorded owned process incarnations exited and staging was empty. Per-process RSS is not an aggregate peak including all precision workers. The comparison runner initially classified the nested `precision.configurationSHA256` identity as unexpected; the raw failed receipts are retained. Its producer directly projects the already compared top-level configuration identity, whose framing includes the changed solver identity. The final receipt separately establishes that exact relationship without excluding numerical fields or rerunning the simulations. Machine load and unrelated compiler/browser processes are recorded; the machine was not globally idle.

The pre-repair measurements did not meet the adoption gate. The repaired PEX and four-family comparisons are complete above. The user required unrelated work to remain running; each sample records that load, CPU time and process RSS. Failed numerical or deadline checks remain failures rather than being averaged away. Faster PEX observations do not establish workload-wide adoption.

### EX.9 worker attribution and exact-value Native candidate

The [policy diagnostic](../.verification/execution-cost-20261024/lu-policy/summary.json)
uses the original 1,766-variable PEX deck, one fresh process per policy, the same
execution control and complete 3,944-point output. It injects the existing solver
through `TransientAnalysis`; it is not the Native composition adoption benchmark.

| Policy | Analysis seconds | Numeric factorizations | Exact hits | Maximum managed solver bytes |
|---|---:|---:|---:|---:|
| Disabled | 43.615 | 7,923 | 0 | 773,768 |
| Identical values | 21.504 | 3,907 | 4,016 | 832,800 |
| Checked refactorization | 19.817 | 3,907 | 4,016 | 1,284,832 |

All trajectory bits, the original CSV digest, cold reload, iteration/step history
and final zero resource balances agree. Checked mode additionally performs 3,906
plan attempts and 30 dynamic restarts. Exact-value reuse recovers most of this
observed improvement with 59,032 additional managed bytes and no numeric plan.
The candidate therefore changes only Native's explicit policy selection to
`identicalValues`. The factorization implementation, arithmetic, ordering and
failure/resource contracts are unchanged. Prepared/precision CLI shares Native;
ordinary batch CLI directly selects its existing disabled solver and must not be
used to attribute a Native policy speedup. The fixed-candidate gate and its
finite adoption decision are recorded below.

The [SOI worker attribution](../.verification/execution-cost-20261024/soi-worker/r2/attribution-summary.json)
completes six original full schedules: two opposite-order r3/r5 pairs with phase
clocks and two outer controls without phase clocks. All use the same mathematical
source. CPU and hardware counters belong to the worker itself. Their endpoint is
the completion of evaluation 7,941 before response publication; the final
response, idle and cleanup suffix are outside this measurement. The SDK closes
the worker with SIGKILL, so an initial EOF-finalization diagnostic could not
produce terminal counters. That failed attempt remains preserved. The corrected
boundary is verified with actual worker requests, SIGKILL and rejection of a
snapshot followed by another request. No product termination contract changes.

| Instrumented pair mean | r3 | r5 |
|---|---:|---:|
| CLI wall seconds | 65.356 | 65.278 |
| Worker checkpoint CPU seconds | 64.452 | 64.379 |
| Numerical evaluation CPU seconds | 64.327 | 64.255 |
| Request-wait wall seconds | 0.329 | 0.313 |

Every run completes 7,941 requests and 43,932,508,608 mathematical work units.
Worker instruction means differ by 0.0073%; no current increase in model work or
IPC wait explains the historical 16.86% regression. Complete JSON/CSV/history
comparisons and 42 identity mutation refusals pass; owned processes and staging
are empty. Equal aggregate work and saved results do not prove byte-identical
request payloads. The historical runs lack worker-local hardware/phase counters,
so their exact cause remains unproven, rather than assigned to a code defect.
The two timer-off controls themselves vary by 3.28 seconds wall and 2.38 seconds
CPU; whole-load timer overhead cannot be isolated from that variation. The
separate 10,000-pair clock calibration is about 4.27 ms, not a full-run overhead
guarantee. No model algorithm change or universal SOI speedup is claimed.

### EX.9 fixed-candidate qualification

The [completion binding](../.verification/execution-cost-20261024/integration/qualification-completion.json)
records the adopted `identicalValues` Native selection. The only production delta
from r5 is that explicit policy argument. Arithmetic, solver implementation,
ordering, tolerances, model programs, dependencies and artifact schema remain
unchanged. The fixed source manifest is `e8abd41d738c9b4a136a743cd0fc820753e3cd691d551f5ab7ed46b786b7f5e0`;
the frozen API executable is `91789a2d29b7fb3a5a006f4422a6faf51ff19ac6a8e08205cad89511b4735453`
and CLI is `58f8bdda6512d074f9903159f83e424a1a75da8c11771f60555c4c504e5eb043`.
The completion binding checks the current production/test/package file projection
against that source; subsequent documentation edits are outside that projection.

Four targeted builds use the existing Swift 6.4.0 release toolchain, ordinary
product flags and exact public dependencies without overrides. The [focused
receipt](../.verification/execution-cost-20261024/integration/build-focused-final.json)
records 50 passing functions: 48 Native preparation/execution tests, one original
four-family API test (44 independently checked convergences and two required
refusals), and one external CLI success/failure test. The failed complex test
selector and bounded debugger attempt are retained; the existing suite-prefix
selector executes the same unchanged bundle successfully.

| Whole process measurement | Disabled r5 | Exact-value candidate | Repetitions per variant |
|---|---:|---:|---:|
| PEX API mean seconds | 45.280 | 38.536 | 3 |
| PEX API range seconds | 40.865–49.488 | 35.114–45.220 | 3 |
| PEX ordinary batch CLI mean seconds | 42.556 | 40.194 | 3 |
| PEX prepared CLI mean seconds | 40.935 | 32.805 | 3 |
| BULK precision CLI mean seconds | 36.115 | 34.151 | 2 |
| CMG precision CLI mean seconds | 7.719 | 6.538 | 2 |
| IMG precision CLI mean seconds | 14.363 | 15.107 | 2 |
| SOI precision CLI mean seconds | 76.253 | 87.097 | 2 |

[PEX](../.verification/execution-cost-20261024/integration/runtime-pex/summary.json),
[models](../.verification/execution-cost-20261024/integration/runtime-models/summary.json),
and [all prepared samples](../.verification/execution-cost-20261024/integration/runtime-prepared-additional/run-r1/summary.json)
retain every sample, order, CPU, RSS, hardware counters and machine-load record.
The original paired schedules and limits are unchanged. PEX API improves in all
three adjacent comparisons (mean 14.9%), and prepared CLI in all three (mean
19.9%). Ordinary batch still uses its existing disabled solver; its observed
time difference is not attributed to this Native selection. IMG is 5.2% slower
in these two formal pairs, and SOI is 14.2% slower, including the retained
97.061-second candidate invocation. These finite measurements do not establish
uniform model speedup or statistical latency guarantees under other load.

All PEX runs preserve 3,944 points, 1,766 variables and every one of the 6,965,104
stored waveform scalars, the original CSV digest, coordinates and complete cold
reload. All 16 formal model CLI runs pass complete JSON, paired/display CSV and
accepted-history comparison. Prepared runs compare every CSV byte/cell and the
complete B/C metadata without exclusions. API and prepared CLI producer-specific
source/configuration namespaces remain distinct; they are not falsely required
to have equal identities. Original relative/ULP readback bounds are retained.
The correction of the comparison harness's metadata/schema assumptions is
recorded separately from product results; no numerical tolerance was relaxed.

| Prepared CLI memory, MiB | Disabled mean (range) | Candidate mean (range) |
|---|---:|---:|
| Maximum RSS per process | 231.1 (209.9–250.9) | 243.8 (240.3–250.7) |
| Peak memory footprint | 233.9 (222.4–240.7) | 233.7 (230.2–240.5) |

The original single prepared pair had an 8 MiB RSS increase. The bounded
opposite-order continuation retained that pair and added two pairs, with no
sample discarded. Candidate mean RSS is still higher and is explicitly retained;
its maximum remains within the control envelope. Mean and maximum footprint do
not increase. These metrics do not prove the OS residency mechanism or equal
average RSS. They also do not show an additional owned-memory peak. API mean RSS
is 529.0/526.7 MiB, with its candidate maximum below the control maximum. The
separate solver diagnostic accounts for 59,032 extra managed snapshot bytes;
managed payload, footprint and RSS are different quantities and are not equated.
No zero-allocation/copy claim is made.

The [candidate-specific SOI attribution](../.verification/execution-cost-20261024/soi-worker/candidate-identicalvalues-r1/attribution-summary.json)
adds exactly two instrumented pairs in B,C / C,B order using the already checked
worker, with no recompilation or mathematical change. Mean CLI time is
66.152/66.747 seconds and worker checkpoint CPU is 65.194/65.921 seconds. The
observed cumulative CPU difference of 0.715 seconds occurs in the worker prefix
(0.727 seconds); parent self instructions decrease by 0.019%, and the conservative
parent CPU upper bound is below 0.816 seconds in every run. Worker instructions
differ by -0.00086% with equal 7,941 requests and 43,932,508,608 work units.
This localizes the current small difference to worker execution cost rather than
increased model work or parent CPU. The historical 18.54-second CPU difference
has no equivalent worker counters and its owner/physical cause remains unproven.
Instrumented observations are separate from formal product timings and exclude
the final worker response/cleanup suffix. They do not erase the slow formal run.

The [adjudicated receipt](../.verification/execution-cost-20261024/soi-worker/candidate-identicalvalues-r1/run-r1/adjudicated-final-receipt.json)
passes three complete saved-data comparisons and 44 authentication refusals.
The initial comparison incorrectly assigned fixed worker/catalog array slots.
The actual producer appends evidence paths in sorted path order; the record
contract validates membership. The correction authenticates unique complete
identity/descriptor pairs, preserving raw order and rejecting missing, duplicate
or altered entries. The original failure is retained and no CLI is rerun.

The [candidate resource execution](../.verification/execution-cost-20261024/integration/runtime-resource/summary.json)
links the fixed candidate's actual object subset and executes capacity refusal,
cancellation after eight accepted steps, then a fresh full 3,944-point retry.
Every scope releases its owners; final live/temporary bytes are zero, all 729,661
reservations have corresponding releases, and no invalid release occurs. The
original 4 GiB native/temporary, 8 GiB live and cumulative work limits remain.
All formal and diagnostic lanes terminate with no owned process or staging
residue and unchanged input/product identities.

The finite adoption decision uses the recovered Native API/prepared CLI time,
identical numerical/persistence behavior, explicitly admitted snapshot retention,
control-bounded observed footprint/RSS maxima and successful failure/release
paths. It does not assert improved mean prepared RSS, a universal model speedup,
or a recovered causal explanation for an uninstrumented historical run. Checked
refactorization remains opt-in. The unchanged R76 source projection retains only
its original scope; continuous-time existence/continuation, admissible initial
sets, all histories/phases/PVT and standalone release obligations remain open.

## Selector and cleanup measurement

The [focused qualification](../.verification/execution-reuse-repair-20261024/checker/selector-cost-r2-qualification.json) validates stage-owned timing at existing scalar, finite, paired and context-close boundaries. A fixed 42-cell aggregate records inclusive wall/CPU time and separate close counters; overlapping inclusive groups must not be summed. No per-partition timer, producer cache authority or mathematical predicate is introduced. The original full three-stage run remains a separate obligation.

Ten behavioral cases and storage/publication checks pass in 2.596 seconds, with 210,665,472 bytes of observed process RSS, no surviving owned process and confirmed cleanup. The unchanged disabled path consumes exactly 3,237,203 work units in both versions; enabled measurement accounts for its additional 198,281 units. The tests distinguish unrelated caller exceptions, work/cancellation failures, row/context cleanup failures and clock failures while preserving the primary failure. Aggregate storage is 3,760 of 4,096 admitted bytes; the retained prior snapshot is 3,416 of 4,096, and the measured publication peak is 10,745 of 131,072. Fixture timings are not estimates of full-stage cost.

Original unsuccessful attempts remain retained: two process-inventory admission refusals, then one completed-case worker whose report failed tuple/list readback and whose checkpoint name collided with accounting `work.json`. The corrected worker uses a checkpoint subdirectory and constructs JSON-native expected metadata before the unchanged exact readback comparison. Its successful terminal accounting does not refund the earlier unknown worker's conservative 90-million-unit debit.

A bounded read-only observation established that compact process output was 140,810 bytes with exit status zero. The guard now streams full command names, retains the same ownership predicates and 131,072-byte storage bound, and separately declares a measured 262,144-byte total I/O bound. This is an explicit monitoring I/O admission change, not an unchanged byte limit. Full mathematical source and the original full-run limits remain unchanged.

## Physical proof and release boundary

The retained [bounded R69 replay](../.verification/execution-reuse-20261024/proof/r69-replay-execution.json) passed preflight and the first five producer/checker stages, then the final complete checker reached its original 1,800-second limit. All 32 admitted and 39 qualified source facts remained unchanged. No worker survived cleanup. This is a recorded incomplete proof, not a passing result; no limit, physical domain or required stage was reduced.

The next R70 replay also reached its original whole-run deadline. Its cleanup receipt failure exposed a supervisor ownership problem. The correction retains the stable Python interpreter identity, preserves the primary failure, and has separately prepaid cleanup work; five supervisor fault cases pass. The checker now intersects the smaller of the scalar domain and tag sets while retaining every membership and evaluation condition. The original source-built fixture plus 20 direct cases pass, including both cardinality directions, refusal, cancellation and held-traceback release. These focused results do not replace the complete replay.

R71 exact-binding preflight passes. After two RAM refusals, one disk refusal and recorded inactive-cache cleanup, one full replay started. P0/C0/P1/C1/P2 pass; C2 remains incomplete at the original 1,800-second deadline. Cleanup confirms no remaining owned process. Peak process RSS was 4,384,210,944 bytes. The interrupted stack is in finite-adapter checking after the scalar selector had progressed; it is not evidence of a numerical mismatch or a completed proof. Prior and uncertain work remains carried conservatively without reset or refund. The original three stages, 8 GiB RSS and 2 GiB managed-storage limits remain unchanged. No automatic retry is authorized by this result.

The combined finite-row regression now passes in 2.503 seconds, with a 231,849,984-byte child RSS peak and no surviving owned process. Its six cases compare the actual old/current execution path, exact failure codes, cancellation, held-traceback release and independently bound tag-owner lifetime. There are 75 finite calls, one independent tag-map preparation and 75 borrows; 45 source/control facts match after execution. The existing occupied-storage admission is synchronized at the row boundary, and independently checked reverse-tag/max data is retained only for the same invocation and original node table. Neither change weakens mathematical cases or acceptance conditions. Production diagnostic counters remain sampled prefixes, not exact final totals.

The [fixed R72 replay](../.verification/execution-reuse-repair-20261024/checker/r72-execution-disposition.json) preserves the original three stages, 813 axes and 52,995 roots. Exact preflight passes. A pre-Popen supervisor-selection refusal is retained separately; no mathematical worker ran in that rejected control attempt. P0/C0/P1/C1/P2 pass in 85.846/115.248/115.708/247.825/162.304 seconds. C2 begins at 758.962 seconds and reaches a saved prefix of 17,910 finite calls, one independent tag preparation and 17,910 borrows.

At 1,433.591 seconds, observed free disk falls to 3,443,118,080 bytes, below the unchanged 3.5 GiB runtime floor. The supervisor sends INT then TERM and finishes after 1,435.166 seconds with cleanup confirmed. This is **disk-floor-stop**, not a 1,800-second timeout or a completed source proof. C2 receives only a 676.205-second execution window before termination. Child peak RSS is 4,892,704,768 bytes, below the 8 GiB bound. All 57 source/control facts remain unchanged and no owned process survives. The terminal work file is absent, so the selected worker/supervisor ceilings are conservatively retained; total carried accounting is 2,219,181,102,108, including post/review allowances. No automatic retry follows this result. The earlier R71 timeout remains a separate failed execution.

The [R73 controls](../.verification/execution-reuse-repair-20261024/checker/r73-ready-controls.json) are prepared but neither preflight nor full execution has started. They preserve R72 mathematical source and per-run limits, carry all prior work, and require a fresh 8 GiB disk / 16 GiB RAM admission. They were held after capacity loss during the separate SOI diagnostic. The accepted stabilization plan now requires measured selector/cleanup separation before a new replay; R73 is retained unexecuted and must not be reused if its source/control identity changes. Prepared controls are not completion evidence.

[R74 controls](../.verification/execution-reuse-repair-20261024/checker/r74-ready-controls.json) bind the qualified measurement delta to exact retained R72 premises, keeping historical archived source roles distinct from current source. Its bounded preflight passes in 1.122 seconds without executing any producer/checker stage. Full execution started on 2026-10-24 at 08:53 UTC after fresh disk/RAM and ownership admission, with the original six producer/checker phases, 813 axes, 52,995 roots, 1,800-second wall, 8 GiB RSS and 2 GiB managed limits. It terminates after 1,578.839586 seconds with a concrete comparison refusal in C2: `Selector validity covers exactly original address/index cases` (`check_finite_adapter`, reached through `_check_stage_wiring`). The first five phases pass; the complete proof does not. Peak RSS is 5,408,882,688 bytes, cleanup is confirmed, no owned process remains, and all recorded close-failure counts are zero. This is not a timeout or capacity failure. Known worker accounting is 2,350,105,827,483 and supervisor work is 7,402,361; post work is 4,213,496 and the inclusive review bound is 636,497, including its explicitly conservative preparation component. The sealed [terminal receipt](../.verification/compensated-norm-followup-20261019/provider/source-precision-stage-r1/actual-v5-r74-selector-cost-completion.json) binds all 58 unique source/control facts unchanged. The conservative continuation cursor is 2,350,118,079,837. Prior work is carried at 2,219,614,102,108; the selected maximum of 2,461,036,092,172 is an admission ceiling, not consumed work or proof completion. The final coverage gate remains unresolved at full-run scope. C2 finalized at 756.670 seconds: scalar checks account for 507.049 seconds, finite checks for 30.661 and paired checks for 81.800; these inclusive groups overlap. Corresponding close times are 0.176, 0.192 and 0.033 seconds, with context close at 0.113. This executed prefix identifies scalar evaluation as a major cost and does not support cleanup as the dominant cause. The retained R74 failure does not record enough operand details to identify its exact original and candidate case. A bounded caller diagnostic will preserve those already-available scalar operands if a subsequent run refuses; it will not retain source tables through cleanup.


The independently reproduced constant-offset defect is now locally corrected. The producer and source-based wiring reconstruction preserve a constant offset, but the old finite checker incorrectly enumerated other offsets as reachable. The repair authenticates the constant and complete candidate node against independent original source, then constrains only that input coordinate. Dynamic offsets still cover every registered displacement and the outside-domain case. The [old-code refusal](../.verification/execution-reuse-repair-20261024/checker/constant-offset-r1/old-red-qualification.json) and [eleven corrected-path cases](../.verification/execution-reuse-repair-20261024/checker/constant-offset-r1/new-green-r2-qualification.json) retain separate source identities. Corrected cases pass in 0.282 seconds, with 141,361,152-byte process RSS, zero live scratch and no owned process. They reject changed source/candidate literals, missing guards, wrong targets, unregistered bases and omitted dynamic cases, and exercise capacity, cancellation and held-traceback release. Combined mathematical work is 194,233 under the preselected four-million-unit local bound. Review found authentication outside the cleanup boundary; the corrected boundary and retained-traceback checks close that finding. This proves the concrete local defect and repair, not its causal identity with R74 or completion of C2.

R74's measured scalar cost also motivates one separate, limited change: avoid repeating child-flag lookup and comparison in continuation phases after phase zero has already established no match against the same immutable state table. Every existing child work charge and its order remain unchanged, as do tag-dependent evaluation, memo identity, arithmetic and failure/cleanup order. The qualified constant-offset checker is retained as the exact old source for local differential tests. The [local differential qualification](../.verification/execution-reuse-repair-20261024/checker/scalar-child-r1/qualification-r2.json) now passes nine cases and eighteen actual old/current selector calls in 0.492 seconds, with 149,340,160-byte process RSS and zero surviving process or temporary reservation. Ordered work, reservations/releases, pair charges, diagnostics, typed refusal details and phase-1/2 refusal positions match exactly. Each membership/value lookup count falls from 35 to 23 for store/read and from 34 to 22 for the shared-child case; mathematical accounting remains identical. The retained JSON-boundary review finding was corrected before execution. All 39 source and four control facts remain unchanged. This closes the local operation-reduction contract; complete-stage speed and proof remain unqualified until the original replay passes.

[R75](../.verification/compensated-norm-followup-20261019/provider/source-precision-stage-r1/actual-v5-r75-local-closures-completion.json) binds the two locally qualified repairs and runs the original three stages without reducing any domain or per-run limit. P0/C0/P1/C1/P2 pass. C2 completes 54,422 scalar, 162,584 finite and 180 paired checks without a local check/close failure, but its subsequent complete-wiring traversal refuses `Complete independent scalarization coexistence` at the unchanged 2 GiB managed limit. The whole invocation fails after 1,576.219 seconds, with 5,294,473,216 bytes of peak RSS, all 60 source/control facts unchanged and no surviving owned process. No final qualification is issued. This is a managed-capacity refusal, not timeout, disk exhaustion or successful C2.

The finalized scalar portion takes 429.836 seconds versus R74's 507.049 seconds with the same 54,422 calls and 59,481,867 pending pops. C2 also reaches more finite cases than the failed R74 run, so whole-run times are not equivalent completed-work measurements. Inclusive scalar/finite/paired timers overlap and must not be summed. All known and conservative historical work remains carried: R75's terminal cursor is 2,490,102,797,516 against the selected 2,591,870,069,901 ceiling; the difference is unused allowance, not refunded work.

The bounded follow-up identifies no double charge at the failed reservation. At that point `target_seen` owns 185,152,000 admitted bytes for membership and count, `target_pending` owns 8,749,952 bytes for the distinct DFS stack, and other outer state owns 73,026,304 bytes. The repair replaces only membership/count storage with a bitmap over the authenticated dense node namespace. Its owner admits 384 header bytes plus the ceiling of node-count/8 before allocation, charges initialization work, and drops backing before releasing its lease. Original node validation, DFS order, pair order and per-node work remain unchanged. The failed R75 result is retained rather than promoted by this diagnosis.

The [bitmap qualification](../.verification/execution-reuse-repair-20261024/checker/target-visited-r1/qualification.json) passes nine cases/eighteen actual old/new closure calls plus five owner cases in 0.380 seconds, with 133,398,528-byte peak RSS and no surviving process. Chain admission falls from 8,288 to 520 bytes, and shared-graph admission from 8,416 to 1,576 bytes. Under a 1,024-byte test cap the old set refuses while the new 64-node case succeeds. Invalid/mutated IDs, work/cancellation/quota/allocation failures and held-traceback drop-before-credit all pass; original work and traversal order match after separately accounting for new bitmap initialization. Mathematical work is 2,540,325 of four million. The 39 source facts, four controls and old R75 archive remain unchanged; no retry occurs. The conservative cumulative cursor is 2,490,154,797,516, including all prior work and selected control allowances without refunds. Original full-stage fit within 2 GiB is still a separate verification obligation.

The [R76 terminal record](../.verification/compensated-norm-followup-20261019/provider/source-precision-stage-r1/actual-v5-r76-target-visited-completion.json) now completes P0/C0/P1/C1/P2/C2 on the fixed repaired source. C2 passes at 1,717.164 seconds; the supervisor finishes at 1,719.230 seconds with exit zero and peak RSS 4,888,199,168 bytes (about 4.55 GiB). The original 1,800-second, 8 GiB RSS and 2 GiB managed-storage limits, 813 axes, 52,995 private roots, getters and single-restore scope remain unchanged. All 54,422 scalar, 162,584 finite and 180 paired checks complete without check/close failures. This closes the full-run source-projection obligation that R75's managed refusal left open. It is not a same-completed-work speedup over the failed R75 run. The scalar portion takes 457.407 seconds versus R75's 429.836; inclusive phase timers are not additive.

The [post-run binding](../.verification/compensated-norm-followup-20261019/provider/source-precision-stage-r1/actual-v5-r76-target-visited-post-source.json) confirms all sixty source/control facts unchanged and no surviving owned process. There is no full-run retry. A preparer bound assertion and a later terminal-metadata JSON/literal conversion error are retained as control failures; neither is hidden, rerun as a mathematical test, or used to alter the successful worker result. R76 carries the previous 2,490,154,797,516 work units and explicitly selects a supplemental cumulative ceiling of 2,731,789,787,580, retaining all historical and conservative consumption without reset or refund. This is an increased operating work allowance, not unchanged cumulative capacity; per-run time, RSS, managed storage and proof coverage remain fixed.

The raw R76 qualification has `status=passed` and `sourceProjectionQualified=true`. It explicitly retains `ADQualified=false`, `SDKExportQualified=false`, `historyQualified=false`, `runtimeDomainQualified=false`, `rawCOSDIQualified=false`, and source-artifact-composition `globalQualification=false` / `releaseQualified=false`. R75 still has no final qualification file; its absent flags remain distinct from R76's explicit fields. The open product obligations include inclusion of physically admissible initial states, the complete input/phase family, branch continuation and infinite-history composition, original DAE constraints, and exact PVT authority. Finite point/trajectory evidence, this conditional source-projection success and LU guards do not discharge them. That source-projection receipt does not assess performance adoption. EX.9 separately qualifies the exact-value Native selection above; it does not identify the physical cause of the uninstrumented historical SOI slowdown or close these product proof obligations.

## Reproduction and retained artifacts

R76's whole coexisting managed-storage peak was not recorded. Its successful admitted execution establishes fit for this candidate; retained qualification bytes (1,722,828,646), component peaks and process RSS cannot substitute for that unmeasured whole peak. The final cumulative cursor is 2,630,316,302,645 against the selected 2,731,789,787,580 ceiling.

The current evidence root is `.verification/execution-reuse-repair-20261024/`; earlier `.verification/execution-reuse-20261024/` evidence remains retained. It retains exact source manifests, public dependency locks, build commands/logs, frozen binaries and test bundles, input identities, bounded runner receipts, complete saved outputs, and failed attempts. Model assets are external and must retain the recorded identities; this local corpus is not a distributable model bundle.

The [r3 cleanup receipt](../.verification/execution-reuse-20261024/cleanup-receipt-r3.json) records deletion of only four inactive generated cache directories, recovering 665,419,776 allocated bytes. Frozen inputs, results, binaries, products and dependency state were retained and their selected identities rechecked.

The [inactive prebuilt-cache cleanup](../.verification/execution-reuse-repair-20261024/inactive-prebuilt-cache-cleanup-r4.json) removes 1,829,806,080 allocated bytes of unused October 13 SwiftPM caches. Frozen source and product hashes remain unchanged. Other cleanup receipts in the repaired evidence root retain the exact deleted paths; original sources, dependencies, saved outputs and required binaries remain available.

The [subsequent bounded cleanup](../.verification/execution-reuse-repair-20261024/inactive-metadata-diagnostic-clone-cleanup-r5.json) removes 65 inactive build-metadata files totaling 76,443,648 allocated bytes and replaces two already verified duplicate diagnostic CSVs with APFS clones of the exact reference. Paths, bytes, mode, access/modification timestamps and independent file identity are retained and checked after replacement. The observed free-space increase is 318,492,672 bytes; concurrent system activity prevents treating it as an exact allocator reclaim measurement. No numerical source, executable, unique saved output or active build is removed.

The subsequent r7–r12 cleanup removes only classified inactive compiler/index/link caches, downloaded prebuilt/artifact caches, and two clean CodeEditLanguages dependency units plus the previously qualified 27-checkout cache units. The six deletion receipts record 7,888,773,120 allocated bytes before deletion; APFS sharing and concurrent system activity mean this is not an exclusive-space-recovery measurement. Exact recovery URL/revision metadata and the matching CodeLanguages artifact copy remain saved. Locks with mismatched revisions were retained, rather than treated as equivalent reconstruction inputs. All current binaries, model assets, source snapshots, proofs and saved results remain available. Deletion was preceded by process/open-reference checks.

After their dependent qualifications finished, [resource-helper cleanup](../.verification/execution-reuse-repair-20261024/resource-r5/cleanup-receipt.json) removed 177,606,656 allocated bytes, and [OSDI compiler-cache cleanup](../.verification/execution-reuse-20261024/build-cleanup-receipt-osdi-r5.json) removed 211,775,488 allocated bytes. Both verified no active process/open reference first and retained exact binary/evidence anchors. Products, resource bundles, target objects, module interfaces, source and saved results remain available. Separately observed free-space increases are not equated with allocated bytes removed.

The EX.8 [bounded cache cleanup](../.verification/execution-reuse-repair-20261024/cli-resource-ex8-resume-r1/cache-cleanup-receipt.json) removes six inactive compiler/index cache directories after both corrected tests and resource helpers finish. It records 192,770,048 allocated bytes before deletion and a separately observed 193,073,152-byte free-space increase. Owned-process/open-reference checks pass; all original source, linked production objects/modules, generated test entry, frozen products, test bundles and success/failure evidence remain unchanged.
