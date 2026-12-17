# PR20 verification tools

Run from this directory in the original LSI workspace with Python 3.12,
PYTHONHASHSEED=0, assertions enabled and bytecode writes disabled. Set root to
the workspace, pr to tools/OfficialBSIM4Provider/SourcePrecision under root,
native to the local native-family directory, and p to the local program-export
directory in the same verification archive. Use a new scratch directory per run.

At the R46 revision, run `timeout 60 python3.12 -B materialize.py --check-r46 NEW`
to verify the local inputs and reconstruct the authored layers. Workspace
markers render the original absolute path before comparison. A different
workspace path requires fresh qualification. r46.json contains only identities.
Historical rematerializers, qualified inputs, provider, local model and previous
receipts must be supplied separately. No run is launched by reconstruction.

Run tests/status.py and tests/codec.py by absolute path from an empty scratch
directory with the same interpreter and a 30 second timeout each. The codec
test reads the retained status-source-target-attempt-r1 evidence. The review
scripts require the corresponding original directory depth and a new admitted
attempt. Never run them against a live or closed worker directory.

## Scratch layout comparison

The baseline is commit 738a53d. The candidate combines the terminal checks
with the storage layout from 7b0ee5d. Use an absolute, nonexistent path for
`timeout 630 bash verify.sh NEW`. Compare the six regenerated programs with
the frozen R46 programs. Both bypass cases must fail before publication.
Run `timeout 300 bash benchmark.sh` for the file-backed comparisons and the
separate address replay. Times cover the scoped operations only. The cache
miss estimate uses one isolated array and does not predict model runtime.

In tests, run `timeout 45 java -Xmx384m -cp "$TLA_JAR" tlc2.TLC -workers 1 -metadir "$NEW_STATES" -config Layout.cfg Layout.tla`
with local TLA+ tools and a fresh state directory. This finite check exercises
the rectangular tile permutation. The Python tests use the production tile
width and check file boundaries, mixed row widths and cancellation.

## Candidate admission rehearsal

Run `timeout 420 bash rehearse.sh NEW ID` after verify.sh. NEW is the absolute
directory produced by verify.sh. ID must be a fresh lower-case identifier.
The script creates program-export/rehearsal-ID and a separate review directory.
It verifies the retained R46 fixtures and historical inputs, prepares against
the R45 terminal and tests the selected SourceMap module and captured classes.
It also checks a mismatched digest, changed ledger, one-byte disk shortfall
and denial of a rehearsal launch with sufficient resources.

This replay does not advance the live accounting cursor. The original R46
controller is reconstructed by materialize.py from Git, while the current
control and review templates include the eleven-file projection. A successor
must be bound to its actual predecessor receipt and group cleanup, with a
new run name, checked costs, new hashes and admission. Keep the same verifier
for initial and resumed admission. Do not reuse the rehearsal admission.

## Terminal receipt

On macOS run `timeout 43600 python3.12 -B launch/record.py 43260` from the
workspace root using the absolute script path once the supervisor is running.
Use the live run environment. Set z to the frozen directory, r to the review
directory, d to its matched reference set, v to the predecessor, group37 to
the observed worker group and a37 to the admission digest. The wait bounds
here apply to R46. The supervisor writes its receipt before printing to
launch.stdout. Review post.log, post.err and verified.log separately. An
authenticated failure is still a failed export. Never advance to the SDK
from that result.

## Fixed SDK startup storage

Run `timeout 60 python3.12 -B tests/test_sdk_startup.py NEW` with the output of
verify.sh. The test checks all 28 retained allocation extents against the R14
ledger and starts the retained worker with the computed point and range arenas.
A one-byte shortfall must terminate the child with exit 80 before notification.
The fixture sizes do not apply to an original model.

After the terminal verifier confirms an original export, run
`timeout 180 python3.12 -B sdk_startup.py OUTCOME SHA256 --active COUNT --setup-bytes BYTES`.
Use the absolute outcome-metadata-r1.json path, the trusted digest from the
verified post-check, and the actual active count and serialized size of the
selected setup. The report is conditional on these two setup inputs. Its arena
excludes query scratch and its shared slab excludes host copies and process
overhead. The duplicate comparison count describes the startup validator.
It is independent of the SDK evaluation work limit.

## macOS arm64 transport

Run from this directory with the official swift-6.4-RELEASE toolchain,
macOS SDK, clang and Python 3.12. NATIVE is the absolute retained native-family
directory containing worker-source and numeric. NEW must be an absolute
nonexistent path with a writable parent outside the frozen attempt.

```sh
timeout 720 nice -n 12 python3.12 -B image/test_transport.py "$NEW" "$NATIVE"
timeout 305 /usr/bin/time -l nice -n 12 python3.12 -B image/scale.py "$NEW" "$NEW/consumer/.build/checkouts/swift-osdi"
```

The first command builds a public consumer with five locked dependencies.
It compares the SDK analytic C array with the same program in a separate
Mach-O section. It checks twelve refusals, including seven loaded library cases
with the regular and ASan/UBSan probes. Keep the JSON output and the two
consumer reports. The second command needs temporary room for a roughly
1 GB image. It tests a synthetic string pool at the historical R42 byte count,
compares the full borrowed SDK view, then removes the temporary files.
It does not invoke the numerical worker. The synthetic size carries no
information about the number of operations or registers of a real model.

Use image/transport.py only with trusted local objects, a qualified program
and a private scratch directory. A failed link or probe may leave diagnostic
files there. Only a successful return identifies a verified transport image.
An original model additionally requires the independently checked export,
its exact descriptor, the matching native model objects and SDK evaluation.

## Native reference controls

Run `timeout 420 nice -n 12 python3.12 -B native_controls.py NEW` from here
with the official Swift 6.4.0 clang on PATH and the macOS SDK selected.
NEW must be a fresh scratch directory outside any frozen attempt. Requires
the retained R46 admission, local BSIM450 provider and oracle plus the
source-witness/independent-finite-r2 inputs from the October 19 archive in
the same LSI workspace. The script verifies the hashes of the historical
inputs, translates the former CoreSpice directory location, then runs fresh
native probes and independent comparisons without changing earlier receipts.
The prior provider has a different image and source manifest. This replay
uses its explicit numerical requests and bindings only after checking the
original source and full parameter table. It does not reselect the PDK bins.

Inspect summary.json, the recorded compilation commands, actual loaded
library paths in the probe stderr files, and each comparison receipt.
A successful run checks 18 cases for both images. Only the independent
original implementation establishes the finite F/Q comparison. Byte equality
across the two provider builds is an additional reproducibility check.
The independent G/C values are diagnostic. No output is a release artifact.

## Closed R46 to R47

From the workspace root use the Python 3.12 interpreter with PYTHONHASHSEED=0.
Run the focused tests in tests/test_successor.py with a 20 second timeout.
Run successor_r47.py with the absolute matched directory from verify.sh
once under the same timeout. It requires the local R46 receipts. It creates
original-export-r47 and pr20-r47 and never starts a worker.

Use the generated review scripts with z and r set to those two directories,
v and prev to their R46 counterparts, d to r/matched, s to r, u to the
pr20-decode-59ebeca review directory and py to the interpreter. Run regression.sh
and preflight.sh with 130 and 200 second timeouts. Independently check the
carried cursor and record it as a JSON integer in r/admitted-carry.json.
Bind a37 and ctrl37 to the fresh admission and controls-qualification-r1
SHA-256 values, review the inputs and run freeze.sh with a 100 second timeout.
Use monitor47 from the reviewed rootControlAllowance. Follow the same guarded
launch and terminal recorder procedure, using group37 for the new owned group.

## Closed source interruption

Run tests/review_r47.py from the workspace root under Python 3.12 with a
110 second timeout. This reads both pinned local attempts, including the
R46 status verification directory. It checks the R46 completed source and
the R47 interrupted source and rejects thirteen mutations in memory.
The script does not call the finalizer. A successful review of a failed
receipt leaves the original attempt failed.

## Interrupted R47 to R48

Run tests/review_r47.py first. Then run successor_r48.py without arguments
under a 20 second timeout from the same workspace. This uses the R47 matched
inputs, the checked R47 stop contract and the same candidate. Use the R47
preparation and review procedure with R48 as the fresh directory pair,
R47 as the previous pair, and monitor48 for the root allowance. Treat the
supervisor's full charge as final even if the failure diagnostic contains
a smaller work estimate. Keep the separate disk and memory checks at launch.

For the R48 supervisor timeout run tests/review_r48.py with a 140 second
timeout. It checks source qualification and a fully reserved failed attempt
with no worker summary or saved work. It rejects eight false claims without
modifying the original evidence. Keep tests/review_r47.py as the regression
for both the complete and partial source paths.

## Darwin arm64 group sampler

Use Python 3.12 with assertions, the same macOS SDK and a fresh output path.
Compile tests/GroupLayout.c with xcrun clang under a 60 second timeout and
run it with a 10 second timeout. This checks the installed libproc constants
and task record layout for group_sample.py. Run tests/test_group_sample.py
under a 120 second timeout and tests/monitor_supervisor.py under a 175 second
timeout. The latter tests the exact generated supervisor using disposable
workers, including RSS and wall stops. Inspect the printed digest against
the successor pin. Check tests/Sample.tla with Sample.cfg under TLC as for
Layout.tla. That model covers finite sample accounting and exit classification,
not the ABI, OS scheduling or signal delivery.

## Closed R48 to R49

Run the Darwin checks above before preparing the launch. From the workspace
root run successor_r49.py by absolute path with Python 3.12, -B and a 55
second timeout. It requires the R48 matched files, original supervisor and
authenticated R48 outcome. Follow the R47 procedure with the R49 directories,
R48 predecessor and monitor49 for the root allowance. Check 158 controls,
six byte comparisons, 212 guards and refusal of premature finalization.
The generated supervisor must match NATIVE in successor_r49.py. Use the
unchanged resource gate for initial start and retries before launch.
The terminal recorder checks the private outcome separately from startup.

## Public BSIM450 point controls

Use Python 3.12 on the retained macOS arm64 host. FEMTO contains the pinned
CLI, its original catalog and admitted inspection request. REFERENCE is
the local native_controls.py result with the accepted summary digest.
Use fresh absolute directories for POINTS and VERSIONS. From this directory
run the following commands in sequence.

```sh
timeout 820 python3.12 -B point_controls.py "$FEMTO" "$REFERENCE" "$POINTS"
timeout 410 python3.12 -B tests/test_point_controls.py "$REFERENCE" "$POINTS" "$VERSIONS"
```

The first run checks 18 preparations and evaluations and two CLI refusals.
The second tests the comparator and isolates the explicit version spelling
in separate CLI requests. The raw output belongs to the local verification
workspace. Neither command runs the isolated precision worker.

## Closed R49 disk stop

From the workspace root, run tests/review_r49.py by absolute path using
Python 3.12 with -B, PYTHONHASHSEED=0 and a 150 second timeout. This checks
the original receipt, pinned sample log, cleanup, accounting and fifteen
false claims. Run tests/review_r47.py and tests/review_r48.py under the same
conditions to cover the earlier source and monitor interruptions. Never
re-finalize a historical run. A successful review of a stop leaves the
original export unqualified.

## Interrupted R49 to R50

After reviewing R49, run successor_r50.py once from the workspace root
with Python 3.12, -B, PYTHONHASHSEED=0 and a 60 second timeout. Use fresh
R50 directories and the R49 predecessor in the R47 procedure above. Run
tests/prior_r50.py before admission with a 30 second timeout and homePR set
to the absolute tools/PR20Verification directory. Check twenty rejected
predecessor claims, 161 controls, six byte comparisons, 212 guards and an
unchanged R49 native supervisor. Allow 155 and 230 seconds for regression
and preflight respectively. The carry must equal 28397593644320 plus
24000000 plus the new guard allowance. Use monitor50 after freeze and
obtain a fresh group from the first observation. Only the guarded start
may launch the worker. A storage refusal before admission can be retried
after freeing space. Never reuse a consumed startup guard.

## Closed R50 disk stop

Run tests/review_r50.py from the LSI root with Python 3.12, -B,
PYTHONHASHSEED=0 and a 150 second timeout. It checks the archived review,
the original receipts, the triggering sample, the saved worker debit and
21 rejected mutations. It never reopens the scratch candidate. The
interrupted independent read cannot establish export or SDK success.

## Anonymous packing checks

Use macOS arm64, Python 3.12 with PYTHONHASHSEED=0 and no optimization.
Set root to the absolute LSI workspace, homePR to this directory, pr to
the provider SourcePrecision directory and py to python3.12. Set r to
the closed R50 review. Use a fresh absolute work directory. Run TLC
on tests/Sections.tla and tests/Sections.cfg with one worker and a 60
second timeout. The model covers control order and ownership only.

```sh
set -eu
mkdir "$work"
cd "$work"
mkdir -p candidate regress/cut regress/join
for file in "$homePR"/candidate/*; do
    [ "$(basename "$file")" = Tables.py ] || cp "$file" candidate/
done
timeout 10 "$py" -B "$homePR/section_source.py" candidate/Tables.py
timeout 30 "$py" -B "$homePR/tests/test_sections.py" candidate -v
timeout 125 "$py" -B "$homePR/tests/measure_sections.py" "$r/space/parts.json" candidate
ln -s "$homePR/tests/split.py" split.py
timeout 900 bash "$homePR/tests/split.sh"
timeout 15 "$py" -B "$homePR/tests/compare.py"
```

The paired measurement uses synthetic payloads with the exact R50 row
counts, and samples allocated file blocks. Compare equal work, image hash
and reservation. It neither validates a real candidate nor measures the
full model. The six actual fixture comparisons and two rejected bypasses
are separate requirements.

## R51b preparation after R50

R51 stopped at the disk check without an admission. Keep it unissued.
The R51b materializer reuses the R51 predecessor checks in successor_r51.py.
Use only R51b for any subsequent launch. The six compared programs from the
anonymous packing checks must be in the matched directory below.

```sh
cd "$root"
timeout 30 "$py" -B "$homePR/tests/test_section_stage.py" -v
timeout 50 "$py" -B "$homePR/stage_sections.py" "$work/matched"
timeout 50 "$py" -B "$homePR/tests/review_section_stage.py"
```

Run the materializer only once. Review is read-only with respect to the
original evidence. Set z and r to the R51b directories, v and prev to R50
and use the R47 environment and ordering. The control suite runs 169
checks before the live disk test. A refusal creates no qualifying record.
Only after the full regression and preflight succeed, verify the carry of
29470251719747 plus 24000000 plus the new guard allowance. Use monitor51b
for the reviewed root allowance. A prepared run requires its own admission,
controls digest, startup checks, process group and terminal recorder.
