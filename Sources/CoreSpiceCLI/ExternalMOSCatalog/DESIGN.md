# External MOS Catalog

## Purpose and Scope

Child of [CLI](../DESIGN.md), without children. Own the schema-4 host DTO and
descriptor-bound construction of existing external MOS preparers for the existing
prepared command. Original M source and its lexical scalar/bin evaluation remain
owned by Lowering and IO; no source rewrite or foreign model semantics live here.

## Responsibilities and Boundaries

Decode explicit public normalization rules and instance-to-profile selections.
After the invocation resource owner exists, acquire the exact declared artifact,
check its actual descriptor, obtain actual parameter metadata through a bounded
SDK preparation, close foreign owners, and construct `MOSBinExternalPreparer`.
Return preparers to `SPICESimulationPreparationRequest.externalMOSPreparers`.
No C source manifest, source parser, device equation, new command or facade exists.

## Related Designs

| Design | Relationship | Contract Used | Summary | Cautions |
|---|---|---|---|---|
| [CLI](../DESIGN.md) | parent | Existing catalog, captured sources, publication and policy | Host composition | Existing schemas retain their contract |
| [MOS Bin Preparation](../../CoreSpiceIO/ExternalModelPreparation/MOSBinPreparation/DESIGN.md) | depends on | Public profile/rules and resource-bound MOSBinExternalPreparer | Sole normalization/bin owner | No rules or Given facts are inferred by CLI |
| [Simulation Preparation](../../CoreSpiceIO/SimulationPreparation/DESIGN.md) | depends on | externalMOSPreparers and original-source provenance | Existing request path | Exact source/configuration identities survive |
| [SDK point preparation](../../../../../Foundation/swift-osdi/Sources/OSDIRuntime/PointEvaluation/DESIGN.md) | depends on | Actual descriptor and parameter metadata | Bounded bootstrap | Metadata bootstrap is not circuit qualification |

## Architecture

```text
schema-4 JSON + exact local artifact catalog
    -> validate profiles/selections/artifact use and resolved-instance conflicts
    -> invocation resource/cancellation owner
    -> exact provider load -> actual descriptor/name -> bounded metadata preparation
    -> public normalization profile -> MOSBinExternalPreparer -> close SDK owners
    -> original source prepared request -> existing Lowering/IO -> Native execution
    -> existing JSON/CSV persistence and fresh execution
```

## Contracts and Invariants

Schema 4 requires `baseCatalogSchemaVersion` 1 or 2, nonempty
`externalMOSProfiles` and `externalMOSSelections`. Optional `simulationParameters`
uses the existing explicit typed records; a present list must be nonempty and
unique. Base 1 retains ordinary execution and base 2 retains explicit precision
and execution-budget requirements. Schemas 1/2/3 reject external-MOS extension
keys, including null values. Resolved `instances` may be empty only in schema 4.

Each profile supplies `id`, `artifact`, `descriptorIndex`, `expectedDescriptorName`,
`label`, `metadataTemperatureKelvin`, `metadataParameters`, `maximumIdentityBytes`,
and the public profile's source level/versions, rules, polarity/version assignments,
width conventions, omitted NF, candidate/duplicate policy and endpoint tolerance.
Each rule supplies sourceNames, scope, optional providerName, scale, meaning,
optional requiredValue and nonnegative. Each selection supplies instanceName and
profileID. All names for selections are canonical lowercase fully expanded paths.
IDs and selections are unique, every profile is used, every selection names an
existing profile, and resolved instance selections are disjoint. All artifacts
must be used by either a resolved instance or an external profile.

Descriptor metadata is never accepted from JSON. SDK preparation receives the
explicit bootstrap parameter vector, catalog simulation parameters, explicit
temperature, actual terminal count and existing evaluation ceilings. These
bootstrap parameters are never injected into the source model's final assignments.
Metadata bootstrap cannot supply original raw scalars, Given omissions, source
defaults, actual PVT/TNOM or a resolved-model cache for the eventual circuit run.
Rules/polarity/version aliases must resolve uniquely to scalar setters of the
declared type/scope in actual metadata; input records cannot claim descriptor
indices or Given status. Source parameters alone determine final Given facts.
Existing MOSBinExternalPreparer remains the authority for profile identity,
geometry, source-level/version admission, bin order, source overrides and Given.

## State, Ownership, and Lifecycle

DTOs, profiles and returned preparers are immutable Sendable values. The original
invocation resources own work/hash charges and preadmitted temporary bootstrap
storage. A checked bound covers staged artifact, descriptor metadata/storage,
evaluation workspace and diagnostics before foreign acquisition. The existing
preparer admits its own retained profile and canonical identity. Temporary leases
outlive SDK model metadata; model close precedes library close. Cleanup failures
retain their typed cause/SDK cleanup owner; no incomplete selection is published.

## Failure, Concurrency, and Constraints

Invalid schema, duplicate/unused profile or selection, resolved-selection overlap,
unavailable exact artifact, wrong descriptor, malformed rules or metadata mismatch
refuse explicitly. Checked byte arithmetic, work/hash/storage refusal and caller
or Task cancellation propagate through the existing invocation. No mutable state
or target-specific synchronization is added. Batch-only execution refuses these
profiles explicitly; the prepared path owns source-resolved external M handling.

## Verification and Change Impact

Focused catalog tests cover schema compatibility, duplicates/unused/conflicting
routes and malformed rule/type/Given input. The original hierarchical M fixture
executes existing API and actual `corespice prepared` subprocess paths, preserving
M source, model/profile/source/configuration facts, typed setters/Given, TNOM,
saved/reloaded output and a fresh subprocess rerun. Negative metadata/artifact,
quota and cancellation cases must leave no foreign staging owner or partial
publication. Builds/runtime are coordinated at one final source snapshot.
The actual hierarchical fixture injects token cancellation through its resource
owner at the post-library-load and post-model-prepare checkpoints, requiring the
primary cancellation and complete staging cleanup. Full-capacity live/temporary
reserve probes establish exact refund after every refusal and after releasing a
same-owner successful returned-preparer map. Test injection state uses one Mutex;
production profiles and preparers remain immutable.
