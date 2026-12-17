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
