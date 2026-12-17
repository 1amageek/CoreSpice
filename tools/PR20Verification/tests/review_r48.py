"""Check a complete source qualification followed by a failed group sample."""
from contextlib import redirect_stdout
import io
import json
import os
from pathlib import Path
import sys
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from successor_r47 import CHANGES, HERE, RUN, REVIEW, verify
from successor_r48 import UPDATES


def replay():
    if not __debug__:
        raise RuntimeError("Assertions required")
    run = RUN.with_name('original-export-r48')
    review = REVIEW.with_name('pr20-r48')
    verify(run / 'outcome-metadata-r1.json', '8806239bb3db8490004b551005d6383514c42db290cc350861ad7cf13724083a')
    source = HERE / 'review/final_check.py'
    text = source.read_text()
    for old, new in CHANGES + UPDATES:
        text = text.replace(old, new)
    code = compile(text, str(source), 'exec')
    with patch.dict(os.environ, z=str(run), v=str(RUN), r=str(review), d=str(review/'matched'),
                    group37='41595', a37='747e1320303194ae8a6cb5fff719f2217074d35b575bc74aaf04d07a887cf17a'):
        exec(code, {})
        original = json.loads
        for key, value in [('phaseWork', {}), ('workerFailure', {}), ('sourceSummary', None),
                           ('sourceStages', []), ('exportSummary', {}), ('SDKRuns', 1),
                           ('supervisorReason', 'disk-floor-stop'), ('continuationCursor', 0)]:
            def load(data):
                obj = original(data)
                if isinstance(obj, dict) and obj.get('continuationCursor') == 25974536460721 and 'accounting' in obj:
                    obj[key] = value
                return obj

            with patch.object(json, 'loads', load), redirect_stdout(io.StringIO()):
                try:
                    exec(code, {})
                except AssertionError:
                    continue
                raise AssertionError(f"Accepted false {key}")
        print('Rejected eight false interrupted export claims')


if __name__ == '__main__':
    replay()
