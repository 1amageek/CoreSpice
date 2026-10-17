# OSDI Test Manifest Support

## Purpose and Scope
Test-only module for the independent DC and dynamic analysis manifest value schemas. Parent: [CoreSpice](../../DESIGN.md#s3-osdi-dc-integration-contract). No children.

## Responsibilities and Boundaries
Decode immutable oracle inputs/results and typed OSDI assignments for adapter, native API and CLI behavioral tests. Does not implement equations, solving, production artifact admission or qualification policy.

## Related Designs
| Design | Relationship | Contract Used | Summary | Cautions |
|---|---|---|---|---|
| [Independent oracle](../../tools/OSDIDCVerification/DESIGN.md) | depends on | dc-manifest.v1 | Schema authority | Actual cases remain hash-bound |
| [Dynamic oracle](../../tools/OSDIDCVerification/DESIGN.md#s4-independent-dynamic-qualification) | depends on | analysis-manifest.v1 | Analysis-specific schema authority | DC evidence does not establish dynamic agreement |
| [CoreSpice](../../DESIGN.md) | parent | S3 evidence ownership | Test consumers only | Never a production dependency |

## Architecture
```text
immutable independent manifest -> test-only values -> separate adapter/API/CLI witnesses
```

## Contracts and Invariants
Unknowns are optional only for expected failed references; successful cases must explicitly require every coordinate. Parameter kind and scope are decoded without coercion. Library paths and hashes are retained for exact model input admission, not interpreted as physics evidence.

`OSDIAnalysisManifest` reuses the existing DC library and circuit input types. Its
input additionally retains the nested circuit ID, while typed analysis values own
complex stimulus, waveform points, frequency/output selection, initialization,
UIC values and accepted time/h/method records. References preserve optional actual
operating points, scalar or complex unknowns, indexed raw noise PSD/contributions,
referral units, integrated noise and structured expected failures. Dynamic
unknowns do not require a DC-only residual-unit field. Fields absent for a failed
reference or inapplicable analysis remain optional; consumers must require the
fields used by a successful witness instead of manufacturing empty values.

`OSDIPrecisionManifest` decodes the explicit precision worker/model artifact paths,
SHA-256 values and byte counts, semantic/numeric profiles, selected bits and every
bounded worker option. Model entries project into the existing DC library value.
The manifest selects exact acquisition inputs; it does not contain reconstructed
model equations or replace the independent analysis input/reference manifest.
API and CLI tests share this one schema and require the declared environment input.

`OSDIPrecisionCLIFixture` materializes caller-owned temporary source and schema2
catalog files from that manifest. Family cases retain the independent source
inputs and use DC raw-node metadata only for connected-terminal order and storage
dimensions. A pilot explicitly selects the first requested stop; a full case
preserves its original stop. Compound/context sources match the API witnesses.
The helper derives precision adapter storage through its owning capacity API and
adds worker arena/mapping admission to the existing Native/live envelopes. Five
explicit execution bounds are exported for test mutation; these are admission
ceilings, not measured RSS or qualification claims. The caller owns process
execution, serialization assertions, cancellation, cleanup and test exclusion.

## Verification and Change Impact
Existing adapter cases and new native/CLI tests compile and execute through this single schema. A schema change requires reviewing these consumers; no solver or output predicate is shared with the independent C oracle.
The S4 consumers decode the exact frozen fifty-case capture, including all four
expected negative-PSD failures and forty-six successful references, through this
same test-only DTO. Root owns the shared-target build and consuming behavioral
tests; the DTO owner does not run a competing Swift build.

The successful independent references do not authorize every consumer to claim
ordinary binary64 transient success. CLI execution witnesses have these explicit
owners; the ordinary suite checks the exact twelve-case transfer to the full
precision plan instead of silently skipping those cases.

| Witness | Scope |
|---|---|
| [Ordinary dynamic CLI](../CoreSpiceOSDICLITests/OSDIAnalysisCLIExecutionTests.swift) | Four-family AC/noise, all four negative PSD cases, analytic transient controls, selected CSV, strict reload, cancellation, bounded refusal and retained ordinary rerun |
| [Full precision CLI](../CoreSpiceOSDICLITests/OSDIPrecisionFullScheduleCLITests.swift) | All twelve original real-model transient schedules through actual CLI and complete paired persistence |
| [Full precision Native](../CoreSpiceOSDINativeTests/OSDIPrecisionFullScheduleTests.swift) | The same original transient cases through paired API, accepted history and original equation policy |

Changing the frozen real-model transient case set requires updating the explicit
CLI ownership assertion and the separately filterable precision witnesses. No
test migration changes source schedules, numerical tolerances or caller budgets.
The ordinary CLI fixture obtains analytic connected-terminal order by preparing
the exact hash-bound model with the case's assignments and temperature, then
reading its actual topology. Analytic models do not borrow a real-device DC
catalog entry or infer terminal order from dictionary iteration. Temporary model
preparation and its staged library close before the CLI fixture is executed.
