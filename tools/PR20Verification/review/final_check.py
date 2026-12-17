from pathlib import Path as P
import os,json,hashlib
z,r,d,v=[P(os.environ[k]) for k in ('z','r','d','v')]
def read(p):return json.loads(p.read_bytes())
def sha(p):
    with p.open('rb') as data:return hashlib.file_digest(data,'sha256').hexdigest()
def exact(f):
    p=P(f['path'])
    assert p.resolve(strict=True)==p and p.stat().st_size==f['bytes'] and sha(p)==f['sha256'],p
    return p
receipt=read(r/'post.log')
assert exact(receipt)==z/'outcome-metadata-r1.json'
record=read(exact(receipt))
assert receipt['status']==record['status']
s=read(exact(record['supervisor']))
assert s['ownedPGID']==int(os.environ['group37']) and s['cleanupConfirmed'] is True and s['finalOwnedLivePIDs']==[] and not s['secondaryFailures']
a=read(exact(s['admission']))
assert s['admission']['sha256']==os.environ['a37']
guards=set(exact(f)for f in a['guardFacts'])
assert len(guards)==len(a['guardFacts'])==212
for k in ('sourceReceiptFacts','outputIdentities'):
    for f in record[k]:exact(f)
exact(record['postTool'])
p=read(exact(a['invocationProfile']))
previous=exact(p['preExecutionAccounting']['predecessorOutcome'])
assert previous in guards and sha(previous)=='c622fab68fd6958572d2929e47dcf745a59759b52521899cdfb1f5efbaf95c85'
assert exact(read(previous)['supervisor']) in guards
assert read(previous)['continuationCursor']==20459871722754
assert p['preExecutionAccounting']['abandonedUpperIncrement']==0 and p['carriedWork']==20459871722754+24000000+a['guardAllowance']==json.loads((r/"admitted-carry.json").read_bytes())
assert previous==v/'outcome-metadata-r1.json'
old=read(v/'attempt-r1/invocation-profile.json')
assert old['export']['maximumTargetBlocks']==p['export']['maximumTargetBlocks']==37748736
assert all(p['export'][k]==old['export'][k] for k in old['export'] if k not in ('maximumTargetBlocks','descriptorContract'))
assert p['export']['descriptorContract']['profileSHA256']==sha(z/'prepared-r1/semantic-profile.json')
assert record['sourceSummary']['status']=='passed' and record['sourceSummary']['sourceProjectionQualified'] is True
assert [item['stage'] for item in record['completedSourceObservations']['stages'] if item['sourceCheckerReturned']]==[0,1,2]
assert all(record[k] is False for k in ['releaseQualified','runtimeDomainQualified','globalQualification','historyQualified','runtimeEquivalent'])
assert not record['SDKRuns']
w=record['phaseWork']
assert w['sourceWork']+w['observationWork']+p['carriedWork']==w['cumulativeWork']==s['savedInnerCursor']
assert w['cumulativeWork']+s['supervisorChargedWork']==s['accountingCursor']
assert record['postWork']==receipt['postWork']==record['additionalPostWork']+record['accounting']['rootControlPostPrefix']<=a['postAllowance']
assert receipt['continuationCursor']==record['continuationCursor']==s['accountingCursor']+record['postWork']<=a['selectedGlobalMaximumWork']
assert record['accounting']['noRefund']
for line in (d.parent/'checkpoint.sha256').read_text().splitlines():
    digest,name=line.split()
    assert sha(d.parent/name)==digest==sha(z/'projected'/P(name).name)
for name in ('connected','phi','cut/implicit','cut/direct','join/implicit','join/direct'):
    assert sha(r/name/'fixture.program')==sha(d/name/'fixture.program')==sha(r.parent/'pr20-r45'/name/'fixture.program')
if s['exitCode']==0:
    assert record['status']=='passed-original-source-and-independent-export'
    print('program',exact(record['exportSummary']['program']))
else:
    assert record['status']=='failed-original-export-attempt-preserved'
    trace=(z/'attempt-r1/actual-original-export.stderr').read_text()
    message=record['workerFailure']['detail']
    prefix='export-capacity: Admitted occurrence block census '
    if message.startswith(prefix):
        assert 'count_only=True' in trace and message in trace and s['exitCode']==1
        assert not list((z/'attempt-r1').rglob('program.program'))
        report=json.loads(message[len(prefix):])
        assert len(report['contexts'])==len(report['blocks'])==3
        assert all(type(v)is int and v>=0 for v in report['contexts'])
        assert all(type(v)is int and v>=0 for row in report['blocks']for v in row.values())
        assert sum(sum(row.values())for row in report['blocks'])==report['limit']==37748736==p['export']['maximumTargetBlocks']
        assert report['contextBlocks']<=sum(report['blocks'][report['sourceStage']].values())
        assert report['sourceStage']<=report['function']<3
        print('measured blocks',report)
    print('stop',s['reason'],s['exitCode'],'count_only', 'count_only=True' in trace, record.get('workerFailure'))
print('R46 verified 212 guards, receipts, 3 source returns, 6 unchanged programs and no SDK claim.')
print(s['seconds'],record['phaseWork'],receipt)
