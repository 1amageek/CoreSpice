# OSDI DC Test Support

## Purpose and Scope
Test-only module for the independent DC manifest value schema. Parent: [CoreSpice](../../DESIGN.md#s3-osdi-dc-integration-contract). No children.

## Responsibilities and Boundaries
Decode immutable oracle inputs/results and typed OSDI assignments for adapter, native API and CLI behavioral tests. Does not implement equations, solving, production artifact admission or qualification policy.

## Related Designs
| Design | Relationship | Contract Used | Summary | Cautions |
|---|---|---|---|---|
| [Independent oracle](../../tools/OSDIDCVerification/DESIGN.md) | depends on | dc-manifest.v1 | Schema authority | Actual cases remain hash-bound |
| [CoreSpice](../../DESIGN.md) | parent | S3 evidence ownership | Test consumers only | Never a production dependency |

## Architecture
```text
immutable independent manifest -> test-only values -> separate adapter/API/CLI witnesses
```

## Contracts and Invariants
Unknowns are optional only for expected failed references; successful cases must explicitly require every coordinate. Parameter kind and scope are decoded without coercion. Library paths and hashes are retained for exact model input admission, not interpreted as physics evidence.

## Verification and Change Impact
Existing adapter cases and new native/CLI tests compile and execute through this single schema. A schema change requires reviewing these consumers; no solver or output predicate is shared with the independent C oracle.
