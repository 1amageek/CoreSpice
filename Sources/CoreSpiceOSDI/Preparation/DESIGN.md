# OSDI Preparation

## Purpose and Scope
Child of [CoreSpiceOSDI](../DESIGN.md); owns Preparation.

## Responsibilities and Boundaries
Implements its parent's adapter contract without owning physics or solver policy.

## Related Designs
| Design | Relationship | Contract Used | Summary | Cautions |
|---|---|---|---|---|
| [Adapter](../DESIGN.md) | parent | DC adapter contract | Native-only | Revalidate native consumers |

## Architecture
```text
setup -> fixed projection -> consuming binding -> exclusive evaluation
```

## Contracts and Invariants
See the single authoritative [adapter contract](../DESIGN.md#contracts-and-invariants).
Preparation bounds count and adapter bytes before allocation; runtime limits bound
native storage/workspace. Foreign evaluation and stamping execute outside locks.

## State, Ownership, and Lifecycle
Prepared owners are noncopyable. Bound references share only an exclusive checkout
owner; explicit close destroys evaluator buffers before unloading its image.

## Failure, Concurrency, and Constraints
Typed failure preserves native cleanup owners and primary/secondary errors.
No candidate state is committed by DC evaluation. Cancellation closes unpublished
owners; concurrent/reentrant stamp or close returns busy.

## Verification and Change Impact
[Adapter tests](../../../Tests/CoreSpiceOSDITests) verify this child contract.
Parent NativeExecution verifies circuit composition and completed result cleanup.

### Adapter logical storage admission

`maximumAdapterBytes` admits a conservative logical peak before each allocation
phase. It is not an allocator/RSS measurement. S2 image bytes, metadata and native
workspace are separately bounded by load/evaluation limits. Caller input string
payloads and immutable S2 receipt payloads are borrowed/shared; their copied
container headers are charged here.

| Phase | Charged storage |
|---|---|
| Before IR validation/clone | Fixed control words; instance/optional-owner arrays; node/branch COW arrays; validation sets; copied node/branch name dictionary tables |
| Before native setup | Owner/model wrapper headers (`MemoryLayout`), prepared device/receipt/mapping records; raw/active/projection arrays and setup scratch; unknown/previous buffers; owned topology growth; bounded generated names |
| During binding | CSR optional-index array, BOTH simultaneous pair→slot / slot→pair tables, identity table, variable-kind table and IR name-table growth |

Element strides use `MemoryLayout`. Arrays that copy original IR are charged from the actual retained `capacity`
of `ir.instances`, `ir.nodes` and `ir.branches`; copied `nodeNames` and
`branchNames` tables likewise use their retained `capacity`. Newly constructed
validation sets use element counts. Arrays that can grow are charged four times
their admitted logical capacity. Each dictionary/set uses a
power-of-two bucket bound of at least eight and at least four times its entry
count, one `UInt` of bucket metadata, and four simultaneous table generations;
this conservatively covers aggregate rounding, original COW storage and rehash
scratch. Fixed per-phase control charges cover array/dictionary headers and
bookkeeping. All products, sums and bucket growth fail on overflow before use.

Generated names are ASCII `osdi:<globalNodeID>` / `osdi-flow:<globalBranchID>`,
within 32 bytes on the admitted 64-bit target. Existing names are compared as
borrowed UTF8 with ASCII case folding; no lowercased copies or normalization
arrays are materialized. Collision refusal remains explicit. Long caller instance
names are retained once by input values and are not multiplied into private names.

`OSDIAdapterCapacity` is the authoritative charge calculation. The focused
capacity test admits the former numeric-only estimate but refuses the new peak;
the long-name test checks bounded private names and collision refusal. The actual
33-case numerical matrix keeps the same 16 MiB adapter policy.

Reserved caller backing is part of COW admission even when count is small. The
capacity regression reserves modest extra capacity in input arrays/dictionaries,
then rejects a budget that admits the same counts with ordinary backing.
