"""Test the R49 receipt boundary in the new projection without a worker or admission."""
import json,os,sys,hashlib
from pathlib import Path
run,source,home=map(lambda k:Path(os.environ[k]),('z','v','homePR'))
sys.path[:0]=[str(run),str(home)]
import prepare_export as launch
import reservation
from Budget import Refusal
from successor_r50 import OUTCOME,SUPERVISOR,SAMPLES,NATIVE,verify
def read(f):return json.loads(f.read_bytes())
def refuse(op):
 try:op()
 except Refusal:return
 raise AssertionError('unexpected acceptance')
assert not (run/'prepared-r1').exists() and not (run/'attempt-r1').exists()
verify(source/'outcome-metadata-r1.json',OUTCOME)
verify(source/'attempt-r1/actual-original-export.json',SUPERVISOR)
verify(source/'attempt-r1/actual-original-export.samples.jsonl',SAMPLES)
verify(run/'supervisor-r4.py',NATIVE)
prior=read(source/'outcome-metadata-r1.json')
supervisor=read(source/'attempt-r1/actual-original-export.json')
assert supervisor['accountingCursor']+prior['postWork']==prior['continuationCursor']==reservation.FINAL==launch.PRIOR==28397593644320
launch.check_terminal(prior)
reservation.check_supervisor(supervisor)
for key,value in [('sampleCount',1),('ownedPGID',41595),('primaryFailure',{'error':'TimeoutExpired'}),('supervisor',dict(supervisor['supervisor'],sha256='0'*64)),('reason','supervisor-TimeoutExpired'),('cleanupConfirmed',False),('savedInnerCursor',0),('lastObservedInnerCursor',0),('accountingCursor',0),('maximumWork',0),('unknownInnerExtraUpperBound',0)]:
 refuse(lambda:reservation.check_supervisor(dict(supervisor,**{key:value})))
for key,value in [('postWork',1),('sourceStages',[]),('workerFailure',{}),('continuationCursor',0),('exportSummary',{}),('phaseWork',{}),('sourceSummary',{}),('SDKRuns',1),('supervisorReason','supervisor-TimeoutExpired')]:
 refuse(lambda:launch.check_terminal(dict(prior,**{key:value})))
assert not (run/'prepared-r1').exists() and not (run/'attempt-r1').exists()
print('R49 pinned supervisor, samples and full terminal debit verified. 20 false predecessor claims rejected. No R50 admission or launch.')
