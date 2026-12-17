"""Replay the interrupted first source prefix and challenge its boundaries."""
from contextlib import redirect_stdout
from io import StringIO
import json
import os
from pathlib import Path
import sys
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from materialize import verify
from partial_review import interrupted_review
from stage_sections import RUN, REVIEW_DIR

OUTCOME = '5b02e91b432735404b556035d5e01badb6179a0a7ecdeb1be3617084c5e59bb4'
SUPERVISOR = '527ae6b78d106856954bf3989016d68529a4ae061e1aa20bf7d86d798742f41b'
SAMPLES = '6bb80577e7b56e812842a46ad839ba3464b0991107f03a00a66373cbc6c1c1a1'
ADMISSION = '6707632ccaed9f4738a322f8e5278fe140ef54407774aa1dbb4fe84a1ae77021'
REVIEW = '8d8bd160f0b3a67634793a961f3b4b1a40927de5da983dc54677bcf1c8071ab3'
STDOUT = 'ad0f8057537037ed5ff698efed4d7376073bf3e9d00a701e1791391338d377e0'


def replay():
    if not __debug__:
        raise RuntimeError('Assertions required')
    run = RUN.with_name('original-export-r51b')
    attempt = run / 'attempt-r1'
    verify(run / 'outcome-metadata-r1.json', OUTCOME)
    verify(attempt / 'actual-original-export.json', SUPERVISOR)
    verify(attempt / 'actual-original-export.samples.jsonl', SAMPLES)
    verify(attempt / 'actual-original-export.stdout', STDOUT)
    source = REVIEW_DIR / 'final_check.py'
    verify(source, REVIEW)
    code = compile(interrupted_review(source.read_text()), str(source), 'exec')
    with patch.dict(os.environ, z=str(run), v=str(RUN.with_name('original-export-r50')),
                    r=str(REVIEW_DIR), d=str(REVIEW_DIR / 'matched'), group37='97436', a37=ADMISSION):
        scope = {}
        exec(code, scope)
        assert scope['returned'] == [0] and scope['produced'] == [0]
        assert scope['crossing']['freeBytes'] == 5341601792
        assert scope['record']['continuationCursor'] == 31893306754073
        lines = (attempt / 'actual-original-export.stdout').read_bytes().splitlines()
        event = json.loads(lines[-1])
        assert event['stage'] == 'producer-start-stage-1' and event['status'] == 'started'
        assert event['work'] == scope['s']['lastObservedInnerCursor']
        original = json.loads
        cases = [('sourceReceiptFacts', []), ('sourceSummary', {}), ('sourceStages', []),
                 ('workerFailure', {}), ('phaseWork', {}), ('completedSourceObservations', {}),
                 ('SDKRuns', 1), ('exportSummary', {}), ('continuationCursor', 0),
                 ('cleanupConfirmed', False), ('savedInnerCursor', 0), ('sampleCount', 0),
                 ('diskFloorBytes', 0), ('unknownInnerExtraUpperBound', 0),
                 ('noProducer', None), ('noChecker', None), ('extraChecker', None),
                 ('wrongCount', None), ('wrongDigest', None)]
        for key, value in cases:
            def load(data):
                obj = original(data)
                if not isinstance(obj, dict):
                    return obj
                if obj.get('ownedPGID') == 97436 and key in obj:
                    obj[key] = value
                if obj.get('continuationCursor') == 31893306754073 and 'accounting' in obj:
                    first = obj['sourceStages'][0]
                    if key == 'noProducer':
                        del first['producer-completed-stage']
                    elif key == 'noChecker':
                        del first['projection-stage']
                    elif key == 'extraChecker':
                        obj['sourceStages'][2]['projection-stage'] = first['projection-stage']
                    elif key == 'wrongCount':
                        first['projection-stage']['candidatePairs'] = 0
                    elif key == 'wrongDigest':
                        first['projection-stage']['checked']['scheduledNonvalueDeclarationDigest']['sha256'] = '0'*64
                    elif key in obj or key == 'exportSummary':
                        obj[key] = value
                return obj
            with patch.object(json, 'loads', load), redirect_stdout(StringIO()):
                try:
                    exec(code, {})
                except AssertionError:
                    continue
                raise AssertionError(f'Accepted false {key}')
        print('Rejected', len(cases), 'false interrupted source claims')


if __name__ == '__main__':
    replay()
