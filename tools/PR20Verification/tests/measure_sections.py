"""Compare scratch high water during packing only, using synthetic payloads."""
import hashlib
import importlib.util
import json
import os
from pathlib import Path
import shutil
import struct
import sys
import tempfile
import time

sys.path.insert(0, os.environ['pr'])
from Budget import Budget

HERE = Path(__file__).resolve().parents[1]
pinned = Path(sys.argv[1]).read_bytes()
if not __debug__ or hashlib.sha256(pinned).hexdigest() != 'ea51c6fa4034ddceda1d939c05358d4b53b225ee57993cac73cf30cf08d6fcdb':
    raise ValueError('Require R50 scratch geometry')
counts = json.loads(pinned)['counts']
size = 1015594862
floor = 5 * 2**30 + 64 * 2**20


def load(path, name):
    spec = importlib.util.spec_from_file_location(name, path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def pack(module, root):
    if shutil.disk_usage(root).free < floor + 2*size:
        raise RuntimeError('Insufficient space for isolated measurement')
    destination = root / 'synthetic'
    budget = Budget(2**34)
    writer = module.Tables(root / 'sections', budget, module.ExportLimits(size, 2**27, 2**22, 0))
    peak = checks = 0

    def sample():
        nonlocal peak, checks
        checks += 1
        allocated = sum(os.fstat(s.fileno()).st_blocks for s in writer.files.values() if not s.closed)
        if destination.exists():
            allocated += destination.stat().st_blocks
        peak = max(peak, allocated * 512)
        if shutil.disk_usage(root).free < floor:
            raise RuntimeError('Storage floor crossed')

    def observe():
        if (budget.used - observe.last) >= 2**22:
            sample()
            observe.last = budget.used
        return False

    observe.last = 0
    try:
        # Isolate the actual finish/close path. Do not interpret this payload.
        for name, fmt in module.SECTIONS:
            writer.counts[name] = counts[name]
            left = counts[name] * struct.calcsize('<' + fmt)
            block = hashlib.shake_256(name.encode()).digest(65536)
            while left:
                if left % (16*2**20) < len(block):
                    sample()
                n = min(len(block), left)
                assert writer.files[name].write(block[:n]) == n
                left -= n
            writer.files[name].flush()
        writer.rows = sum(counts.values()) - counts['strings']
        sample()
        budget.cancelled = observe
        start = time.monotonic()
        fact = writer.finish(destination, bytes(32))
        sample()
    finally:
        writer.close()
    seconds = time.monotonic() - start
    with destination.open('rb') as stream:
        assert hashlib.file_digest(stream, 'sha256').hexdigest() == fact['sha256']
    assert destination.stat().st_size == fact['bytes'] == size
    retained = sum(f.stat().st_blocks * 512 for f in writer.directory.iterdir())
    return dict(peakSampledBytes=peak, retainedSectionBytes=retained, samples=checks,
                seconds=seconds, sha256=fact['sha256'], work=budget.used,
                outputOffer=fact['storageOfferBytes'])


results = []
for name, path in [('original', HERE / 'candidate/Tables.py'), ('proposed', Path(sys.argv[2]) / 'Tables.py')]:
    with tempfile.TemporaryDirectory(dir=Path.cwd()) as scratch:
        result = pack(load(path, name), Path(scratch))
        print(json.dumps({name: result}), flush=True)
        results.append(result)
old, new = results
assert all(old[k] == new[k] for k in ('sha256', 'work', 'outputOffer'))
assert old['retainedSectionBytes'] >= size-248 and new['retainedSectionBytes'] == 0
assert new['peakSampledBytes'] < old['peakSampledBytes']
