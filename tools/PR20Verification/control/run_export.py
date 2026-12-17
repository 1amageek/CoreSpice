"""Restore original fresh source once, then call the real checked export consumer."""
import argparse
import hashlib
import json
from pathlib import Path
import sys
import traceback
import types

HERE=Path(__file__).resolve().parent;ADM=HERE.parent/'original-source-admission-r1'
PREVIOUS_EXPORT=HERE
sys.path.insert(1,str(ADM))
from placement import WorkerBudget,require_environment,physical
from prepare_original import read_fact,verify_control_premise
from prepare_export import source_sibling,validate_active_freeze,PRIOR,SOURCE_FLOOR,PREDECESSOR_SHA,CUMULATIVE_PREDECESSOR,checked_streams,check_terminal,AD_OWNER,AD_SHA
from resource_observer import ResourceObserver
from ProgramExport.SourcePhaseBudget import SourcePhaseBudget,SOURCE_OFFER
from Budget import Refusal
import reservation
from placement import check_projection

RECEIPT_BYTES=65536
SOURCE_RECEIPT_BYTES=1048576
SOURCE_RECEIPT_FIXED_BYTES=65536


def need(ok,text):
    if not ok:raise Refusal('original-export-profile',text)


def read_source_completion(path,budget,*,managed_bytes,occupied_bytes,maximum_storage_bytes,occupied_storage_bytes):
    """Read the source producer's full receipt, then release its JSON owners."""
    raw=record=observed=None
    try:
        budget.charge();path=Path(path);size=path.stat().st_size
        need(type(size)is int and 0<size<=SOURCE_RECEIPT_BYTES,'Source receipt fits its existing producer 1 MiB ceiling')
        scratch=SOURCE_RECEIPT_FIXED_BYTES+256*size
        need(all(type(value)is int for value in(managed_bytes,occupied_bytes,maximum_storage_bytes,occupied_storage_bytes))
            and 0<=occupied_bytes<=managed_bytes<=2**63-1 and scratch<=managed_bytes-occupied_bytes,
            'Full source receipt decode scratch coexists before allocation')
        need(0<=occupied_storage_bytes<=maximum_storage_bytes<=2**63-1
            and size<=maximum_storage_bytes-occupied_storage_bytes,'Source receipt disk bytes coexist with aggregate storage')
        budget.charge(scratch)
        # An intervening growth is refused by Budget.read before its allocation.
        raw,observed=budget.read(path,maximum_bytes=size)
        need(observed['bytes']==size,'Source receipt retains its admitted exact byte count')
        budget.charge(4*size);decode_failed=False
        try:record=json.loads(raw)
        except(ValueError,UnicodeError,RecursionError):decode_failed=True
        if decode_failed:raise Refusal('original-export-source-receipt','Malformed completed source JSON')
        need(type(record)is dict and record.get('status')=='passed','Actual source receipt reports successful completion')
        retained=record.get('retainedBytes')
        need(type(retained)is int and 0<=retained<=occupied_bytes,'Actual retained source fits declared export baseline')
        return dict(retainedBytes=retained,receipt=observed,scratchOfferBytes=scratch,
            receiptStorageBytes=size,occupiedStorageBytes=occupied_storage_bytes+size)
    finally:raw=record=observed=path=budget=None


class SourceCapture(ResourceObserver):
    """Retain actual checker returns without repeating the qualified shape census."""
    def consume(self,original,stage,adapter,plan,inventory,checked,proof,budget,source_limits):
        try:
            need(budget is self.budget and not self.failed,'One original source attempt owner')
            with budget.observation():
                admission=self.profile['retentionAdmission'];rows=checked['scheduledNonvalueDeclarations'];extra=checked['scheduledNonvalueDeclarationBytes']
                need(type(rows)is tuple and len(rows)<=admission['maximumScheduledDeclarationsPerStage']
                    and type(extra)is int and extra==512+256*len(rows)
                    and len(original['nodes'])==admission['originalNodeCount']
                    and self.retention.header_bytes==admission['collectorHeaderBytes'],
                    'Actual checked NONVALUE rows fit the recorded original UNINIT upper and measured collector')
                occupied=source_limits['occupiedBytes']+adapter.bytes+plan['managedBytes']+inventory['managedBytes']+extra
                self.retention.capture(original,stage,adapter,plan,inventory,checked,proof,occupied_bytes=occupied)
                self.receipts.append(dict(stage=stage['stage'],retainedOfferBytes=occupied,nodes=len(adapter.nodes),sourceCheckerReturned=True,scheduledNonvalueDeclarations=len(rows),scheduledNonvalueDeclarationBytes=extra,collectorHeaderBytes=self.retention.header_bytes))
        except BaseException:self.failed=True;raise
        finally:original=stage=adapter=plan=inventory=checked=proof=budget=source_limits=rows=None


def bind(profile,budget):
    need(profile['schema']=='original-export-operating-v1'and profile['sourceAllowance']==SOURCE_OFFER,'Exact original source allowance')
    need(profile['managedBytes']==2440981114 and profile['sourceSeconds']==7200 and profile['exportSeconds']==36000 and profile['totalWallSeconds']==43260,'Separate selected source and export phases')
    need(profile['export']['managedBytes']==2**32 and profile['rssStopBytes']==2**33 and profile['export']['outputBytes']==2**31,'Explicit export managed and unchanged RSS/output')
    account=profile['preExecutionAccounting'];need(type(PRIOR)is int and account['priorCursor']==PRIOR and account['preparationAllowance']==24000000 and account['prepaidNoRefund']is True,'Exact completed predecessor cursor and prepaid preparation')
    need(profile['export']['occupiedSourceBytes']==SOURCE_FLOOR,'Unchanged source floor already includes retained metadata')
    reservation.check_profile(profile,account['startupGuardAllowance'])
    reservation.check_history()
    check_projection()
    need(profile['exportAllowance']==2167609833208 and profile['sourceObservationAllowance']==13784082306,'Measured prefix plus retained target allowance')
    need(profile['nonSourceAllowance']==profile['sourceObservationAllowance']+profile['exportAllowance']and profile['maximumWork']==profile['carriedWork']+SOURCE_OFFER+profile['nonSourceAllowance'],'One cumulative source/non-source owner')
    for fact in profile['runtimeFacts']:read_fact(fact,budget)
    read_fact(profile['nonvalueQualification'],budget,65536)
    predecessor=json.loads(read_fact(account['predecessorOutcome'],budget,65536))
    need(account['predecessorOutcome']['path']==str(CUMULATIVE_PREDECESSOR/'outcome-metadata-r1.json')
        and account['predecessorOutcome']['sha256']==PREDECESSOR_SHA,'Exact R45 terminal identity')
    check_terminal(predecessor)
    conditional=account['conditionalAD']
    need(conditional['path']==str(AD_OWNER/'outcome-metadata-r1.json') and conditional['sha256']==AD_SHA,
        'Exact R22 AD owner')
    need(checked_streams(json.loads(read_fact(conditional,budget,65536)))==profile['export']['streams'],
        'Exact R22 streams')
    template=json.loads(read_fact(profile['sourceTemplate'],budget,65536));qualified=json.loads(read_fact(profile['sourceQualification'],budget,65536))
    historical=json.loads(read_fact(template['currentSourceFreeze'],budget,65536));need(qualified['sourceFreeze']==template['currentSourceFreeze']and qualified['status']=='passed','Historical source result binds only its unchanged old source template')
    replacement=json.loads(read_fact(profile['sourcePremiseReplacements'],budget,65536))
    freeze=json.loads(read_fact(profile['activeSourceFreeze'],budget,65536))
    validate_active_freeze(historical,freeze,replacement,profile['nonvalueQualification'])
    for row in replacement['replacements']:read_fact(row['historicalArchive'],budget)
    for fact in profile['immutableFacts']:read_fact(fact,budget)
    for fact in template['controlPremises']:verify_control_premise(fact['historical'],template,budget)
    raw=read_fact(template['r76Caller'],budget);sibling,association=source_sibling(raw)
    return template,qualified,freeze,sibling,association


def finalize(output,capture,budget,status,primary,restore):
    errors=[]
    if capture is not None:
        try:
            raw=json.dumps(dict(status='source-return-observations-only',stages=capture.receipts,attemptStatus=status,ADQualified=False,SDKExportQualified=False)).encode('ascii')
            need(len(raw)<=RECEIPT_BYTES,'Bounded prepaid source receipt');(output/'source-observations.json').write_bytes(raw+b'\n')
        except BaseException as error:errors.append(error)
    for close in (()if restore is None else(restore,))+(()if capture is None else(capture.close,)):
        try:close()
        except BaseException as error:errors.append(error)
    for name,record in (('phase-work.json',dict(status=status,**budget.snapshot())),('work.json',dict(status=status,cumulativeWork=budget.used,maximumWork=budget.maximum_work))):
        try:(output/name).write_text(json.dumps(record)+'\n')
        except BaseException as error:errors.append(error)
    if errors:
        group=BaseExceptionGroup('Export invocation finalization',errors)
        if primary is not None:raise primary from group
        raise group


def load_selector(template,profile):
    from importlib import import_module
    caller=physical(Path(template['r76Caller']['path']))
    expected=caller.parent/'scalar_selector_checkpoint_r2.py'
    need(any(physical(Path(row['path']))==expected for row in profile['immutableFacts']),'Selector belongs to the immutable source freeze')
    sys.path.insert(0,str(caller.parent))
    selector=import_module('scalar_selector_checkpoint_r2')
    need(Path(selector.__file__)==expected and expected.resolve(strict=True)==expected,'Selector imported from the verified caller directory')
    return selector.ScalarSelectorCheckpoint


def failure_position(error,consumer_start):
    """Keep only unsigned cursors in the existing bounded failure receipt."""
    fields={
        'check_occurrences':('count','nc','np','at','context','position','stage','function'),
        '_check_local_occurrences':('at','number','source_stage','block','ordinal','source','head'),
        '_export_bound_stages':('start',),
        '_compile_bound_stages':('number','source','ordinal','rank'),
        'configure_source_occurrences':('source_stage','head','at','ordinal'),
        'emit_source_phi_edges':('source','slot','target','ordinal','at'),
        'emit_occurrence':('source_stage','at','value')}
    result={}
    if type(consumer_start)is int and 0<=consumer_start<2**64:
        result['consumerStart']=consumer_start
    cursor=error.__traceback__
    try:
        for _ in range(32):
            if cursor is None:break
            name=cursor.tb_frame.f_code.co_name
            if name in fields:
                scope=cursor.tb_frame.f_locals
                for key in fields[name]:
                    value=scope.get(key)
                    if type(value)is int and 0<=value<2**64:result[name+'.'+key]=value
                scope=value=None
            cursor=cursor.tb_next
        return result
    finally:
        cursor=scope=value=error=None


def main():
    p=argparse.ArgumentParser();p.add_argument('--profile',type=Path,required=True);p.add_argument('--profile-sha256',required=True);a=p.parse_args()
    need(a.profile.stat().st_size<=65536,'Bounded exact invocation profile');raw=a.profile.read_bytes();need(hashlib.sha256(raw).hexdigest()==a.profile_sha256,'Explicit profile identity');profile=json.loads(raw)
    require_environment()
    need(profile['pythonHashSeed']==0 and profile['pythonExecutable']==str(Path(sys.executable).resolve()),'Qualified process identity')
    budget=WorkerBudget(profile['maximumWork'],used=profile['carriedWork'],observation_work=profile['nonSourceAllowance'])
    with budget.observation():
        budget.charge(4*len(raw)+1048576+5*RECEIPT_BYTES+1)
        template,qualified,frozen,sibling,association=bind(profile,budget)
    output=Path(profile['output']);output.mkdir(parents=True,exist_ok=False)
    before=None;capture=restore=None;primary=None;status='failed';saved_argv=sys.argv
    try:
        with budget.observation():capture=SourceCapture(budget,dict(template,managedBytes=profile['managedBytes'],retentionAdmission=profile['retentionAdmission']))
        module=types.ModuleType('original_checked_export_source');module.__file__=str(output/'resource-sibling.py');(output/'resource-sibling.py').write_bytes(sibling)
        load_selector(template,profile);exec(compile(sibling,module.__file__,'exec'),module.__dict__);module.resource_hooks=capture
        entry=budget.used
        def same_budget(maximum_work,*,used=0):
            need(maximum_work==budget.maximum_work and used==entry,'Same original cumulative work owner');return budget
        def source_binding(proof,proof_qualification,current,owner):
            need(owner is budget and current==frozen and proof['checkpoint']==qualified['checkpoint']and proof_qualification['proof']==qualified['proof'],'Unchanged original proof/source association')
            return dict(qualified['sourceArtifactComposition'],
                retainedHistoricalSourceFreeze=template['currentSourceFreeze'],activeReplaySourceFreeze=profile['activeSourceFreeze'],
                qualifiedMetadataCorrection=profile['sourcePremiseReplacements'],
                qualification=profile['nonvalueQualification'],historicalResultUsedCurrentChecker=False,
                freshOriginalThreeStageCompletionRequired=True)
        module.Budget=same_budget;module.verify_artifact_composition=source_binding;restore=capture.install(module)
        argv=list(template['r76Argv'])
        for flag,value in(('--output',profile['sourceOutput']),('--source-freeze',profile['activeSourceFreeze']['path']),('--source-freeze-sha256',profile['activeSourceFreeze']['sha256']),('--carried-work',entry),('--maximum-work',budget.maximum_work)):
            argv[argv.index(flag)+1]=str(value)
        sys.argv=[module.__file__]+argv
        with module.V.wall_phase(profile['sourceSeconds'],'unchanged original three-stage source'):module.main()
        need(capture.retention.count==3 and not capture.failed,'All three actual source checker returns retained')
        with budget.observation():
            source_receipt=read_source_completion(Path(profile['sourceOutput'])/'qualification.json',budget,
                managed_bytes=profile['managedBytes'],occupied_bytes=profile['export']['occupiedSourceBytes'],
                maximum_storage_bytes=profile['export']['maximumStorageBytes'],occupied_storage_bytes=profile['export']['occupiedStorageBytes'])
        export_profile=dict(profile['export'],occupiedStorageBytes=source_receipt['occupiedStorageBytes'])
        sys.path.insert(0,str(PREVIOUS_EXPORT))
        from export_consumer import consume
        with budget.observation():
            before=budget.used
            with module.V.wall_phase(profile['exportSeconds'],'checked original-source target count and export'):
                result=consume(capture.retention,budget,occupied_bytes=profile['export']['occupiedSourceBytes'],profile=export_profile,output=Path(profile['exportOutput']))
            raw=json.dumps(dict(status='passed-source-and-export-boundary',export=result,association=association,exportWork=budget.used-before,
                work=budget.snapshot(),sourceReceipt=source_receipt,globalQualification=False,historyQualified=False,runtimeDomainQualified=False),sort_keys=True).encode('ascii')
            need(len(raw)<=RECEIPT_BYTES,'Bounded prepaid final invocation receipt');(output/'qualification.json').write_bytes(raw+b'\n')
        status='passed'
    except BaseException as error:
        primary=error;position=failure_position(error,before);traceback.clear_frames(error.__traceback__)
        try:(output/'failure.json').write_text(json.dumps(dict(status='failed',position=position,error=type(error).__name__,detail=str(error)[:8192],work=budget.snapshot(),globalQualification=False))+'\n')
        except BaseException as secondary:raise error from secondary
        raise
    finally:
        sys.argv=saved_argv;finalize(output,capture,budget,status,primary,restore)


if __name__=='__main__':main()
