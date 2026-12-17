"""Replay the recorded head-7 shape, without inferring reachability or time."""
from array import array
from collections import Counter
from pathlib import Path
import hashlib
import json
import os
from setup_path import Tables, root
from Budget import Budget
from ProgramExport.FileIndex import FileIndex
from layout import rows

source = root / ".verification/runs/20261214-review/pr20-lookup-7d61559/edges.bin"
os.chdir(source.parent)
offsets = array("I", [0])
selected = []
predecessors = None
with source.open("rb") as stream:
    digest = hashlib.file_digest(stream, "sha256").hexdigest()
assert digest == "92fa1bd81c6d67efc364bd86b585d5b10753de3b1b3e2e0512c6a8ccac9bb754"
for node, head, operands in rows():
    if head == 7:
        if predecessors is None:
            predecessors = operands
        assert operands == predecessors
        selected.append(len(offsets)-1)
    offsets.append(offsets[-1]+len(operands))

assert len(selected) == 2676 and len(predecessors) == 2294
assert len(set(predecessors)) == len(predecessors)
tags = array("I", [0]) * (len(offsets)-1)
budget = Budget(500_000_000)
Tables.plan_phi_tiles(offsets, tags, len(tags), budget)
heights = Counter(tags[row] >> 6 for row in selected)
assert 0 not in heights
# Simulate only the values array, aligned at zero and initially cold.
# The real index also has other users, a nonzero offset and a reached subset.
from functools import lru_cache
@lru_cache(maxsize=FileIndex.PAGE_COUNT)
def old(page):
    return page
@lru_cache(maxsize=FileIndex.PAGE_COUNT)
def new(page):
    return page

seen = bytearray(offsets[-1])
width = len(predecessors)
for column in sorted(range(width), key=predecessors.__getitem__):
    for row in selected:
        begin = offsets[row]
        slot = Tables.phi_address(begin, width, tags[row], column, budget)
        assert 0 <= slot < len(seen) and not seen[slot]
        seen[slot] = 1
        old((begin+column)*4//FileIndex.PAGE_BYTES)
        new(slot*4//FileIndex.PAGE_BYTES)
assert sum(seen) == len(selected)*width
print(json.dumps(dict(inputSHA256=digest, totalRows=len(tags), totalWords=offsets[-1],
    checkedWords=sum(seen), heights=dict(heights), oldModeledMisses=old.cache_info().misses,
    newModeledMisses=new.cache_info().misses)))
