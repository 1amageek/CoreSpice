# Provider comparison contract

For the C32 comparison signatures in [the operator matrix](DESIGN.md#mixed-c32-comparison-admission)
the emitted guard, value, operand order and saved instruction span must
agree with the defined source relation. Unsupported signatures fail before
emission. Require the separately implemented mapping checker and actual
fixed worker to agree on the admitted boundary cases.

## Checked structural literal equality

When both operands of an int-valued equality in the checked source are
direct unsigned long constants with canonical decimal values in [0, 2^32),
preserve the exact comparison through counting, emission, readback, validity
and execution. Refuse dynamic operands, wider values, ambiguous encodings,
mixed native types and other native operators. The independent checker must
reject changes to literal bits, operator, input kind or comparison result.

The direct stage checker must account for every scheduled nonleaf in its
complete block list, including computations without public consumers. Keep
preserve-only native leaves register-free and refuse their use as numeric
operands. Verify against the allocation and U32 worker fixtures.

## Mixed C32 addition

For unsigned int addition of one int and one unsigned int in either order,
return the low 32 bits of the mathematical sum. Keep the original source
types, operand order, support guard and destination in saved mappings.
Reject a signed result, wider or Boolean operands and other mixed arithmetic
before emission. Require native C agreement, fixed-worker execution, saved
mapping validation and negative mutations within the existing word limits.

## Original unsigned diagnostic counter

Bind MODEL, INSTANCE and EVALUATE in order to the R22 conditional streams
from the checked unsigned source. Reject stale R4 identities, reordered or
substituted inputs and fixture claims at the original entry point. Check live
source ownership and the exact stream again before emission and publication.
Only the original wrapper can report an R22 match. Conditional AD alone
confers no independent mapping, executable, domain or release qualification.

## Scheduled diagnostic results

In the original unsigned source, a scheduled result field can be the only
explicit demand of a diagnostic. The effect executes once on that path.
Require the original field, its literal-selected read, its exact ordered
readiness guard and both uses of the same diagnostic in the predicate.
The immediate payload can consume the completed predicate operand only on
the checked success edge. Later reads require an earlier dominating schedule
in the same stage, function and original invocation. At a phi, check the
incoming predecessor, never just the join. The bypass keeps its incoming
counter and fatal values. No new authority for numerical use of a result
token, general conditional effects or initial phi edges is introduced.

Exercise the full checked source and independent mapping with a direct
unsigned control, the corresponding implicit result and a counter placed
on the wrong edge. Keep the existing signed fixture hash unchanged. A
fixture result grants no original-model or SDK qualification.

# Original-stage phi admission

Reconstruct the expected incoming set from the authenticated source stage's
reached blocks before looking up target exits. Every reached predecessor
retains its original argument ordinal, even when a preceding arm is absent.
Check one transfer per reached predecessor for every channel. Reject omitted,
invented and swapped values. The full local graph retains every predecessor.
The existing initial-edge refusal remains in force. Do not change the
producer, allow-list a sentinel block, compress ordinals or consult a target
edge to decide whether its source is admitted.

Use the two-branch regression that fails with an unallocated edge in stage
zero. The first full ordinal is unreachable in that stage. Retain the
original signed hash separately. Recheck the 2294-arm full reference and
compare projected traces to the 3 retained R22 streams. Diagnostic work
does not update the R24 execution snapshot.

Earlier-stage reconstruction must account for reached scheduled nonleaves,
even if the requested getter does not itself use their values. Preserve
the authenticated formal and nonvalue exceptions. The existing selected
getter remains the root for prior reconstruction. No other public roots
are added. Require this on the test stage-1 replay inside stage 2.

# Original decoder predecessor validation

Decode each OSDIPR1 phi channel with exactly the same accepted predecessors,
typed values, definition order, block ownership and source evidence. Reject a
repeated predecessor of a destination, including interleaved rows. Permit the
same predecessor in different destinations. Keep the existing packed ranges,
scratch and managed offers, cancellation, operation charging and closure.
Do not alter a frozen R24 file or give this run a continuation cursor.

Use the 751-arm size measured in the retained R22 stage streams. Compare full
Program decoding including setup and close on a legal three-function file.
Require linear predecessor table reads in blocks plus edges, no more than
two extra edge reads per edge plus two per block. Compare to the original
decoder on dense, sparse, unsorted, interleaved and reused predecessors,
malformed edges and controlled failures. Measure work and wall time. Use an
actual exported stage-cut program and the independent mapping path as well.
The source distribution is not evidence of a completed original export.

## Original scheduled statement discard

The checked source contract in SourcePrecision/DESIGN.md owns ToVoid eligibility,
operand type, use exclusion and register incidence. The exporter must account
for each authenticated scheduled discard, preserving the exact operand and
all its required computation and read guards. An available definition is reused
under the ordinary source availability rules. The statement contributes no
numeric value, control, validity, tangent, instruction or implicit conversion.
Require the original stage and adapter identity, an unchanged site and schedule,
one selected input, no AD membership and no statement consumers. Reject omission,
new outputs, changed provenance and unsupported opaque operators. Check a
decoded program independently, including work exhaustion and cancellation.
Keep earlier controls and sealed source bytes unchanged.

A second operand evaluation under a discard is invalid when a completed
scheduled definition already dominates it. The checker must reject that
counterexample even when both definitions have distinct valid registers.

## Original finite selected store

Preserve SourcePrecision/DESIGN.md and the reference SourceCellExecution event.
Authenticate the scheduled source operation, the finite alias, every ordered
guard and its final selected_store with the exact source pointer, address tags
and ordered original cell version IDs. Treat those links as nonnumeric effects,
outside raw AD and validity. No effect may supply a scalar register. Require
an explicit failing path for rejected addresses before conditional writes.
Invalidate every prior candidate definition for this event before evaluating
the versions in source order. Each candidate computes a fresh definition.
Only the addressed cell takes its replacement. Each other cell retains the
corresponding prior value, including its initialization state. Do not force
an inactive read. A later use can borrow a committed cell version only in
the original context with evidence of availability. The qualified source
owns the address guard predicates, cell equations and all domain proofs.

Require the independent checker to derive the complete schedule, guard chain,
operand sequence, ordered fresh definitions, empty own effect span, and
subsequent availability. Keep existing work, depth, width, memory and cleanup
limits. Reject forged effects, stale versions, changed order or missing cells.
Test the full 144-cell width observed in the source, supported and rejected
addresses, inactive payloads, a later use and deliberate witness corruption.

## Target function capacity diagnosis

On refusal to reserve the next occurrence block, preserve the export-capacity
reason and expose a bounded classification of allocated blocks. Attribute
each block to exactly one emitting source stage within this target function,
including earlier-stage reconstructions. Report the failing stage, source
node when available, clone parent, current context size, and requested role.
Separate dynamic selector blocks for previously completed nodes in this
context from those without a prior completion. Repetition alone does not
authorize reuse. Keep the same capacity checks, lazy control, guarded
effects, checked input graph, work accounting, and independent mapping.
No extra successful output or partial program may be published.

Require exact and one-short limits, a repeated selector, clone accounting,
cancellation, the full observed cell width and six unchanged prior outputs.

## Indexed control packing

R29 refused the second support block of a repeated selector in function zero.
Preserve every control block, demand, witness, guard, operand, phi edge and
failure order. The same explicit per-function block offer must still refuse
at exactly its boundary. Reduce the private control scratch per reserved block
from nine U32 words to one byte, with at most three alignment bytes per owner.
Keep the same managed and serialized limits, both output copies, process,
work, storage and cleanup budgets. Under a separately admitted operating
profile the old 37,748,736-byte scratch reservation can hold 37,748,736
markers. This capacity is only an index ceiling. A row may still be rejected
by any other bound. Never change a previously admitted profile or infer fit.

Validate count and emission parity, byte equality to historical fixtures,
out-of-order closes, late phi ranges, shared nested clones, duplicate, missing,
out-of-range and foreign writes, partial I/O, cancellation, exact capacity
and one-short refusals. No unfinished indexed section may be published.

## Fresh definitions of a checked pointer-zero literal

When the original pointer constant zero becomes a checked finite integer
alias, permit a fresh definition in each demanding region. Require identical
original and stage constants at the same site, the attached adapter's own
guard-free finite rewrite, the literal-true alias of one integer constant and
the registered NULL-only tag and domain. A NULL tag can be nonzero. Preserve
the source requirement to read only the chosen arm. Never grant dominance,
modify scheduling, or exempt stores, loads, casts, effects or prior values.
Keep original occurrence, AD, failure, cancellation and mapping requirements.
Verify the old refusal, opposite-arm destinations, independent source and
decoded-program checks, nonzero tags and deliberately corrupted identities.

## Representation-preserving Boolean NoOp

A checked NoOp between bool and _Bool in either direction preserves the
Boolean operand, including deferred invalidity, its guard and the original
typed source identity. Admit no new Assignment, Truth, BitCast, numeric,
pointer or native-width transitions. Require both Boolean values and both
orders through the original integer helper, independent decoded mapping
and fixed worker. Compare the serialized helper with the same-spelling
NoOp and refuse changed casts, payloads and control. Keep every prior
profile limit. Do not infer full model qualification from helper tests.

## Checked getter string reads

An authenticated getter can read the content paired with the char pointer
reaching its successful source boundary. Check the stage, getter, original
caller failure branch, ready cell, payload cell, source pointer and its
content. Require the exact comparison against the stage's own NULL tag before
reading the string. Empty text is a value. Missing, poisoned and NULL reads
must retain their failures. The origin label alone confers no permission.

Require three-stage source checks, count, matching emission, independent
mapping, and refusals for substituted cells, origin, condition, pointer,
tag and content. Preserve existing scalar, effect and ordinary guarded
read obligations. Keep actual STRING reads nondeferrable.

## Persistent value of a checked bitfield write

A checked scalar store defines its bitfield result only on the successful
continuation of that original statement. A later use may refer to that
existing result if every path to the use goes through the same completed
write in this invocation. An incoming phi uses its predecessor for this
test. The source site ordinal identifies the operation before scalarization.
The execution order uses the ordinal in the checked scalar block.

Require the original cell and payload, exact finite rewrite, initialization
check when present, matching address test, unconditional choice of its
checked result, and a complete parent chain. Keep the guarded operation in
place. A conditional arm, failure continuation, changed cell, mismatched
context, unsupported provenance or missing dominance grants no additional
availability. Count and emission must agree and the independent checker must
reconstruct the definition from checked source and sealed records. Refuse
a changed witness before publication. Preserve existing limits, cancellation,
integer semantics and all unrelated program bytes.

## Checked private aggregate transport

A verified original aggregate load captures an address and a source program
point. Assignment of that value after the original has changed must preserve
the original scalar member definitions and their initialization states. Only
the checked same-type copy chain and its private snapshot-store may transport
the capture. No SDK primitive, numeric root, control predicate, tangent,
finite flag or zero value represents the aggregate.

At the scheduled snapshot check the optional initialized predicate before
comparing the typed pointer with its registered tag. A mismatch must take the
existing nondeferrable failure path even if no member is read. At the scheduled
store check destination initialization when present, then the exact destination
address. Each use must refer to a completed dominating definition. Preserve
independent checks for member reads. Reject a detached token, changed point,
wrong pointer, omitted or reordered check, target substitution, escape or
unproven ordering before final publication. Keep all counts, resource limits,
cancellation and exact source and AD bindings. Other aggregate kinds and opaque
operations must continue to refuse without a qualifying contract.

## K19 private record sizes

In a fully checked original source invocation transport K19 unsigned long
complete-record sizes losslessly through the authenticated finite field
write, guarded singleton reads, same-type Assignment/NoOp and original int
inequality. Keep every address and initialization check. Require exact UInt64
identity through the SDK without any new native arithmetic, narrowing, public
numeric root, AD operand, preserved-only read or SDK ABI change. K19 is a
separate private contract. The earlier direct literal equality remains bounded
to its original range. Reject changed literal bytes, guards, operands, types
or comparison results. Test distinct sizes with equal low words.

## Guarded K13 literal stream projection

Only a fresh, completely checked original graph may supply the K12/K24
ABI entry, its singleton typed read, and the K13 scheduled call. Preserve
source occurrence order, including the channel's address check before
the format's non-null and initialized STRING read. A channel never receives
a register. Require an exact authenticated source identity at the entry,
read, call and immutable text. A successful int result is the statically
proved native formatted byte count at that occurrence. The private source
execution owns real output, storage limits and formatter refusal. No
host text delivery or resource success is claimed by the SDK. Reject
other opaque reads, changed guards, unproved formats and numerical
channel use. Exercise modified source and output records separately.

## Consecutive diagnostic state reads

A scheduled successful diagnostic defines the typed counter it computed.
A later original state field may read that value on each demanded path.
Keep the readiness equality and checked load. Never reuse a sibling arm's
temporary or repeat a diagnostic. Require the same invocation and successful
scheduled source dominance, including same-block order. Reject a bypass.
Verify two and longer diagnostic chains, target corruption, resource bounds
and all existing fixture digests before admitting the original model.

## Checked flat initializer transport

A checked source flat numeric array initializer retains each explicitly supplied
scalar definition in order, without converting the array to a primitive. Omitted
entries keep the source checker's typed zero leaves. Admit only the checked
original shape, supplied count and element types within the existing row limits.
A same-type private copy must keep the original witness. A private initializer
store checks the registered destination and sees the completed definition on
every execution path. Reject a changed order, element, destination, tag, guard,
derivative, finite flag or any numeric use of the aggregate itself. Preserve
existing bounds, scalar validity, cancellation and independent mapping.

A selected load may demand the same initializer leaf in distinct selector arms.
Recreate only the checked constant-true wrapper over the supplied operand or
the exact typed omitted zero. Its payload still needs an available definition.

## Exact original phi incidences

Preserve the reached predecessor, source slot, declaration, ordinal, payload and
emission order of every original incoming phi. Factor a shared ordinal only
when all admitted declarations of a head have the identical strictly increasing
predecessor sequence. Keep the existing incidence listing for every other
head. A missing predecessor must not select an ordinal. Reject invalid
control edges, cancellation, a corrupted association or exhausted work. Keep
the exact file window, scratch extent, numerical semantics and resource limits.

## Irregular predecessor lookup

When common ordinals cannot be shared, enumerate exactly the original incoming
positions for the requested source edge. Keep head declaration order, row order,
multiplicity, reachability, source identity, and charged work. Remove the
individual scatter into source_edge_arms. Do not evaluate any payload merely to
lookup its predecessor. No new storage, numerical or time allowance.

## Original terminal authority for status vocabulary

A terminal RETURN or STATUS observation always identifies its original
memory word. Setup stage projections contain parameter boundaries. Only
evaluation also requires that original terminal word in the projected roots.
Reject missing original roots, contradictory projected values and invalid
stage identifiers. Preserve the separate source-domain and target-read checks.

## Phi scratch addressing

Only private scratch addresses may change. Each declaration and predecessor
must retain every ordinal exactly once within the same total word extent.
Preserve both ordering modes, sparse claim selection, and rejection behavior.
Use the original cache window, storage ceiling, and cumulative work budget.

Preserve SourceMap instruction coordinates, sentinels and repeated allocation.
Keep the original scratch extent, signed file bounds and cancellation.
