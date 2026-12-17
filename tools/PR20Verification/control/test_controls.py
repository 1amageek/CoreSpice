"""Check path projection, duplicate inspection and the relocated consumer."""
from pathlib import Path
import sys,json,os,hashlib,tempfile,subprocess,shutil
import prepare_export as launch
import run_export as worker
from placement import ROOT,physical,guard_fact,require_environment,PreparationBudget,WorkerBudget
from Budget import Refusal
from ownership_inventory import SELECTION,inventory_work_bound
from prepare_original import verify_control_premise,read_fact
from ProgramExport.SourcePhaseBudget import SOURCE_OFFER
from qualify_inputs import fact as fingerprint
def fact(path):return dict(path=str(path),**fingerprint(path))
here=Path(__file__).resolve().parent
prior=launch.CUMULATIVE_PREDECESSOR
cases=[]
def check(ok,label):
    if not ok:raise AssertionError(label)
    cases.append(label)
def refuse(callback,label):
    try:callback()
    except Refusal:cases.append(label);return
    raise AssertionError(label)
require_environment()
budget=PreparationBudget(64000000)
def read(path):
    raw,meta=budget.read(path,maximum_bytes=1048576)
    budget.charge(len(raw))
    return json.loads(raw)
check(launch.ROOT==ROOT==Path.cwd(),'workspace root')
check(Path(worker.__file__).parent==here and Path(launch.__file__).parent==here,'local control owners')
pre=prior/'outcome-metadata-r1.json'
check(fact(pre)['sha256']==launch.PREDECESSOR_SHA and read(pre)['continuationCursor']==launch.PRIOR==20459871722754,'terminal cursor')
terminal=read(pre)
launch.check_terminal(terminal)
for key,value in [('continuationCursor',8004214996281),('status','passed-original-source-and-conditional-AD'),('SDKRuns',1),('releaseQualified',True),('runtime',dict(terminal['runtime'],cleanupConfirmed=False)),('runtime',dict(terminal['runtime'],finalOwnedLivePIDs=[1]))]:
    refuse(lambda:launch.check_terminal(dict(terminal,**{key:value})),'terminal '+key+' '+str(value)[:22])
import reservation
stop=reservation.PRIOR_SUPERVISOR
check(fact(Path(stop['path']))==stop,'R45 supervisor match')
supervisor=read(Path(stop['path']))
reservation.check_supervisor(supervisor)
for key,value in [('reason','inner-nonzero'),('exitCode',1),('diskFloorBytes',0),('cleanupSignals',[]),('cleanupConfirmed',False),('finalOwnedLivePIDs',[1]),('secondaryFailures',['signal']),('savedInnerCursor',0),('accountingCursor',0),('unknownInnerExtraUpperBound',1)]:
    refuse(lambda:reservation.check_supervisor(dict(supervisor,**{key:value})),'R45 stop '+key)
for key,value in [('supervisor',{}),('supervisorReason','inner-nonzero'),('workerFailure',{}),('workerFailure',dict(terminal['workerFailure'],detail='other')),('postWork',0),('accounting',dict(terminal['accounting'],workerCursor=0))]:
    refuse(lambda:launch.check_terminal(dict(terminal,**{key:value})),'R45 accounting '+key)
ad=launch.AD_OWNER/'outcome-metadata-r1.json'
check(fact(ad)['sha256']==launch.AD_SHA and read(ad)['phaseWork']['sourceWork']==139889050166,'AD receipt and work')
refuse(lambda:launch.check_terminal(read(ad)),'AD cannot reset terminal')
refuse(lambda:launch.checked_streams(terminal),'failed terminal cannot authorize AD')
check(fact(here/'qualification.json')['sha256']==launch.NONVALUE_QUALIFICATION_SHA,'new qualification')
former=here.parent/'original-export-r21'
check((former/'export_consumer.py').read_bytes().replace(b'parents[5]',b'parents[6]').replace(b'fixed R4 joins',b'fixed R22 joins')==(here/'export_consumer.py').read_bytes(),'consumer root and documentation only')
for name in ('ownership_inventory.py','consumer-floor-qualification.json','inventory-qualification.json'):
    check((former/name).read_bytes()==(here/name).read_bytes(),name)
check(fact(here/'post_export.py')['sha256']==launch.POST_SHA,'post identity')
check((launch.ADM/'prepare_original.py').read_bytes().replace(b'parents[5]',b'parents[6]')==(here/'prepare_original.py').read_bytes(),'control sibling only relocates root')
record=read(here/'qualification.json')
for key,item in record['sourcePins'].items():
    check(fact(Path(key))==dict(path=key,**item),Path(key).name)
template=read(launch.ADM/'attempt-r3/invocation-profile.json')
for row in template['controlPremises']:verify_control_premise(row['historical'],template,budget)
raw=read_fact(template['r76Caller'],budget)
unused,sibling=launch.source_sibling(raw)
check(sibling['originalSourceCallsUnchanged'] and sibling['exactReversePatch'],'unchanged R76 calls')
for item in read(template and Path(template['currentSourceFreeze']['path']))['sourceFacts']:
    p=Path(item['path'])
    if p.name in launch.REPLACEMENT_NAMES:
        f=here/('original-'+p.name) if p.name.startswith('Test') or p.name=='SourceStageRematerialization.py' else launch.CHECKED_SOURCE/'prepared-r1'/('historical-'+p.name)
        check(fact(f)==dict(item,path=str(f)),p.name+' historical')
    else:read_fact(item,budget)
old=read(launch.PREVIOUS_EXPORT/'outcome-r1.json')
for row in read(Path(old['runtimeFreeze']['path']))['runtimeFacts']:guard_fact(row)
logical=Path(template['r76Caller']['path'])
check(physical(logical)==ROOT/'Products'/logical.relative_to(ROOT),'absolute transport')
check(physical(logical.relative_to(ROOT))==physical(logical),'relative transport')
refuse(lambda:budget.read(logical,'0'*64),'wrong digest')
refuse(lambda:physical(ROOT/'CoreSpice/Sources'),'unapproved subtree')
refuse(lambda:physical(ROOT/'CoreSpice/.verification/../Sources'),'parent traversal')
with tempfile.TemporaryDirectory(dir=here)as folder:
    link=Path(folder)/'alias'
    link.symlink_to(physical(logical))
    refuse(lambda:physical(link),'alias')
for seed in (None,'1'):
    env=dict(os.environ)
    if seed is None:del env['PYTHONHASHSEED']
    else:env['PYTHONHASHSEED']=seed
    p=subprocess.run([sys.executable,'-B','-c','import sys;sys.path.insert(0,sys.argv[1]);from placement import require_environment;require_environment()',str(here)],env=env,capture_output=True,timeout=5)
    check(p.returncode!=0 and b'original-export-environment'in p.stderr,'wrong seed '+str(seed))
identity=dict(command=[sys.executable,'-B',str(here/'run_export.py')],invocationProfile=dict(path=str(here/'attempt-r1/invocation-profile.json')),prefix=str(here/'attempt-r1/actual-original-export'),inventorySelection=SELECTION)
cost=inventory_work_bound(identity)
refuse(lambda:inventory_work_bound(dict(identity,prefix=str(prior/'attempt-r1/actual-original-export'))),'cross-attempt inventory')
refuse(lambda:inventory_work_bound(dict(identity,inventorySelection={})), 'inventory selection')
owner=WorkerBudget(SOURCE_OFFER+2000000,used=0,observation_work=2000000)
with owner.observation():check(raw==read_fact(template['r76Caller'],owner),'phase owner preserves logical name')
check(owner.source_used==0 and owner.observation_used>0,'observer accounting')
profile=read(prior/'attempt-r1/invocation-profile.json')
check(len(launch.checked_streams(read(ad)))==3,'checked three R22 identities')
refuse(lambda:worker.load_selector(template,dict(profile,immutableFacts=[])),'unpinned selector')
selector=worker.load_selector(template,profile)
check(selector.__name__=='ScalarSelectorCheckpoint','actual selector loaded')
check(shutil.disk_usage('.').free>=11878268928,'startup disk precondition')
import reservation
from placement import PROJECTED, PROJECTED_PINS, check_projection
check_projection()
from ProgramExport import SourceMap, SourceLowering
from unittest.mock import patch
check(len(PROJECTED_PINS)==11 and 'SourceMap.py' in PROJECTED_PINS,'all projection inputs')
for module,key,value in [(SourceMap,'__file__',str(launch.SOURCE/'ProgramExport/SourceMap.py')),
                         (SourceLowering,'SourceMap',object()),(SourceLowering,'IndexMapping',object())]:
    with patch.object(module,key,value):
        refuse(check_projection,'stale source map '+key)
check_projection()
for name,digest in PROJECTED_PINS.items():
    check(fact(PROJECTED/name)['sha256']==digest, 'projection '+name)
check(fact(here/'supervisor-r4.py')['sha256']==reservation.SUPERVISOR_SHA,'bounded wait supervisor')
stored,increment=reservation.evidence(budget)
check(increment==0 and len(stored)==6,'prior R24 reservation already paid')
reservation.check_history()
reservation.check_group(budget)
past=profile
guard=past['preExecutionAccounting']['startupGuardAllowance']
refuse(lambda:reservation.check_profile(past,guard),'R45 startup cannot replace verified cursor')
ledger=dict(past['preExecutionAccounting'],priorCursor=launch.PRIOR,predecessorOutcome=fact(pre),abandonedUpperIncrement=0)
check('failedPreparationDebit' not in ledger and terminal['accounting']['carriedWork']==20122945263548,'R45 carries all prior charges')
increment=launch.PRIOR+guard+24000000-past['carriedWork']
proposed=dict(past,preExecutionAccounting=ledger,carriedWork=past['carriedWork']+increment,maximumWork=past['maximumWork']+increment+2167609833208-past['exportAllowance'],
    exportAllowance=2167609833208,nonSourceAllowance=2181393915514,exportSeconds=36000,totalWallSeconds=43260)
proposed['export']=dict(proposed['export'],maximumTargetBlocks=36*2**20)
reservation.check_profile(proposed,guard)
for key in ('sourceAllowance','sourceObservationAllowance','exportAllowance','nonSourceAllowance','sourceSeconds','exportSeconds','totalWallSeconds'):
    for shift in (-1,1):
        refuse(lambda:reservation.check_profile(dict(proposed,**{key:proposed[key]+shift}),guard),'wrong bound '+key+str(shift))
refuse(lambda:reservation.check_stop(dict(terminal,workerFailure=dict(terminal['workerFailure'],position={}))), 'missing measured input')
for shift in (-48000000,48000000):
    refuse(lambda:reservation.check_profile(dict(proposed,carriedWork=proposed['carriedWork']+shift,maximumWork=proposed['maximumWork']+shift),guard),'prior reservation shift '+str(shift))
for key in ('maximumTargetBlocks','maximumControlPairs','maximumOccurrenceDepth','maximumOccurrences',
            'maximumRows','outputBytes','managedBytes','maximumStorageBytes'):
    for delta in (-1,1):
        changed=dict(proposed,export=dict(proposed['export'],**{key:proposed['export'][key]+delta}))
        refuse(lambda:reservation.check_profile(changed,guard),'changed '+key+str(delta))
for key,value in [('carriedWork',proposed['carriedWork']+increment),('maximumWork',past['maximumWork']),
        ('preExecutionAccounting',dict(ledger,priorCursor=reservation.history.RESERVED)),
        ('preExecutionAccounting',dict(ledger,abandonedUpperIncrement=768021088123)),
        ('preExecutionAccounting',dict(ledger,predecessorOutcome=reservation.history.PRIOR))]:
    refuse(lambda:reservation.check_profile(dict(proposed,**{key:value}),guard),'wrong '+key)
pins={}
for path in sorted(here.iterdir()):
    if path.name.startswith('original-')or path.suffix not in ('.py','.md'):continue
    f=fact(path)
    pins[str(path)]={'bytes':f['bytes'],'sha256':f['sha256']}
result=dict(status='passed-r46-successor-controls',sourceRestores=0,SDKRuns=0,sourcePins=pins,cases=cases,inventoryWork=cost,work=budget.used,observationWork=owner.observation_used)
with (here/'controls-qualification-r1.json').open('x')as stream:json.dump(result,stream,indent=2)
print(result['status'],len(cases),budget.used,cost)
