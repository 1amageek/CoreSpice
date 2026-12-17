"""Verify the saved R50 interruption and its first low-disk observation."""
import json
import os
from pathlib import Path
import sys
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from successor_r47 import CHANGES, HERE, REVIEW, RUN, verify
from successor_r48 import UPDATES
from successor_r49 import NEXT, NATIVE
from successor_r50 import DISK

OUTCOME = "1362ce9fb0621197770b4fa7c74888f393e1158c38ff8ac65cdfde0519f7ed61"
SUPERVISOR = "66bfc6f8c55826f04fb5c8e0b3dab3eca79f539111ff9e8c47cdb902c2b7a9f3"
SAMPLES = "9ffdb4df6791cfc5da87ad6d2e0506bb8d8e07f4cbafcbfc3f49864f6d98538c"
ADMISSION = "295a53d3a794fdae73ba485b9136aa60c479804aad8bbced3aa36e08c6860f1a"


def validate_samples(path, supervisor):
    count = peak = previous = 0
    crossing = None
    with path.open('rb') as stream:
        while line := stream.readline(65537):
            assert len(line) <= 65536 and count < supervisor['sampleCount']
            row = json.loads(line)
            count += 1
            assert row['group'] == supervisor['ownedPGID']
            assert previous <= row['seconds'] <= supervisor['seconds']
            previous = row['seconds']
            peak = max(peak, row['rssBytes'])
            if crossing is None:
                assert row['group'] in row['livePIDs'] and 0 <= row['rssBytes'] <= supervisor['rssStopBytes']
                assert previous <= supervisor['cleanupSignals'][0]['seconds'] and row['freeBytes'] >= 0
                if row['freeBytes'] < supervisor['diskFloorBytes']:
                    crossing = row
    assert count == supervisor['sampleCount'] and peak == supervisor['sampledGroupPeakRSSBytes']
    assert crossing is not None and crossing['freeBytes'] == 5023780864
    assert row['livePIDs'] == [] and row['rssBytes'] == 0
    print('First low sample', crossing)


def replay():
    if not __debug__:
        raise RuntimeError('Assertions required')
    run = RUN.with_name('original-export-r50')
    review = REVIEW.with_name('pr20-r50')
    attempt = run / 'attempt-r1'
    samples = attempt / 'actual-original-export.samples.jsonl'
    verify(run / 'outcome-metadata-r1.json', OUTCOME)
    verify(attempt / 'actual-original-export.json', SUPERVISOR)
    verify(samples, SAMPLES)
    verify(run / 'supervisor-r4.py', NATIVE)
    source = HERE / 'review/final_check.py'
    text = source.read_text()
    for old, new in CHANGES + UPDATES + NEXT + DISK:
        text = text.replace(old, new)
    assert text == (review / 'final_check.py').read_text()
    scope = {}
    with patch.dict(os.environ, z=str(run), v=str(RUN.with_name('original-export-r49')), r=str(review),
                    d=str(review / 'matched'), group37='49906', a37=ADMISSION):
        exec(compile(text, str(source), 'exec'), scope)
    s, record = scope['s'], scope['record']
    validate_samples(samples, s)
    worker = attempt / 'worker-output'
    for name, key in [('phase-work', 'phaseWork'), ('source-observations', 'completedSourceObservations'),
                      ('failure', 'workerFailure')]:
        f = worker / (name + '.json')
        assert f in scope['outputs'] and json.loads(f.read_bytes()) == record[key]
    assert scope['exact'](s['innerWork']) == worker / 'work.json'
    work = json.loads((worker / 'work.json').read_bytes())
    assert work == {k: record['phaseWork'][k] for k in ('status', 'cumulativeWork', 'maximumWork')}
    assert not (worker / 'qualification.json').exists()
    assert not (attempt / 'export-output/program.program').exists()

    def require(ok, detail):
        if not ok:
            raise ValueError(detail)

    stop = HERE / 'r50_stop.py.inc'
    checks = dict(HERE=run.with_name('original-export-r51'), require=require, FINAL=29470251719747,
                  PRIOR_SUPERVISOR=record['supervisor'], SUPERVISOR_SHA=NATIVE)
    exec(compile(stop.read_text(), str(stop), 'exec'), checks)
    rejected = 0
    for name, value, mutations in [
        ('check_stop', record, dict(workerFailure=None, phaseWork=None, sourceStages=[], sourceSummary=None,
             completedSourceObservations=None, exportSummary={}, SDKRuns=1, continuationCursor=0, postWork=0,
             accounting=dict(record['accounting'], workerCursor=None))),
        ('check_stop', record, dict(workerFailure=dict(record['workerFailure'], position={}))),
        ('check_supervisor', s, dict(primaryFailure={}, cleanupSignals=[], savedInnerCursor=None, innerWork=None,
             accountingCursor=s['maximumWork'], sampleCount=1, unknownInnerExtraUpperBound=0,
             supervisorChargedWork=0, finalOwnedLivePIDs=[49906], diskFloorBytes=1))]:
        check = checks[name]
        check(value)
        for key, altered in mutations.items():
            try:
                check(dict(value, **{key: altered}))
            except ValueError:
                rejected += 1
                continue
            raise AssertionError(f'Accepted false {key}')
    print('Rejected', rejected, 'false saved interruption claims')


if __name__ == '__main__':
    replay()
