# OSDI Model Family DC Qualification Capture

## Purpose and Scope

Own the common same-artifact capture boundary for the approved BSIM model-family
matrix. Parent: [CoreSpice](../../DESIGN.md#s3-osdi-dc-integration-contract).
Children are the independently owned [CMG](CMG/DESIGN.md) and
[IMG](IMG/DESIGN.md) source/request qualifications. The SOI child is not yet
implemented because official source/version admission remains unresolved. The existing unchanged BULK
107.2.1 authority remains the
[independent DC tool](../OSDIDCVerification/DESIGN.md). A successful capture
establishes only its recorded native circuit cases; model physics, foundry
qualification and other analysis/platform capabilities are outside this scope.

## Responsibilities and Boundaries

Each child owns official-source version admission, source/archive/include identity,
actual full-residual compiler invocation, resulting artifact and exact circuit
requests. This parent validates their immutable fragment identities and composes
them with the existing independent C oracle. It owns neither physics, model
adaptation, parameter meaning, a new numerical solver nor the production adapter.
Root integration tests own CoreSpice API/CLI execution and independent validation
of the complete returned candidate through the recorded command.

## Related Designs

| Design | Relationship | Contract Used | Summary | Cautions |
|---|---|---|---|---|
| [CoreSpice](../../DESIGN.md) | parent | Four-family S3 evidence | Approval and integration owner | Captured ordinary points are not universal certification |
| [Independent DC oracle](../OSDIDCVerification/DESIGN.md) | depends on | Immutable C executable, checked request translation and bounded process runner | One independent implementation | Preserve original capture bytes |
| [CMG](CMG/DESIGN.md) | child | Exact official source and requests | CMG112.1.0 candidate | Child owns source/version correspondence |
| [IMG](IMG/DESIGN.md) | child | Exact official source and requests | IMG103.1.0 candidate | Child owns supported source options |
| SOI (not yet implemented) | planned child | Exact official source and requests | SOI100.1.1 requested version | Published label and downloaded source must agree before admission |

## Architecture

```text
unchanged BULK/analytic capture -> checked baseline oracle + request translator
official source/compiler/artifact/request fragment per additional family
  -> exact byte verification -> direct C circuit solve -> full candidate validate
  -> merged same-schema manifest + explicit complete/missing family matrix
CoreSpice API/CLI full candidate -> recorded validation command -> physical equations
```

## Contracts and Invariants

The common command is:

```text
python3 tools/OSDIModelQualification/capture.py
  --oracle-manifest <immutable baseline manifest>
  --fragment <exact child fragment> [--fragment <another fragment>]
  --output <fresh output directory>
```

Each fragment uses `corespice.osdi.model-fragment.v1` with these fields:

| Field | Owner and contract |
|---|---|
| `family`, `version`, `officialSourceURL` | Child-authorized exact official-source version; no inferred upgrade |
| `library` | `id`, absolute `path`, `sha256`, `descriptorIndex`, `descriptorName` of generated native image |
| `sourceFiles` | Nonempty array of absolute `path` and SHA-256 pairs covering the primary source and all includes |
| `compiler` | Absolute `path` and exact SHA-256 of the approved compiler |
| `compilerProfileReceipt` | Absolute `path` and SHA-256 of the already qualified full-residual profile receipt |
| `requests` | Absolute `path` and SHA-256 of a child-owned `corespice.osdi.dc-inputs.v1` document |
| `provenanceReceipt` | Absolute `path` and SHA-256 of retained source/archive/compile command and diagnostics evidence |

The parent checks every listed file before execution and again before publishing.
The baseline manifest and its oracle/translator/header/library/snapshot identities
are checked independently. The translator is imported from its captured,
hash-verified snapshot, not from mutable current source. New compilation of the
oracle, a model, Rust or Swift is not part of this parent command.

The merged result uses `corespice.osdi.dc-manifest.v1`, preserving the baseline
library/case records and appending fresh child cases and exact validation argv.
Each child circuit can reference only its admitted library ID. Global case/library
IDs are unique. The actual descriptor name must equal the fragment claim. Every
expected-converged case must solve and independently validate every unknown within
the frozen strict unit-specific equation absolute tolerances. There is no relative
residual inflation, dropped coordinate or policy adjustment after failure.

`qualificationComplete` is true only when all approved families and versions are
present with successful captured cases. A missing family remains explicitly
missing in `familyMatrix`; successful capture of available cases does not assert
four-family completion. Source-label/content conflicts require resolution by the
owning child and root before that family can be admitted. A receipt does not infer
official model correctness from a website label or successful compilation.

## Runtime Flows

Admit immutable baseline -> validate child fragment/source identities -> create a
fresh capture directory -> solve each new circuit -> validate its complete returned
vector -> verify all source identities again -> publish one manifest. A failed
solve, expected-outcome mismatch or changed file stops publication. Existing
baseline/child receipts are read-only and never rewritten. Downstream validation
uses `validationBaseCommand` plus one candidate assignment per semantic unknown.

## State, Ownership, and Lifecycle

Capture state belongs to one Python process. Every C invocation owns fresh native
storage and terminates before its result is consumed. Existing immutable artifact
files and manifests may be shared by readers. The merged manifest retains explicit
input-fragment and baseline-manifest paths/hashes and snapshots of those documents.

## Failure, Concurrency, and Constraints

The baseline runner supplies bounded argv, CPU/wall time and output-file limits.
Fragment and request JSON have the same one-MiB read ceiling; source file count,
family count and total case count are bounded. No shell command construction,
implicit artifact discovery, source modification or model fallback is used.
SHA mismatch, missing official source identity, duplicate IDs, unsupported family
version, wrong descriptor, native failure or residual rejection produces explicit
failure without a completed new manifest. Native code remains trusted.

## Verification and Change Impact

The baseline analytic solve/failure/invalid-candidate checks remain valid for the
unchanged oracle. Parent checks add cross-family identity joins and complete
new-family candidate revalidation. Child witnesses must include polarity,
reverse/body-bias behavior, free loaded drain/internal nodes and thermal balance
where supported by that exact official source. Changes to a child artifact/request
require a fresh parent capture, not mutation of a consumed receipt. Integration
tests own actual API/CLI comparison and do not substitute positive S2 point data.

### Retained partial native evidence

The first parent capture retained the original fifteen BULK/analytic/failure cases
and added eight CMG112.1.0 and ten IMG103.1.0 cases. All eighteen added cases solved
and passed complete-candidate physical re-evaluation through the unchanged C image;
the additional capture took 0.245 seconds. The published family matrix explicitly
leaves SOI missing and `qualificationComplete` false. Wrong model version, wrong
artifact hash and duplicate circuit identity each failed admission before any new
manifest publication. This evidence does not assert production API/CLI agreement.
