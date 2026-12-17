"""Archive the already-reviewed fixed candidate on the admitted post-work owner."""
import argparse
import io
import json
import sys
import tarfile
from pathlib import Path

ROOT = Path('@WORKSPACE@')
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(ROOT/'tools/OfficialBSIM4Provider/SourcePrecision'))
from Budget import Budget, Refusal

def need(ok, message):
    if not ok: raise Refusal('original-export-root-freeze', message)

parser=argparse.ArgumentParser()
parser.add_argument('--admission-sha256',required=True)
parser.add_argument('--controls-sha256',required=True)
args=parser.parse_args()
need(all(type(value)is str and len(value)==64 and all(c in '0123456789abcdef'for c in value)for value in(vars(args).values())), 'Exact caller-selected prepared identities')

bootstrap = Budget(4*65536+1)
raw, admission_fact = bootstrap.read(HERE/'prepared-r1/admission.json',
    args.admission_sha256, maximum_bytes=65536)
bootstrap.charge(len(raw)); admission = json.loads(raw)
budget = Budget(admission['postAllowance'], used=bootstrap.used)
selection = admission['postAccounting']['rootArchiveSelection']
excluded = set(selection['excludedHistoricalCopies'])
selected = {}
for row in admission['guardFacts']:
    path = Path(row['path'])
    if not path.is_absolute(): path = ROOT/path
    path = path.resolve()
    if str(path) in excluded: continue
    if str(path) in selected:
        need(selected[str(path)]['bytes'] == row['bytes'] and selected[str(path)]['sha256'] == row['sha256'], 'Duplicate path denotes one exact immutable fact')
    selected[str(path)] = dict(row, path=str(path))
need(len(selected) == selection['entries'] and sum(row['bytes'] for row in selected.values()) == selection['payloadBytes'], 'Exact normalized archive selection')
tar_bytes = ((sum(512+512*((row['bytes']+511)//512) for row in selected.values())+1024+10239)//10240)*10240
budget.charge(tar_bytes)
archive_path = HERE/'prepared-r1/reviewed-source.tar'
observed = []
with tarfile.open(archive_path, 'x', format=tarfile.USTAR_FORMAT) as archive:
    for key in sorted(selected):
        expected = selected[key]; path = Path(key)
        data, fact = budget.read(path, expected['sha256'], maximum_bytes=1048576)
        need(fact == expected, 'Every archived source/control/native fact remains exact')
        info = tarfile.TarInfo(str(path.relative_to(ROOT)))
        info.mode = 0o644; info.size = len(data)
        archive.addfile(info, io.BytesIO(data)); observed.append(fact)
need(archive_path.stat().st_size == tar_bytes, 'Archive extent matches the admitted exact payload')
unused, archive_fact = budget.read(archive_path, retain=False, maximum_bytes=tar_bytes)
unused, script_fact = budget.read(Path(__file__).resolve(), retain=False, maximum_bytes=65536)
raw, qualification = budget.read(HERE/'qualification.json',
    '8c36eecda9a3a1bf42dc9340b1ff104744d7808821f58b7a928c9a9b1d81b0f1', maximum_bytes=65536)
budget.charge(len(raw)); result = json.loads(raw)
need(result['sourceStages'] == 3 and result['pythonHashSeed'] == 0
    and result['status'] == 'qualified-unsigned-diagnostic-join', 'Completed scoped source and mapping qualification')
raw, controls_qualification = budget.read(HERE/'controls-qualification-r1.json',
    args.controls_sha256, maximum_bytes=65536)
budget.charge(len(raw)); controls = json.loads(raw)
need(controls['status'] == 'passed-r46-successor-controls' and controls['sourceRestores'] == controls['SDKRuns'] == 0,
    'Scoped operating control behavior without substituting for original execution')
for path, expected in controls['sourcePins'].items():
    unused, actual = budget.read(Path(path), expected['sha256'], retain=False, maximum_bytes=65536)
    need(actual['bytes'] == expected['bytes'], 'Qualified operating control and test bytes remain exact')
need(admission['timeoutSeconds'] == 43260 and admission['work']['supervisorAllowance'] == 147177305,
    'Measured successor finite time and supervisor profile')
review = dict(status='passed-reviewed-fixed-source-archive', admission=admission_fact,
    sourceQualification=qualification, operatingQualification=controls_qualification, archive=archive_fact, facts=observed,
    reviewScope='R45 disk floor interruption including R24 through R40, measured two-pass work, checked K19 size transfers, snapshot transport, guarded bitfield writes and string reads, selected store guard and version ordering, scheduled ToVoid and independent operand reuse checks, stage projection, linear phi validation, bounded final wait, original R22 stream authority and implicit diagnostic reuse, separate R10 measured export operating allowance and fixed-seed replay, path projection and checked diagnostic C32 counter; unsigned stream binding, unchanged source calls, relocated consumer, inventory, timing and cleanup',
    remainingFindings=[], script=script_fact, originalRestores=0, SDKRuns=0)
data = (json.dumps(review, indent=2)+'\n').encode()
need(len(data) <= 65536, 'Bounded root review record')
budget.charge(4*len(data)+65536)
need(budget.used <= selection['selectedWork'], 'Archive, metadata and monitor prefix fit the selected root allowance')
with (HERE/'prepared-r1/root-review.json').open('xb') as output: output.write(data)
ledger = dict(status='passed', work=budget.used, maximum=budget.maximum_work,
    rootControlAllowance=selection['selectedWork'], originalCursor=20459871722754, abandonedUpperIncrement=0, closed=False, monitorCalls=0, lastMonitorMonotonic=0)
with (HERE/'prepared-r1/root-control-work.json').open('x') as output: output.write(json.dumps(ledger)+'\n')
print(json.dumps(dict(archive=archive_fact, work=budget.used, rootAllowance=selection['selectedWork'], entries=len(observed))))
