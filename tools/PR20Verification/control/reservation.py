"""Carry the verified R45 failure once and guard the prior R24 evidence."""
import importlib.util
import json
from pathlib import Path
from Budget import Refusal

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[5]
REVIEW = ROOT / '.verification/runs/20261214-review'
R24 = HERE.parent / 'original-export-r24'
OLD = R24 / 'attempt-r1'
PREPARED = R24 / 'prepared-r1'
HISTORY = REVIEW / 'pr20-recovery-4baef93/accounting.py'
spec = importlib.util.spec_from_file_location('original_reservation', HISTORY)
history = importlib.util.module_from_spec(spec)
spec.loader.exec_module(history)
FINAL = 20459871722754
PREDECESSOR = dict(path=str(HERE.parent/'original-export-r45/outcome-metadata-r1.json'), bytes=32611,
                   sha256='c622fab68fd6958572d2929e47dcf745a59759b52521899cdfb1f5efbaf95c85')
GROUP_OFFER = 3 * (65536 + 8192) + 4
SUPERVISOR_SHA = '85945729aa91f2fa7bf1875c9a1d0dc5ea9dc56686ef0498764648340309a7d2'


def require(ok, detail):
    if not ok:
        raise Refusal('r46-reservation', detail)


def evidence(budget):
    def load(path, digest):
        raw, fact = budget.read(path, digest, maximum_bytes=65536)
        budget.charge(len(raw))
        facts.append(fact)
        return json.loads(raw)
    facts = []
    _, implementation = budget.read(HISTORY, '281b51def677c5407e3ce4e31701b110d3a97232ef1b3166b9ddb96966029ad2',
                                     retain=False, maximum_bytes=65536)
    facts.append(implementation)
    record = load(Path(history.ABANDONED['path']),history.ABANDONED['sha256'])
    observed = {Path(f['path']): f for f in record['files']}
    a = load(PREPARED/'admission.json',observed[PREPARED/'admission.json']['sha256'])
    p = load(OLD/'invocation-profile.json',a['invocationProfile']['sha256'])
    s = load(OLD/'actual-original-export.json',observed[OLD/'actual-original-export.json']['sha256'])
    post = load(PREPARED/'root-control-work.json',observed[PREPARED/'root-control-work.json']['sha256'])
    increment = history.reserve(p,a,s,post)
    require(history.FINAL + increment == record['abandonedUpperBound'] == history.RESERVED
            and record['formalReceipt'] is False and record['noRefund'] is True,
            'Only an open reservation may follow the finalized predecessor')
    # The exact R45 receipt already debited the R24 reservation.
    return facts, 0


def check_history():
    history.require_missing(HERE.parent/'original-export-r25/outcome-metadata-r1.json')
    history.require_missing(R24/'outcome-metadata-r1.json')
    history.require_missing(OLD/'worker-output/work.json')


def check_profile(profile, guard):
    export=profile['export']
    for field,expected in (('maximumTargetBlocks',36*2**20),('maximumControlPairs',2**20),
            ('maximumOccurrenceDepth',65536),('maximumOccurrences',41414296),
            ('maximumRows',165657184),('outputBytes',2**31),('managedBytes',2**32),
            ('maximumStorageBytes',6*2**30)):
        require(type(export.get(field))is int and export[field]==expected,
                'Explicit indexed packing profile and unchanged resource ceilings')

    for key,bound in (('sourceAllowance',241394990064),('sourceObservationAllowance',13784082306),
            ('exportAllowance',2167609833208),('nonSourceAllowance',2181393915514),
            ('sourceSeconds',7200),('exportSeconds',36000),('totalWallSeconds',43260)):
        require(type(profile.get(key))is int and profile[key]==bound,'Exact measured R46 operating offer')
    ledger = profile['preExecutionAccounting']
    expected = dict(history.account(24000000, guard), priorCursor=FINAL,
                    predecessorOutcome=PREDECESSOR, abandonedUpperIncrement=0)
    require(ledger == expected and ledger['prepaidNoRefund'] is True
            and all(type(ledger[k]) is int for k,v in expected.items() if type(v) is int)
            and type(profile['carriedWork']) is int
            and profile['carriedWork'] == FINAL + 24000000 + guard,
            'Verified R45 cursor and new prepaid work must be carried once')
    require(profile['maximumWork'] == profile['carriedWork'] + 241394990064 + 13784082306 + 2167609833208,
            'Full worker offer follows the reservation')


def check_admission(profile, admission):
    check_profile(profile, admission['guardAllowance'])
    work = admission['work']
    require(work['carriedCursor'] == profile['carriedWork'] == work['priorConservativeGap']
            and work['supervisorAllowance'] == 147177305
            and work['maximumWork'] == profile['maximumWork'] + work['supervisorAllowance']
            and admission['selectedGlobalMaximumWork'] == work['maximumWork'] + admission['postAllowance'],
            'Same reservation in the supervisor and the post offer')
    check_history()


def check_group(budget):
    import subprocess
    import tempfile
    with tempfile.TemporaryFile(dir=HERE) as out, tempfile.TemporaryFile(dir=HERE) as err:
        result = subprocess.run(['/bin/ps','-g',str(history.GROUP),'-o','pid=,pgid=,state='],
                                stdout=out, stderr=err, timeout=2)
        require(out.tell() <= 65536 and err.tell() <= 8192, 'Bounded old group observation')
        budget.charge(3*(out.tell()+err.tell())+4)
        require(result.returncode == 1 and not out.tell() and not err.tell(),
                'No prior or reused process group at launch')


PRIOR_SUPERVISOR = dict(path=str(HERE.parent/'original-export-r45/attempt-r1/actual-original-export.json'),
                        bytes=4101,sha256='f3fbc8757219071daaf647d3b4dc96a64c25714604634bc190f61b6df52593ee')


def check_stop(receipt):
    require(receipt.get('supervisor') == PRIOR_SUPERVISOR and receipt.get('supervisorReason') == 'disk-floor-stop',
            'Only the exact prior disk floor interruption qualifies')
    failure=receipt.get('workerFailure')
    require(type(failure)is dict and failure.get('error')=='KeyboardInterrupt'
            and failure.get('detail')=='',
            'Exact R45 interrupt during census')
    pos=failure.get('position',{})
    require(pos.get('consumerStart')==20262934280261 and pos.get('_export_bound_stages.start')==20454068759458
            and pos.get('_compile_bound_stages.number')==0 and pos.get('emit_occurrence.at')==37902 and pos.get('_compile_bound_stages.source')==2890 and receipt['phaseWork']['observationWork']==196974717157,
            'Verified R45 export counters')
    a=receipt['accounting']
    require(a['carriedWork']==20122945263548 and a['workerCursor']==receipt['phaseWork']['cumulativeWork']==20459809030871
            and a['workerCursor']+a['supervisorChargedWork']==a['completedSupervisorCursor']==20459819971198
            and a['completedSupervisorCursor']+receipt['postWork']==receipt['continuationCursor']==FINAL
            and a['unknownInnerExtraUpperBound'] is None and a['noRefund'] is True,
            'Saved worker, cleanup and post work remain additive')


def check_supervisor(record):
    require(record['reason']=='disk-floor-stop' and record['status']=='failed' and record['exitCode']==-15 and record['diskFloorBytes']==5368709120 and [item['signal'] for item in record['cleanupSignals']]==[2,15]
            and record['ownedPGID']==61076 and record['cleanupConfirmed'] is True and record['finalOwnedLivePIDs']==[]
            and record['secondaryFailures']==[] and record['savedInnerCursor']==20459809030871
            and record['accountingCursor']==20459819971198 and record['unknownInnerExtraUpperBound'] is None,
            'R45 supervisor reaped the worker and verified cleanup')
