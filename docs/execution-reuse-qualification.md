# Execution reuse qualification

This records the finite Native CPU implementation and qualification of E1–E5. The [Analysis design](../Sources/CoreSpiceAnalysis/DESIGN.md#fixed-candidate-measurement-and-release-gate) owns acceptance. Numerical preservation, performance adoption, complete source projection, and physical proof are separate gates. All-phase/history/corner and standalone release qualification remain open.

The prepared-storage repair is `cee61027feaf573a0ef3e16ebdc6d29dc3cf12c7` (r4). The current r5 stabilization retains that repair and selects disabled LU reuse in ordinary Native execution. Its focused evidence is recorded separately below; r4 performance is not r5 performance. Repeated PEX performance is complete. Four-family repeated performance is also complete, with model slowdowns retained; the original complete three-stage checker remains open; earlier failures remain part of the record. The [previous r3 index](../.verification/execution-reuse-20261024/e5/final-evidence-r3.json) retains the pre-repair observations.

## Fixed implementation and inputs

| Item | Identity |
|---|---|
| Baseline source | `95245b19d7da41364f8bc62d368409218c42e914` |
| Implemented source | `cee61027feaf573a0ef3e16ebdc6d29dc3cf12c7` |
| Fixed r4 source manifest SHA-256 | `bd31f37c924ee6f8b21deebf5a68c5f9e428125278e7654e57420bb6a187760b` |
| Fixed r4 API qualification executable SHA-256 | `12b6c4fc5c849feed97fa12eda027a930eb3fd4be4058623fbc41099cb3802f9` |
| Fixed r4 CLI SHA-256 | `7b4782a6a5744cfa20bdd602089239d1162d389fa58f386ffc0d5b6f21ab945e` |
| Toolchain / execution | Swift 6.4.0 release / Native arm64 CPU / release optimization |
| Dependencies | Public exact swift-osdi 2.0.0, CircuiteFoundation and ToolQualification 26.1021.1, SignoffToolSupport 26.1018.0 |

The [source-to-commit binding](../.verification/execution-reuse-repair-20261024/git-source-r4-binding.json) checks all 1,745 non-progress files against the frozen source and Git commit. The shader header symlink is materialized to the identical committed target bytes in the build snapshot. Later progress/report edits are not numerical source changes. No dependency override or external numerical solver is introduced.

The component owners remain [NumericalState](../Sources/CoreSpiceDevices/NumericalState/DESIGN.md), [PreparedExecution](../Sources/CoreSpiceAnalysis/PreparedExecution/DESIGN.md), and [SparseFactorization](../Sources/CoreSpiceCompile/SparseFactorization/DESIGN.md). The simulator remains Pure Swift; official model evaluation stays behind swift-osdi.

## Ordinary Native policy stabilization (r5)

The [Native contract](../Sources/CoreSpice/NativeExecution/DESIGN.md#ordinary-solver-policy) selects `disabled` until workload adoption passes. Historical `1daa040` and fixed r3 remain references; r5 retains all verified r4 prepared-storage changes. No automatic policy selection, numerical algorithm, tolerance, arithmetic order, state semantics, output schema or dependency changes are introduced.

The [fixed-source focused qualification](../.verification/execution-reuse-repair-20261024/native-default-r5/qualification-summary.json) binds source manifest `117749dd420acef833bd84d8086c65dfcda1b0a89b287b2ba06676c1acdb87e4`, new Native test bundle `43c02af4e3affeb2551894abe6e573d8db53b6e6078d9bc5b8e89ce9e3cc4e9b`, and actual CLI `befbf5c7e74d9b5207846bcc5595e0dcfe5ec8531655f6ad8d3a77db6681d195`. Both use Swift 6.4.0 release optimization; the test bundle additionally enables testing, while CLI flags match the original product build.

| Execution | Observed result | Scope |
|---|---|---|
| Prepared Native suite | 48 passing test functions | Actual ordered preparation, execution and failure/lifetime paths |
| Sparse Native PEX suite | 4 passing test functions | Source DC/AC/transient/noise, numerical checks, resource refusal and fresh retry |
| Actual r5 CLI smoke | 1 passing test function | Available four-family commands and JSON failure exit |

The prepared-suite harness expected six functions but discovered 48 because extension tests share the suite. Its original nonzero harness receipt is retained. A separate disposition verifies that all six intended test IDs passed within the 48 successful functions; no test was rerun or original receipt rewritten. The other two invocations have matching counts. There are zero product test failures, zero retries and zero surviving owned processes. Frozen source and products remain unchanged. The retained r4 CLI test bundle is only an external driver/decoder for the new executable; it is not evidence of r5 API behavior.

This closes the ordinary-policy dispatch regression. It does not establish r5 whole-workflow performance, complete four-family precision qualification, the original three-stage checker, or global physical guarantees. These remain separate acceptance gates.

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

## Physical proof and release boundary

The retained [bounded R69 replay](../.verification/execution-reuse-20261024/proof/r69-replay-execution.json) passed preflight and the first five producer/checker stages, then the final complete checker reached its original 1,800-second limit. All 32 admitted and 39 qualified source facts remained unchanged. No worker survived cleanup. This is a recorded incomplete proof, not a passing result; no limit, physical domain or required stage was reduced.

The next R70 replay also reached its original whole-run deadline. Its cleanup receipt failure exposed a supervisor ownership problem. The correction retains the stable Python interpreter identity, preserves the primary failure, and has separately prepaid cleanup work; five supervisor fault cases pass. The checker now intersects the smaller of the scalar domain and tag sets while retaining every membership and evaluation condition. The original source-built fixture plus 20 direct cases pass, including both cardinality directions, refusal, cancellation and held-traceback release. These focused results do not replace the complete replay.

R71 exact-binding preflight passes. After two RAM refusals, one disk refusal and recorded inactive-cache cleanup, one full replay started. P0/C0/P1/C1/P2 pass; C2 remains incomplete at the original 1,800-second deadline. Cleanup confirms no remaining owned process. Peak process RSS was 4,384,210,944 bytes. The interrupted stack is in finite-adapter checking after the scalar selector had progressed; it is not evidence of a numerical mismatch or a completed proof. Prior and uncertain work remains carried conservatively without reset or refund. The original three stages, 8 GiB RSS and 2 GiB managed-storage limits remain unchanged. No automatic retry is authorized by this result.

The combined finite-row regression now passes in 2.503 seconds, with a 231,849,984-byte child RSS peak and no surviving owned process. Its six cases compare the actual old/current execution path, exact failure codes, cancellation, held-traceback release and independently bound tag-owner lifetime. There are 75 finite calls, one independent tag-map preparation and 75 borrows; 45 source/control facts match after execution. The existing occupied-storage admission is synchronized at the row boundary, and independently checked reverse-tag/max data is retained only for the same invocation and original node table. Neither change weakens mathematical cases or acceptance conditions. Production diagnostic counters remain sampled prefixes, not exact final totals.

The [fixed R72 replay](../.verification/execution-reuse-repair-20261024/checker/r72-execution-disposition.json) preserves the original three stages, 813 axes and 52,995 roots. Exact preflight passes. A pre-Popen supervisor-selection refusal is retained separately; no mathematical worker ran in that rejected control attempt. P0/C0/P1/C1/P2 pass in 85.846/115.248/115.708/247.825/162.304 seconds. C2 begins at 758.962 seconds and reaches a saved prefix of 17,910 finite calls, one independent tag preparation and 17,910 borrows.

At 1,433.591 seconds, observed free disk falls to 3,443,118,080 bytes, below the unchanged 3.5 GiB runtime floor. The supervisor sends INT then TERM and finishes after 1,435.166 seconds with cleanup confirmed. This is **disk-floor-stop**, not a 1,800-second timeout or a completed source proof. C2 receives only a 676.205-second execution window before termination. Child peak RSS is 4,892,704,768 bytes, below the 8 GiB bound. All 57 source/control facts remain unchanged and no owned process survives. The terminal work file is absent, so the selected worker/supervisor ceilings are conservatively retained; total carried accounting is 2,219,181,102,108, including post/review allowances. No automatic retry follows this result. The earlier R71 timeout remains a separate failed execution.

The [R73 controls](../.verification/execution-reuse-repair-20261024/checker/r73-ready-controls.json) are prepared but neither preflight nor full execution has started. They preserve R72 mathematical source and per-run limits, carry all prior work, and require a fresh 8 GiB disk / 16 GiB RAM admission. They were held after capacity loss during the separate SOI diagnostic. The accepted stabilization plan now requires measured selector/cleanup separation before a new replay; R73 is retained unexecuted and must not be reused if its source/control identity changes. Prepared controls are not completion evidence.

Complete source projection, AD/SDK export, history/runtime domain, global qualification and release qualification remain false. The open obligations include inclusion of physically admissible initial states, the complete input/phase family, branch continuation and infinite-history composition, original DAE constraints, and exact PVT authority. Finite point/trajectory evidence and LU guards do not discharge them.

## Reproduction and retained artifacts

The current evidence root is `.verification/execution-reuse-repair-20261024/`; earlier `.verification/execution-reuse-20261024/` evidence remains retained. It retains exact source manifests, public dependency locks, build commands/logs, frozen binaries and test bundles, input identities, bounded runner receipts, complete saved outputs, and failed attempts. Model assets are external and must retain the recorded identities; this local corpus is not a distributable model bundle.

The [r3 cleanup receipt](../.verification/execution-reuse-20261024/cleanup-receipt-r3.json) records deletion of only four inactive generated cache directories, recovering 665,419,776 allocated bytes. Frozen inputs, results, binaries, products and dependency state were retained and their selected identities rechecked.

The [inactive prebuilt-cache cleanup](../.verification/execution-reuse-repair-20261024/inactive-prebuilt-cache-cleanup-r4.json) removes 1,829,806,080 allocated bytes of unused October 13 SwiftPM caches. Frozen source and product hashes remain unchanged. Other cleanup receipts in the repaired evidence root retain the exact deleted paths; original sources, dependencies, saved outputs and required binaries remain available.

The [subsequent bounded cleanup](../.verification/execution-reuse-repair-20261024/inactive-metadata-diagnostic-clone-cleanup-r5.json) removes 65 inactive build-metadata files totaling 76,443,648 allocated bytes and replaces two already verified duplicate diagnostic CSVs with APFS clones of the exact reference. Paths, bytes, mode, access/modification timestamps and independent file identity are retained and checked after replacement. The observed free-space increase is 318,492,672 bytes; concurrent system activity prevents treating it as an exact allocator reclaim measurement. No numerical source, executable, unique saved output or active build is removed.

The subsequent r7–r12 cleanup removes only classified inactive compiler/index/link caches, downloaded prebuilt/artifact caches, and two clean CodeEditLanguages dependency units plus the previously qualified 27-checkout cache units. The six deletion receipts record 7,888,773,120 allocated bytes before deletion; APFS sharing and concurrent system activity mean this is not an exclusive-space-recovery measurement. Exact recovery URL/revision metadata and the matching CodeLanguages artifact copy remain saved. Locks with mismatched revisions were retained, rather than treated as equivalent reconstruction inputs. All current binaries, model assets, source snapshots, proofs and saved results remain available. Deletion was preceded by process/open-reference checks.
