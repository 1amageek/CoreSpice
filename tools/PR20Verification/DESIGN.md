# PR20 verification ownership

| Boundary | Responsibility | Check |
|---|---|---|
| start or resume → ready | Use one observation path, reserve one percentage point when converting the system report, apply the admission byte floors, log observations and bound the wait to 900 samples | Replay equal input, exact limits, interruptions, exhaustion and digest mismatch |
| ready → prepare_export | Recheck the environment just before exec. Only the launch guard can authorize a worker. A saved guard closes the attempt. | Reject repeated launch and insufficient disk at the final observation |
| supervisor → post_export | Verify group cleanup and input identities and preserve charged work on success or failure | Retain the terminal receipt for the next attempt |

The shell passes the run directory, evidence directory, interpreter and admission
digest in z, r, py and a37. The waiting process holds no worker state and grants
no permission to reuse an earlier launch. Existing evidence remains outside Git.

## Reproduction boundary

| Source | Consumer | Test |
|---|---|---|
| candidate and control templates | materialize.py renders the workspace path and checks every file before writing a new tree | Compare with the frozen inputs, reject a changed projection and an existing destination |
| Historical provider and receipt files | The run controller verifies the externally retained files at their original identities | check the complete guard list against admission |
| Original and projected terminal roots | CheckMapping validates the source in every stage, requires the evaluation projection and checks each present setup value | tests/status.py and tests/codec.py |

The projection owns the eleven file hashes. Selection checks the module location
and both SourceMap bindings captured by SourceLowering. The provider inputs stay
pinned separately. Test preparation in an unused sibling directory with the
same root depth. Rehearsals stop before exec and retain their own records.

On macOS the supervisor writes and closes its receipt before it writes
launch.stdout. A one-shot vnode notification waits for that write without
polling the worker. Check the file size after subscription for a prior write.
The post-check still owns terminal, process group, admission and budget checks.
Use exclusive output files. A second observer cannot repeat the post-check.

## Fixed worker startup sizing

| Input | Calculation | Independent check |
|---|---|---|
| Pinned post-check and canonical OSDIPR1 program | Stream hash and count in one pass with a bounded buffer. Compare section geometry, types, block phi totals and squares with the export receipt. | Failed receipt, truncation, changed digest, mismatch and cancellation tests |
| Retained worker source and arm64 ABI receipt | Reuse the pinned allocation sequence and strides. Round each nonempty or zero-size request to the allocator alignment and include one header per allocation. Check identity capacity and final slot doubling against uint32. | Fixed worker cold start with the exact capacity and one byte less, for point and range |
| Setup size and active count | Account for each aligned region of the selected transport, separately from the arena. | Compare real mappings including a collapsed node map and a parameter fact |

The scanner holds one section chunk at a time, bounded by 64 KiB, and a
constant set of counters. The file has an existing 2 GiB export ceiling.
For k phi edges in one block, Program.c visits all k(k-1)/2 earlier pairs.
A valid startup must finish those comparisons. The total is (sum of squares
minus total edges) divided by two. No expression is evaluated in sizing.

## Single-image transport

| Boundary | Owner and lifetime | Evidence |
|---|---|---|
| Accepted program → linker | The caller pins the bytes and profile. The linker embeds the file directly in a read-only Mach-O section. A separate C record exposes a bounded pointer into this section for the library lifetime. | Compare linked extent and digest with the input, including after a program mutation. |
| Library → SDK snapshot | The existing SDK loads the descriptor and copies the program into a controlled owner before the library closes. | Compare the existing SDK array fixture and file-backed link using the same Swift consumer, immutable worker and numeric profile. |
| Snapshot → worker | The existing public consumer owns admission, cancellation, close and final release. | Require identical payload digests, coefficient observations, limits, close refusals and zero final retained bytes. |

No generated source includes a decimal or hex expansion of the program. The
fixture test must keep model, executable and output paths isolated. Transport
does not qualify the underlying model or relax any worker or export ceiling.

After establishing the section bounds, copy the header into an aligned local
value and compare its descriptor index, node and state counts with the SDK
descriptor while the image is open. Reject disagreement before returning the
transport identity. Model object provenance remains a separate caller check.

## Native control before linking

| Input | Check | Limit |
|---|---|---|
| R46 admission → original provider | Verify the retained library, source and compiler manifests, then compile the bound C sources in a fresh directory with the same compiler binary and arithmetic options. Record the current system SDK. | No modification of the provider build or live attempt. The new image has its own identity. |
| Archived independent comparison → explicit requests | Verify the frozen plan, all input hashes, scoped parameter table and all paired requests and bindings. Reuse only the numerical inputs. | Historical source selection stays associated with its original library. |
| Native image → raw probe → independent original C | Check the loaded path, captured setters and raw biases, independently compare F/Q for each distinct node, then compare complete observations across builds. | Reject any missing or failed case. Keep original F/Q tolerances. Negative controls use copies. |

The output directory owns all new objects, executables and receipts. A failed
step leaves partial files for diagnosis. Only a complete summary can identify
objects that passed these finite controls. No precision program is attached.

## R47 successor

R46 receipts and reviewed candidate → fresh R47 source files → control tests
and independent admission review → existing single-use launcher. The generator
updates the previous terminal facts and the post-check identity together.
It owns only new run and review directories. The archive, the guard ledger and
the worker remain under their original owners. Rehearsals keep their own
name check and original R45 input. An interrupted stage must be reviewed
before retrying and cannot replace an existing directory.

## Terminal review

| Terminal evidence | Source report | Accounting |
|---|---|---|
| Completed source summary and saved phase | Require all three returns and their original projection | Exact phase plus controller cost |
| Disk interruption before source summary and no saved worker receipt | Require a failed attempt and a matching prefix of completed projections. Report only that prefix. | Full supervisor maximum plus recorded post work |

A separate invocation of the current reviewer may read a closed receipt.
It must use the same predecessor and six programs as the original attempt.
The original review script and its failure log remain in the run directory.

R48 uses the reviewed R47 projection. Its reservation checker owns the R47
two-stage prefix and missing-work case. Archive identity binds that checker
before a worker can start. Preconditions and resource ceilings stay unchanged.

The reviewer checks source qualification and worker work independently.
An interrupted supervisor can leave a complete set of source receipts and
no final worker observation. Verify all three projection pairs directly in
this case, while retaining the full supervisor charge and a failed export.

## Group samples on macOS arm64

At supervisor setup allocate a 65,536 byte PID buffer and a 96 byte
proc_taskinfo buffer once. The macOS ABI check records the group selector,
task flavor, record size and resident size offset. Reuse only synchronously.
The libproc functions borrow buffers for the call and return byte counts.
Read only a complete task record. Check group membership before and after
each read. Discard an exited process on ESRCH. A full PID buffer cannot
establish completeness. Reject invalid rows, duplicate IDs, short records,
and all other OS errors. Check elapsed time before publishing a sample.
Charge three units per returned byte plus enumeration, member checks and
the existing output accounting. Preserve the original monitor allowance.

| Boundary | Evidence |
|---|---|
| Kernel to sample | Real group with child, exit, zombie, stable resident sizes and empty group. Inject error, truncation and deadline faults. |
| Sample to supervisor | Keep startup and signal ownership checks. Exercise normal completion, limit stops and cleanup with the generated supervisor. |
| Supervisor to review | Keep the failed R48 supervisor, full reservation and missing terminal worker facts as the next admission basis. |

R49 reads the authenticated R48 stop before preparing fresh inputs. The
reservation checks identities, completed stages, missing work and debit.
The materializer verifies both the original and the generated supervisor
digests. A changed prior fact or sampler must stop preparation. Exercise
tampered stage, failure, cleanup and cursor inputs before admission.

## Public point controls

The retained native observations provide Given setters and eleven raw biases.
The Swift CLI owns preparation and reports its own active node indices. Bind
each index to exactly one reference node class and voltage. Supply the dense
values to a fresh evaluation process and verify preparation again. Fold the
raw vectors and row-major matrices into the C probe's one-based slots using
the provider's sequential additions. Compare all slots including unused ones.
Each bounded child exits before the next invocation. Preserve requests and
reports in a fresh local directory. Publish a summary only after all cases,
negative controls and final input identity checks pass.

The diagnostic control derives a second CLI request from each authenticated
point request. Change only the model version string, then compare the
complete prepared data after accounting for that exact string and its two
diagnostics. Compare raw evaluation vectors and matrices before folding.

The post-check binds the supervisor receipt. The reviewer checks its reason
independently of source completeness. For a disk stop with missing worker
observations, scan the separate sample log in order for corroboration.
Require an owned live group below the disk floor within the RSS limit before
cleanup and compare the sample count and peak against the supervisor.
Samples alone cannot prove a stop. The R49 replay pins their digest as well.

R50 uses the complete-source interruption checks shared with R49. Inject
the R49 disk reason and verified accounting into the predecessor check
only. Leave the new attempt's monitor and its terminal review independent
of the predecessor's failure mode. Reject changes to either the stop
identity or the carried debit before admission.

R50 stopped while reading an occurrence in the first independent pass.
Its failure record and saved cursor survive cleanup. The offline review
binds the sample log and the retained records to the closed attempt. R51
uses the same predecessor checks at preparation and post review through
reservation.py. It starts from the original inputs. Neither the candidate
nor the section scratch files are consumed by a successor.

## Private section lifetime

| Phase | Owner and invariant |
|---|---|
| Count | No files or output reservation. |
| Emission | Tables reserves twice the output ceiling. Use anonymous temporary files in the private section directory and one fixed writer buffer per stream. |
| Packing | Flush each writer before the first read. Check the original descriptor and extent, read at most 64 KiB per offset, then recheck identity. Close the copied section and remove the closed handle from the cleanup set. |
| Failure | An incomplete candidate cannot be published. Tables.close owns any remaining stream, retaining an unresolved owner on close failure. |
| Independent mapping | Only the candidate is required. Keep the conservative reservation until the existing publication boundary. |

The R50 files contained 1,015,594,614 bytes of section payload after
packing. Releasing sections progressively avoids duplicating that volume
throughout independent checking. Measure the live footprint with both
writers. Keep the decoder and independent checker unchanged.

R51b keeps the full output reservation even though fewer bytes remain at
independent check entry. Reconstruct the writer from the pinned R51 source
and check its new digest in placement and review. Retain both predecessor
directories. Complete the non-launch checks before testing actual disk
capacity. Write no qualifying record on low disk. The launcher also checks
the original inventory, three live samples and the final resource guard.

The postprocessor inventories producer and checker returns separately from
the worker's summary. Review the exact retained prefix when both summaries
are absent. The first unreturned checker ends the prefix. Never infer a
return from a start event. Replay R51b against a corrected copy of the
review in memory, keeping the failed review and its input bytes immutable.
Use the same check in the next isolated review. Reject reordered, missing,
extra or inconsistent receipts, invented work and qualification claims.

R52 reuses the R51b writer and the corrected source-prefix review. Review
the archived R51b execution before creating a new directory. Check the
partial receipt and full debit at the preparation, launch and post gates.
The previous partial stage cannot supply a restored source or SDK result.

## Case identity

The caller supplies an independently reviewed manifest digest. Validate a
bounded JSON document with unique keys. Hash a versioned canonical vector of
axes and ordered role pins for every case. Verify original files by streaming
each declared extent within the caller's aggregate I/O limit. Location is
relative to the supplied availability root. Compare the complete mapping
before returning any accepted inventory. R29 historical paths may be
relocated by exact content only. An incomplete R29 audit emits diagnostics
and a failing exit status. Preserve PR02 and the original BSIM4.5 evidence
as different model profiles.
