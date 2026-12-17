"""Verify the frozen, real R46 profile without opening a worker output."""
import json,os,sys,hashlib
from pathlib import Path
v=Path(os.environ['z'])
q=Path(__file__).resolve().parent
sys.path.insert(0,str(v))
import prepare_export as start,run_export as worker,post_export as post,reservation
from Budget import Refusal
from placement import WorkerBudget,require_environment
require_environment()
def load(p):return json.loads(p.read_bytes())
def exact(f):
    p=Path(f['path'])
    assert p.resolve(strict=True)==p and p.stat().st_size==f['bytes']
    with p.open('rb')as source:assert hashlib.file_digest(source,'sha256').hexdigest()==f['sha256']
    return p
prepared=v/'prepared-r1'
result=load(prepared/'preparation.json')
a=load(exact(result['authorization']))
p=load(exact(a['invocationProfile']))
assert a['invocationProfile']==result['profile']
guards=a['guardFacts']
locations={str(exact(f)) for f in guards}
assert len(guards)==len(locations)==212 and reservation.PRIOR_SUPERVISOR in guards
for module in (worker,start,post,reservation,reservation.history):
    assert str(Path(module.__file__).resolve()) in locations
assert str(v/'supervisor-r4.py')in locations
assert all(str(item)in locations for item in (v/'projected').iterdir())
assert all(str(path)in locations for path in [reservation.OLD/'actual-original-export.json',reservation.PREPARED/'admission.json',reservation.PREPARED/'root-control-work.json',reservation.OLD/'invocation-profile.json',Path(reservation.history.ABANDONED['path'])])
count=sum(row['bytes']+1 for row in guards)
guard=2*(4*65536+1)+count+a['inventoryWorkAllowance']+3*(1024+65536)+2+65536+3*(65536+8192)+4
carry=20459871722754+24000000+guard
assert guard==a['guardAllowance'] and count==a['controlReadBound']
assert p['carriedWork']==a['work']['carriedCursor']==carry
assert p['maximumWork']==carry+241394990064+13784082306+2167609833208
assert a['work']['maximumWork']==p['maximumWork']+147177305
end=a['work']['maximumWork']+a['postAllowance']
assert end==a['selectedGlobalMaximumWork']
assert post.conserved_cursor(dict(accountingCursor=a['work']['maximumWork'],maximumWork=a['work']['maximumWork']),a['postAllowance'],0,a['postAllowance'])==end
def bind(profile):
    b=WorkerBudget(profile['maximumWork'],used=profile['carriedWork'],observation_work=profile['nonSourceAllowance'])
    with b.observation():
        template,qualified,frozen,sibling,association=worker.bind(profile,b)
    assert b.source_used==0 and b.observation_used>0 and association['originalSourceCallsUnchanged']
    print('Bound R76 source and AD, observed work',b.observation_used)
def refuse(call):
    try:call()
    except Refusal as failure:
        print(failure)
        return
    raise AssertionError('Unexpected admission')
reservation.check_admission(p,a)
bind(p)
for delta in (-768021088123,768021088123,-1,1):
    alternative=dict(p,carriedWork=carry+delta,maximumWork=p['maximumWork']+delta)
    refuse(lambda:bind(alternative))
    refuse(lambda:post.reservation.check_admission(alternative,a))
for k in ('maximumWork','carriedCursor','priorConservativeGap','supervisorAllowance'):
    changed=dict(a,work=a['work']|{k:a['work'][k]-1})
    refuse(lambda:start.reservation.check_admission(p,changed))
refuse(lambda:post.conserved_cursor(dict(accountingCursor=carry,maximumWork=end),0,1,a['postAllowance']))
print('guards',len(guards),'preparation',load(prepared/'preparation-work.json'),'guard',guard,'carry',carry,'maximum',end)
assert not (v/'attempt-r1/worker-output').exists()
assert not (prepared/'startup-guard.json').exists()

prior=load(v.parent/'original-export-r45/attempt-r1/invocation-profile.json')
prior_owner=v.parent/'original-export-r45'
for owner,profile in [(prior_owner,prior),(v,p)]:
    semantic=owner/'prepared-r1/semantic-profile.json'
    assert hashlib.sha256(semantic.read_bytes()).hexdigest()==profile['export']['descriptorContract']['profileSHA256']
    facts=load(semantic)
    assert exact(facts['sourceFreeze'])==owner/'prepared-r1/active-source-freeze.json'
    assert exact(facts['qualifiedMetadataCorrection'])==owner/'prepared-r1/source-premise-replacements.json'
    if owner==prior_owner:
        historical=facts
    else:
        for field in ['sourceFreeze','qualifiedMetadataCorrection']:
            original=Path(historical[field]['path']).read_bytes()
            assert original.replace(bytes(str(prior_owner),'utf8'),bytes(str(v),'utf8'))==Path(facts[field]['path']).read_bytes()
            historical[field]=facts[field]
        assert historical==facts
descriptor=dict(prior['export']['descriptorContract'],profileSHA256=p['export']['descriptorContract']['profileSHA256'])
assert p['export']==dict(prior['export'],descriptorContract=descriptor)
for key in ('sourceAllowance','sourceObservationAllowance',
            'managedBytes','rssStopBytes','sourceSeconds',):
    assert p[key]==prior[key]
from ProgramExport import Tables,SourceLowering
assert Path(Tables.__file__)==v/'projected/Tables.py'
assert Path(SourceLowering.__file__)==v/'projected/SourceLowering.py'

from ProgramExport import CInteger
assert Path(CInteger.__file__)==v/'projected/CInteger.py'
assert SourceLowering.lower_integer is CInteger.lower

from ProgramExport import CheckMapping
assert Path(CheckMapping.__file__)==v/'projected/CheckMapping.py'
assert callable(CheckMapping._checked_string_boundary)
assert callable(SourceLowering.StageLowering._getter_string_read)

assert callable(CheckMapping._bitfield_schedule)
assert callable(SourceLowering.StageLowering._scheduled_bitfield_write)

assert callable(CheckMapping._snapshot_binding)
assert callable(SourceLowering.StageLowering._snapshot_statement)

assert callable(CheckMapping._check_size_roles)
assert callable(SourceLowering.StageLowering._record_size_words)

assert callable(SourceLowering.StageLowering._stream_count)

evidence=load(v.parent/'original-export-r42/outcome-metadata-r1.json')
positions=evidence['workerFailure']['position']

prefix=evidence['phaseWork']['cumulativeWork']-positions['consumerStart']
basis=p['operationalBasis']
proof=Path(os.environ['u'])/'decoded.log'
assert hashlib.sha256(proof.read_bytes()).hexdigest()==basis['decodeEvidenceSHA256']
decoded=json.loads(proof.read_text().splitlines()[-1])
assert decoded['closed'] and decoded['status']=='passed-isolated-original-decoder-only' and decoded['work']==basis['isolatedDecode']
assert prefix==basis['measuredExportPrefix']==basis['unmeasuredTargetAllowance']
assert p['exportAllowance']==2*prefix+decoded['work']
assert p['exportSeconds']==prior['exportSeconds'] and p['operationalBasis']==prior['operationalBasis'] and p['totalWallSeconds']==p['sourceSeconds']+p['exportSeconds']+60
assert a['work']['supervisorAllowance']==4000000+(28000000*p['totalWallSeconds']+8459)//8460
assert a['timeoutSeconds']==a['selectedMaximumWallSeconds']==p['totalWallSeconds']
assert p['operationalBasis']['originalExportFitProven'] is False

reviewed=Path(os.environ['s'])
for line in (reviewed/'checkpoint.sha256').read_text().splitlines():
    digest,name=line.split()
    assert hashlib.sha256((v/'projected'/Path(name).name).read_bytes()).hexdigest()==digest
assert CheckMapping._status_vocabulary.__code__.co_filename==str(v/'projected/CheckMapping.py')
assert 'Qualified status stage or direct original graph' in CheckMapping._status_vocabulary.__code__.co_consts

from ProgramExport import SourceMap
assert Path(SourceMap.__file__)==v/'projected/SourceMap.py'
assert SourceLowering.SourceMap is SourceMap.SourceMap
assert SourceLowering.IndexMapping is SourceMap.IndexMapping
assert len(list((v/'projected').iterdir()))==11
assert str(v/'projected/SourceMap.py') in locations
assert str(start.SOURCE/'ProgramExport/SourceMap.py') in locations
