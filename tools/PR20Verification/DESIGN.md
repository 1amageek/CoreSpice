# PR20 verification ownership

| Boundary | Responsibility | Check |
|---|---|---|
| start or resume → ready | Use one observation path, reserve one percentage point when converting the system report, apply the admission byte floors, log observations and bound the wait to 900 samples | Replay equal input, exact limits, interruptions, exhaustion and digest mismatch |
| ready → prepare_export | Recheck the environment just before exec. Only the launch guard can authorize a worker. A saved guard closes the attempt. | Reject repeated launch and insufficient disk at the final observation |
| supervisor → post_export | Verify group cleanup and input identities and preserve charged work on success or failure | Retain the terminal receipt for the next attempt |

The shell passes the run directory, evidence directory, interpreter and admission
digest in z, r, py and a37. The waiting process holds no worker state and grants
no permission to reuse an earlier launch. Existing evidence remains outside Git.
