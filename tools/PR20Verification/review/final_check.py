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
assert all(record[k] is False for k in ['releaseQualified','runtimeDomainQualified','globalQualification','historyQualified','runtimeEquivalent'])
assert record['SDKRuns']==0
observed=record['completedSourceObservations']
source=z/'attempt-r1/source-output'
worker=z/'attempt-r1/worker-output'
outputs={P(f['path']) for f in record['outputIdentities']}
if observed is None:
    assert receipt['status']=='failed-original-export-attempt-preserved' and 'exportSummary' not in record
    assert record['supervisorStatus']==s['status']=='failed' and s['exitCode']!=0
    assert record['supervisorReason']==s['reason']
    if s['reason']=='disk-floor-stop':
        assert s['primaryFailure'] is None and s['diskFloorBytes']==a['diskFloorBytes']==5*2**30
        assert s['rssStopBytes']==a['rssStopBytes'] and s['sampleSeconds']==a['sampleSeconds']
        signals=s['cleanupSignals']
        assert signals and [item['signal'] for item in signals] in ([2],[2,15],[2,15,9])
        assert all(item['attempted'] is True and item['status']=='sent' for item in signals)
        # The authenticated stop is authoritative. Check the separate observation
        # log for the triggering sample before cleanup, not a later low reading.
        path=z/'attempt-r1/actual-original-export.samples.jsonl'
        assert path.resolve(strict=True)==path and path.is_file()
        peak=count=0
        previous_time=0
        crossing=None
        with path.open('rb') as stream:
            while line:=stream.readline(65537):
                assert len(line)<=65536 and count<s['sampleCount']
                row=json.loads(line)
                assert row['group']==s['ownedPGID'] and previous_time<=row['seconds']<=s['seconds']
                previous_time=row['seconds']
                peak=max(peak,row['rssBytes'])
                count+=1
                if crossing is None:
                    assert s['ownedPGID'] in row['livePIDs'] and 0<=row['rssBytes']<=s['rssStopBytes']
                    assert 0<=row['freeBytes'] and previous_time<=signals[0]['seconds']
                    if row['freeBytes']<a['diskFloorBytes']:
                        crossing=row
        assert crossing is not None and count==s['sampleCount'] and peak==s['sampledGroupPeakRSSBytes']
        assert row['livePIDs']==[] and row['rssBytes']==0
        print('Disk floor crossed before cleanup',crossing)
    else:
        assert s['reason']=='supervisor-TimeoutExpired'
        assert s['primaryFailure']['error']=='TimeoutExpired'
    assert record['phaseWork'] is None and record['workerFailure'] is None
    assert not any((worker/name).exists() for name in ('qualification.json','failure.json','source-observations.json'))
    assert source/'qualification.json' in outputs and record['sourceSummary'] is not None
    original=read(source/'qualification.json')
    assert original['status']=='passed' and original['sourceProjectionQualified'] is True
    assert original['ADQualified'] is False and original['SDKExportQualified'] is False
    returned=[row['stage'] for row in record['sourceStages'] if 'projection-stage' in row]
else:
    returned=[item['stage'] for item in observed['stages'] if item['sourceCheckerReturned'] is True]
w=record['phaseWork']
account=record['accounting']
assert account['workerCursor']==s['savedInnerCursor']
assert account['completedSupervisorCursor']==s['accountingCursor']
assert account['supervisorChargedWork']==s['supervisorChargedWork']
assert account['unknownInnerExtraUpperBound']==s['unknownInnerExtraUpperBound']
assert account['conservativeGap']==s['conservativeGap']
if record['sourceSummary'] is None:
    assert receipt['status']=='failed-original-export-attempt-preserved'
    assert record['supervisorStatus']==s['status']=='failed' and s['exitCode']!=0
    assert record['supervisorReason']==s['reason']=='disk-floor-stop'
    assert observed['status']=='source-return-observations-only' and observed['attemptStatus']=='failed'
    assert observed['ADQualified'] is False and observed['SDKExportQualified'] is False
    assert returned==list(range(len(observed['stages']))) and len(returned)<3
    assert worker/'source-observations.json' in outputs and read(worker/'source-observations.json')==observed
    assert worker/'failure.json' in outputs and read(worker/'failure.json')==record['workerFailure']
    assert record['workerFailure']['status']=='failed' and record['workerFailure']['globalQualification'] is False
    assert not any((area/'qualification.json').exists() for area in (source,worker))
    assert w is None
else:
    assert record['sourceSummary']['status']=='passed' and record['sourceSummary']['sourceProjectionQualified'] is True
    assert returned==[0,1,2]
assert [row['stage'] for row in record['sourceStages']]==[0,1,2]
assert [row['stage'] for row in record['sourceStages'] if 'projection-stage' in row]==returned
assert {f.name for f in source.glob('projection-stage-*.json')}=={f'projection-stage-{i}.json' for i in returned}
for i in returned:
    for kind in ('producer-completed-stage','projection-stage'):
        path=source/f'{kind}-{i}.json'
        row=record['sourceStages'][i][kind]
        assert path in outputs and row['stage']==i and row['status']=='passed'
        original=read(path)
        assert original['stage']==i and original['status']=='passed'
if w is None:
    assert receipt['status']=='failed-original-export-attempt-preserved'
    assert record['supervisorStatus']==s['status']=='failed' and s['exitCode']!=0
    assert w is None and s['innerWork'] is None and s['savedInnerCursor'] is None
    assert not (worker/'phase-work.json').exists() and not (worker/'work.json').exists()
    limits=a['work']
    assert p['carriedWork']<=s['lastObservedInnerCursor']<=p['maximumWork']
    assert s['unknownInnerExtraUpperBound']==p['maximumWork']-s['lastObservedInnerCursor']
    assert 0<=s['supervisorChargedWork']<=limits['supervisorAllowance']
    assert s['accountingCursor']==s['maximumWork']==limits['maximumWork']==p['maximumWork']+limits['supervisorAllowance']
    assert s['actualMeasuredWorkLowerBound']==s['lastObservedInnerCursor']-limits['priorConservativeGap']+s['supervisorChargedWork']
    assert s['conservativeGap']==s['accountingCursor']-s['actualMeasuredWorkLowerBound']
    print('Interrupted worker. Reserved full offer',s['accountingCursor'])
else:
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
    if record['workerFailure'] is None:
        assert observed is None
        message=s['reason'] if s['reason']=='disk-floor-stop' else s['primaryFailure']['detail']
    else:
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
print(f'R46 verified 212 guards, receipts, {len(returned)} source returns, 6 unchanged programs and no SDK claim.')
print(s['seconds'],record['phaseWork'],receipt)
