"""Exercise the generated supervisor with a real isolated process group."""
import hashlib
import json
from pathlib import Path
import subprocess
import sys
import tempfile

here = Path(__file__).resolve().parents[1]
root = here.parents[3]
sys.path.insert(0, str(here))
from supervisor_source import native_supervisor


def fact(file):
    data = file.read_bytes()
    return dict(path=str(file), bytes=len(data), sha256=hashlib.sha256(data).hexdigest())


def trial(directory, script, case):
    work = directory / 'work.json'
    profile = directory / 'profile.json'
    profile.write_text(json.dumps(dict(maximumWork=20000, carriedWork=100)))
    prefix = directory / 'sample'
    task = """import json,sys,time
from pathlib import Path
time.sleep(1 if sys.argv[1]=='normal' else 20)
Path(sys.argv[2]).write_text(json.dumps(dict(status='passed', cumulativeWork=120, maximumWork=20000)))
"""
    worker = fact(profile)
    cmd = [sys.executable, '-B', '-c', task, case, str(work), '--profile', str(profile),
           '--profile-sha256', worker['sha256']]
    wall = 2 if case == 'wall' else 30
    offer = 30000000
    entry = dict(schema='task-local-full-binding-supervisor-v1', work=dict(supervisorAllowance=offer,
                 maximumWork=offer+20000, carriedCursor=100, priorConservativeGap=100, innerWorkFile=str(work)),
                 invocationProfile=worker, command=cmd, cwd=str(directory), prefix=str(prefix),
                 selectedMaximumWallSeconds=wall, timeoutSeconds=wall, sampleSeconds=.2,
                 diskFloorBytes=5<<30, selectedDiskFloorBytes=5<<30, rssStopBytes=1 if case=='rss' else 8<<30)
    admission = directory / 'admission.json'
    admission.write_text(json.dumps(entry))
    result = subprocess.run([sys.executable, '-B', str(script), '--admission', str(admission),
                             '--sha256', fact(admission)['sha256']], timeout=55, capture_output=True)
    if not prefix.with_suffix('.json').is_file():
        raise RuntimeError(result.stderr[-1200:])
    record = json.loads(prefix.with_suffix('.json').read_bytes())
    assert record == json.loads(result.stdout)
    assert record['cleanupConfirmed'] and not record['secondaryFailures'] and not record['finalOwnedLivePIDs']
    assert record['supervisor'] == fact(script)
    assert record['sampledGroupPeakRSSBytes'] > 0 and record['exactChildPeakRSSBytes'] > 0
    assert record['sampleCount'] >= 2
    if case == 'normal':
        assert result.returncode == 0 and record['status']=='passed' and not record['cleanupSignals']
        assert record['accountingCursor']==120+record['supervisorChargedWork']
    else:
        assert result.returncode == 1 and record['status']=='failed'
        assert record['reason']=={'rss':'sampled-rss-stop', 'wall':'timeout'}[case], record['reason']
        assert record['cleanupSignals'][0]['status']=='sent'
        assert record['accountingCursor']==offer+20000 and record['savedInnerCursor'] is None
    print(case,record['status'],record['reason'],record['sampleCount'],record['cleanupConfirmed'],flush=True)


if __name__ == '__main__':
    source = (here/'control/supervisor-r4.py').read_text().replace('@WORKSPACE@', str(root))
    with tempfile.TemporaryDirectory() as tmp:
        base = Path(tmp).resolve()
        script = base / 'supervisor-r4.py'
        script.write_text(native_supervisor(source))
        print(fact(script)['sha256'], flush=True)
        for case in ('normal', 'rss', 'wall'):
            folder = base / case
            folder.mkdir()
            trial(folder, script, case)
