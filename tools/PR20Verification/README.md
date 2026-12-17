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
