# BSIM-SOI Official Stable DC Qualification

## Purpose and Scope

Qualify the unchanged, latest actually available official stable BSIM-SOI Verilog-A
release through the pinned full-residual compiler and independent OSDI DC oracle.
Parent: [family qualification](../DESIGN.md). No children. Native macOS arm64 DC
consumer evidence does not certify the physical model or other analyses.

## Responsibilities and Boundaries

This directory owns exact source acquisition, release admission, SOI circuit
requests and provenance. The [direct ABI oracle](../../OSDIDCVerification/DESIGN.md)
owns independent equation assembly, solving and complete-vector residual checking.
CoreSpice owns production consumption. No model equations or source are modified.

## Related Designs

| Design | Relationship | Contract Used | Summary | Cautions |
|---|---|---|---|---|
| [Family qualification](../DESIGN.md) | parent | Exact family fragments | Aggregate capture | Version is explicitly 4.7.0 |
| [Direct ABI oracle](../../OSDIDCVerification/DESIGN.md) | depends on | Explicit circuits and strict physical residual | Independent DC reference | No relative inflation of A/V/W residual thresholds |
| [swift-osdi](../../../../swift-osdi/DESIGN.md) | coordinates with | Pinned OSDI 0.4 model profile | Production model boundary | Point evaluation is not a solved circuit |

## Architecture

```text
Official release page -> stable archive identity -> unchanged source + license
 -> exact compiler / full-residuals -> native artifact -> descriptor admission
 -> explicit circuit requests -> independent DC solve -> all-coordinate validation
 -> immutable provenance + versioned family fragment -> aggregate / CoreSpice
```

## Contracts and Invariants

The official page announces 100.1.1 (2025-09-15), but its download link supplies
100.1.0 (2023-10-16 source/NOTICE). That archive cannot substantiate 100.1.1.
The same page supplies the distinct 4.x series stable 4.7.0 (2025-05-19), whose
archive contains actual Verilog-A, a 4.7.0 source release header, VERSION 4.70,
a technical manual and an update document. It is newer than the available 100.x
stable source. Following the user's criterion of the latest actually available
official stable release, this task selects 4.7.0 and never relabels it as 100.x.
The unavailable 100.1.1 and 4.7.1 beta are not substituted.

| Input | Exact SHA-256 |
|---|---|
| Official 4.7.0 archive | `c50e8a49875f6dead6288d4040ec9b06b61f6184a911dd32c07798e7d68a4f99` |
| `code/bsimsoi.va` | `533d54b24f3e2708fc501d1c862264c4a81cf5ef7315a21468f0bfc3e1d2779b` |
| Full-residual compiler | `386a0f9b52e083c3f15f3642ef76937def3258c16e8f270fa797a853941f913c` |
| Qualified compiler receipt | `18237179c11753b1d2af87e21e00a7115e1a62925f956683fcf54cb9236ffbe1` |

Official URL:
`https://www.bsim.berkeley.edu/wp-content/uploads/BSIMSOI/BSIM-SOI_4.7.0_05192025.tar`.
The source's Berkeley/Analog Devices redistribution and acknowledgement notices
remain verbatim in acquisition evidence; generated binaries require those notices
when redistributed. The tool captures the unchanged source and notice hashes; compiler-embedded
standard includes are bound by the exact compiler binary identity. No source is vendored into this directory.

`PORT_CONNECTED` is enabled by the unmodified source. Descriptor terminal prefix
is d, g, s, e (backgate), p (body contact), b (body), t (temperature rise).
Shorter connected prefixes must retain model-selected private body/thermal nodes.
Fixtures cover n/p forward/reverse, floating body, body/backgate bias, ambient and
DTEMP, and surviving series/body/gate/thermal coordinates where the actual model
supports them. Only supported descriptor natures and typed parameter scopes are
admitted. Previous state is explicit; DC iteration does not commit history.
All physical equations require strict absolute A/V/W tolerance acceptance.

## Runtime Flows

Acquire bounded official bytes, verify archive and unchanged source identities,
compile once into a fresh output, inspect actual descriptor, solve each frozen
circuit, then revalidate every coordinate and source current. Publish a fragment
only after every required case succeeds. Failures retain raw diagnostics.

## State, Ownership, and Lifecycle

Each invocation owns a fresh immutable evidence directory. The existing oracle
owns isolated model/instance storage, stable buffers and library lifetime. The
qualification tool has no persistent model cache or production runtime state.

## Failure, Concurrency, and Constraints

Archive path/link/byte checks, pinned hashes and explicit compiler/profile inputs
fail closed. Compiler and oracle subprocesses use bounded wall/CPU/output limits
and process-group cleanup from the common direct-ABI helper. Compilation failure
is recorded without modifying physics, using a beta, or downgrading silently.

## Verification and Change Impact

Actual compilation and descriptor metadata establish the admitted artifact.
N/p and reverse bias, loaded free drain, body/backgate, temperature and private
coordinate circuits require independent convergence and full-vector residual
revalidation. Parent capture and consuming CoreSpice tests own production parity.
Changes to source, compiler, included headers, artifact, requests or numerical
policy invalidate the corresponding capture. Scope excludes AC/transient/noise,
all-history guarantees, foundry qualification and WASM/Embedded execution.

### Retained Native Capture

The fresh `qualification-2` capture acquired the official stable archive, compiled
unchanged VA, and passed ten circuit solves plus ten complete-vector physical
revalidations in 2.78 seconds. The artifact SHA-256 is
`d31057a56a07f9329408ebe2949deeb1acc4913c25939845d3793c8b8937e4ab`.
The source's native diagnostic strings include its acquisition path, so a fresh
output path can change artifact identity; each capture binds its actual bytes.
Floating n/p body solutions were +/-0.03585654014215355 V. The loaded internal
thermal case solved a 0.006456164030143502 K rise with -4.235164736271502e-22 W
residual. These are measured ordinary-point consumer observations.

The retained circuits use connected prefixes of four, five or six electrical
terminals, while the thermal terminal remains a private solved K/W coordinate.
External thermal-net binding is outside this circuit profile and is not claimed.

Reproduce with explicit immutable inputs and a new output directory:

```bash
python3 tools/OSDIModelQualification/SOI/qualify.py \
  --compiler <exact-openvaf-r> \
  --compiler-profile-receipt <exact-qualified-receipt.json> \
  --oracle-manifest <immutable-direct-ABI-capture/manifest.json> \
  --point-oracle <exact-independent-point-oracle> \
  --output <fresh-evidence-directory>
```

Every compiler/solve/validation command has the shared helper's 30-second timeout.
The tool's actual ten-case qualification is its behavioral self-check; changing
request policy or source/compiler identity requires a fresh capture.
