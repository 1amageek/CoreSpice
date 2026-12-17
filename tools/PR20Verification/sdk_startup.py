"""Measure fixed arm64 worker startup storage, without authorizing execution."""
import argparse
import hashlib
import json
from pathlib import Path
import stat
import struct

ARCHIVE = Path(__file__).resolve().parents[2] / ".verification/guarantee-completion-20261025"
ABI = ARCHIVE / "program-export/arena-admission-r1/admission.json"
ABI_DIGEST = "33eb6d142822392aec03ad6f4c44d65f29a5273a48a8538bbfd1656cdeff92e9"
STRIDES = dict(registers=8, constants=16, inputs=24, functions=24, blocks=40,
               instructions=24, phi_edges=16, roots=24, parameters=32, nodes=16, strings=1)
U32 = 2**32 - 1
U64 = 2**64 - 1


class Refusal(ValueError):
    """The available evidence cannot support a startup estimate."""


def require(condition, message):
    if not condition:
        raise Refusal(message)


def regular(path, maximum):
    require(path.resolve(strict=True) == path, "Aliased input")
    info = path.stat()
    require(stat.S_ISREG(info.st_mode) and 0 < info.st_size <= maximum, "Input extent")
    return info.st_dev, info.st_ino, info.st_size, info.st_mtime_ns, info.st_ctime_ns


def pinned_json(path, digest, maximum=65536):
    before = regular(path, maximum)
    with path.open("rb") as stream:
        data = stream.read(maximum + 1)
    require(len(data) == before[2] and before == regular(path, maximum)
            and hashlib.sha256(data).hexdigest() == digest, "Receipt identity")
    return json.loads(data)


def fixed_abi():
    profile = pinned_json(ABI, ABI_DIGEST, 131072)
    old = Path(profile["worker"]["path"]).parents[2]
    for row in [profile["worker"], *profile["sourcePins"]]:
        f = Path(row["path"])
        if f.is_relative_to(old):
            f = ARCHIVE / f.relative_to(old)
        require(f.stat().st_size == row["bytes"], "Fixed SDK size")
        with f.open("rb") as stream:
            require(hashlib.file_digest(stream, "sha256").hexdigest() == row["sha256"],
                    "Fixed SDK identity")
    return profile


def align(size):
    return (size + 7) & ~7


def scan(program, tables, cancelled=lambda: False):
    """Consume the exact canonical export once, including alignment and strings."""
    path = Path(program["path"])
    before = regular(path, 2**31)
    require(before[2] == program["bytes"] == tables["bytes"], "Program size")
    digest = hashlib.sha256()
    buffer = bytearray(65536)
    view = memoryview(buffer)
    types = [0] * 4
    total = squares = peak = 0
    counts = {}
    with path.open("rb", buffering=0) as stream:
        def read(n):
            if cancelled():
                raise InterruptedError("Cancelled SDK startup scan")
            piece = view[:n]
            require(stream.readinto(piece) == n, "Truncated program")
            digest.update(piece)
            return piece

        header = bytes(read(248))
        magic, version, size, length, flags, descriptor, raw, state = struct.unpack_from("<8sIIQIIII", header)
        require((magic, version, size, length, flags, descriptor, raw, state) ==
                (b"OSDIPR1\0", 1, 248, before[2], 1, 0, 11, 0), "Fixed BSIM4 header")
        cursor = 248
        for i, (name, stride) in enumerate(STRIDES.items()):
            start, count, width = struct.unpack_from("<QII", header, 72 + 16*i)
            require(start == align(cursor) and width == stride and
                    start + count*stride <= length, "Section geometry")
            if start > cursor:
                require(not any(read(start - cursor)), "Nonzero section padding")
            counts[name] = count
            left = count
            while left:
                rows = min(left, len(buffer) // stride)
                chunk = read(rows * stride)
                if name == "registers":
                    for kind, reserved in struct.iter_unpack("<II", chunk):
                        require(1 <= kind <= 4 and reserved == 0, "Register kind")
                        types[kind-1] += 1
                elif name == "blocks":
                    for first, edges in struct.iter_unpack("<12xII20x", chunk):
                        require(first + edges <= program["sections"]["phi_edges"], "Phi span")
                        total += edges
                        squares += edges * edges
                        peak = max(peak, edges)
                left -= rows
            cursor = start + count*stride
        require(cursor == length and stream.tell() == length, "Program extent")
    require(before == regular(path, 2**31) and digest.hexdigest() == program["sha256"],
            "Program identity")
    require(counts["nodes"] == raw and counts["functions"] == 3 and
            counts == program["sections"] == tables["sections"], "Section counts")
    rows = sum(counts.values()) - counts["strings"]
    require(rows == tables["cumulativeRows"] == program["cumulativeRows"], "Row counts")
    require(total == counts["phi_edges"] == tables["phiEdges"]
            and peak == tables["maximumPhiEdgesPerBlock"]
            and squares == tables["sumSquaredPhiEdges"] <= U64, "Phi census")
    return dict(sections=counts, registerTypes=types, stage=peak,
                duplicateComparisons=(squares-total)//2, programBytes=length,
                programSHA256=digest.hexdigest(), scannedBytes=cursor)


def identity_size(registers):
    require(0 <= registers <= (U32-32)//2, "Identity capacity")
    capacity = 2*registers + 32
    slots = 2 << (capacity-1).bit_length()
    require(slots <= U32, "Identity slot overflow")
    return capacity + 1, slots


def storage(profile, census, active, setup_bytes):
    c = census["sections"]
    raw, registers, blocks = c["nodes"], c["registers"], c["blocks"]
    require(type(active) is int and 0 <= active <= raw, "Active node count")
    require(type(setup_bytes) is int and 96 + 4*raw <= setup_bytes <= U64, "Setup size")
    entries, slots = identity_size(registers)
    roots, parameters, stage = c["roots"], c["parameters"], census["stage"]
    counts = dict(owners=registers, phi_blocks=registers, fact_index=parameters, model_peers=parameters,
                  dense=raw+1, topology=raw+1, input_simulation=c["inputs"], predecessors=blocks,
                  control_colors=blocks, control_nodes=blocks, control_stack=blocks, values=registers,
                  value_limbs=census["registerTypes"][0], root_values=roots, root_limbs=roots,
                  stage_values=stage, stage_limbs=stage, candidate_q=raw, q_limbs=raw, math_limbs=28,
                  identity_slots=slots, identity_entries=entries, identity_limbs=entries,
                  range_values=registers, range_roots=roots, range_stage=stage,
                  range_coordinates=active+1, range_limbs=active+1)
    ledger = {}
    for row in profile["allocationLedger"]:
        name = row["name"]
        request = counts[name] * row["strideBytes"]
        ledger[name] = profile["abi"]["arenaBlock"] + align(max(request, 1))
    require(ledger.keys() == counts.keys(), "Incomplete ABI ledger")
    result = dict(census, workerSHA256=profile["worker"]["sha256"], sdkRevision=profile["sdkSourceCommit"],
                  precisionBits=192, activeCount=active, setupBytes=setup_bytes,
                  arenaExtents=ledger, workerAuthorized=False)
    for mode, vectors, matrices in (("point", 6, 2), ("range", 4, 4)):
        arena = sum(v for k, v in ledger.items() if mode == "range" or not k.startswith("range_"))
        slab = 464
        for size in [census["programBytes"], setup_bytes] + [8*active]*4 + [8*raw]*vectors + [8*raw*raw]*matrices:
            slab = align(slab) + size
        require(arena <= U64 and slab <= 2**63-1, "Native extent overflow")
        result[mode] = dict(minimumExplicitArenaBytes=arena, mappingBytes=slab)
    return result


def inspect(outcome, digest, active, setup_bytes):
    record = pinned_json(outcome, digest)
    require(record["status"] == "passed-original-source-and-independent-export"
            and record["supervisorStatus"] == "passed" and record["workerFailure"] is None
            and record["runtime"]["cleanupConfirmed"] is True and record["runtime"]["finalOwnedLivePIDs"] == []
            and all(record[k] is True for k in ("originalSourceCheckerPassed", "freshSparseChecksPassed",
                                               "independentMappingPassed")), "No completed original export")
    require(record["sourceSummary"]["status"] == "passed"
            and record["sourceSummary"]["sourceProjectionQualified"] is True
            and record["accounting"]["noRefund"] is True
            and record["continuationCursor"] == record["accounting"]["completedSupervisorCursor"] + record["postWork"],
            "Unverified source or accounting")
    authority = record["invocationProfile"]
    attempt = outcome.parent / "attempt-r1"
    require(Path(authority["path"]) == attempt / "invocation-profile.json", "Unexpected invocation")
    invocation = pinned_json(Path(authority["path"]), authority["sha256"])
    summary = record["exportSummary"]
    require(summary["independentStatus"] == "passed-independent-connected-original-occurrence-mapping"
            and len(summary["sparseStages"]) == 3, "Missing independent mapping")
    streams = invocation["export"]["streams"]
    require(len(streams) == 3, "Missing sparse streams")
    for index, item in enumerate(summary["sparseStages"]):
        sparse = item["sparse"]
        require(item["stage"] == index and sparse["status"] == "passed-conditional-source-AD-stream"
                and all(sparse[key] == streams[index][key] for key in ("sha256", "bytes")),
                "Sparse stream mismatch")
    require(Path(invocation["exportOutput"]) == attempt / "export-output" and
            Path(summary["program"]["path"]) == attempt / "export-output/program.program",
            "Program outside accepted run")
    profile = fixed_abi()
    census = scan(summary["program"], summary["tables"])
    result = storage(profile, census, active, setup_bytes)
    return dict(result, outcomeSHA256=digest, continuationCursor=record["continuationCursor"])


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("outcome", type=Path)
    parser.add_argument("sha256")
    parser.add_argument("--active", type=int, required=True)
    parser.add_argument("--setup-bytes", type=int, required=True)
    args = parser.parse_args()
    print(json.dumps(inspect(args.outcome, args.sha256, args.active, args.setup_bytes), indent=2))
