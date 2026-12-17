"""Review both closed attempts and inject faults only into decoded test copies."""
from contextlib import redirect_stdout
import io
import json
import os
from pathlib import Path
import sys
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from successor_r47 import CHANGES, HERE, RUN, REVIEW, REFERENCE, verify, OUTCOME


def replay():
    if not __debug__:
        raise RuntimeError("Assertions are required for verification")
    verify(REFERENCE / 'outcome-metadata-r1.json', OUTCOME)
    verify(RUN / 'outcome-metadata-r1.json', 'e9aaec026863d8f62b7f2028a264385a1031ac7335e3f1772853fc35d8545537')
    source = HERE / 'review/final_check.py'
    text = source.read_text()
    old = dict(z=str(REFERENCE), v=str(REFERENCE.parent/'original-export-r45'),
               r=str(REVIEW.parent/'pr20-r46'), d=str(REVIEW.parent/'pr20-status-e7c1052/matched'),
               group37='81991', a37=json.loads((HERE/'r46.json').read_bytes())['admission'])
    with patch.dict(os.environ, old):
        # R46 froze ten projected files. Keep its exact pre-SourceMap guard count.
        exec(compile(text.replace('212', '211'), str(source), 'exec'), {})
    for before, after in CHANGES:
        text = text.replace(before, after)
    code = compile(text, str(source), 'exec')
    current = dict(z=str(RUN), v=str(REFERENCE), r=str(REVIEW), d=str(REVIEW/'matched'),
                   group37='6151', a37='57a4077e455d3a4eb0e5e684583d0d4caf77ec205cdc25425b68a4ab6bf569dc')
    with patch.dict(os.environ, current):
        exec(code, {})
        original = json.loads
        for field, value in [('SDKRuns', 1), ('releaseQualified', True), ('globalQualification', True),
                             ('supervisorReason', 'inner-nonzero'), ('sourceSummary', {'status': 'passed',
                             'sourceProjectionQualified': True}), ('phaseWork', {}), ('continuationCursor', 0),
                             ('accounting.workerCursor', 1), ('accounting.unknownInnerExtraUpperBound', 0),
                             ('accounting.conservativeGap', 0), ('accounting.completedSupervisorCursor', 0),
                             ('completedSourceObservations.ADQualified', True),
                             ('completedSourceObservations.stages', [])]:
            def load(data):
                obj = original(data)
                if isinstance(obj, dict) and obj.get('continuationCursor') == 23551479687170 and 'accounting' in obj:
                    parts = field.split('.')
                    target = obj if len(parts) == 1 else obj[parts[0]]
                    target[parts[-1]] = value
                return obj

            with patch.object(json, 'loads', load), redirect_stdout(io.StringIO()):
                try:
                    exec(code, {})
                except AssertionError:
                    continue
                raise AssertionError(f'Accepted false {field}')
        print('Rejected thirteen false partial claims')


if __name__ == '__main__':
    replay()
