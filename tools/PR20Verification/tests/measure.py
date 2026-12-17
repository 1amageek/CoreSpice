"""Exercise actual phi edge writes and readback with deterministic payload IDs."""
from bench import Budget, FileIndex, Incidence, NONE, P, Slots
import json
import sys
import tempfile
import time

width = 2294
rows, columns = map(int, sys.argv[1:3])
assert 0 < columns <= width and rows > 0
order = tuple(range(8, 8 + width))
groups = [order] * rows
if 'irregular' in sys.argv:
    groups[-1] = order[1:]
budget = Budget(20_000_000_000)
with tempfile.TemporaryDirectory(dir='.') as tmp:
    idx = FileIndex(P(tmp), budget, 128 * 2**20)
    try:
        x = Incidence(groups, idx)
        x.reached_blocks = (7,) + order[:columns]
        slots = Slots()
        slots.reserve(('prefix',))
        x.configure_source_occurrences(slots, 0)
        for pred in order[:columns]:
            x.source_occurrence_edges[2*pred] = pred
        x.tangent = {}
        x.occurrence_blocks = None
        x.primal = range(rows)
        x.start = lambda edge: setattr(x, 'current', edge)
        x._occurrence_end = lambda *args, **kw: None
        class Output:
            counts = {'phi_edges': 0}
            def set_block_phi(self, *args):
                pass
            def row(self, section, at, pred, value, flag):
                assert section == 'phi_edges' and value // width == at and groups[at][value % width] == pred
                self.counts[section] += 1
        x.t = Output()
        def emit(payload, anchor, *args, **kw):
            kind, at, ordinal, source, declaration = anchor
            assert kind == 3 and declaration == at + 1 and payload == ordinal
            assert groups[at][ordinal] == source
            return at * width + ordinal
        x.emit_occurrence = emit
        slots.row = lambda index: (0,) * 12 + (index,)
        before = idx.metrics.copy()
        prior = budget.used
        begin = time.monotonic()
        x.emit_source_phi_edges(slots, 0)
        elapsed = time.monotonic() - begin
        assert x.t.counts['phi_edges'] == rows * columns - int('irregular' in sys.argv)
        print(json.dumps(dict(entries=x.t.counts['phi_edges'], seconds=elapsed,
              work=budget.used-prior, length=idx.length,
              **{k: idx.metrics[k]-before[k] for k in ('readBytes','writeBytes','evictions','flushes')})))
    finally:
        idx.close()
