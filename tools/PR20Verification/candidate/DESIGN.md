# Original Provider Program Export

## Purpose and Scope

This child of [SourcePrecision](../DESIGN.md) lowers existing provider scalar
source records and qualified sparse tangent recipes to SDK 2.0.0 OSDIPR1.
It owns source-to-target mappings, bounded table packing and independent decoding.
It introduces no source IR, model physics, SDK extension, or Core facade.

## Responsibilities and Boundaries

The actual caller reconstructs the original three stages, invokes their existing
complete source checkers and captures fresh seven-object bindings. R4 receipts
do not manufacture that authority. Exact reconstructed primal, source-block,
raw/root, selection, reached and demand identities must match the qualified R22
stream before its conditional calculus is reused. The entry point refuses an
unfinished source mapping; fixture success is not full original export success.

## Related Designs

| Design | Relationship | Contract Used | Cautions |
|---|---|---|---|
| [SourcePrecision](../DESIGN.md) | parent | Original memory, inputs, getters and source guards | Original source checker remains authoritative |
| [SourceAD](../SourceAD/DESIGN.md) | depends on | V3 source-bound conditional recipes and checked projection | Primal reconstruction is mandatory; no unconditional domain claim |
| SDK CompilerPrecision | depends on | Existing OSDIPR1 header, sections, opcodes and roots | SDK source commit d8b79384183781efee4e91458e5d0ab71d837e43 |
| GQ3.1 target-semantics | coordinates with | Executed REAL/I32/BOOL poison, transfer and actual-read contract | Opaque/native-word numeric reads remain unsupported |

## Architecture

```text
fresh source checker + exact R22 reconstruction
 -> borrowed existing graph / ordered source guards / qualified recipes
 -> provider source schedule lowering + shared primal and sparse tangents
 -> bounded existing SDK tables + source-to-target mapping
 -> independent decoder and source/mapping check
 -> complete immutable program, or explicit refusal
```

## Contracts and Invariants

Every target value has a source identity or a labeled compiler encoding role.
Source input recipes, primitive literal bits, operand order, admitted phi arms,
block/return selection, and failure order remain visible in the mapping. A
source UNINIT is an initialized nonnumeric DOMAIN poison, not numeric zero.
Source initialization BOOLs remain separate. Original load/store guards and
payload actual reads retain their source failure order and DOMAIN behavior;
physical RETURN/STATUS uses the separate model-status dispatch contract below.
Transfers do not become reads.

F/Q roots retain every raw row. G/C roots are lowered from qualified same-F/Q
tangent recipes, never original analytic matrices. Source successful terminals
join through simultaneous epilogue phis to unique SDK root keys. Raw coordinate
identity is independent of active alias equality. Getter values use PARAMETER
roots and later PRIOR_ROOT indices; getter Given expressions remain checked
source/control facts rather than invented parameters. Collapse roots retain
the original raw-node pairs. Original private roots remain source evidence.

Preserve-only opaque/native-word rows authorize no numeric target register.
No source effect, guard or control dependency may be dropped to make a program
serializable. Unsupported actual reads, source operations or failure mappings
refuse before publishing an accepted program. A temporary blob is not an export.

## Runtime Flows

Packing writes one file per existing SDK section, then copies fixed chunks into
one exclusive output. The decoder reads bounded fixed-size records directly.
Source schedules own instruction placement. Guards split blocks at their source
position; branch successors and phi predecessors follow the resulting split map.
Primal registers are shared; derivative registers exist only for active raw
columns and use the same original control/phi transfer.

## State, Ownership, and Lifecycle

The caller retains borrowed source owners throughout compilation/checking.
One shared Budget charges traversal, copying, hashing and I/O. Section writers
own and close their files on every path. Output byte and table-count ceilings
are explicit; partial files are retained as failure evidence and never returned
as an accepted result. There is no process-global cache or retained source graph.

## Failure, Concurrency, and Constraints

Caller limits include existing occupied storage. Source retention and export
use the separately admitted limits in [Explicit Original Export Operating
Profile](#explicit-original-export-operating-profile); the earlier 2-GiB source
profile is historical. Export maps, table buffers, source views and checker
workspace must coexist inside the selected capacity. Packing uses fixed chunks,
not a complete second blob. Full model execution/worker memory is separately
admitted by root.
Typed Refusal preserves unsupported source node/operator/type/site information.

## Verification and Change Impact

Local source-shaped fixtures exercise real table encoding, source guards,
deferred invalid payloads, selected arms, simultaneous phi and derivative roots.
Independent mapping/decoder mutations reject wrong input, opcode, source site,
phi predecessor, failure order, terminal/root identity and derivative provenance.
Work, output/storage limits and cancellation publish no accepted artifact.
Known original op/control inventory is reconciled before full reconstruction.
Actual original source application, exact PVT joins and whole-model SDK execution
belong to GQ3.6; local evidence cannot close their requirements.

## Implemented Local Boundary and Required Original Mappings

`StageLowering` executes the existing source schedule, creates explicit guard
failure/continuation blocks, retains simultaneous source/tangent phi transfers,
uses qualified primitive rules with a shared primal, and creates unique success
epilogue F/Q/true-G/C roots. The local fixtures include source loops, active
payload transfers, typed invalid payloads and unselected guarded reads. The
independent decoder checks typed definitions/control; `CheckMapping` independently
rebuilds raw11 activity, checks local calculus and every source/control/guard/root
mapping. It neither calls the lowerer nor trusts candidate activity or site labels.
Primitive args and literalBits must encode the same exact binary64 value.

`SourceMap` owns `8192 + 22*N + 4*activePairs` bytes for primal/activity/tangent
prefix/instruction/failure indices and tangent register words. It borrows source
records, returns one temporary row, and has explicit close. Source block maps use
packed vectors; split blocks use fixed 28-byte rows, source phi indices use packed
CSR, and emitted-node state is one byte per source node. No per-source-node target
dictionary is retained. The borrowed materialized StageRule is the local fixture
adapter; it is not suitable for actual original-model admission.

The writer's `bytes` ceiling bounds the final aligned blob; section files and the
blob coexist on disk, so output admission owns `2*bytes`. Its rows ceiling is
cumulative across fixed tables; strings have their separate pool/byte bounds.
The earlier dense decoder used `131072 + 12*R + 4*I + 8*P +
256*(roots+parameters)` bytes; its current file-index managed offer is
`131072 + 163840 + 256*(roots+parameters)`, with scratch disk
`12*R + 4*I + 8*P + 128`. The checker managed offer is
`131072 + 163840 + 512*(public+Bsource)`; its declared scratch upper is
`13*N + 4*maximum_rows + I + Btarget + 128`. Only independently needed
operand incidences initialize users; maximum_rows bounds all cumulative records.
Callers pass absolute managed/occupied storage so
source, map, tables, decoder and checker do not each reuse the same free budget.
Actual CSR and source matching workspace must be released before incompatible
later phases; release never refunds previously consumed work.

`ActualBoundary.export_actual` uses the [shared production census and emission
contract](#shared-production-census-and-emission), with fresh seven-owner and
exact original R22-stream association. Genuine fixture success does not qualify
the full original model: its complete mapping inventory, measured multiplicities,
combined resource admission and SDK behavior still require the original run.
Unsupported original shapes retain explicit source-specific refusal; such a
refusal is not completion of a required model branch.

## Original Scalar Primitive Closure

The original `fabs` maps to REAL zero/equality and negative/sign comparisons,
FNEG, and two SELECTs. The equality arm canonicalizes either signed zero to
positive zero. Active tangents select the positive/negative qualified rules;
the zero arm carries deferred LN(-1) DOMAIN poison so an unused derivative
neither fails early nor becomes a fabricated derivative. Comparisons retain
SDK interval seam checks. Every generated helper belongs to the source node's
primal or tangent span and is independently accounted.

Original isfinite variants currently admit only a finite payload closure:
finite REAL literals; REAL temperature and simulation inputs; raw REAL parameter
facts with no PRIOR_ROOT fallback; payload transfers, checked transfers, SELECT,
phi, and same-REAL NoOp/Assignment/LValueToRValue casts. Guards and selectors
remain source schedule obligations but cannot establish payload finiteness.
Every cyclic payload component must reach a finite seed. Arithmetic, raw input
kind 10, UNINIT and unknown roots require a separate contextual proof. Lowering
emits FEQ(x,x) then BICAST to I32, preserving deferred invalidity; independent
mapping qualification supplies the finite-closure admission before publication.
The source activity mask remains exact and admitted local tangents are zero.
The independent checker reuses its existing packed activity work/queue/CSR
scratch for the finite closure; it allocates no additional per-node owner.

| Original construct | Target source span | Qualification authority |
|---|---|---|
| fabs | FEQ, FLT, FNEG, SELECT, SELECT | Both source primitive rules and exact helper operands |
| isfinite variants | FEQ self, BICAST | Independent finite payload closure and original schedule |
| fabs tangent | FNEG, SELECT, deferred poison, SELECT, OPTBARRIER | Same primal sign/zero tests and same raw tangent |

Compound original F/Q/G/C finiteness guards are not admitted by the leaf rule.
They remain an explicit contextual status/control mapping gap; a leaf fixture
cannot qualify them or the original model export.

## Original Entry Phi

A None predecessor is valid only on an original entry-site phi and denotes
initial entry, not a backedge. Such a stage has one explicit target preheader:
the function entry is the preheader, whose sole successor is the original entry
block. The original initial payload must be an entry_cell, constant, UNINIT or
source_nan leaf. Its unique initial leaves execute in ascending original source-ID order.
Payload and active tangent initializers execute once in the preheader; the source schedule then skips their already initialized occurrence.
None phi arms name the preheader and all ordinary phi arms retain original
predecessors. The independent checker derives the initial leaf set from source
phi arms and validates every prelude instruction and transfer. The map carries
only a scalar preheader ID (NONE for stages without entry phi); one 28-byte
pending-block row covers the extra control owner.

## Separate Original Validity and Derivative Obligations

Original forward F/Q and original analytic G/C retain their separate finite
validity and original fatal/status paths. A forward validity companion may only
encode the original operator's defined domain and data/control transfers. It
must not substitute a true-derivative regularity test for an original analytic
G/C guard. True G/C roots have their own qualified same-F/Q differentiation and
regularity obligations. SDK interval unresolved branches and nonsmoothness are
a third obligation; they do not assert that the original forward value is NaN.
For example sqrt's forward nonnegative domain, its derivative's positive domain,
and the interval comparison seam are distinct checks. All three must retain
source identity and their own failure meaning.

## Actual Capacity Admission

The complete adapter namespace is a source witness namespace, not a target
register allocation request. Actual lowering must allocate numeric registers
only for the independently checked demand closure, the original status/effect
closure, and the additional public collapse/getter roots. Preserve-only records
receive no numeric target register. Source identity, ordered effects and all
seven live authority owners remain checked; omitting a numeric register does
not authorize omitting a source obligation. The current local prepare method
still allocates the whole namespace and is unsuitable for actual admission.

Final counts must cover all three stages in one OSDIPR1 image. The current
independent decoder allocates whole-image indices, even when a mapping checker
checks only one stage. A stage-local estimate must not be reused as its offer.
Table section files already use fixed buffers; final blob and sections coexist
on disk. File-backed indices may replace dense target index storage only with
explicit bounded buffers, fixed record geometry, charged I/O/copy/work, stable
file identity, cleanup and storage admission. mmap does not supply unaccounted
managed memory or an RSS guarantee. This is a required capacity implementation
choice, not existing qualified behavior.

Fixed SDK worker admission is separate from source/checker admission. On the
fixed arm64 ABI at 192-bit precision, one program owns 112-byte values, 40-byte
range facts, 56-byte identity entries and 24-byte MPFR limbs. Its identity capacity
is 2*R+32 and its slot count is 2*nextPowerOfTwo(2*R+32). Before REAL limbs, roots,
phi staging and control, point allocation is 280*R+4*slots bytes and range
allocation is 320*R+4*slots bytes. The worker uses one program owner for candidate
and reference endpoints. Exact final R, REAL register count, maximum per-block
phi staging, input/root/block counts and all wire bytes must therefore be
counted before worker admission. Constant sharing may use exact(type,bits)
identity while every original source identity remains separately mapped; no
unbounded dictionary is admitted from the number of constant source records.

## Demanded Numeric Allocation and Complete Required Roots

SourceMap retains a provenance row and original raw activity for every source
ID. Its U8 needed mask describes the required closure independently of numeric
allocation. Unneeded rows have primal NONE, no tangent registers and no emitted
instruction span; preserve-only rows also have no numeric register. NONE is an
unallocated sentinel, never zero or an invalid numeric payload. A numeric read
through such a row is a typed refusal. SourceMap reuses its not-yet-assigned
primal index as the bounded demand queue, then resets it before target allocation.
It admits 23*N bytes plus sparse tangent words and fixed headers before allocating.
Only needed numeric activity contributes tangent slots. Original source activity
outside that closure remains provenance, not a claim of target differentiation.

The closure seeds every public observation and the authority-supplied existing
ProjectionRoot sequence, including getter VALUE/GIVEN, all seven collapse
predicates, original RETURN/STATUS and original analytic G/C observations. Their
complete incidence(kind,index,aux,terminal,cell,source_node,node) is compared with
the checker input; a candidate manifest cannot define its own expected roots.
The closure also seeds every source CFG branch, explicit return value, graph
return observation, and the scheduled operations listed below. The independent
checker reconstructs this mask and raw activity over its numeric subgraph.

| Scheduled operation | Mandatory reason |
|---|---|
| checked_load | Original actual-read guard and failure order |
| checked_store, aggregate_store, selected_store | Ordered source store and guard |
| effect_pointer | Ordered pointer effect |
| diagnostic | Original callback/count/capacity/fatal effect |

Effect field/byte reads and aggregate snapshots, initializers and copies enter
through their demanded dependencies; they are not independent writes. Unknown
demanded effect or actual opaque/native-word read remains unfinished and refuses.
Preserve-only leaf records retain their witness without manufacturing registers.
No original status/effect dependency can disappear because its value is not a
published SDK root. Root binding checks the fresh seven original owners, joins
source inventory observations and getter products to the checked plan, and
requires all seven indexed collapse predicates at stages1/2 before returning the
manifest. Root joining admits `131072 + 2048*(observations + 2*products +
reachedBlocks)` bytes before allocating its bounded manifest/index owners;
the caller retains and includes that offer in subsequent occupied storage.
Full original source and R22 sparse reconstruction admission is still
required; local manifests do not substitute for it.

The lowerer shares only a fixed small set of exact(type,bits) literals: REAL
signed zero, signed one, signed two and signed half; I32 zero/signed one/signed
two; BOOL zero/one. The bounded cache has fifteen possible keys. Other source
literals remain individually represented. Sharing register bits does not merge
source provenance or independent raw coordinates, and signed zero is preserved.

## Fixed File Index Ownership

The independent decoder and checker may each own one unlinked scratch FD with
multiple fixed-width typed ranges and sixteen fixed 4-KiB page slots (64-KiB
window, independent of N). Each appended
range is fully initialized, including alignment, before reads; signed sentinels
and integer widths remain exact. Normal accesses charge logical operations and
actual pread/pwrite/copy/flush/eviction bytes to the same cumulative Budget.
Initialization, storage extent and other live file owners are admitted separately
from the final image and section files. No mmap is used. On macOS the scratch FD
uses F_NOCACHE and records that policy. The managed offer is 32768+2*65536 = 163840 bytes for window/read buffers
and fixed headers; RSS and host I/O effects still require actual-path
measurement. Constructor admission prepays 3*window+64 work for bounded final
flush and exactly-once close on success, error or cancellation; unused work is
never refunded. Decoder and checker do not share producer index authority.

## Provider C Integer Helper Contract

CInteger.py and its dedicated TestCInteger.py own only the existing provider
source integer/BOOL operator templates. SourceLowering owns source scheduling,
required demand, shared primal/tangent allocation, initialization, child forward
validity and original status/control. CheckMapping independently checks the
integer templates and may not import their producer implementation. Native-word
or opaque numeric conversion is outside this helper; it never truncates U64.

The agreed invocation is `lower(node, operand_registers, operand_types,
destination, emitter) -> (first_instruction, end_instruction, defined_guard)`.
Node is the existing source dictionary, not a new IR. Binary args are
`[operator,leftSourceID,rightSourceID]`; unary/cast args are
`[operatorOrCastKind,sourceID]`; bitfield_store args are `[sourceID,width]`.
The register and original type tuples follow that operand order. Source types
are int, unsigned int, bool, _Bool, and double only for their existing explicit
comparisons/conversions. AST casts retain original conversion kind and signedness.

Emitter supplies existing `register(kind)`, `constant(value,kind=1)`,
`instruction(op,dst,a=NONE,b=NONE,aux=NONE)` and the read-only
`current_instruction_count` property. SDK kinds are REAL1, I32 2 and BOOL3;
NONE is0xffffffff. The caller allocates destination. Its single primal defining
instruction is exactly end_instruction-1. The returned defined_guard is a BOOL
register defined before that destination and represents the original operation's
defined domain under valid operand payloads. The caller combines child validity;
this guard does not classify or sanitize poisoned operands.

Invalid source-domain operations select typed deferred DOMAIN poison instead
of the SDK's modular I32 result. No early MODEL_STATUS is emitted and zero is
not an invalid-value encoding. Copying an unused invalid payload remains valid;
its actual numeric/control demand must fail. Signed overflow, division/remainder,
shift count/nonnegative operand, bitfield width1..32 and conversion domains are
checked against the original C operation. Unsigned32 values retain their exact
word; REAL conversion uses signed IFCAST plus an exact2^32 correction when its
sign bit is set. A source REAL comparison with C int result uses BOOL comparison
plus BICAST, not an I32 destination on a REAL comparison opcode.

The helper owner must supply the supported op/type/cast matrix and exact maximum
I/R/constant expansion for each template family before implementation. Those
bounds become part of this section after agreement and are tested against actual
emitted spans; a guessed uniform per-node ceiling is not an admission argument.
The helper is not yet connected to the actual original export path.

The CInteger template ceilings below are I/R/C: emitted instructions, extra
registers including constants but excluding operands and caller destination,
and emitted constant records without cache sharing. Each variant records and
checks its actual span/counts. They are encoding admission bounds, not model
physics or a proof of original runtime domain.

| Existing source template | I | R | C |
|---|---:|---:|---:|
| signed +,-,* | 10 | 13 | 4 |
| modular U32 +,-,* and word bit operations | 4 | 5 | 2 |
| signed /,% | 10 | 15 | 6 |
| U32 / | 18 | 25 | 8 |
| U32 % | 20 | 27 | 8 |
| signed left shift | 14 | 22 | 9 |
| signed right shift, checked nonnegative operand | 9 | 14 | 6 |
| unsigned shifts | 7 | 10 | 4 |
| unary plus | 3 | 4 | 2 |
| signed negation | 5 | 6 | 2 |
| U32 negation or bit-not | 4 | 5 | 2 |
| bit-not with direct BOOL promotion | 5 | 6 | 2 |
| logical not | 6 | 7 | 2 |
| logical AND/OR | 7 | 9 | 3 |
| signed/REAL comparison to C int | 5 | 6 | 2 |
| U32 relational comparison | 13 | 18 | 6 |
| U32 equality comparison | 5 | 6 | 2 |
| BOOL ordering with promotion and BICAST | 7 | 8 | 2 |
| same-kind or int-to-U32 word cast | 3 | 4 | 2 |
| U32-to-signed representable cast | 4 | 5 | 2 |
| BOOL-to-word cast | 4 | 5 | 2 |
| Truth scalar-to-C-int cast | 5 | 6 | 2 |
| U32-to-REAL conversion | 6 | 9 | 4 |
| signed word/BOOL-to-REAL conversion | 3 | 4 | 2 |
| REAL-to-I32 conversion | 7 | 10 | 4 |
| REAL-to-U32 conversion | 14 | 20 | 7 |
| unsigned bitfield, including BOOL operand | 5 | 7 | 3 |

This helper preserves the existing checked source domain. Negative signed
right shift and out-of-range U32-to-signed narrowing remain outside that proved
support; this does not label all such native C operations undefined. If an
actual required source path needs them, its pinned compiler/ABI facts and checked
premise must be added before admission. The support guard may not be relabeled
as an original physical model fatal condition. In particular forward nonfinite
classification must not turn an unsupported integer operation into an ordinary
source false predicate. The exact original cast whitelist is the unchanged
SourceStageRematerialization.py validate_typed_pure_scalar_source contract;
same-REAL LValueToRValue from the sparse source contract remains a transport.

Original checkpoint SHA6aa58f02c9fc4cf3303619f14014b5b9cd297b27c8cbb2e232795ebbafc9a4e1
was scanned one node at a time without restoring a graph. Its802 bitfield_store
records are all unsigned-int result/operand, width1. The original numeric casts
include12 REAL-to-I32,4797 I32-to-U32,26 U32-to-I32,33 BOOL-to-I32 and168
I32-to-REAL records; no original REAL-to-U32 cast was present. Exact source node
and site rows are retained by original-integer-intake-r1/counts.json.

Source unsigned-int literals are validated in0..2^32-1 and encoded as their
exact sign-extended32-bit SDK I32 word. Values at or above2^31 use value-2^32
before canonical wire packing. Source type and operand conversion rules remain
separate, so this is word preservation rather than signed numerical narrowing.
Native64 words do not take this path. The independent checker derives the same
literal-word equality from original source type and range.

## Verification Work Profile

The next original restore/checker/export run requires a root-owned supplemental
verification profile. The measured r4 run consumed153685000709 work, of which
13784082306 was the three conditional-AD stages and139900918403 was non-AD source
work. The prior remaining89314353107 cannot admit the same source restoration
under the old profile. The unchanged parent work-profile contract permits an
explicit supplement formed from that measured source cost plus implemented
traversal/serialization/independent-check bounds. Every prior cursor, failed
attempt and local cost remains carried; there is no reset or refund and no old
failure becomes qualified. Original memory/numeric contracts remain fixed.

Export contribution must be calculated from actual template I/R/C spans,
source/required-root/anchor/edge visit counts, output/scratch extents and the
charged file-index logical and physical I/O policy. Supplemental work is a
verification execution ceiling, not a source mathematical theorem or a guessed
runtime allowance. No heavy run is admitted until that explicit combined profile
and all memory/worker counts are fixed by the root verification owner.

## Source C Truth at Control Terminators

Original condition source IDs and scalar types remain unchanged. An SDK BOOL
condition uses its existing primal directly. A C int/unsigned-int condition gets
one final IBCAST9 BOOL instruction; a REAL condition gets one FBCAST10. This
instruction is anchored after that source block's last original demand/tangent
and is independently checked before the same original successors. It is not a
new model predicate or numerical narrowing. Opaque/native-word conditions need
their separate authenticated bridge and remain an explicit refusal here.
The branchTruth map has one U32 per source block, NONE for no conversion;
this adds4*B bytes and at most1I/1BOOL register per original branch. Poisoned
conditions still fail at their actual control demand.

## Producer SourceMap File Owner

SourceMap uses the unchanged FileIndex mechanism with its own FD/window, separate
from decoder and checker. All source IDs and original source objects remain
borrowed until independent checking and close finish. Its managed offer is
8192+163840 bytes per live stage map. The scratch ceiling is31*N+4*originalPairUpper
+128 bytes, reserving the existing23*N source fields plus8*N forward-validity
indices and sparse tangent words; actual initialized extent is separately
reported. All three live stage maps have three constant windows and separately
admitted scratch extents. They do not allocate31*N in RAM.

The full source activity/prefix/instruction/failure/needed indices retain their
fixed widths and sentinels. The source primal range doubles as the bounded demand
queue only before target assignment, then is reset. No graph or provenance is
replaced by candidate index data. Constructor failure/cancel closes any opened
scratch owner; normal close finishes backend flush/FD close before clearing the
borrowed source/claim references, including close failure. Only small I/O metrics
remain after close. Managed offers, reserved scratch ceilings, initialized disk
extents and observed RSS are distinct quantities.
SourceMap iteration explicitly yields exactly source IDs0..N-1. It does not rely
on an array IndexError to terminate: FileIndex range failure remains a typed
failure for an actual invalid read, preserving the all-source streaming API.

## Forward Validity Template Contract

Forward validity means membership and finiteness in the existing directed
source-real mathematical domain, not original binary64 overflow after every
operation. Authority is the parent SourcePrecision design, Source-real
scalarization and complete precision export: primitive bits and source order are
retained while REAL arithmetic uses SDK directed real semantics. SourceAD likewise
requires source-real primitives and forbids IEEE per-operation relabeling.
Finite-source-operands/domain obligations remain explicit; this helper does not
claim they hold over all model inputs or discharge derivative regularity.

The BOOL carrier has three meanings: TRUE is a finite forward value, FALSE is a
source-defined nonfinite/domain outcome, and BOOL poison is UNINIT, unsupported
checked-domain access, or unresolved interval evidence. Source_nan classifies as
FALSE; uninitialized data may not become FALSE. In particular the CInteger
support guard is not an original model nonfinite predicate. Its poisoned result
is checked through same-primal typed self-comparison, preserving BOOL poison.

ForwardValidity.py/TestForwardValidity.py own only finite fixed scalar templates.
They do not own source scheduling, prior-stage reconstruction, phi edges,
initialized-state source proofs, source status branches or model equations.
The invocation is `lower(node, operand_registers, operand_types,
operand_validity, primal, destination, emitter, *, integer_exponent_bits=None)
-> (first_instruction,end_instruction)`. Emitter is the same existing bounded
register/constant/instruction/current_instruction_count contract as CInteger.
Destination is a caller-owned BOOL register; the defining instruction is end-1.
The optional integer_exponent_bits is an exact16-digit hexadecimal binary64
string. The helper validates a finite integer value; caller and independent
checker must additionally join those exact bits to the original exponent source
literal and reject conflicting args/literalBits authority.
Operands retain source_children order, with matching original types. For checked
transfers the guard validity entry is NONE and the payload entry supplies its
BOOL flag. For store_if, entries are(NONE,trueFlag,falseFlag); the source condition
primal selects the same flag arm. CInteger/self-comparison ignores operand flags,
which may be NONE. Every consumed flag is BOOL and preserves poison.

Constants, input facts, source_nan and phi setup are caller-owned. A source
UNINIT flag is a typed truth-copy of its already poisoned primal (REAL FBCAST,
I32 IBCAST or BOOL OPTBARRIER), never a FALSE literal. A REAL raw finite SDK fact,
temperature, simulation REAL or normalized coordinate may supply TRUE under its
existing input contract. A REAL PRIOR_ROOT/fallback supplies no unconditional
finite premise: its original pure validity expression and guards must be
rematerialized in the consuming stage. Opaque/native-word actual reads remain
unsupported until their authenticated source bridge closes.

| Forward template | Maximum I | Maximum value R excluding constants, including destination | Maximum extra C |
|---|---:|---:|---:|
| Typed UNINIT truth-copy | 1 | 1 | 0 |
| CInteger/nonfinite-disallowed word result self-comparison | 1 | 1 | 0 |
| REAL unary sign, exp, atan, fabs, same-REAL cast or payload transfer | 1 | 1 | 0 |
| REAL +,-,* strict two-flag conjunction | 4 | 4 | 0 |
| REAL division: strict flags, divisor nonzero, selected domain | 6 | 6 | 2 |
| sqrt/log: original nonnegative/positive domain, selected by child flag | 2 | 2 | 2 |
| General pow: strict flags and exact source-real power domain | 12 | 12 | 3 |
| Exact fixed integer pow | 2 | 2 | 1 |
| Same original store_if arm selection | 1 | 1 | 0 |
| isfinite result word self-comparison | 1 | 1 | 0 |

R in this table counts value registers only, including the caller destination but
excluding constant registers. Total target-register admission adds R+C; total
constant-table admission adds C. Caller-owned operands are excluded. Exact shared
constants may reduce both counts only under the existing fixed(type,bits) cache.
For fixed integer powers, a nonnegative exponent copies the base flag(1I/1R/0C);
a negative exponent also checks base nonzero(2I/2R/1C), within the table ceiling.

A strict two-flag conjunction is BICAST of each flag, IAND, then IBCAST. It
propagates either poison even when the other flag is FALSE. Domain comparisons
are wrapped in SELECT(validOperands,domain,FALSE), so semantic nonfinite payloads
do not require reading poisoned numeric storage. General pow admits positive
base, zero base with nonnegative exponent, and negative base with integer
exponent. Exact fixed-integer exponent evidence comes only from the original
source literal bits, validated independently; nonnegative powers avoid a
spurious zero/sign seam. No runtime equality or tangent-zero proves that case.

Original source isfinite consumes the forward BOOL through BICAST to its C int
result at the original demand. Any model fatal branch remains the original
source branch and status; a FALSE flag is not itself a new MODEL_STATUS.
True derivative regularity and interval nonsmoothness remain separate obligations.
SDK capacity/precision/work failures are not fabricated model nonfinite outcomes.

Parameter roots retain the fixed SDK exception: they may carry invalidity until
a downstream observable actually demands it. Public-root membership alone does
not authorize a forced getter read. No hidden BOOL root or private parameter is
added to transport validity. The earlier unconditional getter-read proposal is
withdrawn; only an actual original read may create a read-demand. Rematerialized
prior validity preserves source operands, original guards, initialized state,
selected arms and stage facts without repeating effects or changing call order.
This prior bridge is still unfinished and remains an actual export prerequisite.

### Forward Mapping Rows

The producer SourceMap reserves two additional U32 arrays per original source
node: validity and validityEnd, both initially NONE. The existing needed U8 uses
bit0 for ordinary numeric/control/effect closure and bit1 for the independently
checkable forward-validity closure. External needed remains exactly bit0 as a
BOOL; validity demand cannot turn a preserve-only source word into a numeric
register. SourceSHA and original raw activity remain present for every source ID.
The original primal U32 range is reused as the validity-closure queue before
target assignment, after the ordinary demand queue has finished, then reset.

Only demanded original isfinite operands seed validity closure. Each REAL
primitive follows its exact operand flags, checked transfer follows payload,
store_if follows both payload choices with the original selector, and phi follows
the admitted predecessor payloads. A CInteger result, including integer-to-REAL
casts, is a self-comparison leaf for validity: its support poison remains poison.
Numeric constants, UNINIT, source_nan and authenticated inputs are leaves. No
opaque/native-word leaf is silently admitted. The checker reconstructs this mask
from original operations and required roots, not from the candidate marker.

A row with validity has `validity` equal to a BOOL target register. Constants and
input-premise leaves may alias the shared TRUE/FALSE register and have no span.
An emitted flag span is `validityInstructions=(primalEnd,validityEnd)` and its last
instruction defines validity. This span is distinct from the primal source span
and precedes tangent emission. Phi flags have no instruction span and use the
same predecessor transfer as their primal. All other rows retain validity NONE;
the original all-source provenance is not reduced. Fresh source status and actual
read anchors remain separate from validity demand.

## Original Demand Occurrences

The local single-span StageLowering boundary is not authority for original
site=None scheduling. Original SourceCellExecution evaluates appended non-phi
fragments at each demand; only original persistent definitions and phi state
retain their source cache identity. SourceStageRematerialization.replace_source
wraps source guards in reverse construction order so execution reads each guard
in original order before the payload. Source-ID order and block enumeration do
not establish target definition availability.

The fixed SDK enforces one static definition per instruction/input/constant
destination: Program.c claim() accepts only an unowned register, and instruction
admission calls claim for every non-status instruction. A phi destination may
have one incoming value per predecessor in one block; admission explicitly
rejects reuse in another block or a duplicate predecessor. Runtime execution may
rewrite those same static instruction/phi destinations on a CFG loop iteration.
Consequently repeated static demand sites require distinct target destinations;
several source anchors cannot write one shared destination instruction register.

| Original demand anchor | Identity derived independently from original source |
|---|---|
| Scheduled original node | stage, original block, code ordinal, source ID |
| Branch predicate | stage, original block, terminator operand source ID |
| Terminal observation/read | stage, original terminal, complete root incidence(kind,index,aux,cell,original source ID) |
| Phi incoming payload | stage, original phi source ID, admitted predecessor edge, payload source ID |
| Lazy selected arm | parent anchor, source selector ID, original arm ordinal |

Each target occurrence retains sourceStage/sourceID plus its full anchor identity
and parent occurrence, exact target payload/validity/tangent destinations, target
block and emitted spans. These records are private source-to-target witnesses,
not new OSDIPR1 opcodes, public roots, mathematical IR or model equations. All
original source IDs/provenance remain in SourceMap, including preserve-only IDs.
The actual occurrence stream is separate from the local single-primal row API;
the latter cannot certify a multiply demanded original fragment.

At an original anchor, derived demand proceeds in source operand order. A
checked read first demands its predicate, emits the original guard split, then
demands payload only in the successful continuation. store_if first reads its
selector, generates the selected-arm CFG, and transfers payload/flag/tangents
through simultaneous join phi values. A source phi cuts recursive expansion;
its incoming fragment is emitted on the matching predecessor edge and all of its
payload/flag/tangent transfers use that edge. No generated effect is replayed or
dropped by pure-fragment memoization. Reusing an occurrence requires an
independently checked same anchor, source snapshot and dominating definition;
global source-ID equality alone is insufficient.

Earlier getter reconstruction uses the already owned plan.priors tuple
(earlierStage,parameterRow,earlierProducts,earlierNodes,originalAlias,consumerValue).
The exact rootSlot/stage/scalar alias and original guards stay bound. Static
setup facts may be reconstructed only from that same setup snapshot. In the
fixed SDK pipeline all three functions use one immutable setup/high/low/context;
temperature/raw parameter/simulation facts retain their declared identities.
GIVEN kind2 has stage-dependent model-peer inheritance, so changing only its
function index is not a valid remapping. The actual ScalarAdapter.input raw
recipe already uses kinds1/10/15, requires parameter flags/default bits zero,
and fixes own-scope value/Given aux to NONE/0; its Given recipe is kind15 and
does not need a new inherited-Given premise. Earlier time, mutable/state values,
effects or unknown input premises never become consumer-stage current values.
No hidden root carries validity and parameter-root registration does not force
an actual read. Missing snapshot/pure-closure authority remains an explicit
unfinished original bridge rather than a TRUE validity premise.

The authority-side anchor census computes A from original scheduled code
incidences, branch incidences, terminal observation incidences and admitted phi
edges. The streaming count pass traverses the exact same original demands and
records occurrence count O, occurrence operand edges J, and lazy/guard splits S
before any target-sized allocation. The implementation must not assert O<=N or
O<=A*N without proving its sharing rule: nested selected-arm contexts can require
additional occurrences. Every visited demand/edge, emitted occurrence record,
scratch initialization/I/O and repeated pass is charged to the same cumulative
budget. Counter additions, products and target uint32 extents are checked before
emission. An owner-supplied explicit occurrence/storage/work ceiling admits each
record before write and refuses before exceeding it; no unspecified limit or
unaccounted mmap substitutes for this bound.

After the census, exact template spans derive I/R/C, phi edges, maximum phi per
block, blocks, roots, input/string extents and total image size. O/J/S and all
three retained source maps enter managed/scratch/output coexistence admission;
SDK worker admission separately includes REAL storage and all program registers.
An actual original model run remains unadmitted until a justified occurrence
upper ceiling and that complete count plan fit the root-owned profile. The
current small retained inventories do not yet prove O/J/S and cannot turn local
single-anchor examples into a whole-model capacity guarantee.

### Prior Source Join

ActualBoundary.prior_sources accepts the ordered three fresh seven-owner stage
rows and joins each existing plan.priors record to the identical earlier product
list/node owner, exact original scalar alias, rootSlot and parameter metadata.
It returns only private numeric incidence tuples
(consumerStage,consumerSourceID,earlierStage,rootSlot,parameterRow,originalAlias,
earlierGetterSourceID). These are references into retained source owners, not
native values or finite premises. Its retained offer is65536+512*priorCount;
capacity is admitted before the result/deduplication owners are allocated. The
join rejects missing/duplicate incidences and copied/unrelated earlier owners.
One charged pass over the appended adapter tail independently counts all
PRIOR_ROOT leaves and requires each to appear; candidate prior-list omission
does not reduce the authority set or the retained offer silently.
Every earlier/consumer source binding is freshly checked once at this boundary.
Successful joining alone does not reconstruct or qualify any target occurrence.
CheckMapping.check_prior_sources(stages,candidate,budget,*,managed_bytes,
occupied_bytes) independently derives the same seven-tuples from fresh bindings,
source owners, original metadata, aliases and complete appended prior leaves.
It does not import ActualBoundary or accept candidate cardinality as authority.
Its separate retained/scratch offer is65536+512*independently counted priors;
source owners/candidate remain borrowed. Its receipt does not establish finite
validity, rematerialization, actual scheduling or whole-model export.

### Occurrence Witness Storage

OriginalOccurrences.py owns only the private fixed-word occurrence witness
storage inside this component. It does not derive source anchors or schedule
instructions. After the demand census, its constructor receives directory,
budget, exact count, source_counts=(N0,N1,N2), and explicit managed/occupied
offers. It uses one unchanged FileIndex FD/window. Disk offer is96*count+128;
managed offer is163840+8192. All record initialization, reads/writes and close
follow FileIndex charging and exactly-once cleanup. This is separate from
SourceMap/checker/decoder owners and never shares authority indices with them.
Count is0<=count<NONE. The constructor positional order is
(directory,budget,count,source_counts,managed_bytes,occupied_bytes). FileIndex's
single words range is below2^32 words, so row-aligned ranges split at the largest
multiple of24 below2^32; at most25 descriptors cover the entire allowed count.
The same FD retains exact row-major96-byte layout and O(1) record lookup without
a smaller semantic occurrence cap or a FileIndex mechanism change. Descriptor
headers fit the existing8192-byte allowance. Complete scratch admission precedes
range initialization; initialization and each segment flush remain charged.

Each record has these24 U32 fields in fixed order: sourceStage, sourceID,
targetFunction, anchorKind, anchorOwner, anchorOrdinal, anchorEdge, anchorParent,
parentOccurrence, activity, entryBlock, exitBlock, primal, validity, tangentBase,
beginInstruction, primalEndInstruction, endInstruction, readFailureInstruction,
selectorInstruction, thenBlock, elseBlock, joinBlock, state. NONE is the existing
uint32 sentinel. Anchor kinds0..4 are the five original anchor kinds above.
State0 is reserved/incomplete and state1 is complete. Activity is a raw11 mask.
Parent occurrence/anchor references, when present, precede the reserved row;
sourceStage/sourceID must address source_counts and targetFunction is0..2.

The internal API is reserve(the first10 fields)->occurrenceID,
complete(id,the following13 fields), row(id)->24-word tuple, sequential iteration,
seal(), close(). reserve writes the identity before descending into children;
complete writes target facts exactly once on return. Nested spans may contain
child spans; they are demand intervals, not ownership claims over every enclosed
instruction. Guard failure/selector/split block facts remain explicit. A sealed
stream has exactly the census count and every row complete; later mutation is a
typed refusal. Source semantics and target destination/phi/control/accounting
are checked independently by the actual mapping checker, not by this storage
owner's range validation. Zero-count streams are valid. The storage implementation
does not choose a model occurrence ceiling or authorize an original run.

### Exact Occurrence Anchor and Target Encoding

The full checker call is fixed in Prior, Terminal Status and Public Root Handoff
below. Its stages argument is the
ordered three fresh seven-owner rows, claims is the corresponding qualified
source/AD node-view sequence, and required_roots is the three complete existing
ProjectionRoot sequences in ActualBoundary.required_source_roots order. The
checker independently reconstructs each manifest and prior join; these arguments
are candidate/authority incidences to compare, not new mathematical premises.
SourceAD.StageProjection._roots is a different subset/order and is never this
terminal ordinal namespace.

| Kind | anchorOwner | anchorOrdinal | anchorEdge | anchorParent |
|---|---|---|---|---|
| 0 scheduled definition | original source block | original code-list ordinal | NONE | NONE, or enclosing prior occurrence for an earlier-snapshot clone |
| 0 initial payload leaf | original stage entry block | NONE | NONE | same enclosing prior rule |
| 1 original branch | original source block | 0 | NONE | same enclosing prior rule |
| 2 terminal/root demand | original terminal in that sourceStage | index in that stage's complete required_roots sequence | NONE | NONE, or consumer PRIOR_ROOT occurrence for a reconstructed earlier getter |
| 3 phi declaration | phi source ID | NONE | NONE | same enclosing prior rule |
| 3 phi incoming payload | phi source ID | ordinal in the full original phi args before reached-arm filtering | original predecessor, or NONE for its initial arm | phi declaration occurrence |
| 4 lazy selected payload | store_if source ID | 2 for args[2],3 for args[3] | NONE | store_if occurrence |

Kind0 ordinal NONE is restricted to entry_cell,constant,uninitialized and
source_nan initial payload definitions; it is not a free placement for arithmetic
or actual reads. Phi declarations replace any code-list phi occurrence and also
cover appended head-owned cell_phi nodes. Their source site fixes the head block.
SourceNone incoming edges use the existing target preheader, while ordinal NONE
distinguishes the declaration from that incoming edge. Every reached/admitted
phi arm retains its original full-args ordinal; excluded arms cannot reappear.

The complete terminal manifest order is inventory.observations insertion order,
then zip(getterRows,plan.products) VALUE/GIVEN pairs, then reachedBlocks CONTROL
incidences. Each ordinal identifies all ProjectionRoot fields, including kind,
index,aux,terminal,cell,original and node; matching only its node is insufficient.
For a prior-validity reconstruction, a consumer prior leaf owns a child kind2
occurrence for the exact earlier GETTER_VALUE incidence. That child has earlier
sourceStage and the consumer targetFunction, and anchorParent points to the
consumer prior occurrence. Nested clone anchors retain that enclosing prior
identity; no new public root is emitted.

reserve precedes child descent. General child parentOccurrence is the immediately
demanding occurrence; newly emitted children appear in original qualified operand
order. checked reads demand predicate before payload; store_if demands selector,
then each static arm under its kind4 anchor; runtime executes only the chosen arm.
Phi incoming anchors point to the previously reserved phi declaration and cut
recursive traversal at phi values. Declaration rows may be reserved before their
later edge payloads and completed when their target head layout is fixed.
For a kind3 incoming anchor, both parentOccurrence and anchorParent equal its
phi declaration ID. This is the explicit exception to nested interval containment:
the declaration is an empty head interval while the child executes on its
original predecessor edge. Ordinary descendant children of that incoming payload
use their immediate demanding occurrence as usual.

All primal/validity fields index the existing OSDIPR1 registers section, or NONE
for a genuinely preserve-only witness. tangentBase is also a target register
index, not SourceMap's packed tangent-word offset: the occurrence allocates its
popcount(activity) REAL tangent destinations consecutively in increasing raw
column order, before allocating helper temporaries. Column c addresses
tangentBase+popcount(activity&((1<<c)-1)); zero activity uses NONE. SourceMap's
existing base/tangents vectors are mutable producer scratch and are never
mistaken for an immutable per-occurrence pool. This direct register extent needs
no additional tangent-pool wire format or hidden roots.

Different derived read anchors get separate static destinations. Within one
anchor, reusing a completed pure occurrence requires the same sourceStage,
sourceID,targetFunction,enclosing prior snapshot and current target block; its
completed definition must precede the use in that block with no intervening
source effect. Constants may share only exact(type,bits). An authenticated input
primal is globally initialized, but its emitted tangent/flag copies are separate
definitions. Across target blocks a whole input occurrence is reused only when
all its emitted flag/tangent definitions were completed in the actual function
entry block (or are global constants); same-block completed reuse remains valid.
An input first demanded in one arm is rematerialized with a fresh input target
and tangent seed in the other arm, retaining its exact original input recipe and
snapshot. The bounded emitter uses this entry/same-block proof and introduces no
general dominator analysis. Original persistent definitions
and phi values may be reused across blocks only when the original source and
mapped target CFG prove availability/dominance. The checker derives reuse from
the actual operand registers and their defining occurrences/phi edges; a global
emitted bit or SourceMap's latest register does not establish it. A second operand
using the same legal completed value need not manufacture a duplicate child row.

entryBlock/exitBlock bound the target region for the demand. beginInstruction
starts before its child demands; primalEndInstruction follows the payload and
all pre-flag child demands, and endInstruction follows its flag/tangents. Intervals
can be nested and do not claim ownership of child instructions. The checker
accounts each destination/status/control operation once through actual
definitions and child records. For emitted flags, the defining instruction of
validity locates the flag end; the fixed flag template starts at primalEnd after
any prior reconstruction. Leaves/phi transfers have no invented flag instruction.
Phi declarations have an empty instruction interval at their head and transfer
primal/validity/tangents simultaneously from the matched original edge.

selectorInstruction is the optional original condition-to-BOOL bridge ordinal,
otherwise NONE. thenBlock/elseBlock are direct target successors of the original
guard or lazy selector, not source block IDs. For checked reads then is success,
else is the checked failure path and joinBlock is NONE. For store_if they are arm
entries and joinBlock equals exitBlock; actual completed arm exits supply its
simultaneous phi edges. readFailureInstruction identifies the exact checked
failure operation when present. Non-control records use NONE for these fields.
Failure classification remains source-owned: an unsupported source read/UNINIT
guard is not relabeled as physical MODEL_STATUS. Explicit original model-status
paths retain their original flags. This encoding supplies provenance; those
semantic mappings still require their own actual-path implementation and checks.

Actual scheduled-anchor coverage includes every reached original code incidence,
with phi definitions represented by their dedicated head declarations. The exact
unused formal exception and intrinsic entry/constant leaves do not require a new
scheduled occurrence. Dependency reuse does not omit a scheduled nonleaf
occurrence; ordinary needed0 alone never removes an original numeric/control read. Fresh
inventory.sourceDemands and original read/effect classification must seed the
actual demand mask, including reads inside otherwise unused expressions.

CheckMapping.check_pure_occurrences(program,graph,claim,inputs,occurrences,budget,
*,number,source_stage,boundary,maximum_rows,managed_bytes,occupied_bytes) owns the
bounded straight-line fragment boundary only. It checks source operands, parent
order, static destinations, same-anchor pure reuse, exact templates and tangent
register extents independently. It receives no fresh seven-owner manifest and
cannot qualify whole-stage scheduling, prior reconstruction, guard/lazy/phi or
original export; those remain the full check_occurrences boundary above.
Its managed offer is FileIndex.MANAGED_BYTES+131072+256*Bsource and its separate
scratch ceiling is9*N+16*O+4*R+I+4*(Acode+3*Bsource+1)+128. The added4*N is
the explicit U32 forward-demand FIFO. Each flag node is enqueued once and each
source payload edge is visited once for closure, so propagation charges N+edges
rather than repeated full-source sweeps. The managed window is unchanged.
The caller includes
all still-live source maps, demand-stack window, occurrence stream, decoder and
other emitter owners in occupied_bytes before this independent owner is created.

For the original scalar-initialization/read-support guard, FALSE enters a block
whose first instruction is REAL LN(-1), followed by FBCAST to BOOL poison and a
BRANCH with both successors equal to that same failure block. The SDK cannot
defer this cyclic poisoned control region and reports DOMAIN with model flags0;
it never executes a fabricated physical MODEL_STATUS. readFailureInstruction is
the LN ordinal. The source predicate is evaluated before this split and payload
is demanded only in the successful continuation. Explicit original physical
RETURN/STATUS paths retain their separate MODEL_STATUS flags. A payload transport
such as aggregate_copy may hold initialized poison without reading it; that
operation alone does not trigger the read-support failure template.
check_guarded_occurrences has the same arguments/resource boundary as
check_pure_occurrences and additionally admits the bounded scalar-initialization
guard path. It requires origin.guardKind=scalar-initialization, expected BOOL1
and predicate-before-success-payload ordering. Original orderedSource/sourceSite,
scalar-state companion or observation provenance is derived by the fresh full
source checker for actual intake, not granted by a standalone fixture's origin
text. Generic ordered pointer/read-support guards without this joined authority
remain unfinished. The private emitter demand index has one fixed window and
scratch4*(N+14*maximumDepth+9*maximumBlocks)+128; all three declared extents are
admitted before initialization and all live owner windows count jointly.
The bounded guard checker currently accepts one original source block with a
return terminator. It adds one Btarget-byte visited-block vector to the pure
checker scratch formula; general original CFG/phi/status is not thereby admitted.

The bounded check_lazy_occurrences profile has the same caller arguments
and one-original-block boundary. The selector is an existing source BOOL/_Bool
with expected1. For a nonliteral selector, selectorInstruction is the opcode60
BOOL self-comparison of that exact selector register, implementing the already
qualified word-validity template. FALSE and TRUE values both produce validity
TRUE. SDK Program.c propagates operand failure before identity/arithmetic, so
UNINIT/support poison and NONSMOOTH remain that failure, never a TRUE premise.
The validity branches to a read-ready continuation or the qualified DOMAIN
failure-loop template; readFailureInstruction is that failure LN ordinal. The
cyclic failure path prevents SDK pure-region deferral from hiding an unused
actual selector read. Only the ready continuation branches on the original
selector to thenBlock/elseBlock. Thus the original selector correlation remains
unchanged, including range endpoints. Other scalar selector codecs remain outside
this profile. This BOOL read-validity use of selectorInstruction is specific to
lazy occurrences; pure/guard and original scalar-to-BOOL branch bridge semantics
retain their existing meaning. Each arm root uses kind4, owner=store_if source ID,
ordinal=2/3, anchorParent=parentOccurrence=store_if occurrence. Its descendants
inherit that arm anchor and use their immediate demander as parentOccurrence.
After each arm's completed exit, a JUMP reaches joinBlock=exitBlock. The join has
same-predecessor phi transfers for payload, demanded validity and each raw
tangent destination. Missing child activity columns use the shared REAL zero.
No SELECT eagerly demands an inactive read/guard. The parent interval covers
selector/read-support prefix and both static arm regions, primalEnd=end after the join phi setup;
phi transfers themselves introduce no instruction span.

If and only if the original selector record is a BOOL/_Bool constant with exact
args['0']or['1'], only its source-selected arm is emitted. This is literal source
execution, not a premise from Given values, a numeric observation or producer
classification. The chosen arm retains kind4 identity; parent payload/validity/
tangents use typed copies, and parent thenBlock/elseBlock/joinBlock remain NONE.
Its own primalEnd follows the payload copy and end follows flag/tangent copies.
Dynamic selectors and equal-arm expressions do not by themselves authorize this
literal rule. All source records/provenance remain present even for omitted arms.

### Original Phi Head and Predecessor Mechanism

The next occurrence boundary preserves the qualified original reached CFG and
every admitted original predecessor, not a natural-loop-only source language.
The retained original inventory requires786436 cell_phi and5548 phi definitions;
r4 demanded stage phi counts are21433/33429/42450. Existing retained counts do not
classify header degree, backedges or irreducibility, so no small example proves
all original shapes. The first loop is a behavioral witness of the same head/
edge mechanism, not a new whole-model profile or a reduced completion criterion.

configure_source_occurrences reserves one target entry block per source block
plus an initial preheader only when source entry phis have None predecessors.
Its candidate control view provides sourceBlocks, finalSourceBlocks, edgeBlocks,
finalEdgeBlocks(two edge slots per original block: jump/then0,else1), and
preheader. edgeBlocks is the incoming demand region entry; finalEdgeBlocks is
its actual exit after all ordered incoming payload demands. Both are NONE iff
that source edge needs no dedicated target region. The first map is a range and
the other arrays are independent private FileIndex words, adding20*Bsource+128
scratch and no size-dependent RAM. These fields are comparison
targets; the checker verifies every original successor and all intervening target
guard/lazy/edge blocks, including source blocks with no numeric occurrence.

Each demanded phi/cell_phi is reserved once in ascending original source ID
before ordinary demands. Its primal/required validity/raw tangent destinations
are allocated then, preserving raw11 activity and contiguous tangent extent.
At its original head entry all declaration rows are completed with the same
empty instruction interval, and source code-list phi entries only reference that
declaration. An occurrence reading a phi cuts recursion at this simultaneous
state. No arithmetic payload is hoisted into the declaration or initial entry.

For an original outgoing edge with admitted phi payloads, a dedicated edge block
executes those demands in target phi source-ID/full-args order, then jumps to the
mapped source head. Its payload occurrences use the existing kind3 anchor and
declaration parent. Source scheduled definitions completed in that exact edge's
original predecessor final target block may be reused there; this is direct
single-edge dominance, not block-order or source-ID dominance. The independent
checker derives that final block from original CFG/source occurrences. Phi state
and constants remain reusable; unsupported non-dominating persistent values are
not recomputed from changed loop state. Other incoming pure payload fragments
are emitted only on their actual edge.

After edge demands are fixed, the head's phi table has exactly one value per
admitted predecessor for primal, required validity and each active tangent.
Absent child activity uses exact REAL+0. All transfers use the completed actual
edge exit from finalEdgeBlocks and occur simultaneously. A guarded/lazy incoming
demand may leave a different block from its entry; its actual ordered occurrence
exit chain, not candidate exit metadata alone, must reach that final exit and
JUMP to the head. The same actual exit is used by all phi payload/flag/tangent
channels on that original predecessor. The source phi mask is never narrowed from
one witnessed iteration. A None predecessor uses the explicit initial preheader
and its existing admitted initial-payload constraints; multiple backedges retain
their full original ordinals. The checker entry check_phi_occurrences takes the
existing program/graph/claim/inputs/occurrences/budget arguments plus the candidate
control view; its precise signature is check_phi_occurrences(program,graph,claim,
inputs,occurrences,control,budget,*,number,source_stage,boundary,maximum_rows,
maximum_control_pairs,managed_bytes,occupied_bytes). maximum_control_pairs is a
required explicit frontier reservation, never inferred from maximum_rows. The
checker constructs its own same-source availability fact, checks source identity
at borrow/publication and closes it on every exit; the retained bytes coexist
with its separate FileIndex window. Whole-stage fresh bindings, priors and status
remain separate. A local graph supplies all its reached blocks; actual admission
must join the complete retained original CFG and admitted phi selection rather
than treating unreachable source arms as fresh requirements.
Every nonliteral original branch gets the same typed actual-read obligation as
the lazy selector before following the unchanged original successors. Initial
BOOL flags are transferred on the same original edge, not inferred from payload
numeric validity.

The current BOOL branch read is an explicit kind1 root occurrence reserved before
any not-yet-available predicate demand. It references that predicate's completed
primal and contiguous tangent extent without claiming to redefine them. Its
primalEnd is immediately after predicate demand; selectorInstruction is the
following BOOL self-comparison read check, readFailureInstruction the qualified
failure LN, and end follows this read-support prefix. exitBlock is the ready
block whose branch uses the exact predicate and original mapped successors.
thenBlock/elseBlock identify those successors; joinBlock is NONE. This read-witness
row is distinct from a kind0 arithmetic definition, and the checker must account
the latter once rather than require two definitions of the same target. Non-BOOL
branch conversion remains an explicit unfinished path. None-predecessor intake
also explicitly refuses: applicable original-model demand and its qualified
sparse-AD join have not been established. Existing local explicit-preheader
examples are not converted into invented source inputs to certify this path.

The private CFG index census is Bsource/number-of-needed-phis P/number-of-original
incoming-arms Ephi. It adds11*Bsource+2*P+2*Ephi+3 U32 words for source final/edge maps,
head and predecessor CSR, per-phi arm offsets and immutable occurrence results.
Head indexing uses three N passes (initial-edge census, declarations, head fill),
B prefix/fill and P insertion; predecessor CSR
uses two Ephi passes and bounded two-successor source-edge lookup. Each emitted
incoming arm is reached from its exact source-edge interval, without scanning
all arms once per predecessor. A flat arm index finds its phi through charged
binary search of monotone phi offsets(O(log(P+1))) rather than any source-ID
topological assumption. Initial small examples do not supply actual original
B/P/Ephi/count admission.
The independent phi checker adds
9*N+4*(4*Btarget+3*Bsource+3*Pupper+3*EphiUpper+3) scratch bytes above the existing
guard/lazy offer. Its own predecessor CSR stores offsets plus phi-declaration/
full-ordinal edge records, so each incoming source arm is visited directly with
the original source outdegree at most2. Managed window size is unchanged and any
separate source-availability fact is admitted in occupied_bytes.
The additional8*N in that9*N is the independently derived U32 definition-block/
code-ordinal pair; the remaining N is its source-need bitmap.

The retained partial source census confirms real phi arities through2294 and
millions of incoming payloads whose source IDs exceed the phi ID. It was stopped
by a work refusal before complete phi/end authority, so neither partial None0 nor
duplicate0 is a full-source theorem. The exporter must preserve arbitrary admitted
arity and bound the predecessor index/visits; no two-arm/source-ID-topology rule
may replace the qualified original incidence.

### Checked Original Source Availability

SourceAvailability.py owns the retained source-bound interval fact, not target
mapping decisions or a new dominance algorithm. Constructor
SourceAvailability(graph,budget,*,maximum_blocks,maximum_pairs,managed_bytes,
occupied_bytes) borrows the exact original stage graph, blocks owner and entry.
It counts B/E from source terminators, validates IDs/terminator geometry and
admits all workspace before allocating predecessors/control tables. The existing
SourceCellDominance.source_dominance and dominator_intervals produce candidate
parents/intervals; the existing independent CellControlChecker reconstructs
parents and intervals from the same original successors. Reachable parent
inventories and every parent must agree. Producer frontier storage is released
before independent reconstruction. The retained public intervals are the checked
control owner's facts, rather than an unchecked copied parent assertion.

Original root returns use the canonical bare ['return'] form: SourceInlining
emits write_return first, SourceCellSSA records its value in original.roots, and
the independently checked source terminator remains bare. Availability accepts
that form alongside existing ['return',None] synthetic setup cuts and explicit
['return',sourceID] records. Only a present payload is validated and hashed;
absence never invents a source value. Unreachable remains exactly one element.
The digest already frames terminator kind and original length, so bare and
explicit None stay distinct. Existing two-element digest bytes, successor order,
block/edge accounting and resource ceilings remain unchanged. Invalid arity and
present payloads still refuse before control workspace allocation.

Focused terminal checks cover mixed bare/None/value returns with the independent
path oracle, legacy digest equality, exact-geometry mutation rejection and
capacity/cancel/close. One genuine fixture introduces canonical bare returns at
the original source entry before source production/checking; its added setup
cuts retain explicit None. Actual count/emission and independent mapping then
require the unchanged900686c6 program bytes. No original graph is reconstructed.

The API exposes source, blocks, entry, count, bytes, peak_bytes, control_digest,
dominates(definition_block,use_block)->BOOL, preorder(block)->Int-or-None,
check_source(graph), metrics, close(). preorder is a charged O(1) owner-checked
scalar query, validates the source block ID and live owner, returns the checked
tree preorder start for a reachable block and None for an unreachable block.
No raw intervals view escapes the owner. Source block order is not assumed to
be dominance order. Caller head-first sorting/materialization is separately
charged and admitted(128*Bsource bytes for key/block headers in the current
emitter), and scalar keys do not confer an independent source authority.
Query is charged O(1) interval containment, validates block IDs and refuses after
close. Unreachable blocks return FALSE. check_source requires exact same graph/
blocks/entry and recomputes the charged bounded original-control digest; the
calling mapping/checking phase invokes it at borrow/publication boundaries.
The caller maintains immutable borrowing between those boundaries. Source node
definition and original code ordinal correspondence remain mapper obligations;
the availability owner does not infer a source definition from a site number.

Retained managed offer is65536+512*B. With
controlBase=1024+2048*B+64*E (the existing sparse-control reservation), peak offer
is retained+64*B+8*E+2*controlBase+256*maximum_pairs. The two control workspaces
cover candidate/reconstruction overlap conservatively, including frontiers and
interval conversion; retained bytes are counted in the peak. All arithmetic is
checked, maximum_pairs is an explicit caller offer bounded by available managed
space, and no resource cap is raised or inferred from a small example. The
existing algorithms charge every traversal, iteration and frontier insertion to
the same Budget and enforce maximum_blocks/pairs. Their actual measured work/
frontier counts are recorded; no linear-time claim is made for the existing
fixed-point algorithms. No disk/mmap is hidden as free capacity.

Constructor failure/cancel clears temporary references and source borrows before
propagating the typed error. close releases parents/intervals/source references
exactly once and retains only small metrics; no work is refunded. A downstream
checker can independently construct its own source-bound fact with this contract
or the existing control checker, but cannot treat the producer fact or target
control view as proof. Actual source admission still requires fresh seven-owner
binding and exact original/reached CFG comparison; this fact alone grants neither
target phi availability nor arbitrary earlier-stage rematerialization.

StageLowering.attach_source_availability borrows this live fact and checks its
blocks owner/entry against the exact source graph before head/edge emission.
Phi reuse requires its checked head to dominate the current original source
block (or the original predecessor for an edge demand). A cached original
scheduled scalar can cross target blocks only when its kind0 top-level anchor
matches that original block's exact code ordinal/source ID and the checked
definition block dominates the use block; same-source-block reuse additionally
requires an earlier original code ordinal. SourceNone/derived occurrences never
acquire this original-definition permission. The independent checker derives
these original correspondences itself and verifies the mapped target control
preserves them. Unsupported implicit original persistent definitions remain a
concrete mapping gap, rather than receiving permission from a site tag or ID order.

## Prior, Terminal Status and Public Root Handoff

The full checker signature is check_occurrences(program,stages,claims,
required_roots,occurrences,controls,public_roots,budget,*,maximum_rows,
maximum_control_pairs,descriptor_contract,managed_bytes,occupied_bytes). stages/claims/required_roots
retain their previously fixed three-stage authority. controls and public_roots
are candidate comparison views, not replacement source facts. All retained view
storage and any source-availability owners count in occupied_bytes.

Each controls entry is(sourceStage,targetFunction,anchorParent,view), where view
contains the existing sourceBlocks/finalSourceBlocks/edgeBlocks/finalEdgeBlocks/
preheader arrays. Exactly three primary entries have sourceStage=targetFunction
and anchorParent=NONE. A prior clone uses the exact earlier sourceStage, consumer
targetFunction and consuming PRIOR_ROOT occurrence ID as anchorParent; its view
maps that earlier checked CFG into the consumer function. The checker derives
every clone from the existing checked seven-tuple and matches original anchors,
actual read guards, original predecessor edges and cloned terminal cut. No
arbitrary extra control region or stage-mismatched input is accepted.

Each public_roots incidence is(targetFunction,kind,index,aux,sdkRootOrdinal,
sourceStage,requiredRootOrdinal,occurrenceID). kind is the existing SDK integer
root kind(1 F,2 Q,3 true G,4 true C,5 PARAMETER,6 COLLAPSE), never a source
role string. The source role remains in its exact required-root manifest.
For kind11, the source origin index is the earlier proof rootSlot; target
input.index is the serialized PARAMETER sdkRootOrdinal resolved through this
complete view and exact prior-seven parameter/scope incidence. They are not
interchangeable even when a fixture assigns the same number. Multiple original terminal
incidences may feed one SDK root only through the exact target epilogue phi
predecessors. F/Q roots use their corresponding original F/Q incidence; true
G/C use that same F/Q occurrence's mechanical raw tangent column or checked
literal REAL+0, never the separately retained original analytic G/C. PARAMETER
uses exact GETTER_VALUE scope/parameter/rootSlot identity; COLLAPSE uses its
complete original setup/evaluation cut incidence. GETTER_GIVEN and original
analytic G/C/status remain complete source/control obligations even when they
have no separate SDK public-root kind. Every SDK root and required original
incidence must be accounted; the mapping cannot silently omit one or invent a
hidden BOOL/parameter root to transport validity.

### Exact Earlier Getter Readiness

A prior reconstruction carries its existing seven-tuple plus a readiness tuple
(earlierStage,rootSlot,parameterRow,getterClause,successorOrdinal,boundaryBlock,
failureCondition,originalSuccessTarget,stageSuccessTarget,readyCell,readyValue).
The source owner derives it from the earlier proof.getterRoots[rootSlot].value,
following only original same-type Assignment/NoOp getter-clause casts to the
source_cell clause and its unique proof.successors row(stage,getterNode). A
literal/non-alias/guarded getter does not acquire this direct-prior permission.
The original product/node owners and alias are the already checked prior tuple;
the source checker still owns their semantic correctness.
ActualBoundary.prior_readiness(stages,budget,*,managed_bytes,occupied_bytes)
returns these eleven-tuples in checked prior-seven order. This is an internal
source join, not another candidate wire argument or finite premise. The full
checker independently derives the same facts and composes them with prior child
and cloned control/public-root correspondence. The join reserves65536+1024*P
bytes in addition to the retained65536+512*P prior-seven manifest before building
results. It admits the combined source borrows/manifests first and charges every
getter cast, successor and boundary-value lookup to the same Budget.

boundaryBlock/failureCondition/originalSuccessTarget/readyCell come from that
exact successor row's boundaryBlock and guard. readyValue is the matching
stage.boundaryValues value at(boundaryBlock,readyCell). The same row's cell value
must be the earlier originalAlias, with the checked typed-Given bridge retained
in ordinary getter handling. Direct prior permission is narrower: if that bridge
breaks its existing exact same-type alias, it refuses; no new bridge is peeled.
successorOrdinal binds the existing complete source row including boundaryFrame,
whose original caller correctness remains owned by the fresh source checker.
stageSuccessTarget is the current earlier stage graph's actual
success successor. It is either originalSuccessTarget or the rematerialization
success cut block with empty code/return, as checked by the existing source
rematerialization owner. The original failure successor/condition and successful
memory/initialized-state binding are preserved; synthetic getter terminal
len(adapter.source_blocks) alone proves none of these facts.

The clone child is kind2 for the exact earlier GETTER_VALUE required-manifest
ordinal, sourceStage=earlierStage,targetFunction=consumer and anchorParent=
parentOccurrence=the consumer PRIOR_ROOT occurrence. Its source readiness tuple
and cloned CFG view must agree with the earlier function's actual public root
publication path. The fixed SDK pipeline calls the three functions in order and
returns on any function failure, so consumer reachability may use checked earlier
success, but not infer numerical finiteness from it. Failure/status handling must
be connected before this success premise is accepted. Public parameter root
registration still permits deferred invalidity and never adds a forced read.

### Snapshot and Status Responsibilities

Reconstruction uses original source operands/guards/phi state and original input
recipes from the same earlier source binding. Actual raw parameter kinds1/15
retain their exact scoped row, own-given/default0 flags and auxNONE/0. Temperature
and proved REAL simulation13/14 retain the same immutable setup/name facts.
An earlier kind11 follows its own checked prior tuple recursively to a strictly
earlier stage. An arbitrary inherited-Given kind2, native cache, current mutable
state or unrelated consumer raw value is not substituted. Other source input
kinds require their original snapshot theorem; lack of one is an explicit actual
mapping gap, not a TRUE flag. Earlier effects are not replayed to reconstruct a
pure getter dependency. All repeated source arithmetic/control/flag work is
included in the occurrence census and exact template/resource admission.

Original RETURN/STATUS roots are actual terminal-read obligations identified by
their complete requiredRootOrdinal. Their target read uses the existing typed
word self-comparison/read-support failure prefix: UNINIT/support poison reports
DOMAIN with model flags0 and never becomes a FALSE source predicate. The
provider's source-proved status vocabulary0/FATAL2 dispatches0 to continuation
and2 to MODEL_STATUS2 on that original terminal path. The mapper/checker must
derive the vocabulary from the exact source constant/typed-transfer/phi/selected
closure, preserving read guards, rather than asserting it from the role name or
from numeric worker values. An unproved status or other physical flag remains
unsupported until its exact original dispatch is represented; it is not rounded
to2 or silently accepted. The terminal dispatch has local source-shaped SDK evidence; readiness reconstruction
and the complete public-root join remain actual integration obligations.

The complete source observation producer and its independent checker derive
RETURN/STATUS values from original.roots at every admitted original terminal.
Setup stages0/1 have a separate rematerialized graph.roots namespace containing
synthetic parameter/boundary getter roots; it need not contain those original
terminal keys. Both exporter and independent required-root builder authenticate
the inventory source ID against original.roots, without imposing setup-map ID
equality. Stage2 additionally retains equality with graph.roots because its
preserveOriginalRoots contract borrows the complete original root map. The
existing stage2 F/Q bridge checks, all-terminal RETURN/STATUS coverage, source
namespace, root ordering, getter/collapse cardinalities and fresh seven-owner
authority remain unchanged. A saved receipt cannot discharge these obligations.

The focused regression constructs setup parameter/boundary-only maps before the
genuine complete scalarizer/checker, retaining original terminal declarations
and the full evaluation map. It reproduces both old builder refusals, then checks
complete ordered manifest agreement and independent original-root, evaluation
map and missing-status corruption refusals, plus capacity/cancellation. The
unchanged count/emission mapping uses the previously qualified900686c6 evidence.

### Terminal Status Codec

The status source proof is one enqueue-once dependency pass seeded by all original
RETURN/STATUS manifest observations, not a separate N scan per terminal. Only
defined exact word constants0/2, same-value int/unsigned-int moves/transfers and
casts(NoOp,Assignment,LValueToRValue,IntegralCast with both original types words),
checked-transfer payloads, source-selected arms and admitted phi values are
accepted. UNINIT has no defined word but retains its explicit poison/read support.
Arbitrary arithmetic, effects or BOOL1 do not acquire0/2 from the status role.
The current conditional-defined vocabulary is a compilation prerequisite;
unproved original constructs remain actual required mapping gaps.

The independent proof owner uses FileIndex visitedU8[N]+FIFO U32[N],5*N+128
scratch and65536+FileIndex.MANAGED_BYTES managed, separately admitted with live
source/target owners. Every node is enqueued once, each selected/admitted source
edge visited once and all I/O/work charged. The producer may share its existing
private FileIndex window with the same5*N initialized ranges, but declares that
extent before construction; the checker does not trust that candidate mask.

For each original terminal status root in manifest order, a kind2 root-read
occurrence is reserved before an unavailable word demand. It borrows the exact
typed source word/destinations, rather than redefines the source. entryBlock is
before that demand, primalEnd immediately after it. selectorInstruction is
opcode57 equality(word,word), followed by BRANCH(validity,readReady,readFailure).
readFailureInstruction is the qualified LN/FBCAST/nondeferrable self-branch,
preserving UNINIT/support DOMAIN with flags0. readReady then emits IEQ(word,0)
and branches to thenBlock(the status0 continuation) or elseBlock(a block containing
exactly MODEL_STATUS2 and a return terminator). Because the independently proved
defined vocabulary is exactly a subset of0/2, that nonzero path is the original2;
no BOOL-truth cast or arbitrary nonzero value is accepted as FATAL. A second
IEQ2/unknown-word fallback is unnecessary under this source prerequisite.

exitBlock equals thenBlock, joinBlock is NONE and end follows the read-support/
dispatch instructions. The candidate's physical status instruction is derived
from the exact else block, not substituted for readFailureInstruction. This
adds at most5I/4valueR plus one shared I32zero constant and4target blocks per
status incidence. Source RETURN/STATUS which occur on the same original terminal
remain ordered by the original complete manifest. The finalSourceBlocks entry
is the final successful continuation; a MODEL_STATUS path terminates evaluation
immediately and never exposes a synthetic success or invalid public result.


### Consumer-Owned Prior Clone Blocks

Earlier snapshot reconstruction reuses StageLowering's source CFG/occurrence
mechanism. It does not introduce a second target representation. The consumer
retains the only target block table, block allocator and instruction stream. An
earlier-source lowerer borrows that block pool while owning a separate original
source map/cache/stack/control index and same-owner SourceAvailability fact.
Its targetFunction is the consumer function, sourceStage is the checked earlier
stage and every clone anchor retains the enclosing consumer prior occurrence.
The earlier graph, claim, input recipes, required GETTER_VALUE ordinal and exact
readiness eleven-tuple remain bound to their existing fresh source owners.

A prior validity demand closes the current consumer block with a jump to the
clone's mapped original entry. The clone follows the original reached control
and readiness success cut. At that cut it demands the exact earlier getter
source value and its source-real validity, copies only that BOOL flag into the
consumer prior validity destination, then jumps to a fresh consumer continuation.
The prior primal remains the existing kind11 input; registration/copy does not
force its numerical read. Getter reconstruction preserves its original guards
and input snapshot; it does not execute original stateful effects. Only source
recipes with the existing identical-invocation snapshot theorem are admitted.
An earlier kind11 recursively uses its strictly earlier checked prior binding.
Every other clone exit remains an explicit failure until its correspondence to
the already executed earlier source success/status path is checked; an arbitrary
return cannot publish reconstructed validity.

prepare_occurrences may borrow an existing consumer block owner. The borrower
has no separate block range or function entry and cannot publish a function.
All allocations and block completion use the consumer's admitted remaining
extent, and instructions retain consumer function ownership. The borrow lasts
through clone emission only. The caller retains the consumer owner, its original
source owners and every earlier clone source owner until independent checking
and publication complete; closing a clone releases only its private indexes.
The independent checker reconstructs clone entry/exit/continuation from original
readiness and actual target control; it does not trust the producer's pool or
latest source cache. Clone control views and earlier GETTER_VALUE occurrences
use the existing controls/public-root incidence contracts.

Before any clone allocation, the exact census includes all cloned source cache,
map, stack, source control and availability owners, their overlapping lifetimes,
all repeated earlier source demands, their targets and original predecessor
edges. The shared block table is counted once. The same Budget charges every
clone traversal, instruction and private index I/O. There is no execution or
count upper admission inferred from the number of prior leaves alone.


The consumer PRIOR_ROOT occurrence has entryBlock equal to its original consumer
prefix and exitBlock equal to the fresh consumer continuation. Its primal is the
unchanged kind11 input destination. Its exact earlier GETTER_VALUE child completes
at the original readiness cut; primalEnd is that child's end, immediately before
one BOOL COPY into the consumer prior flag destination. end is immediately after
that COPY. The cut block jumps to the consumer continuation without another
instruction. The clone emits other original blocks and original predecessor
transfers before the returning readiness cut, so unrelated static regions do not
appear between the getter child's completed end and the parent flag COPY.

Clone scheduled top-level kind0 and original branch kind1 rows have both
anchorParent and parentOccurrence equal to the enclosing consumer prior ID.
Clone phi declarations likewise retain that prior in both fields. Incoming phi
roots retain their existing declaration in both fields, and ordinary operands
retain their immediate demanding parent; following those parents reaches the
same enclosing prior. The earlier GETTER_VALUE root has both fields equal to the
prior. Kind4 arm anchors still name their actual store_if parent. No row uses a
current/latest source-stage value to establish its enclosing prior identity.


<a id="sparse-r4-claim-view-consumer-contract"></a>

### Sparse R22 Claim View Consumer Contract

The provider-specific SparseClaimView owns a bounded index and borrows the fresh
DemandProjection, its seven source owners, adapter namespace and the fixed v3
stream. It does not change the qualified SourceAD writer/checker algorithms.
Its caller first obtains the original fresh complete source checker binding,
constructs/checks the original DemandProjection and independently checks the
fixed R22 stream against that exact live view with SparseStageChecker.check_sparse.
The new consumer view then validates the same source/view binding and checked
stream identity. A retained JSON receipt by itself grants no source authority.
The unsigned source replaces the historical R4 binding. R22 outcome-metadata-r1.json
(SHA256 8163dddb2de6642308aa2c85c78703a5abf51267dd9d9899031f90d8fdcc1636)
selects stage-N-candidate.jsonl in program-export/original-ad-r22/attempt-r1/export-output.
Fresh reconstruction
matches their primalProjectionSHA256/conditionalZeroSHA256, raw/root incidences,
original control and checked selection/reached/demands digests. Any mismatch
refuses before a target program can be published.

Consumer surface: entry equals the borrowed stage graph entry; coordinates are
RawCoordinate values derived from the exact raw source/lowered-cell bindings;
projected(sourceID) reports membership in that checked AD projection. nodes has
len equal to len(adapter.nodes), integer source-ID indexing and explicit ascending
iteration over projected records. nodes[sourceID] returns an ephemeral existing
StageNode only for projected IDs, with exact original source tuple, sparse raw11
activity and existing Primitive Rule(s)/None in local_rule. Indexing a source ID
outside the projection refuses; it never fabricates a mathematical zero record.
Iteration and indexing retain/check the live owner and share the same Budget.
The current lowerer uses source, activity and local_rule.expression; the tangents
field carries only the existing compatibility shape, not a dense N-by11 matrix.

The source graph passed to lowering borrows adapter.nodes together with the
same original stage CFG/entry/roots. That is distinct from stage.graph.nodes,
which retains its original namespace prefix. All adapter source provenance is
retained. Additional analytic G/C, collapse, RETURN/STATUS and getter obligations
remain primal/control obligations; absence from the AD projection cannot prove
zero dependence. The consumer allocates tangents only within the independently
checked F/Q/raw projection scope. True G/C still derive from those exact F/Q
raw11 tangents. No second derivatives of separately retained analytic G/C roots
are introduced or claimed. The independent target checker derives projection
membership from the same fresh source authority, rather than trusts a producer
mask or treats an unallocated source record as inactive.

The index uses the existing FileIndex mechanism with two U32 words per original
adapter source ID: bounded stream-row offset (NONE for a compressed record) and
projection membership plus raw11 activity. Projected compressed rows have the
checked conditional-zero reconstruction, distinct from unprojected records.
The exact8*N index extent, fixed cache/row-decode window and source borrow
lifetimes are admitted before allocation and retained through target checking.
No all-node Python dictionary, full stream read or dense StageRule is created.
Rows/rules are reconstructed on demand with the existing source recipe and
PrimitiveAD/PrimitiveChecker contracts after source identity has matched; all
reading, hashing, reconstruction, rereading and file-index I/O is charged.
The owner checks stable stream identity and source binding before publication,
closes its own index/read handles on success/failure/cancellation and invalidates
iterators/indexing after close. It never closes borrowed source owners. Exact
managed/row capacities are caller supplied within the existing2GiB envelope;
all scratch/output lifetimes are included in the actual combined admission.


The constructor is SparseClaimView(projection,path,checked,budget,*,directory,
maximum_bytes,row_bytes,managed_bytes,occupied_bytes), where checked is the
fresh in-process return of SparseStageChecker.check_sparse for this exact path
and projection, not a decoded saved receipt. The caller pins its sha256/bytes
and primal/conditional-zero fields to the R22 expectation before construction.
The owner exposes bytes(managed offer), storage_offer, index_io and close in
addition to entry/coordinates/projected/nodes. The source tuple uses the same
bounded recursive freeze as existing StageAD/target-checker records; local rules
use existing Rule/Obligation values and the compatibility tangents tuple is empty
because lowering does not consume dense tangent expressions. Iteration yields
projected StageNode values in original-ID order; clients needing full namespace
walk range(len(nodes)) and query projected before indexing. Consumer code must
not enumerate that projected iterator as though its enumerate index were the
original source ID.


SparseClaimView also exposes qualified_children(sourceID) and phi_arms(sourceID)
as live bounded generators over the existing checked source selection. The
former delegates StageProjection.qualified_operands for the exact original ID,
node and live view; it is available for required primal/control IDs outside the
AD projection too. The latter yields(fullArgsOrdinal,predecessor,payload) for
existing admitted_phi arms, preserving their original full-argument namespace.
It cannot renumber two selected arms or infer an arm from emitted target rows.
The consumer SourceMap accepts indexed children(at,node) for this path instead
of recovering an original ID from node identity or copying the source selection
algorithm. Existing local fixtures retain their unindexed callback contract.
These queries retain the same fresh view/source binding and charge traversal
and generator lifetime/cancellation to the same Budget. They do not create a new
source selector or grant numerical activity to nonprojected source records.


StageLowering's internal additional_occupied_bytes constructor keyword declares
coexisting target/source owners beyond Tables.limits.occupied_bytes. It defaults
to zero only for the existing single-source fixtures. Every constructor source
map admission and occurrence-index admission adds it. A clone borrow requires
at least the consumer lowerer's offer, source-map window and private occurrence
window to be included; the actual caller additionally includes all retained
source availability, claim indexes, occurrence stores, public-root/control views
and other live clones. prepare_occurrences(...,block_owner=consumer) uses the
consumer's exact maximum_blocks and omits its own9*Btarget words; closing the
clone never closes the borrowed block view. A clone cannot publish a function or
allocate after its consumer owner closes. These are compilation resource/owner
contracts and do not grant snapshot/prior numerical authority.


SparseClaimView.activity(sourceID) is a checked scalar query of the existing
raw11 mask; it refuses outside the AD projection and performs no source freeze,
JSON decode or rule reconstruction. SourceMap's two mask passes use range(N),
projected and activity. Full StageNode reconstruction is needed only when an
actual active derivative template/check consumes its local Rule. In an occurrence
for a nonprojected required primal/control record, rawActivity=0 and tangentBase=
NONE mean no AD allocation in this scope, not a zero-dependence theorem. Original
source/primal/control provenance and actual-read obligations still apply. Dense
local StageRule fixtures continue to treat every source ID as projected.

For the sparse consumer index, occupied_bytes is the full currently live source
and projection offer, at least projection.limits.occupied_bytes plus
projection.managed_bytes. It must fit the projection's existing managed ceiling;
these held offers are not charged or allocated twice. The admitted managed upper
is FileIndex.MANAGED_BYTES+131072+512*row_bytes for the fixed64-bit CPython decode,
source-freeze/rule overlap categories, with bounded source preflight before any
copy (source depth6 and bounded text/structural units; rule depth16/128nodes and
at most4 obligations). This is an admitted upper, not an RSS measurement. The
constructor validates stable path/view/digests; check_sparse's ordinary return
dictionary carries no intrinsic authority token. Its fresh in-process invocation
remains an auditable ActualBoundary caller prerequisite, never a saved-receipt
bypass. Child/phi queries borrow original source arguments without retaining
query decode/freeze buffers across yields. Consumers finish scalar child queries
before descent; their separately admitted explicit stack owns retained operand
IDs. Any retained StageNode/Rule copies belong to the caller's bounded live-query
contract rather than an unaccounted suspended generator cache.

#### Optional Sparse Claim Capacity Separation

SparseClaimView accepts optional row_limits with exactly decoded_bytes,
source_units, phi_args, children and phi_cursors. All are exact nonnegative host
integers; decoded_bytes L and source_units U are positive and at most row_bytes E.
The products96P,32C and256K must fit E before any query allocation. None retains
the existing512E offer and operation bounds. E remains the reconstruction and
encoding ceiling; source_digest retains its independent1048576-byte ceiling.
Neither source predicates nor the fixed stream, projection or numerical rules
change. Selecting tighter operational limits may only produce a typed capacity
refusal before the corresponding allocation.

The optional admitted envelope is the sum of these independent categories:

| Category | Bytes | Owner/lifetime |
|---|---:|---|
| Fixed index and metadata | 294912 | Claim lifetime |
| Decoded row/expected comparison | 512L | Two decoded trees; scan drops consumed rows/header before the next read |
| Encoding | 131072+8*max(E,1048576) | Qualified SourceAD codec envelope, including retained identity/zero bytes across the next encoding |
| Source/rule internal row | F=256U+65536 | One frozen source plus two bounded128-node primitive rules |
| Phi and children | 96P+32C | Admitted arms overlap the selected-child list until generator close |
| Cursor registry | 512+256K | Cursor headers and dictionary resize overlap |
| Caller payload reservation | 2F | Existing actual consumers' bounded retained StageNode/source/Rule copies |

The total bytes property includes scratch_bytes and caller_bytes=2F once, so
existing aggregate caller admission cannot omit the returned-payload allowance.
The caller reservation does not authorize arbitrary accumulation. Producer
prepare holds at most the previous row across its next fetch. Occurrence
register preparation consumes its row immediately; lower_node holds one through
the column loop without recursive row queries. The occurrence checker compares
one lhs source with one independently frozen rhs and retains at most the previous
Rule set across a new query. Its explicit occurrence/operand stacks contain IDs,
not suspended StageNodes. Existing consumers outside this bounded contract keep
the legacy None profile or separately admit additional retained payloads.

The encoding allowance reuses the unchanged writer/checker lifecycle contract.
Reconstruction can retain previous identity and zero-record byte strings while
the next bounded_json builds its ASCII string and bytes. Source control hashing
can additionally retain one preceding encoded block. Each is at most
T=max(E,1048576); the same qualified8T encoder/chunk/resize envelope covers these
overlaps, rather than charging only the visible emitted raw line. Compressed
zero rows and guard identities remain checked against E. Expected raw/root JSON
is encoded against E, checked against L before decoding, and compared identically.

Raw reads enforce L before json.loads. Source freeze preflight enforces U before
copying. Phi queries check both current and same-namespace original phi arities
against P before admitted_phi; selected children enforce C before append, and
cursor insertion enforces K before allocation. Existing cancellation, fresh
seven-owner binding, digest/stability checks and exactly-once FD cleanup remain.
Focused verification covers the allocation boundaries and actual caller
lifetimes, then one genuine count/emit/independent check at a cap below the old
three220224-row claims, requiring unchanged900686c6 program bytes. This proves
the finite owner contract, not whole-original export capacity.


### Fresh Reached CFG Allocation

StageLowering's reached_blocks keyword borrows the exact sorted unique reached
block sequence from the fresh source inventory; local dense fixtures default to
all source blocks. Only these original scheduled anchors, branch/status reads
and effects seed numeric/control demand. Original terminal roots are seeded only
at an admitted terminal. The complete source namespace remains unchanged.
configure_source_occurrences maps sourceBlocks through an owned U32[Bsource]
index, with NONE exactly for unadmitted source blocks. The mapped original entry
must be admitted. This adds4*Bsource scratch to the previous range-based source
control mapping: private source_words=12*Bsource+2*P+2*Efull+3. Each admitted
source block receives one unique target block from the consumer owner; original
IDs and qualified original predecessor/full-argument ordinals are never renumbered.

A source branch retains its original actual-read support prefix. If both
successors are admitted, its ready block retains the original predicate branch.
If exactly one is admitted under the fresh source selection, the ready block
jumps only to that original successor; the source predicate is still actually
read. No emitted value or target reachability establishes this selection.
Source phi index geometry retains full original argument offsets; only existing
admitted predecessor arms produce target incoming edges. Missing/excluded
source IDs remain provenance witnesses and receive no fabricated numeric value.
The full checker compares the source admitted set/selection and original
condition/edges before accepting this candidate control specialization.


ActualBoundary.input_recipes(row,tables,budget,*,prior_roots,managed_bytes,
occupied_bytes) derives source-entry-to-SDK tuples from the freshly bound adapter
origin recipes. prior_roots maps the original consumer source ID to the earlier
serialized PARAMETER root ordinal already resolved through complete public-root
incidences. Original prior rootSlot is never emitted as a target root ordinal.
The helper supports exactly the existing source-checker SDK recipes1/10/15,
original context temperature3, proved tnom13/14 and per-port connected7 scalar
aliases. It validates original stage/type/parameter/index/aux identities and
allocates bounded UTF8 names through Tables. An original entry lacking such an
authenticated recipe has no numeric input mapping; it remains a provenance-only
source record unless independently demanded, where lowering explicitly refuses.
The helper admits65536+512*authenticatedEntryCount retained mapping bytes before
construction, coexisting with the live source/view/target owners. All source
namespace scans, name copies, metadata lookups and prior-namespace translation
are charged; it does not grant additional snapshot or earlier-success premises.


A prior clone retains the complete original required-root manifest for stable
ordinals while its active_root_ordinals constructor argument selects only the
specific earlier GETTER_VALUE plus original control/status obligations required
by that replay. Primary functions use the whole manifest. The selection never
rebases root ordinals and does not remove any primary source obligation. This
avoids reconstructing every unrelated earlier parameter for each prior demand.
The complete independent caller derives the selected getter from prior-seven
and readiness and checks that all replay control/status obligations remain.

The provider prior callback is invoked only for a demanded kind11 source leaf
whose forward validity is needed. Its primal input is registered first, without
a numeric read. The callback emits the earlier-source clone through the same
consumer block owner and returns the exact earlier getter child. The prior row
then borrows its original primal and receives the one copied source-real BOOL
flag; active raw tangents for a nonraw prior input remain zero. Without a bound
callback the actual prior flag path explicitly refuses. A callback alone grants
no authority: full original/public-root/control/input correspondence is checked
before actual export publication.


Nonstatus terminal/cut root occurrences use the same kind2 original ordinal and
reserve-before-demand rule. Their borrowed destinations are the exact completed
source occurrence; begin is before a missing source demand, primalEnd=end after
that demand, and no extra numeric read/status/selector instruction is invented.
Existing checked_load observation bridges preserve actual original reads.
PARAMETER publication retains deferred invalidity. Analytic G/C, getter Given
and collapse incidences remain individually witnessed even when destinations
are shared. Only a separate explicit SDK root/public-root incidence publishes a
value or a true derivative. These wrappers provide identity/control incidence;
no duplicate source arithmetic or derivative is introduced by the wrapper.


For a non-readiness clone return, the original terminal status codec is retained.
Its physical FATAL2/undefined read terminates with the original failure. Its
otherwise normal continuation is an explicit poisoned read-support self-loop,
not a return from the enclosing consumer function and not a TRUE prior flag.
Accepting that guard requires the full primary/clone source-control and identical
snapshot correspondence: an earlier successful getter publication reaches the
same checked readiness cut. Without that composed prerequisite the extra clone
exit is unqualified; local target geometry alone cannot prove it unreachable or
complete the prior reconstruction. The failure continuation adds2I/2R and uses
its own block as the nondeferrable branch successor; its source incidence is the
original non-readiness terminal finalSourceBlocks entry.


### Typed Original Branch Readiness

Kind1 selectorInstruction names the actual original condition support self-
comparison: opcode60 for BOOL/_Bool,57 for int/unsigned-int and58 for double,
with two identical original primal operands and a fresh BOOL result. The existing
LN/FBCAST self-loop read failure region is unchanged. The ready block uses the
original BOOL primal directly, or exactly one existing branchTruth conversion
IBCAST9 for word / FBCAST10 for REAL into a fresh BOOL, then branches on that
result to the original admitted successor mapping. For one source-admitted
successor it retains that conversion/actual read and jumps to the selected
original edge. The conversion is the ready block's sole instruction; BOOL has
none. The original source type/value is never rewritten to BOOL storage.

primalEnd remains immediately before selectorInstruction. end follows failure
instructions and the optional ready conversion:3I for BOOL,4I for word/REAL.
thenBlock/elseBlock retain original source edge positions, with NONE only for a
fresh source-excluded edge. The checker derives the bridge ordinal/register
from actual ready-block geometry, not another wire field. Existing source truth
and admitted-domain obligations remain separate from source isfinite, physical
MODEL_STATUS and derivative regularity. Unsupported native/opaque conditions
still refuse; numeric poison is not converted into FALSE or physical FATAL2.


SparseClaimView.check_source(original,stage,adapter,plan,inventory,checked,proof)
checks exact retained seven-owner identities and the live binding against the
stage independently supplied by the outer target checker. The outer checker
calls it before trusting any paired claim/source mapping. This is an association
check over the existing source lifetime; a fresh check_sparse caller invocation
and immutable source/stream bindings remain prerequisites. It creates no new
receipt token, full source scan or private-owner introspection requirement.

### Immutable Original Entry Rematerialization

The actual caller derives immutable_sources from fresh proof input entries with
supported immutable SDK/fixed input recipes and the original temperature/port
arguments. The tuple identifies original source IDs, not appended target inputs.
It is passed explicitly to StageLowering and independently derived by the target
checker. ScalarAdapter may replace such an original entry/argument slot with its
checked literal-TRUE store_if wrapper and ordered guards; the original snapshot
meaning is unchanged even though the adapter op is no longer entry_cell.
A non-dominating demand may rematerialize that exact immutable snapshot wrapper
with separate destinations, just as it may rematerialize the immutable input and
seed. It cannot reuse an unrelated arm's flag/tangent definition. Other original
persistent sources still require checked source availability; neither source ID
nor siteNone alone grants rematerialization. The original entry/argument recipe,
rewrites, guards and snapshot identity remain checked source obligations.


### Caller-Owned Native Descriptor Codec

The export/full-check invocation receives a separate descriptor_contract from
its qualified caller, never from candidate public-root data or seven-owner stage
rows. It is a fixed-key mapping: nativeImage,libraryManifest,sourceManifest,
descriptorSource,providerSource,preparationSource each carry(path,expectedSHA256);
descriptorIndex and profileSHA256 carry the same selected descriptor index and
semantic profile identity used by the SDK boundary. OSDIPR1 descriptor is a U32
index and its32-byte profile is the semantic profile digest. Neither is silently
reinterpreted as an image or native descriptor fingerprint.

ActualBoundary.collapse_descriptor(contract,budget,*,managed_bytes,occupied_bytes)
validates bounded exact bytes and the native/library/source/generated association,
then derives ordered pairs from Descriptor.inc and matches the pinned provider
slots/external/flag relation. The independent checker implements that validation
separately and compares program.descriptor/profile to the caller's values. The
validated result retains the exact native image, library/source/descriptor and
profile identities through publication; release/rebinding or mismatches refuse.
The caller owns the expected anchors; the ordinary library-manifest JSON itself
is explicitly no qualification and cannot nominate its own trusted association.

The existing official diagnostic native image chain has sourceManifestSHA256
 e4c804da136a395109184c434d15121ff77c2aba97a63a46cd3090f891bc4f4d,
generated Descriptor.inc SHA256
 64e634ee3b401c83563e35b89de2b6a7a9985124452b7e9c8bc125daaf32ca66
and native image SHA256
 20b564f4997f61673a69ee450b89dca846ab876ce3fc5abfeee4eea67c594d76.
Its pair order is(4,0),(5,2),(6,1),(7,1),(8,3),(9,3),(10,3).
Provider.c defines the raw slot order[d,g,s,b,dp,sp,gp,gm,bp,db,sb], external
[0,2,1,1,3,3,3] and collapsed[i]=slots[i+4]==slots[external[i]]. Thus original
COLLAPSE source indexi publishes SDKkind6 with index=i+4 and aux=external[i],
while public8 retains its separate original required-root ordinal. It never maps
a flag ordinal to ground merely because the source aux is NONE.

The validator reserves8MiB managed before bounded JSON/source parsing, with
caps library8192, sourceManifest262144, descriptor/provider/preparation65536 each.
Native image hashing is a stable streaming read using its bound byteCount and
same Budget, without loading/executing the library or borrowing its pointers.
All copied source/JSON text, hashing, parsing and retained result metadata are
covered; no additional model execution/build is implied. The source fixture may
verify this descriptor codec with its separate semantic profile and remains
runtimeEquivalent=false; this does not prove native physics/parameter/runtime
equivalence. Production keeps the same caller-selected image/profile anchor.

The full outer occurrence checker owns one FileIndex/global-ID pass. With
U=sum(observations+2products+reached), C control contexts,V public incidences,
P prior incidences,O occurrences,I instructions,R registers,B target blocks and
K actual required roots, its managed upper is FileIndex.MANAGED_BYTES+196608+
2048*(U+C+V)+65536+512*P; scratch is8*O+4*(3*C+1+I+R+B)+K+128.
Per-context source/template/control validators have separately admitted offers.
Original branch-manifest lookup uses an independently derived O(1) index rather
than scanning every root for every source block. These are admitted bounds,
not measured RSS or whole-model admission.


collapse_descriptor releases its parse/read representations on return. Its
validated path/hash/pair/profile result retains at most65536 managed bytes;
peakManagedBytes is the separate8MiB transient admission. The caller includes
that retained result through target publication and supplies the same immutable
contract to independent checking. Work/hash/read charges are never refunded.


The immutable genuine r6 fixture's fixed-SDK startup ledger is separately bound
by arena-admission-r1/admission.json SHA256
33eb6d142822392aec03ad6f4c44d65f29a5273a48a8538bbfd1656cdeff92e9.
Its explicit retained startup minimum is1176312 bytes point /1366312 range,
including allocator headers/alignment and identity capacity+1. The first1MiB
worker exited80 before notification; completed notified work0 leaves actual
process startup work unreported. No query or numerical result was obtained.
The single successor uses2424832 bytes for both modes: roundUpTo16384 of the
range minimum plus1048576 operational primitive scratch allowance. The allowance
is based on existing same192-bit real/control/CInteger/ForwardValidity primitive
worker envelopes, not a complete static MPFR/query-memory proof. Program,
facts/topology,192bits,100000 SDK work and30s process bound remain unchanged.
The hard arena still refuses excess demand; another refusal stops this gate.
This is a fixture-specific operational profile, not full-model worker admission.


### Direct Public Root Publication

An epilogue does not allocate a phi merely to copy one already available source
register. A single incoming incidence may publish its source register directly
only when it is the unique successful predecessor for that root and the checked
source/target definition dominates publication. Existing getter readiness,
status/primary-control and source availability facts establish that condition;
the independent public-root checker verifies it before candidate acceptance.
Multiple incoming incidences may publish directly only when every incoming
register is the same initialized GLOBAL constant register. Otherwise the original
same-predecessor epilogue phi remains required. Source root incidences are still
all recorded, including all F/Q-derived tangent columns and collapse/getter cuts.
The change removes no original demand/read/status path, changes no arithmetic or
rounding and does not turn a deferred invalid parameter payload into a read.
This is an existing SDK root codec choice, not a broader optimizer or quota change.


Every direct-publication eligibility scan charges len(incoming) plus the bounded
constant-cache entry count before reading it, including conservative unused
short-circuit work. Single-incidence selection is candidate generation only;
independent successful-predecessor/root coverage and definition availability
remain acceptance conditions, not facts inferred from len(incoming).


Scheduled immutable declaration preservation uses declaration_seeds, the sorted
intersection of the exact immutable source input/argument IDs and fresh
inventory.sourceDemands. It is a source obligation, not an omitted-read waiver.
The declaration_seeds argument contributes only that caller-bound subset; its
reached original code anchors are emitted in original order. In fixture stages1/2, original
argument13 is temperature SDK3 and14 is the exact eleven-port connected sum;
both appear in sourceDemands. Their checked argument rewrites are literal-TRUE
store_if wrappers with identical payload arms and no guards. Stage0 does not
require or rewrite those arguments. The independent checker derives these
facts from its own fresh source inventory/proof and retains full coverage.

Reached scheduled execution is a separate demand seed from public numeric roots.
For every caller-bound fresh reached block, every scheduled nonleaf adapter node
is seeded before SourceMap allocation and emitted at its original code ordinal,
in primary and earlier-snapshot contexts alike. Constant/entry_cell leaves and
the authenticated unchanged formal declarations described below may have no
scheduled occurrence; phi/cell_phi use the separate declaration and
predecessor-transfer path. Public-root liveness and activity masks cannot waive a
scheduled read, diagnostic or effect-field transfer. This consumes the qualified
adapter's scalar rewrite and guards, never interprets an original pointer as a
numeric value. The independent checker derives the same complete code incidence
set from fresh source owners, rather than trusting producer seeds. The bounded
fresh census r9 found twelve omitted incidences (16/18/19/20 in three contexts),
all present in sourceDemands; these are preserved as one coverage correction.

The fresh source inventory's `formalDeclarations` identifies the original
numeric root ABI declarations by exact block, code ordinal, node and argument
ordinal. The source runtime and source-demand checker already distinguish these
declarations from reads. Export retains that contract: an incidence is omitted
from scheduled demand and emission only when the fresh source authority
authenticates the incidence, the node is absent from its actual source demands,
and its adapter node is unchanged from the original node. The independent mapping
checker derives this exception from its own fresh
source inventory and original node, never from a producer-supplied exemption.
The bounded declaration rows are borrowed from the existing owner; any retained
copy or index is admitted before construction under the same cumulative budget.

This exception removes only the scheduled declaration seed. Required roots,
operand dependencies, flags, and the existing `declaration_seeds` remain demand
sources. A formal that the source actually reads uses its checked scalar rewrite
and existing authenticated temperature or connected-port input. Export does not
manufacture an input, zero, constant, tangent or validity value for an unchanged
`argument` declaration. A demanded unreconstructed argument still fails
explicitly. Malformed declaration identity, omission of an actual read, resource
exhaustion and cancellation remain failures.

The regression must reproduce the original unchanged unused declarations and
preserve the active scalar reads in all three fresh source stages. Independent
mutations must reject forged declaration identity and omitted rewritten reads.
The same count, emission and mapping path verifies unchanged required roots,
input recipes and arithmetic; producer-only seed omission is not completion.

The original node array owns source value definitions; a block's ordered code
contains occurrences and may reference the same value ID more than once.
`CellSSA.written` may return an existing value for a write or return, and the
independent source checker authenticates that exact ordered code. Export mapping
therefore authenticates a scheduled anchor by its full `(block, ordinal, source)`
incidence, not by a guessed unique, first or last occurrence of the source ID.
The source node's site remains its definition identity and need not equal the
block of every later reference.

Persistent reuse is checked against the actual candidate's authenticated
scheduled anchor. Its original block must dominate the demand, and within one
block its code ordinal must precede that demand. Existing target-definition
availability and context identity checks also remain required.
Top-level scheduled nonleaf reuse must satisfy the source-anchor ordering even
when its target instruction is in the same target block as the demand. A target
instruction's earlier position alone does not authenticate source execution order.
Per-node
declaration indexes belong only to the uniquely checked simultaneous phi
declarations; normal code references do not overwrite them. Every reached
scheduled reference still needs coverage. The exact unused formal exception
also applies to scheduled demand-closure seeding, without removing roots,
branches, operands or other independent demands. Repeated references never
waive a guard, effect, actual read or required phi transfer.

`SourceCellExecution` removes a scheduled nonphi value from its runtime cache
before evaluating it at each ordered code position. The exporter preserves this
boundary: a scheduled top-level nonleaf request is evaluated at that anchor even
when its value ID was emitted at an earlier position. Recursive operand demands
may retain the existing independently checked reuse rules. The regression must
exercise two ordered references to one nonleaf, preserve both scheduled witnesses,
and reject omitted/reordered coverage without weakening the checker.

### Scalar Initialization Guard Authority

The independent mapping checker distinguishes ordinary replacement-chain guards
from public scalar boundary and observation guards. The latter are source IR
already authenticated by the complete independent source checker over the same
fresh seven owners. Mapping does not use the producer's scalar-state cache as
proof and does not repeat that checker's mathematical state calculation.

| Source guard | Mapping authority |
|---|---|
| `orderedSource` | Existing exact complete replacement chain |
| `sourceScalarBoundary` | Fresh getter product value/given, root slot and parameter identity joined to its original boundary, readiness condition and scalar payload |
| `sourceScalarObservation` | Original mandatory observation joined to its fresh projection value and scalar payload |

The root-validation traversal registers only exact authenticated public guard
IDs, expected predicate/payload/type/site and complete origin fields. Boundary
and successor joins use stage-local bounded indexes built once. Each index is
admitted and charged before allocation, retained only for that check, and
released on success, failure and cancellation. Original owners remain borrowed.
The per-occurrence guard check uses that index; it does not rescan all getters
or observations. Existing operand mapping must still match the authenticated
source predicate, and existing target failure/control checks remain mandatory.
A tag without the exact source/product/observation binding grants no authority.

Regression coverage must include the genuine three-stage getter and observation
path, and reject altered root slot, parameter or observation identity, guard
predicate, payload and readiness binding. Whole-source success requires the
fresh complete source check before export and the independent mapping afterward.

### STRING State Transport and Read Support

The fresh scalar source/checker owns STRING content and initializedness. SDK
kind4 represents bytes and length, never a native pointer or an address-equality
claim. Tables.text emits exact UTF8 without NUL; literal bits are
offset|(byteLength<<32). Every STRING occurrence, including phi declarations,
has raw activity zero and no tangent or numeric finite-validity register.
Authenticated input1 and earlier-snapshot input11 retain their existing recipe,
parameter, root-slot, presence and snapshot authority; missing raw input text
does not establish a defined source value or non-NULL pointer.

| Original operation | Target contract |
|---|---|
| constant / authenticated entry | Exact literal or existing input recipe |
| phi / cell_phi | Typed simultaneous transfer from the original predecessor |
| aggregate_copy / selected store_if payload | Transfer content and invalidity without reading the payload |
| checked_store / aggregate_store | Original address/control guard first, then payload transfer |
| move / same-STRING cast / checked_load | Original child and guard demands, then a nondeferrable payload read |
| uninitialized | Initialized kind4 payload carrying DOMAIN failure |
| source_nan with STRING type | Malformed source; explicit refusal |

The supported same-STRING cast kinds are NoOp, Assignment, LValueToRValue and
BitCast. The last includes the existing getter char-pointer-to-STRING
normalization checked by SourceStageRematerializationChecker; it grants no new
pointer conversion. General comparisons, numerical casts and arbitrary STRING
builtins are outside this mapping. The existing source comparison exception is
BOOL ==/!= on one identical defined literal source ID, encoded by SDK59/63.
SDK59 on a nonliteral is used only as internal read-support, not as authority
for a new source comparison.

UNINIT has exactly three own primal instructions: LN16 of REAL(-1), FBCAST10 of
that poison, and SELECT74 into kind4 using the poisoned condition and the same
empty-string constant in both arms. The SDK propagates condition failure before
arm evaluation. Empty text cannot become a successful substitute for UNINIT;
COPY, phi and prior-root transport preserve the failure-bearing initialized
payload. A raw uninitialized target register is not this encoding.

An actual STRING payload read owns four instructions after its children:
SCMPEQ59(payload,payload), failure LN16(-1), failure FBCAST10, and ready COPY12.
The prefix branches on the self-comparison to distinct ready/failure blocks.
The failure block branches to itself on its poisoned BOOL, so it cannot defer
through a common successor. The ready block copies the payload. The occurrence
exits at ready, with primalEnd=end=ownBegin+4. Existing guard metadata remains
unchanged; the checker derives these read-support regions from the own span,
checks exact operands and block/instruction coverage, and joins the last child
to the prefix rather than the final ready block. Original phi final-edge and
source-availability conditions still apply. This helper requires a live
occurrence owner; the legacy schedule refuses unsupported STRING actual reads.

The lowerer and independent mapping checker each derive this operation matrix
from the fresh source. They share neither accepted mapping decisions nor a
runtime cache. Existing table/occurrence budgets account every helper register,
instruction and block; cancellation/refusal publishes no completed program and
closes owned scratch while retaining caller source owners. Verification uses
the fixed SDK's point/range held-invalid and active-read behavior, source-first
fresh count/emission/checking, and mutations of payload, guard order, phi edge,
failure control, type and numeric authority. Full original export and global
history guarantees remain separate obligations.

The fixed SDK target-only qualification is
`string-sdk-contract-r1/qualification.json` SHA256
`19ee69266601b01e58c5a77f35652734c3c4356799d48b297c063999084726a7`:
13 cases in point and singleton-range modes verify the transport/read contract
under the unchanged arena, precision and work limits, with all26 workers reaped.
This establishes the lower-runtime assumption, not original-source mapping or
a theorem for arbitrary crossing input boxes.

StageLowering optionally borrows source_adapter from the same fresh adapter
owner already bound by claim.check_source. A non-scalar checked_load is admitted
only when its exact ID is on the rewrite.value checked-load chain, whose outer
to-inner predicates match rewrite.guards in order, expected1, original source
site, beforeDemand and failureOpcode73. The original replacement's orderedSource
identifies the owner; origin metadata alone is not sufficient. Every chain scan
is charged. Each chain element has its own source guard kind: only a source
`scalar-initialization` element adds the corresponding `guardKind` key to the
exact origin. An outer support guard may therefore contain an inner
initialization guard; both predicates and their order remain required. The
source site comes from the original source-stage owner, not its rewritten
adapter node. The independent checker reconstructs this relation from its own fresh
adapter, not this borrowed candidate argument. These are source support checks,
separate from original physical RETURN/STATUS dispatch; no predicate is dropped.

An effect-field readiness checked_load has the separate exact origin
{sourceEffectField:originalID,failureOpcode:73}. Its fresh original node must be
effect_field(effect,field), the adapter.effects[effect].outputs[field] must be
the checked-load payload, adapter.rewrites[originalID].value must be that load,
and its predicate must be the adapter's BOOL ==(effect,effect) with origin
{sourceEffectField:originalID}. This retains the successful original diagnostic
demand before observing its count/fatal scalar; it is not an arbitrary guard.

The adapter's typed cast Truth to BOOL is the existing SDK truth codec (IBCAST9
for word, FBCAST10 for REAL, COPY12 for BOOL), not a C-int Truth result. It keeps
the original operand poison and nonzero semantics. Scheduled source availability
inside a selected child is tested against the enclosing original code anchor's
ordinal, not that child's arm ordinal; both still require the same checked source
definition/block dominance and original same-block earlier definition.

The coverage-corrected genuine r14 wire binds the count-only startup ledger
arena-admission-r1/admission-r14.json SHA256
dbdc03827bdd1586d7a56b43febe627fbaa79646b98bdd4d92870ba5ada0c96d.
Its exact explicit startup minima are668784 point /787864 range bytes, including
all49 input records and the retained program/value/root/identity allocations.
The previously approved2424832 operational arena is retained, leaving1756048 /
1636968 bytes respectively; no complete runtime scratch bound is inferred.
The changed wire receives one eight-case point/range gate with unchanged192-bit
precision and100000 work per worker, after complete independent source mapping.

Full parameter metadata is source authority even for parameters not selected by
a public root. Independent checking first requires all three fresh proof input
parameter tables to agree in cardinality, scope, osdi_index, type, flags,
primitive_default_bits and name. The serialized parameter table must have exactly
that cardinality and all corresponding wire fields and UTF8 name bytes. Name
comparison streams one character's at-most-four UTF8 bytes, charges all scans and
uses the existing fixed query window; no full encoded-name copy or extra dense
owner is introduced. Extra declarations or changed unselected names refuse.

### Live Qualified Stream Association

SparseClaimView.check_stream(expected_sha256) accepts exactly64 lowercase hex
characters owned by the actual export caller. It checks the live owner/source
binding, compares the constructor-scanned and check_sparse-bound retained digest,
and checks current FD/path identity and stability before returning. Validation,
cancellation and work are charged with bounded constant workspace. It neither
rehashes the stream nor creates a fresh-proof token. ActualBoundary's original
model wrapper calls check_source for its independently supplied seven owners and
check_stream for its fixed R22_STREAMS digest. The shared genuine fixture kernel
still requires fresh source/calculus association but does not claim the original
model's R22 byte identity. Closed, rebound, changed or mismatched views refuse.

### Shared Production Census and Emission

ActualBoundary owns one provider-specific source schedule visitor extracted from
the connected source fixture. Both its census and emission passes invoke the
same StageLowering, original reached/code order, prior reconstruction, status,
phi transfer and root publication logic. The fixture owns source construction,
fresh checks/sparse views and behavioral oracle only. No schedule or semantic
algorithm is duplicated in a fixture, count engine, compiler IR or facade.

Tables(directory,budget,limits,count_only=True) is the existing packing owner in
count mode. It preserves register/row/text IDs, field/range/UTF8 checks and exact
section counts; it writes no section or program bytes. It retains the ordinary
conservative managed offer. Its count_fact reports cumulative fixed rows, string
bytes and final aligned program size, using the same table geometry as finish.
finish cannot publish in count mode. Each pass charges its actual traversal and
validation work; omitted I/O is not claimed as performed. Emission uses ordinary
Tables and must match every section/byte/occurrence/context count before checking.

The visitor requires random access to completed occurrence records while walking
parents, selected arms and phi inputs. The census therefore uses the existing
OriginalOccurrences owner with count=None and keyword maximum_count, an explicit
caller-owned operational U32 ceiling. It appends and initializes exactly one96B
record at reserve, not that ceiling's storage. All24 words are initialized before
publishing reserved ID: ten identity words, thirteen NONE targets, state0. Target
completion remains exactly once; seal requires all reserved records complete,
sets count to reserved and seals immutable. Ordinary exact-count construction is
unchanged. There is no guessed32768 capacity or full witness reserialization.

The append owner retains one FileIndex FD/window and constant metadata, with
managed172032 bytes and declared scratch ceiling96*maximum_count+128, distinct
from initialized physical extent. FileIndex.view(code,word_offset,count) exposes
only an already initialized, aligned range using the existing typed widths and
U32 count. It performs owner/range/work/cancel checks, creates no data-range
allocation or FD, and its O(1) temporary descriptor fits the existing constant
header allowance. Closing that view does not close the owner. Reserve uses the
existing words initialization/flush/invalidation path; row/complete borrow and
close a local view. Reads beyond initialized extent refuse. Append/initialization,
all logical/physical I/O and cleanup are charged; no unused work is refunded.

The census closes its private maps/indices/occurrences before the output pass;
both passes borrow identical live stages/claims/descriptor/limits. Source owners,
claim stream identity and descriptor anchors are rebound at each pass boundary.
The output pass constructs an exact-count occurrence owner, matches census counts
and runs full independent check_occurrences before accepting the program. Every
resource acquired by this boundary is registered for reverse-order cleanup before
any further fallible root/prior/readiness construction. Failure/cancel preserves
the primary exception and chains cleanup failures; no partial candidate is an
accepted program. Count/source lifetimes and combined managed/scratch/output
offers are admitted before allocation. A fixture count is not original-model
capacity admission; original clone multiplicity and row workspace remain measured
prerequisites of that separate run.

The production call is export_actual(stages,budget,output,limits,*,claims,
descriptor_contract,maximum_occurrences,maximum_occurrence_depth,
maximum_target_blocks,maximum_control_pairs). stages is the ordered live tuple
of three fresh seven-owner rows; claims is the corresponding caller-owned tuple
of three live SparseClaimViews. limits.occupied_bytes is the full current live
source/projection/claim occupancy supplied by the restoring caller, rather than
a free-space allowance reused by each constructor. Additional output/index/map/
descriptor owners are added once to it at their actual overlapping lifetimes.
The four explicit maxima are operational ceilings, not a guessed actual census
or evidence of source completeness; exceeding one refuses without publication.

The shared internal kernel _compile_bound_stages receives those same inputs and
a private work directory, with count_only, and returns only bounded count/source
association and independent-check receipts. Its output pass writes a private
candidate; the public wrapper accepts output only after count equality, source/
claim/descriptor rebinding and independent checking. Existing output is never
overwritten. The wrapper owns the attempt's private count/emission directories;
failed candidate diagnostics remain partial evidence. Claims and seven source
owners remain caller-owned and live through both passes and checking; the kernel
closes only its own acquired tables/maps/occurrences/availability owners. The
original-model wrapper additionally enforces its fixed R22 stream association;
the genuine fixture calls the same bound kernel with its separately checked
source/calculus inputs and no original-model qualification.

At each context's numeric last-use, StageLowering.release_numeric_state closes
its producer SourceMap and releases
input recipes, emitted/pending/legacy branch arrays, constant cache and numeric
views. No later emission is permitted. The original seven owners and sparse
claims stay live, and source-occurrence/control FileIndex owners and the sealed
occurrence stream remain open through independent checking. CheckMapping reads
only those controls, integer public-root incidences, target program and its own
fresh source/claim indexes; it never borrows the released producer SourceMap.
The kernel replaces each released numeric/map/input offer with65536 bytes of
retained emitter/control metadata, plus the existing172032 occurrence-index
window. This phase release changes no encoded bytes or authority and preserves
the64MiB fixture cap. The registered cleanup is consumed exactly once on release;
failure/cancel before that point invokes the same cleanup in reverse order.

A clone reaches last-use after emit_prior_clone has completed its getter/BOOL
copy/continuation and the clone count metadata is captured. A primary reaches
last-use after all original edges, public roots and its function record are
written. Both count and emission consume their registered numeric cleanup there,
immediately replacing numeric/map/input live offers with CONTROL_HEADER_BYTES;
there is no later all-context numeric retention/release pass. Mutable SourceMaps
are never shared across contexts. Subsequent independent checking retains only
the original source/claims, occurrence stream, control indexes and target tables.
The context ledger records confirmed map FD closure, live control reads and the
maximum simultaneously live numeric contexts. These are lifecycle observations,
not whole-original memory admission or a runtime speed ratio. Splitting temporary
occurrence scratch, sharing SourceAvailability, and source-row workspace census
remain separate admission responsibilities.

The unchanged r14 wire's first100000-work gate preserved a missing-point success
at91000 and missing-range WORK_LIMIT at100000; the other six queries did not run.
The separately derived finite-fixture charged-work ledger work-admission-r14.json
SHA2567325a34a7384e6b9087ab9c6390254c47d3e898ea81c76fb3a25d05b3b1f9374
bounds point8374852/range5048213 and fixes one common8374852 operational query
offer. It includes identity search, deferred-control proof, all charged evaluator
and boundary paths, and proves the exact poisoned self-loop helpers terminate.
It changes no wire/input/arithmetic/192-bit precision or2424832 arena. The saved
matching missing-point result is reused; failed range and startup unknown costs
are retained separately, and seven remaining queries run once. This ledger is
specific to the finite fixture and is no original-model/runtime theorem.

### Same-Attempt Storage Admission

ExportStorageBudget(budget,maximum_bytes,occupied_bytes) owns the export attempt's
aggregate disk reservation, separately from managed memory and final blob bytes.
It validates signed-offset integer bounds and exposes budget, maximum_bytes,
occupied_bytes, current_bytes, peak_bytes, used(kind) and snapshot(). The caller's
occupied baseline covers existing external scratch owners once. Immutable input
artifacts are not new allocations of this attempt. SparseClaimView's live
storage_offer_bytes() query checks owner/source/stability and returns its own
index scratch ceiling; managed bytes must never substitute for this baseline.

reserve(byte_count,kind='scratch') accepts only scratch/output kinds, charges a
fixed prepaid reserve/release cost, admits the conservative live ceiling before
allocation and returns an idempotent lease.close(). Release is cancellation-safe
and performs no new fallible work charge; it is called only after the actual
storage lifetime ends. current_bytes and peak_bytes include occupied baseline
and both kinds. Cap/invalid/budget/cancel refusal changes no reservation.

FileIndex(...,storage=None) reserves maximum_bytes before opening/initializing
its unlinked FD, and closes its lease only after constructor cleanup or FD close.
OriginalOccurrences passes the same optional owner, including append census.
SourceMap, StageLowering, decoder Program and independent mapping/status index
constructors propagate it. The fixed-window/dtype/initialization algorithms and
legacy None paths remain unchanged. Program retains storage publicly; independent
check entry requires the identical owner (both None is the legacy path). Splitting
decoder/checker owners or passing None after an owned decoder refuses.

Tables(...,storage=None) reserves2*limits.bytes as output before opening section
files in emission mode; count-only has no output reservation. Closing streams
does not release that reservation while section/candidate files remain. The
reservation is retained through independent checking and publication; returned
storage metrics identify the retained output offer for caller accounting. No
storage reset occurs between count and emission. Closed unlinked scratch is
released, whereas retained partial output keeps its conservative reservation.

If an OS FD close is uncertain, FileIndex retains its lease and exposes the
reachable cleanup_owner on its typed cleanup failure. Retry first checks the
original private dev/inode identity; it does not blindly close a reused foreign
descriptor. Confirmed closure releases the reservation, while an unresolved live
original FD keeps it. Normal close/cache/typed-word semantics remain unchanged.

The shared cleanup registry preserves every secondary cleanup error in a
BaseExceptionGroup when more than one owner fails, while retaining an existing
primary exception as the raised failure. Each reachable cleanup_owner remains
available for its required retry; later failures are not reduced to string notes
or discarded. Tables.close similarly retains any actually unclosed streams,
exposes its cleanup_owner, rejects further writes and permits close retry. Its
output reservation remains charged because stream closure does not delete files.

For the unknown-size census only, OriginalOccurrences(...,count=None,
storage_mode='initialized') explicitly forwards FileIndex's initialized-extent
mode. The default storage_mode='maximum' is unchanged. Initialized mode requires
the same live storage owner and holds one scratch lease initially reserved at0.
After checked/aligned words end is known and before flush/initialization/write,
lease.grow_to(end) admits the monotone delta to the same aggregate cap. It charges
one fixed prepaid grow/release cost, allocates no new lease or lease-history list,
and rejects invalid/closed/cancel/cap cases before changing reservation or file.
Maximum mode and fixed-count occurrence construction retain their prior behavior;
initialized mode is not silently selected for them or for legacy storage=None.
The per-file storage_offer remains the declared maximum, distinct from actual
initialized extent and aggregate reservation. Failed partial writes or final
identity stamping retain the already grown lease until confirmed FD closure.
No arithmetic, row schema, cache window or source ownership changes with this mode.

The shared export call additionally requires maximum_storage_bytes and
occupied_storage_bytes, with baseline at least the sum of the three live claim
scratch ceilings. One ExportStorageBudget is used by census, emission, decoder,
and every independent checker index. The final SDK output limit remains
limits.bytes; this new cap bounds coexisting scratch plus sections/candidate.
The focused gate rejects a second otherwise individually valid reservation whose
coexistence exceeds the cap, checks refusal/close rollback, and retains the
existing byte-identical numerical evidence. It does not infer disk success from
a per-file cap, host free-space snapshot or the final program size.
### Original Source Retention and Preclaim Admission

The original invocation retains all seven fresh source owners immediately after
each unchanged complete source checker returns. A private FreshSourceRetention
owner keeps those references in stage order until export and its independent
consumers finish. It borrows original/stage/proof from the caller and holds the
same adapter/plan/inventory/checked objects; it does not copy, clear, specialize
or reconstruct their contents. A saved receipt or digest is never a fresh owner.
The restoring caller continues to admit each stage's existing adapter, plan and
inventory envelope exactly once. While those objects are retained, closing the
old StagePriorOwnership bridge permits credit for its private header only, not
for its full retainedBytes envelope. Shared prior node/product lists receive no
second payload charge. These are conservative coexistence offers, not unique
heap sizes or RSS measurements. Additional collector slots, bindings and summary
headers are admitted before allocation. Capture failure does not publish a row;
close releases private references in reverse stage order without mutating shared
payloads. Consumers close before the source owner; exceptional exits retain the
primary failure and any retryable cleanup responsibility.

A resource-only sibling of the frozen R76 caller changes ownership accounting
and observation hooks only. The original main's source arithmetic, predicates,
source producer/checker calls, structural pair limits and work-derived node
bound remain unchanged. A source-phase allowance of241394990064 and a separate
explicit observation allowance debit one global cumulative Budget. Carry the
previous consumed cursor without reset/refund. Exhausting either allowance
refuses before the next operation; it does not create a fresh global budget.
Before the worker starts, preExecutionAccounting carries the prior cursor,
the existing24000000 prepaid preparation allowance, and a separate startup-guard
allowance derived from the exact pinned control bytes and bounded inventory,
memory-query and receipt I/O. Worker carriedWork includes both prepaid debits;
unused preparation/guard work is not refunded. Their actual measured work stays
in separate receipts. The source allowance remains241394990064. Observation
selects13784082306 from the recorded R4 whole-AD work as an explicit operating
cap, not a proof of the new census upper bound. The task-local supervisor is a
byte-identical copy of the qualified R4 supervisor with its separate allowance.
Before source execution the observation ledger prepays a bounded16384-byte
partial-shape receipt. Finalization saves completed stage census summaries even
if a later source stage refuses, without rereading source or issuing AD/global
authority. Receipt failure is retained with the primary and cleanup failures;
cancel/work exhaustion cannot skip the prepaid save or source-owner cleanup.
The original2GiB managed profile remains a historical operating profile, not a
fit claim for the corrected full-source lifetime. The user selected a new
2440981114-byte managed profile after the preserved R4 trace proved that full
stage0 retention adds293416278 bytes. The new bound is the original2147483648
ceiling plus that full envelope,7460 measured collector header bytes,65536
observer bytes and8192 census scratch bytes. It is a conservative operating
offer, not an observed new peak or a change to model equations. The2GiB output,
8GiB RSS and3000-second invocation bounds remain. Managed byte counters use
checked nonnegative host-sized integers independently of the unchanged U32
source IDs and2GiB row/serialized-output bounds. The resource-only sibling sets
stage_limits.bytes from this exact selected profile; node/pair/source-work
bounds remain unchanged. The supplemental profile records this user decision,
allowance derivation and exact source identities before launch. Existing failed
runs and the old2GiB refusal remain separate evidence.

The preclaim census borrows a DemandProjection derived from the same fresh
source-checker return. It observes capacity, not a new AD proof. This observation
run may close that temporary view after the census without running target export
or a redundant AD emission; any subsequent accepted export still requires the
existing independent projection, sparse and target checks. Measurement-only
results never grant domain, SDK, phase, history, corner or release authority.

The census walks the adapter source namespace once, with constant-depth scalar
state and the same cumulative work/cancellation owner. For projected nodes it
uses the same non-copying shape visitor as SparseClaimView's freeze preflight,
measuring source units U, depth and ASCII text extent. Unprojected payloads are
not frozen or subjected to numeric-read constraints. For all source nodes it
counts raw source_operands incidences C and raw phi arity P. The fresh complete
source checker has already established that qualified structural selections and
reached phi arms are ordered subsets of those raw incidences. P/C therefore give
conservative capacities for later needed closures and prior clones, without
turning unused arms into demanded semantics. No new demand bitmap or copied
operand list is allocated. The existing depth6/ASCII256 limits remain explicit.

An invocation selects each row window as max(rawLineBytes,U,96*P,32*C,256), using
the already hash-bound raw-line scan and newly measured source shapes. This is
an operational capacity offer; all existing per-read bounds remain active. The
census reports maxima and their source ordinals, projected/node counts, actual
charged work and its admitted constant scratch. Claims and SourceAvailability
are constructed only after their combined source/row/workspace offers fit. A
failed conservative admission is not proof that the physical circuit or a
different representation cannot fit. Precise needed-closure refinement or a
representation change requires that concrete refusal, not an invented limit.

Focused verification covers shared-object retention and reverse release,
full-envelope-credit rejection, failed capture, phase/global work exhaustion,
cancel, close and source identity changes. Shape tests compare against actual
freeze results and raw/qualified operands, including long unused payloads,
arbitrary phi arity, Address paths and malformed/over-depth projected records.
One fixed combined fixture joins the two owners before one admitted original
three-stage observation. Previously qualified numeric/API/CLI cases are not
repeated for this resource-only change. The original full-model export and all
global mathematical obligations remain separate unfinished gates.
The identified constructor control premises retain their historical hashes and
genuine old archives. The sibling explicitly verifies the two current qualified
budget-accounting revisions alongside those historical facts; it neither rewrites
constructor pins nor redirects generic reads. Fresh stage execution imports the
current revisions, whose traversal/order/result equivalence and added charging
were qualified by source-availability-control-budget-r1. All75 original constructor
pins are checked before launch, retaining the four existing historical exceptions.
Successor preparation carries the failed invocation cursor2804453393730 before
its new preparation/startup allowances; the original cursor is not reused.
The phase work owner keeps a cumulative phase endpoint and commits phase totals
only when observation scopes enter/exit. charge mutates inherited used only;
source/observation properties and snapshots derive the active phase delta.
Both cancellation polls, type/phase/global refusal order and nested/exceptional
scope restoration remain unchanged. All used debits pass through this one owner;
external mutation of used/phase is not an accounting entry point. The stopped-r2
source snapshot is retained before this representation-only change, and the next
profile carries its completed supervisor cursor2859061458063, including interruption.
An explicit managed-memory offer uses checked nonnegative host-sized bytes up to
2**63-1 independently of serialized/index geometry. The selected2440981114-byte
offer is accepted by managed-only export guards; existing default2GiB offers,
U32/signed decoder indexes and2GiB row/stream/output bounds remain unchanged.
Capacity admission and same-owner lease/cleanup failure contracts are preserved.

### Explicit Original Export Operating Profile

The task-local original-export-r1 consumer borrows exactly three live seven-owner
rows from FreshSourceRetention. consume(retention,budget,*,occupied_bytes,profile,
output,exporter=None) uses the same Budget already in its caller's observation phase; it does
not reset counters, change source owners or close the caller's retention. It owns
one prepaid65536-byte header, three fresh project/check_projection/check_sparse
compositions against the pinned R22 streams and their split-capacity claims,
then invokes the public export_actual. Only a test may inject a different
explicit exporter. Every private claim/view closes in reverse order on success,
failure or cancellation, preserving the primary and all cleanup obligations.

Source construction retains its2440981114-byte/241394990064-work/3000-second
profile. Export begins after all fresh source checks, with a distinct4GiB managed
operating offer, unchanged2GiB serialized output and8GiB RSS stop. It uses legal
per-stage projection roots31423/38818/38192 and split claim limits from R3. The
6GiB aggregate storage offer includes claim scratch and both packing copies;
startup requires that offer plus the5GiB disk floor and64MiB log allowance.

The selected export work293556796620 is two recorded R3 source-work amounts plus
the recorded R4 whole-AD work. This is an operating cap for two schedule passes
and the checked frontend, not an upper-bound proof. The non-source allowance
also retains13784082306 for source-side binding/observation. Export has a separate
5400-second deadline, selected by rounding two observed R3 wall periods plus
the recorded306.113-second R4 AD period to a15-minute block. The whole invocation
allows8460 seconds including60 seconds for control/finalization. Supervisor
monitoring has a separate explicit allowance; no unused work is refunded.

Runtime ceilings are maximumControlPairs1048576, maximumOccurrenceDepth65536,
maximumTargetBlocks1048576, maximumOccurrences41414296 and maximumRows165657184.
They use the observed source block/node scale and original frontier observations;
unknown actual expansions, prior clone counts and runtime-grown retained controls
may refuse at these limits. Initialized count storage and existing managed/disk
admission must reject before allocation. These caps do not promise a complete
original export, and no reduced branch/input/domain authority is introduced.


## Checked NONVALUE Schedule Handoff

The declaration theorem is owned by the
[parent source checker](../DESIGN.md#checked-nonvalue-handoff-to-export).
Export borrows its immutable `scheduledNonvalueDeclarations` only after the
same seven-owner projection binding, including the incidence digest, is checked.
The independent mapping checker repeats the source check before using the facts.
Authentication of the complete tuple checks its original `uninitialized` nodes
and exact original/stage schedule incidences. It does not require every adapter
node to remain unchanged: an actual operand demand may legitimately rewrite a
pointer declaration through the independently checked paired-state product.
Both sides omit only the exact `(block, codeOrdinal, sourceID)` scheduled seed
whose adapter node remains equal to its original `uninitialized` node. A rewritten
adapter node receives the ordinary scheduled seed and emission; its checked
payload, initialization companion and actual-read guards remain demanded. Required
roots, operands, guards, control, flags, phi arms and declaration-seed demands
retain their existing treatment. No target register, zero, NULL, pointer token,
validity flag or tangent is invented for a declaration. Repeated source IDs at
other positions are not exempt. ABI formal declarations remain a separate fact.
The checked stage owns the retained tuple and its declared capacity; consumers
borrow it without a per-node dictionary. The source-retention caller includes
`scheduledNonvalueDeclarationBytes` exactly once in `ExportLimits.occupied_bytes`;
the exporter validates the reported offer and minimum source/claim floor without
adding the same retention again. Resource refusal, cancellation and
failure retain cumulative accounting and close temporary owners.

A connected regression must pass fresh source checking, census, emission and
independent mapping for pointer/native-word declarations, including a genuine
source-derived pointer-state rewrite. Mutated original incidence, post-check
replacement and forged nodes must be detected; legal adapter rewrites must not
receive the unchanged-declaration exemption, and actual reads retain their guards.
SDK ABI and arithmetic remain unchanged. Original-model membership and export
are qualified only by the fresh full run, never by a shape census or type name.

### Retention Owner Compatibility

`FreshSourceRetention` measures the current five-field projection binding,
including four digest strings. Capture, readback and envelope validation include
the independently checked declaration tuple offer exactly once, alongside the
adapter, plan and inventory. Old three-owner byte sums cannot authorize capture.
The collector preserves source identity and rejects changed tuple content or
retained bytes at readback. Failed capture publishes no row, and close still drops
references in reverse stage order without crediting source payloads. A focused
actual retention/capture regression, including held exceptions and cancellation,
qualifies this owner separately from the dictionary-based export fixture.


### Rematerialization of Checked Original Input Snapshots

The R10 original count pass exposed source128722: the original checkpoint owns
an `entry_cell` of type `char **` at `Address(2, ('names',))`; the independently
checked input adapter represents its fixed simulation-names address as a finite
integer state wrapper. Its current `store_if` opcode does not turn it into an
original mutable store result. The exact bounded prefix observation is retained
in the task-local cross-block-store-result-r1 receipt.

StageLowering owns one narrow cache-miss decision. For an already emitted source
below the original boundary, ordinary fresh occurrence emission is allowed for a
rewritten entry only when the borrowed adapter has the same graph node owner,
its original and stage source nodes are the same `entry_cell`, and its checked
rewrite is `kind='input'`. The existing fresh input check remains a prerequisite;
this predicate does not create source authority. Entry arguments are one
activation's input snapshot. The original input recipe, stage, source type,
cell identity and finite address tag remain independently checked by the source
adapter checker before export.

This permission creates a new ordinary occurrence through all existing child,
guard, arm, target-register and order paths. It does not reuse a non-dominating
target definition, broaden `global_leaf` or `immutable_sources`, or change
scheduled-evaluation semantics. Prior reconstruction, uninitialized sources,
effects and actual original store results retain the existing refusal paths.
The predicate borrows existing source/rewrite owners, charges the same cumulative
Budget and creates no graph copy or retained index; close remains unchanged.

CheckMapping keeps its existing independent fresh-child rules: exact parent and
anchor, current target block, ordered instruction interval, independent output
register and source-derived primitive. No producer cache decision becomes
checker evidence. Verification owns a genuine checked input rewrite demanded in
exclusive target arms, mutations of source/rewrite identity and original mutable
sources, and target block/order/occurrence/value mutations. One fresh source
three-stage/count/emission/checker composition must pass before another original
replay. Actual original export, SDK and circuit/global qualification remain
separate gates; the small regression cannot replace them.

## Mixed C32 comparison admission

The R16 source contained a comparison with an unsigned int left operand,
an int right operand and a _Bool result. Under the existing 32-bit ABI,
usual arithmetic conversion maps each signed operand to its residue modulo
2^32. Admit either operand order for equality and ordering comparisons with
int, bool or _Bool result. Compare words directly for equality. For order,
interpret both words as unsigned values via the existing exact binary64
correction before comparing. Preserve operand order, support and validity.
The unsigned equality and order ceilings remain 5/6/2 and 13/18/6.

| Owner | Acceptance |
|---|---|
| CInteger | Mixed comparison admission does not authorize arithmetic, native-width operands or wider casts. See the separate mixed addition contract. The separate checked constant transport does not authorize a native-word operator. |
| CheckMapping | Independently reconstruct the unsigned relation and reject signed-order replacements and unsupported operand types. |
| TestCInteger and TestCIntegerMapping | Check both orders at zero, signed extrema, high-bit and all-ones words, then verify saved programs, worker values, mutation refusals and expansion bounds. |

This changes pure expression lowering. No graph restore, worker layout,
lifecycle, physical qualification or all-history claim follows from helper tests.

### Checked structural literal equality

R18 reached an int equality between two unsigned long constants at source
site [25065, 5]. The source layer retains its original typed nodes and layout
proof. The stage adapter may present a pair of unsigned int operands to the
existing equality template only for the direct literal pair in SPEC.md.
A width-bounded decimal parse requires one to ten ASCII digits with no
redundant leading zero. No numeric opaque storage read is authorized.

| Boundary | Proof |
|---|---|
| SourceLowering | Parse both literals before dispatch. Encode x as x below 2^31 and x - 2^32 otherwise. The disjoint nonnegative and negative ranges give an injective map, so equality is exact. Keep the source IDs and flags. |
| CheckMapping | Derive eligibility from source children, verify both saved constants including sign extension, then check the existing unsigned equality span and validity separately in both source schedules. |
| TestProgramExport | Compare true and false results including 8 vs 4, zero, the high bit and all ones. Alter literal bits, source shape and comparison. Exercise the fixed worker and separate source replay. |

This is a stateless expression rule. It uses two bounded parses per comparison,
the existing literal storage and unsigned equality ceilings. It changes no
lifetime, worker ABI, resource limit, dynamic arithmetic or source authority.

The direct fixture path has all blocks reached and no declaration exemptions.
Its independent demand reconstruction therefore seeds all scheduled nonleaf
operations except predecessor transfers, as in the reached-block rule above.
A PRESERVE root for an unsigned long leaf carries only source provenance.
An operand or public output cannot obtain a register from that root. Dynamic
native inputs have no authorized numeric recipe. No new index owner is needed.

## Mixed C32 addition admission

R19 reached unsigned int addition of unsigned int and int at [37, 3].
The immutable source prefix contains 806 such additions. For signed x and
unsigned y, ((x mod 2^32) + y) mod 2^32 equals (x + y) mod 2^32.
Both operand orders use the existing low-word add (34) and its 4/5/2
instruction/register/constant ceiling. No signed overflow guard applies.
Child validity remains the caller's responsibility. CInteger validates the
source signature before emission. CheckMapping independently derives the
allowed result and checks the serialized add, support and operand identity.
There is no change to state, worker ABI, resource bounds or native-width
operations. Verify extrema, wrap in both directions, invalid signatures and
tampered mappings with TestCInteger and TestCIntegerMapping.

## Original diagnostic demanded through a scheduled field

R23 stopped at diagnostic 149842. The original body schedules result 149843.
The checked R22 recipes for 362539 and 362541 in all three stages use the
updated count and fatal on 28091 and the prior values on 28093.

| Scope | Required evidence |
|---|---|
| Source | A checked original effect field names the diagnostic. The replacement has a true Boolean literal, identical arms and the exact checked read. |
| Current read | The first operand completes before the repeated operand of the readiness equality. A result payload must belong to this same active read on its success continuation. |
| Subsequent use | Follow the completed diagnostic through its predicate and read to a completed top-level field in the same invocation. Apply the existing block, position and dominance tests to that field. |
| Independent check | Derive the field path again from the checked stage and occurrence parents. Verify operand, target split, register, instruction interval and edge transfer using the original checker. |

The literal guarantees the field always demands the read. The predicate
always demands its first operand before any successful payload. Therefore
on each completed field execution that definition is available along the
field's continuation. A different predecessor cannot inherit that fact
merely by joining the continuation. The immediate success edge grants no
permission to reuse a value after the enclosing read in isolation.

The check uses bounded parent lookups in existing charged occurrence rows.
It adds no stored state, index, execution order, new rewind or lifetime.
Invalid reuse retains the mapped-dominance refusal. The connected diagnostic
test uses two numeric observations for the counter and fatal values and
keeps status roots unchanged. Compare both schedules to the direct output
from the pre-change exporter and require a swapped counter to fail before
publication. Original-model execution requires its own fresh evidence.

# Integration of the stage-cut regression

The independent checker consumes source reachability and the original incoming
ordinal. Sparse claims prove the projected arms. A decoded target already
guarantees a unique incoming predecessor per destination. A dedicated exit must
belong to the original predecessor and head, with an available result at the
full ordinal. Check the projected arity separately from the ordinal range.
Apply the same reached scheduled reads to prior execution while retaining
formal and nonvalue exclusions. Use existing paid tables, charging each scan.

Keep the signed and diagnostic-join snapshots. Add a separate stage-cut fixture
with an independently observed direct execution digest. Require byte-identical
implicit output and rejection of a value read on the bypass. No original
model authority is inferred from this regression.

# Checking simultaneous transfers

Bytes -> complete ownership and chain construction -> predecessor uniqueness
-> existing stage, type and CFG checks -> immutable decoded view.

The constructor alone owns all scratch until publication. At the first
barrier every one of P edge slots has a nonnegative owning block and each
destination has one reverse chain of its own edges. Every chain has exactly
one tail with no prior ordinal. A repeated destination cannot cross blocks.
Use the paid edge-owner range as a temporary marker array. For B blocks,
partition [0,B) into windows of width P. For P=0 there is nothing to check.
Within each window examine each chain together, once from its tail's
destination using the stored head. Write the bitwise complement of that
destination at the predecessor's window index. It is negative and fits a
signed word because the register count is below 2^31. The initial block
owners cannot collide with markers. Clear before each subsequent window.
A predecessor belongs to one window. Its second appearance in the same
chain necessarily sees its marker. Other destinations have distinct markers
and their visits cannot interrupt a chain. All links go to earlier rows.
Restore the block owners in the ordinary block pass before publication.
An interruption unwinds the entire private index using constructor cleanup.

At most P*ceil(B/P) <= P+B marker probes and as many chain rows. No extra
packed ranges or per-graph heap objects. FileIndex and Program.row retain
the same cancellation and work owners. The bound is for this pass only.

## Statement occurrence in the source mapping

Checked source and schedule -> existing child demand or available definition
-> fixed completed occurrence -> independent child and interval verification.

| Owner | Required invariant | Evidence |
|---|---|---|
| StageLowering | Only a top-level scheduled ToVoid outside AD may finish without a register. Do not cache it as a value. | Scheduled, separated and nested operand paths, invalid consumers |
| OriginalOccurrences | Preserve the 24 words and normal parent, entry and continuation. Use NONE for all outputs and all statement control. | Seal and read back the original index |
| CheckMapping | Recover the source, selected child and child exit independently. Require a defined child and an empty own interval. | Decode actual bytes and reject mutated rows or source |
| Existing budget and index owners | Charge schedule visits. Use bounded scalar scratch, no new index or SDK opcode. Unwind on refusal. | Quota, cancellation and close |

The statement is a leaf of the use graph. A successful mapping requires the
existing exact child definition proof and the same cursor before and after
the statement's own operation. An empty operation therefore cannot hide an
instruction, extend a lifetime, or replace an input evaluation. Original validity
and effect proofs remain prerequisites. No state transition is added.

For a fresh operand only, follow the existing same-source previous links.
Use independent scheduled availability and dominance in the same context.
Every visited record precedes the current one and is charged. This does not
depend on the producer cache and adds no graph-sized allocation.

## Conditional cell versions in original export

| Owner | Data and lifetime | Failure |
|---|---|---|
| Checked stage | Source store, address tags, aliases and guarded finite rewrites borrowed until mapping ends | Reject changed identity, type, edge order or schedule |
| StageLowering | Existing occurrence stack follows the literal true alias and each checked read. A store tail evaluates the pointer then refreshes its original indexed versions in order. The cache remains local to the stage and clone. | Each guard uses the qualified poisoned failure block before any payload. Refusal terminates the private attempt. |
| Mapping | Derive the exact chain and ordered children again from the checked source and sealed records. Use existing source dominance for later reads. | No new result, control, omitted evaluation, stale cell, or fabricated ordering |
| SDK | Existing numeric lazy selectors and phi transfers implement each version. The alias, guards and tail introduce no new opcode or scalar. | Earlier guard failure blocks all later publication |

Scheduled store -> true arm -> address guards -> pointer -> invalidate
versions -> fresh conditional versions -> later uses. The only discharge of
a nonnumeric child is the authenticated payload link. Retain the 24-word
record. Use existing bounded claim queries, packed links, source maps and
stack space. Charge each visit, including repeated visits. No dense
per-statement index. The model checks guarded publication and stale versions
over a finite schedule. Source checks and real decoding remain separate.

## Attribution of a target block refusal

| Owner | Responsibility | Lifetime |
|---|---|---|
| Consumer function | Fixed counter matrix indexed by the three source stages and a closed role set. Never infer counts by decoding a failed program. | Local preparation through control close |
| Source emitter | Assign a role at reservation and count its own blocks, excluding nested contexts. Reuse the source-local completed-definition bit solely for classification. | One original or clone context |
| Existing failure path | Report only admitted counts, offending request and identifiers. Preserve the primary refusal and cleanup. | Before control close |

A root reserves an initial placeholder, replaced by source heads on full
configuration. The existing owner cursor is the limit authority. On a
successful reservation increment one counter, the requesting context count
and that cursor together. Borrowed emitters attribute directly to their
shared consumer. Charge constant work per block. Reserve bounded diagnostic
space and formatting work before constructing control state. No list of
occurrences, clone IDs, or source IDs is retained. No source branch, row,
flag or block is removed, fused or reordered. The abstract transition model
checks count conservation and refusal, not program semantics.

## Indexed control packing

| Owner | Operation | Invariant |
|---|---|---|
| Function lowering | Allocate monotonically within the explicit offer. Share the byte view with the function's prior clones. | A provisional first block can be reset only before the first close. The original limit guard runs before allocation. |
| Tables | First close borrows the exact view. Reserve the current contiguous extent before positional I/O. Flush any earlier sequential writes first. | Only one function span is live. Every reserved slot counts against bytes, rows and U32. No sequential block append while the span is live. |
| Block close | Validate all ten fields. Count mode records geometry only. Emission writes the exact 40-byte SDK row at its final section offset. | Empty becomes closed with or without phi. Source heads with no initial phi can receive a late 8-byte phi offset and count once. Sum, maximum and sum of squares include final counts exactly once. |
| Finish | Require matching owner, begin and end, unique closes covering every slot, then restore append position. | A pending range bars count facts and packing. Errors during writing invalidate the writer. Cancellation or failed export closes all private owners without publication. |
| Independent checker | Decode the original section and replay the existing mapping checks. | No new wire format or reliance on marker state. |

The old 9-word scratch table was reread at function completion. Its payload
now exists only in the already admitted output section. A single private
FileIndex view tracks empty, closed without phi, and closed with phi or patched.
The view uses the existing window and closes with the root after any borrowers.
Reserve the aligned marker extent once per root. The output lease remains two
times the serialized ceiling. No file per block and no additional retained
record list. The same work owner pays for each row, patch, span operation and
I/O. The previous explicit operating profile remains valid at its old limit.
The alternative profile derives its index ceiling from the same scratch
reservation. No selector transformation or numerical relaxation is involved.

A prior clone schedules its success cut after the predecessor transfers.
That one head has no block row yet. Retain its nonempty incoming range in
the clone until the cut closes, using the same single block write. An empty
range takes the normal close position, preserving the historical row. Reject
overlap with new transfers. Other heads still require an existing closed row.

## Pointer constant cross-arm demand

The finite adapter and its independent checker own the exact pointer-zero
product. An original constant can become a store_if alias after replacement.
The occurrence emitter inspects the existing borrowed graph, source,
rewrite and singleton-domain owners on a cross-block miss only. It can
then emit the ordinary literal arm afresh. It does not borrow the sibling
arm's register or add a global value. The existing selector, copied integer
and new SSA destination remain fully witnessed. The local mapping checker
still consumes exact anchors, spans and operand identities. The original
source check remains mandatory. Fixed field checks consume bounded work
under the same budget and do not own persistent data. This adds no new
state transitions, storage owner, target opcode or platform requirement.

## Boolean NoOp

| Owner | Contract |
|---|---|
| SourceStageRematerialization and checker | Validate the original Given cell, SDK input 15 and type 3 before a getter can demand its declared Boolean spelling. No change to source or AD admission. |
| CInteger | Route only NoOp within the two Boolean spellings to the existing same-kind word cast. Retain the literal-true support guard, typed poison and SELECT. Expansion remains 3 instructions, 4 extra registers and 2 constants. |
| CheckMapping | Independently allow the two directed aliases. Require the exact original operand, guard, selected result, span, type and bound. |
| TestCInteger | Compare both spellings, values and directions, actual worker readout, refusal before emission and invalid-demand behavior. |

This pure predicate introduces no storage, scheduling, state transition or
new opcode. Keep the original qualified source and programs read-only.

## Authenticated getter reads

| Owner | Check |
|---|---|
| Source rematerialization | Already proves content ownership and getter clauses. The original controlled read carries sourceStringBoundary, distinct from ordered source rewrites. |
| SourceLowering | Use the attached stage's checked successor, getter and boundary indices. Confirm ready and content cells, pointer, typed comparison and NULL constant. Keep the existing branch before payload and the four-instruction read codec. |
| CheckMapping | Rejoin the original proof and boundary rows independently, including the stage cut and exact getter expression. Check the emitted condition, failure region, selected input and actual read under the existing occurrence contract. |
| Resources | Borrow the checked graph and indices. No new persistent storage or control region. Debit each examined row against the existing work offer. |

This adds a pure recognition predicate. It changes no source type, instruction,
state transition, pointer conversion, execution budget or SDK contract.

## Checked bitfield write and subsequent uses

The failing three-stage input reads a merged one-bit field as a branch
condition. Its first write is scheduled at scalar ordinal 17 and represents
source operation 11. The scalarized store selects its true arm, checks the
address and computes the masked value inside that check. The expression
record alone has no top-level schedule.

| Owner | Evidence and action |
|---|---|
| Source cell and finite adapter | Match original and stage store, bit width, site, pointer, exact cell tag and checked payload. Require the true literal and identical arms. |
| StageLowering | From the cached completed bitfield follow only direct successful payload links to the enclosing store. Supply that store to the existing schedule, invocation, order and dominance tests. |
| CheckMapping | Derive the chain independently from the original store and recorded rewrite. Check the sealed records against that chain, then use the existing edge and register checks. |
| Verification | Read a merged field after a branch, corrupt the schedule, checked address, parent and continuation, test cancellation and work exhaustion. Reject an altered witness during independent mapping. |

For a successful demand the predicate is the conjunction of identity,
unconditional selection, ordered successful checks, completed containment,
same invocation, dominance and within-block order. Only the payload flows
through each check. The failure block never rejoins. An initialization
companion adds one outer check before the address check. Each derivation
borrows at most two check records and one statement, with no retained state.
Charge record inspections and variable-length source comparisons to the
existing budget. The control graph and lifetime of all files are unchanged.

## Export of checked aggregate snapshots

The source owner checks the typed load, its exact address, point, member
expansion and private copy chain. StageProjection exposes the pointer as the
operand of the derived effect. Sparse AD excludes this transport. The exporter
borrows these owners and the existing occurrence schedule.

| Occurrence | Action | Required independent evidence |
|---|---|---|
| Original load wrapper | Demand its true literal arm and optional initialization check | Unique original statement, checked source site, exact guarded tail |
| Derived effect | Compare the evaluated word against the registered tag and take success or poison | Actual pointer register, integer constant, BOOL comparison, both successors and forced failure read |
| Same-type copy | Require its earlier scheduled operand without recomputation | No output register or own instructions, original load and dominating source occurrence |
| Private store | Demand optional initialization then destination equality before completing transfer | Source target, exact guarded payload, matching schedule and checked dominating operand |

No new persistent storage or public opcode is needed. The address test owns
one temporary BOOL and the existing two-instruction failure path. The
occurrence records failure, test, success and failure blocks. Other transport
nodes use the existing no-result representation. Inspect a bounded chain of
original nodes and at most two guards, charging work before schedule walks.
Use the existing register, instruction, block, stack and occurrence limits.
Reject unknown aggregate roles before assigning a primitive. Preserve the
source program on refusal and keep unfinished output private.

Acceptance uses an actual three-stage load, later mutation, copy and store,
including observed members through the fixed SDK, changed source and target
evidence, exhaustion and cancellation, and prior verified programs.

## K19 private record sizes

The complete source producer and independent source checker own ABI layout,
closed uses, formal and effect provenance per SourcePrecision K19/K20.
Only their bound original graphs reach this lane. Each exporter independently
marks authenticated singleton finite read/store paths back through exact
same-word transfers to original size constants. Never follow a private phi
or an opaque entry. Preserve the original guard order and read before use.

| Owner | Contract |
|---|---|
| SourceLowering | Encode marked magnitudes in canonical ASCII decimal in the existing length-delimited SDK STRING representation. Assignment transfers bytes. Checked reads retain original guard failures. |
| CheckMapping | Reconstruct admission independently. Check the exact bytes, payload register edges and original read guards. Require string inequality then BOOL to int, in source order. |
| Lifetime | Prepay one byte per graph slot plus header and bounded scratch per emitter and per local check. Release with the numeric mapping or checker invocation. No shared cache. |
| Failure | Reject invalid graph incidence, dynamic values, noncanonical text, overflow, altered spans, unauthorized reads, cancellation or exhausted work before publication. |

Decimal decoding by successive multiply by ten and addition is a left inverse
on 0 through 18446744073709551615. Distinct values have distinct byte strings,
including equal low words. The two pure instructions for comparison are
SDK 63 and 8. No external STRING input can supply a size. No charge, tangent,
model status, control decision or mutation of a source value is inferred.

## Scheduled literal output proof

The source authority and its independent complete wiring check own K12,
K13 and K24. For a singleton FILE read of an authenticated empty-path
ABI cell, use the existing scheduled definition and existing failure
blocks. Its checked payload and entry are source witnesses with three
absent output fields. The literal selector selects the checked arm only.
The checker must derive the original cell, type, site, predicate and
payload from the source, verify all links and reject a numerical consumer.

| Original demand | Required target witness |
|---|---|
| ABI entry | Exact source object and empty path, unchanged record and no instruction |
| FILE view | Original identity and singleton base, address check and existing support failure before payload |
| Stream format | Exact ground STRING, original non-null guard if indirect and initialized read before success |
| Scheduled call | Original ordered arguments, a local int definition with the exact checked literal length |

The K13 grammar has only ASCII bytes 1 through 127 excluding percent.
By induction on the string, the empty format emits zero bytes. Appending
one permitted byte adds one literal byte, introduces no conversion and
cannot terminate the format. For n below 1024 the n output bytes and
one terminator fit the 1024 byte buffer and n fits int. This proves the
successful numerical observation only. The native host still reserves
space and performs the actual private call. The worker does not invent
a pointer tag or a callback. Reuse existing bounded occurrence, guard,
STRING and instruction storage. Charge proof traversal before admission.
No change to execution state, scheduling, ownership or SDK ABI.

## Diagnostic state in consecutive calls

| Owner | Invariant |
|---|---|
| Source | The previous call's successful counter is the joined value of its conditional update. The current call selects that counter or its increment. |
| Lowering | A state read can rematerialize the checked field on distinct lazy arms. The source diagnostic must be complete on the path. Its payload is available only through the successful ordered guard chain, with exact field and source identity. No sibling register crosses the split. |
| Mapping | Follow the payload and guard ancestry back to the same completed scheduled source. Check dominance and exact decoded operands separately. |
| Lifetime | Use existing charged occurrence rows, not a second mutable counter. Preserve instruction, block, storage and execution limits. |
| Verification | A bounded branch model checks failed, bypass and completed reads. Two successive calls reproduce the rejected unsigned count. Connected mapping, refused substitutions and fixed SDK outcomes check the implementation. |

Rebuilding the field alone multiplied selector and guard paths beyond 4096
blocks at six calls. In a chained diagnostic, also retain the successful
joined count and the Truth conversion that precedes its split. Follow only
payload edges of the owner's checked loads to the literal true wrapper.
A selector arm does not dominate that wrapper. Reuse requires the scheduled
diagnostic itself or its scheduled result field, then the normal order and
dominance checks. Fall back to a fresh checked field only when its original
effect can be reused. The independent visitor verifies the path from the
owning wrapper back down through the guards and the actual target region.

## Private numeric array initializers

| Owner | Contract |
|---|---|
| Source checker | The original flat numeric shape, exact operands and scalar leaf rewrites (including omitted zeros) are checked before export. |
| Lowering | Visit the existing bounded operand list in order. Record a completed nonnumeric occurrence. A later private store follows the same address guard as the adapter, with initializer-specific provenance. |
| Mapping | Derive operands from original source and matched projection. Reconstruct guard origin and destination. Require the preceding occurrence, exact operand order and no numeric output. |
| Limits | Use the existing selected-operand window and the same occurrence and instruction accounting. Scalar incidence stays at three. No array storage or SDK extension. |
| Evidence | Full, partial and empty initializers, destination and ordering mutations, prior snapshot regressions, fixed SDK points and boxes. |

The leaf wrapper is a pure transfer. The source checker owns array layout and
leaf resolution. Recheck the identity of its checked rewrite and forbid sibling
arm register reuse. Do not rematerialize stores or bypass scalar checks.

## Original predecessor index

| Phase | Owner and representation |
|---|---|
| Count | StageLowering counts original source edges with the existing control checks. Build the per-head declaration list in original order. |
| Index | After the head list is complete its cursor can become NONE to designate a shared order. Verify identical strictly increasing sequences and each admitted edge count. Reuse its edge cursor for the ordinal. Other heads fill the existing edge array in declaration order. No second list or larger scratch window. |
| Use | Only a nonempty original edge interval can select a shared ordinal. Walk the original head declarations. Check the declaration and predecessor before emitting the original payload. Preserve flat result indexing, target order, status, cancellation and independent checking. |
| Test | Compare the two enumerations against the direct source relation, including differing orders and unreachable predecessors. Compare fixed-index traffic on the authenticated shape with unchanged limits and every prior program byte. |

## Irregular predecessor lookup

| Phase | Rule |
|---|---|
| Preparation | An individual declaration can use a binary lookup after a charged nondecreasing check. Retain one flag per declaration in the existing edge allocation. A row outside that allocation or with an inversion uses an ordered scan. |
| Consumption | A source with an empty edge interval yields nothing. Otherwise walk declarations in head order. A sorted row uses the leftmost match then every equal successor. A scan retains the original ordinal. Check the produced count against the source edge count. |
| Bounds | No additional file or array. Charge each visited item, including binary and linear lookup, under the current work limit. No change to source validation, scheduling, existing shared order, identity or publication. |
| Test | Check varying row length, order, duplicates, missing positions, sparse reachability and refusal. Compare enumeration against direct source traversal and the original shape with one removed predecessor. |

## Stage-specific terminal status proof

The independent vocabulary check follows the authority of the qualified
source stage and the complete observation inventory used by _occurrence_roots.
The source rematerialization checker validates the complete projected set
before handoff. The direct isolated checker uses the original graph itself.

| Stage | Mandatory authority | Additional condition |
|---|---|---|
| 0 and 1 | Original terminal and cell match the inventory | A projected copy, if present, must agree. A parameter boundary cannot supply a missing source value. |
| 2 | Original terminal and cell match the inventory | Evaluation must also preserve the terminal word in its projected graph. |
| Direct original | Same graph object with original terminal keys | No stage projection is inferred. |

Each seed enters the existing bounded FIFO after incidence validation.
Keep the word grammar, work charge per observation, scratch ownership,
release on refusal, and target codec checks unchanged.

## Phi scratch bands

Tables maps equal-width rows to bounded rectangular strips. Producers and
checkers build separate descriptors from their own offsets. The low bit
remains available for producer ordering. Only a full row with an allocated
descriptor can join a band. Empty rows take no space. The checker uses the
former head-list space for the two descriptor arrays and still rejects an
unqualified initial edge. Reservation, cursor order and serialized data
remain unchanged. A closed index invalidates every view.

## Instruction coordinates

SourceMap groups the four uint32 instruction coordinates for each node
into a single record in the original index. Check node bounds before joining
the record and field offsets. Retain separate arrays when a combined view
cannot represent the full admitted count. Nothing about the external source,
instruction or receipt identities depends on a scratch address.
