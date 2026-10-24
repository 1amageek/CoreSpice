# Execution reuse qualification

This is a finite Native CPU verification record for E1–E5. The [Analysis design](../Sources/CoreSpiceAnalysis/DESIGN.md#fixed-candidate-measurement-and-release-gate) owns the acceptance contract. These results do not qualify all phases, histories, corners, or a standalone product release.

The [final evidence index](../.verification/execution-reuse-20261024/e5/final-evidence-r3.json) binds the fixed implementation and retained receipts. Finite execution checks pass; the performance default-adoption and complete physical-proof gates remain open.

## Fixed implementation and inputs

| Item | Identity |
|---|---|
| Baseline source | `95245b19d7da41364f8bc62d368409218c42e914` |
| Implemented source | `759610bc12267169269979b2cb4d14c636bd2345` |
| Fixed r3 source manifest SHA-256 | `e4b11c340d5e62bf8e3e5a48b64e06f37a5b3990fd92fd6c8621cf9451071152` |
| Fixed r3 API qualification executable SHA-256 | `79ef16de2d8bb2b864faad501e1fd1810a41f11969559ae626351b52095d144c` |
| Fixed r3 CLI SHA-256 | `861ccd55a9c1090485448e6017c77ff93b44ff260aa80d4c1a436579db414751` |
| Toolchain / execution | Swift 6.4.0 release / Native arm64 CPU / release optimization |
| Dependencies | Public exact swift-osdi 2.0.0, CircuiteFoundation and ToolQualification 26.1021.1, SignoffToolSupport 26.1018.0 |

The [source-to-commit binding](../.verification/execution-reuse-20261024/e5/git-source-r3-binding.json) checks all 1,743 non-progress files against the frozen source and Git commit. The shader header symlink is materialized to the identical committed target bytes in the build snapshot. Later progress/report edits are not numerical source changes. No dependency override or external numerical solver is introduced.

The component owners remain [NumericalState](../Sources/CoreSpiceDevices/NumericalState/DESIGN.md), [PreparedExecution](../Sources/CoreSpiceAnalysis/PreparedExecution/DESIGN.md), and [SparseFactorization](../Sources/CoreSpiceCompile/SparseFactorization/DESIGN.md). The simulator remains Pure Swift; official model evaluation stays behind swift-osdi.

## Implemented behavior

| Work item | Change | Behavioral evidence |
|---|---|---|
| E1 | Immutable validated layout/frame owners retain paired current/previous/two-previous state; scalar reads avoid whole-vector revalidation | Malformed pairs, binding mismatch, history retention, capacity refusal, cancellation and final-owner release |
| E2 | Invocation-owned capability tables retain the original ordered devices; an acquired-entry prefix owns reverse exactly-once session cleanup | Fresh stamp inputs, optical precedence, partial begin/commit, copied-owner contention, finalizer return/throw and release ordering |
| E3 | Completed factors are reused only for fully bit-identical finite matrix entries and the exact structure/epoch | Signed zero/complex component keys, invalidation before failure, stale-solve rejection, copied solver ownership |
| E4 | Complete reach order is reused only while each prior pivot and ordered fill guard matches; a recorded mismatch restarts the same dynamic algorithm | Independent real/complex references, new/disappearing fill, pivot changes, bounded refusal and cancellation |

An E5 resource check found Array spare capacity larger than the prepared table reservation. The correction uses safe exact-capacity `UniqueArray` storage behind immutable owners, admits storage before construction, and keeps leases with extracted table owners. An unused count-based frame allocation factory was removed. Session cleanup now ends the successful prefix before completion finalization, including finalizer failure. No arithmetic or precision gate changed.

The fixed r3 [component summary](../.verification/execution-reuse-20261024/e5/component-r3-summary.json) contains 110 passing tests: 10 history, 96 Analysis and 4 Native PEX. The 46 LU component tests remain applicable because the numerical LU source and its premises are unchanged. Earlier failed build/harness receipts are retained; they are not counted as passing evidence.

## API, CLI and independent numerical checks

The [Native r3 summary](../.verification/execution-reuse-20261024/e5/native-models-r3/summary-r3.json) records 43 passing tests with zero skips across 18 invocations: 31 focused tests and 12 original full schedules. Every invocation uses the fixed source, test bundle, CLI and environment; the original stop times, precision policies, paired state and accepted histories remain unchanged. No owned process survives completion.

The [CLI qualification receipt](../.verification/execution-reuse-20261024/e5/cli-models-r3/qualification-final.json) records 19 passing tests and 16 completely decoded trajectories, including the original four-family schedules and SOI 101 variants. All 1,390 recorded owned process incarnations were closed and staging was empty. Thirteen trajectories reused 4,296 independent C point checks only after whole mathematical-input equality and a fresh artifact commitment check; three trajectories passed 2,692 new C calls. The resulting 6,988 finite points retain their original model, parameter, precision and source conditions.

The independent C residual checker is an external oracle, not the primary solver. Its versioned v4 adapter admits the current producer/solver identity pair and recomputes canonical commitments. It preserves the mathematical replay and tolerances; foreign and altered artifacts remain rejected. Reusing earlier C calculations requires complete equality of all mathematical inputs and a newly checked binding to each new artifact. A finite trajectory match does not become a continuous-time or all-history proof.

## Resource and lifecycle evidence

The [r3 resource execution](../.verification/execution-reuse-20261024/e5/resource-r3/summary.json) uses the original extracted PEX fixture through the actual Native path:

| Path | Result |
|---|---|
| Bounded storage refusal | Typed refusal, no success publication |
| Cancellation after eight accepted steps | Cancellation propagated; resources released |
| Fresh complete retry | 3,944 saved points, 3,943 accepted steps, 4 rejected steps, 7,923 Newton iterations |
| Final owner release | 789,163 reservations matched by 789,163 releases; live and temporary accounting both zero; no invalid release |
| Owned process cleanup | Zero survivors |

Peak admitted live payload was 1,483,245,041 bytes and temporary payload 593,613,059 bytes. These are managed reservations, not heap/RSS measurements. The resource probe's measured process RSS was 242,745,344 bytes. Sparse fixed-slot admission includes explicit logical slack and COW overlap; it does not claim an allocator/RSS hard ceiling. E1/E2 retained capacity and exact-capacity table admission are checked separately.

For this 1,766-variable / 4,746-device PEX input, E2 admits 10,251,600 bytes for the entries, limiter table and empty optical table metadata. E1 admits 147,584 bytes for the layout, 1,806 bytes for its validation scratch and 14,432 bytes for the initial frame/vector owners. E3/E4 retain one matrix snapshot and its numeric plan under separate leases, including replacement overlap. The saved resource record does not expose their individual retained-byte totals. These owner costs cannot, by themselves, explain a process RSS difference; allocator behavior and RSS are not inferred from the admission ledger.

## Numerical reuse cost and adoption

[Four-family policy diagnostics](../.verification/execution-reuse-20261024/e5/lu-nonlinear/three-policy-summary.json) compare disabled, identical-value and checked policies over complete original nonlinear schedules. All saved high/low/time values, accepted histories and operating points are bit-identical. This demonstrates finite numerical preservation, not a universal speedup.

| Family | Exact-hit count | Checked restarts | Checked factor work versus disabled |
|---|---:|---:|---:|
| BULK | 2 | 1 | +43.26% |
| CMG | 2 | 1 | +41.56% |
| IMG | 0 | 8 | +36.95% |
| SOI | 0 | 45 | +28.73% |

These small matrices can spend more work on comparison and guards than they save in reach traversal. Phase timers from concurrent diagnostic runs are identified as diagnostic; their percentages are not converted into a speedup claim. Guard/restart work counts are not wall times. The public solver constructor retains `disabled`; Native's checked policy remains the explicitly selected qualification candidate.

### Repeated extracted PEX measurement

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

### Four-family CLI measurements

The [fixed comparison plan](../.verification/execution-reuse-20261024/e5/cli-models-r3/controlled-model-pairs-plan.json) runs each representative baseline/candidate pair once, sequentially. The [final receipt](../.verification/execution-reuse-20261024/e5/cli-models-r3/controlled-model-pairs/final-receipt.json) retains all eight invocations and zero retries. These are observations, not a statistically established speedup. The model decks, parameter/precision policies, time schedules, catalogs and worker identities are unchanged. Individual model API performance was not measured; its numerical behavior and persistence are covered by the separate Native/product tests.

| Model | Baseline CLI, seconds | Candidate CLI, seconds | Baseline / candidate process RSS, MiB |
|---|---:|---:|---:|
| BULK | 32.94 | 32.58 | 68.00 / 68.00 |
| CMG | 6.09 | 5.87 | 68.55 / 68.56 |
| IMG | 13.23 | 13.05 | 67.45 / 67.45 |
| SOI 101 | 66.17 | 69.29 | 265.11 / 265.11 |

All 110,746 numerical JSON leaves, display CSV cells, paired CSV cells, accepted histories and row mappings agree. Cold readback/comparison ran in a separate process after the timed CLI invocations and took 0.076–0.128 seconds. All 24 recorded owned process incarnations exited and staging was empty. Per-process RSS is not an aggregate peak including all precision workers. The comparison runner initially classified the nested `precision.configurationSHA256` identity as unexpected; the raw failed receipts are retained. Its producer directly projects the already compared top-level configuration identity, whose framing includes the changed solver identity. The final receipt separately establishes that exact relationship without excluding numerical fields or rerunning the simulations. Machine load and unrelated compiler/browser processes are recorded; the machine was not globally idle.

The performance gate remains unmet: the PEX CLI median and SOI single-pair time increased, and the PEX process-RSS increase is not fully attributed. The candidate is retained for qualification; the evidence does not authorize treating checked reuse as a qualified new product default.

## Physical proof and release boundary

The [one bounded R69 replay](../.verification/execution-reuse-20261024/proof/r69-replay-execution.json) passed preflight and the first five producer/checker stages, then the final complete checker reached its original 1,800-second limit. All 32 admitted and 39 qualified source facts remained unchanged. No worker survived cleanup. This is a recorded incomplete proof, not a passing result; no limit, physical domain or required stage was reduced.

Complete source projection, AD/SDK export, history/runtime domain, global qualification and release qualification remain false. The open obligations include inclusion of physically admissible initial states, the complete input/phase family, branch continuation and infinite-history composition, original DAE constraints, and exact PVT authority. Finite point/trajectory evidence and LU guards do not discharge them.

## Reproduction and retained artifacts

The task-local evidence root is `.verification/execution-reuse-20261024/`. It retains exact source manifests, public dependency locks, build commands/logs, frozen binaries and test bundles, input identities, bounded runner receipts, complete saved outputs, and failed attempts. Model assets are external and must retain the recorded identities; this local corpus is not a distributable model bundle.

The [r3 cleanup receipt](../.verification/execution-reuse-20261024/cleanup-receipt-r3.json) records deletion of only four inactive generated cache directories, recovering 665,419,776 allocated bytes. Frozen inputs, results, binaries, products and dependency state were retained and their selected identities rechecked.
