"""Finalize the terminal original export attempt without source reconstruction."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[5]
sys.path.insert(0, str(ROOT/'tools/OfficialBSIM4Provider/SourcePrecision'))
from Budget import Budget, Refusal
import reservation

JSON_MAX = 65536
PRODUCER_JSON_MAX = 1048576


def need(value, detail):
    if not value:
        raise Refusal('original-export-post', detail)


def conserved_cursor(supervisor, post_used, post_prefix, post_maximum):
    """The root-control prefix belongs to this same post allowance."""
    need(type(post_used) is int and post_prefix <= post_used <= post_maximum,
        'Post work continues its existing owner without reset')
    cursor = supervisor['accountingCursor']
    need(type(cursor) is int and cursor <= supervisor['maximumWork'], 'Bounded supervisor cursor')
    return cursor + post_used



def read_producer_record(path, budget, *, maximum_bytes=PRODUCER_JSON_MAX):
    """Borrow one complete source publisher record on the same work owner."""
    need(type(maximum_bytes) is int and 0 < maximum_bytes <= PRODUCER_JSON_MAX,
        'Producer record bound stays within its original 1 MiB ceiling')
    raw = value = None
    try:
        raw, observed = budget.read(Path(path), maximum_bytes=maximum_bytes)
        budget.charge(len(raw))
        value = json.loads(raw)
        need(type(value) is dict, 'Source publisher record is an object')
        return value, observed
    finally:
        raw = value = None


def checked_summary(checked, budget, *, maximum_declarations):
    """Replace only the detached NONVALUE array with an exact scalar digest."""
    rows = previous = row = encoded = None
    try:
        need(type(checked) is dict and len(checked) <= 64,
            'Bounded complete checker summary fields')
        rows = checked['scheduledNonvalueDeclarations']
        retained = checked['scheduledNonvalueDeclarationBytes']
        need(type(maximum_declarations) is int and 0 <= maximum_declarations < 2**32
            and type(rows) is list and len(rows) <= maximum_declarations
            and type(retained) is int and retained == 512+256*len(rows),
            'Original checked declaration count and retained offer')
        budget.charge(64+len(checked))
        digest = hashlib.sha256();digest.update(b'[');byte_count = 1
        for index, row in enumerate(rows):
            budget.charge(4)
            need(type(row) is list and len(row) == 3
                and all(type(value) is int and 0 <= value < 2**32 for value in row),
                'Strict checked uint32 declaration triple')
            need(previous is None or previous < row, 'Strict checked declaration order')
            encoded = ((',' if index else '')+'['+','.join(str(value) for value in row)+']').encode('ascii')
            budget.charge(3*len(encoded)+1);digest.update(encoded);byte_count += len(encoded)
            previous = row
        budget.charge(1);digest.update(b']');byte_count += 1
        summary = {key: value for key, value in checked.items()
            if key != 'scheduledNonvalueDeclarations'}
        summary.update(scheduledNonvalueDeclarationCount=len(rows),
            scheduledNonvalueDeclarationDigest=dict(algorithm='sha256-canonical-JSON-uint32-triples-v1',
                bytes=byte_count, sha256=digest.hexdigest()))
        return summary
    finally:
        rows = previous = row = encoded = checked = budget = None


def summarize_source_records(source, stages, budget, *, maximum_declarations):
    """Check complete records first; elision never stands in for equality."""
    need(type(maximum_declarations) is int and 0 <= maximum_declarations < 2**32,
        'Bounded original declaration profile')
    need(type(stages) is list and len(stages) == 3, 'Three stage observation slots')
    if source is not None:
        need(type(source) is dict and source.get('status') == 'passed'
            and type(source.get('projectionChecked')) is list
            and len(source['projectionChecked']) == 3, 'Completed source receipt owns all three checker results')
        for number, stage in enumerate(stages):
            budget.charge()
            need(type(stage) is dict and stage.get('stage') == number
                and 'projection-stage' in stage, 'Each complete checker has its persisted stage receipt')
            checked = stage['projection-stage']
            budget.charge(4*maximum_declarations+64)
            need(checked.get('status') == 'passed' and checked.get('stage') == number
                and checked['checked'] == source['projectionChecked'][number],
                'Full checked records match before any declaration elision')
    summarized_stages = []
    for number, stage in enumerate(stages):
        budget.charge()
        need(type(stage) is dict and stage.get('stage') == number, 'Exact partial stage order')
        summary = dict(stage)
        if 'projection-stage' in stage:
            item = stage['projection-stage']
            need(item.get('status') == 'passed' and item.get('stage') == number,
                'Only a completed stage checker is summarized')
            summary['projection-stage'] = dict(item, checked=checked_summary(
                item['checked'], budget, maximum_declarations=maximum_declarations))
        summarized_stages.append(summary)
    summarized_source = None if source is None else dict(source,
        projectionChecked=[stage['projection-stage']['checked'] for stage in summarized_stages])
    return summarized_source, summarized_stages


def encode_outcome(record):
    """Enforce the independently prepaid final record cap before publication."""
    raw = (json.dumps(record, sort_keys=True)+'\n').encode('ascii')
    need(len(raw) <= JSON_MAX, 'Prepaid bounded final outcome')
    return raw


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--finalize', action='store_true', required=True)
    parser.add_argument('--admission-sha256', required=True)
    parser.add_argument('--pgid', type=int, required=True)
    args = parser.parse_args()
    need(args.pgid > 0, 'Explicit root-observed launched PGID')
    os.chdir(ROOT)
    bootstrap = Budget(4*3*JSON_MAX+4)
    facts, mismatches = {}, []
    def initial(path, sha=None):
        raw, observed = bootstrap.read(path, sha, maximum_bytes=JSON_MAX)
        bootstrap.charge(len(raw));facts[str(path)] = observed
        return json.loads(raw)
    admission_path = HERE/'prepared-r1/admission.json'
    admission = initial(admission_path,args.admission_sha256)
    post_maximum = admission['postAllowance']
    accounting = admission['postAccounting']
    ledger_path = HERE/'prepared-r1/root-control-work.json'
    need(accounting['rootControlLedger'] == str(ledger_path), 'Exact task-local root post ledger')
    ledger = initial(ledger_path)
    post_prefix = ledger['work']
    need(ledger['status'] == 'passed' and ledger['maximum'] == post_maximum
        and type(post_prefix) is int and 0 <= post_prefix <= accounting['rootControlAllowance'],
        'Actual archive/control work remains inside its selected post offer')
    terminal = Path(admission['prefix']+'.json')
    need(terminal == HERE/'attempt-r1/actual-original-export.json' and terminal.is_file(),
        'Terminal supervisor receipt required; do not finalize a live worker')
    supervisor = initial(terminal)
    budget = Budget(post_maximum, used=post_prefix)
    budget.charge(bootstrap.used)
    unused, tool_fact = budget.read(Path(__file__).resolve(), retain=False, maximum_bytes=1048576)

    def read_json(path, expected=None, *, producer_record=False):
        path = Path(path)
        if producer_record:
            value, observed = read_producer_record(path, budget)
        else:
            raw, observed = budget.read(path, maximum_bytes=JSON_MAX)
            budget.charge(len(raw));value = json.loads(raw)
        if expected is not None:
            need(observed == expected, 'Exact JSON binding: '+str(path))
        facts[str(path)] = observed
        return value

    def exact(expected, maximum=1048576):
        path = Path(expected['path'])
        if str(path) not in facts:
            unused, observed = budget.read(path, retain=False, maximum_bytes=maximum)
            facts[str(path)] = observed
        observed = facts[str(path)]
        if observed != expected:
            mismatches.append(dict(expected=expected, observed=observed))
        return observed

    # A missing terminal receipt is a live attempt, not a post-run failure.
    need(supervisor['ownedPGID'] == args.pgid and supervisor['exitCode'] is not None,
        'Exact launched worker reached a terminal wait4 state')
    need(supervisor['cleanupConfirmed'] is True and supervisor['finalOwnedLivePIDs'] == [],
        'Supervisor confirms all owned processes were reaped')
    with tempfile.TemporaryFile() as stdout, tempfile.TemporaryFile() as stderr:
        observed = subprocess.run(['/bin/ps','-g',str(args.pgid),'-o','pid=,pgid=,state='],
            stdout=stdout, stderr=stderr, timeout=2)
        outsize, errsize = stdout.tell(), stderr.tell()
        need(outsize <= JSON_MAX and errsize <= 8192, 'Bounded fresh owned-group observation')
        budget.charge(3*(outsize+errsize)+1)
        stdout.seek(0)
        rows = stdout.read().decode('ascii').splitlines()
        need(observed.returncode in (0,1) and not rows, 'No process, including a reused group, remains at postcheck')
    target = HERE/'outcome-metadata-r1.json'
    need(not target.exists(), 'Existing outcome is never overwritten')
    record = dict(status='failed-postcheck', postWorkingDirectory=str(Path.cwd()), scope='Original source and checked export attempt only',
        originalRestores=0, SDKRuns=0, additionalTests=0, globalQualification=False,
        historyQualified=False, runtimeDomainQualified=False, runtimeEquivalent=False,
        phaseQualified=False, cornerQualified=False, releaseQualified=False)
    primary = None
    # Reserve bounded outcome serialization/publication before any fallible checks.
    budget.charge(4*JSON_MAX+32768)
    try:
        admission_path = HERE/'prepared-r1/admission.json'
        admission = read_json(admission_path)
        need(facts[str(admission_path)]['sha256'] == args.admission_sha256
            and supervisor['admission'] == facts[str(admission_path)], 'Terminal receipt binds admitted immutable launch')
        profile = read_json(admission['invocationProfile']['path'], admission['invocationProfile'])
        reservation.check_admission(profile, admission)
        need(ledger['originalCursor'] == reservation.FINAL
             and ledger['abandonedUpperIncrement'] == 0,
             'Archive ledger retains both accounting terms')
        need(post_maximum == sum(accounting[key] for key in ('rootControlAllowance','outputHashBytes','controlReadBytes','codecErrorAndReceiptBytes'))
            and accounting['outputHashBytes'] == 2**31
            and accounting['controlReadBytes'] == 2*admission['controlReadBound'],
            'Post offer includes archive/control ledger, maximum output digest and bounded error/receipt obligations')
        need(admission['selectedGlobalMaximumWork'] == admission['work']['maximumWork']+post_maximum,
            'One admitted global maximum includes the existing post owner')
        need(admission['cwd'] == str(ROOT), 'Authoritative workspace ROOT for relative immutable source facts')
        need(supervisor['command'] == admission['command'] and supervisor['cwd'] == admission['cwd']
            and supervisor['maximumWork'] == admission['work']['maximumWork'], 'Exact command/cwd/work binding')
        need(supervisor['timeoutSeconds'] == profile['totalWallSeconds'] == 43260
            and supervisor['rssStopBytes'] == profile['rssStopBytes'] == 2**33
            and profile['sourceSeconds'] == 7200 and profile['exportSeconds'] == 36000
            and profile['managedBytes'] == 2440981114 and profile['export']['managedBytes'] == 2**32
            and profile['export']['outputBytes'] == 2**31, 'Separate unchanged source and explicit export controls')
        freeze = read_json(profile['runtimeFreeze']['path'], profile['runtimeFreeze'])
        need(freeze['runtimeFacts'] == profile['runtimeFacts']
            and freeze['immutableFacts'] == profile['immutableFacts'], 'Same prepared runtime and immutable premise sets')
        prior = profile['preExecutionAccounting']['predecessorOutcome']
        need(prior['path'] == str(HERE.parent/'original-export-r45/outcome-metadata-r1.json')
            and prior['sha256'] == 'c622fab68fd6958572d2929e47dcf745a59759b52521899cdfb1f5efbaf95c85' and prior in admission['guardFacts'],
            'Exact guarded R45 terminal')
        prior_terminal = read_json(prior['path'], prior)
        reservation.check_stop(prior_terminal)
        prior_supervisor=reservation.PRIOR_SUPERVISOR
        need(prior_supervisor in admission['guardFacts'], 'Previous disk floor interruption remains guarded')
        reservation.check_supervisor(read_json(prior_supervisor['path'],prior_supervisor))
        need(prior_terminal['continuationCursor'] == profile['preExecutionAccounting']['priorCursor'] == 20459871722754
            and prior_terminal['status'] == 'failed-original-export-attempt-preserved'
            and prior_terminal['runtime']['cleanupConfirmed'] is True and not prior_terminal['runtime']['finalOwnedLivePIDs'],
            'R45 cursor includes cleanup and post work')
        prior = profile['preExecutionAccounting']['conditionalAD']
        need(prior['path'] == str(HERE.parent/'original-ad-r22/outcome-metadata-r1.json')
            and prior['sha256'] == '8163dddb2de6642308aa2c85c78703a5abf51267dd9d9899031f90d8fdcc1636'
            and prior in admission['guardFacts'], 'Exact guarded R22 source and AD receipt')
        predecessor = read_json(prior['path'], prior)
        need(predecessor['continuationCursor'] == 8004214996281
            and profile['export']['streams'] == [dict(path=stage['output'],bytes=stage['stream']['bytes'],
                sha256=stage['stream']['sha256']) for stage in predecessor['ADStages']], 'Preserved ordered R22 authority')
        for expected in admission['guardFacts']:
            exact(expected)
        need(not mismatches, 'All guard/source/native/control bytes still match after execution')
        guard = read_json(HERE/'prepared-r1/startup-guard.json')
        preparation = read_json(HERE/'prepared-r1/preparation-work.json')
        need(guard['admission'] == supervisor['admission'] and guard['status'] == 'passed'
            and guard['work'] <= guard['prepaid'] == admission['guardAllowance'], 'Exact bounded prepaid launch guard')
        need(preparation['status'] == 'passed' and preparation['actualWork'] <= 24000000
            and preparation['prepaidWork'] == 24000000, 'Preparation including capture verification stays prepaid')
        worker_dir, source_dir = Path(profile['output']), Path(profile['sourceOutput'])
        need(worker_dir == HERE/'attempt-r1/worker-output' and source_dir == HERE/'attempt-r1/source-output'
            and Path(profile['exportOutput']) == HERE/'attempt-r1/export-output', 'Task-local exact output ownership')
        phase = read_json(worker_dir/'phase-work.json') if (worker_dir/'phase-work.json').exists() else None
        work = read_json(admission['work']['innerWorkFile'], supervisor['innerWork']) if supervisor['innerWork'] is not None else None
        if work is not None:
            need(type(work['cumulativeWork']) is int and profile['carriedWork'] <= work['cumulativeWork'] <= profile['maximumWork'],
                 'Saved work cannot refund the previous reservation')
            need(set(work) == {'status','cumulativeWork','maximumWork'}
                and work['maximumWork'] == profile['maximumWork']
                and work['cumulativeWork'] == supervisor['savedInnerCursor'], 'Exact saved worker accounting')
            need(supervisor['accountingCursor'] == work['cumulativeWork']+supervisor['supervisorChargedWork'],
                'Supervisor work appears exactly once')
        else:
            need(supervisor['accountingCursor'] == supervisor['maximumWork'], 'Unknown worker work retains conservative full offer')
        if phase is not None and work is not None:
            need(phase['cumulativeWork'] == work['cumulativeWork']
                and phase['sourceWork']+phase['observationWork'] == work['cumulativeWork']-profile['carriedWork']
                and phase['sourceWork'] <= profile['sourceAllowance']
                and phase['observationWork'] <= profile['nonSourceAllowance'], 'Source and non-source phase totals conserve one cursor')
        partial = read_json(worker_dir/'source-observations.json') if (worker_dir/'source-observations.json').exists() else None
        source = read_json(source_dir/'qualification.json', producer_record=True) if (source_dir/'qualification.json').exists() else None
        worker = read_json(worker_dir/'qualification.json') if (worker_dir/'qualification.json').exists() else None
        failure = read_json(worker_dir/'failure.json') if (worker_dir/'failure.json').exists() else None
        stages = []
        for number in range(3):
            stage = dict(stage=number)
            for prefix in ('producer-completed-stage-','projection-stage-'):
                path = source_dir/(prefix+str(number)+'.json')
                if path.exists():
                    item = read_json(path, producer_record=prefix == 'projection-stage-')
                    stage[prefix.rstrip('-')] = item
            stages.append(stage)
        scalar_source, scalar_stages = summarize_source_records(source, stages, budget,
            maximum_declarations=profile['retentionAdmission']['maximumScheduledDeclarationsPerStage'])
        record.update(sourceStages=scalar_stages, completedSourceObservations=partial,
            receiptRepresentation='exact-references-and-checked-NONVALUE-summary-v1',
            sourceReceiptFacts=[value for path, value in facts.items() if Path(path).is_relative_to(source_dir)
                and (Path(path).name == 'qualification.json' or Path(path).name.startswith(('projection-stage-', 'producer-completed-stage-')))],
            workerFailure=failure, sourceSummary=scalar_source, phaseWork=phase,
            supervisorStatus=supervisor['status'], supervisorReason=supervisor['reason'],
            runtime={key:supervisor[key] for key in ('seconds','timeoutSeconds','sampledGroupPeakRSSBytes',
                'exactChildPeakRSSBytes','rssStopBytes','monitorSeconds','supervisorCPUSeconds','cleanupConfirmed','finalOwnedLivePIDs')},
            invocationProfile=admission['invocationProfile'], runtimeFreeze=profile['runtimeFreeze'],
            accounting=dict(carriedWork=profile['carriedWork'], priorCursor=reservation.FINAL,
                abandonedUpperIncrement=profile['preExecutionAccounting']['abandonedUpperIncrement'], workerCursor=supervisor['savedInnerCursor'],
                supervisorChargedWork=supervisor['supervisorChargedWork'], completedSupervisorCursor=supervisor['accountingCursor'],
                unknownInnerExtraUpperBound=supervisor['unknownInnerExtraUpperBound'], conservativeGap=supervisor['conservativeGap'],
                rootControlPostPrefix=post_prefix, postAllowance=post_maximum, noRefund=True),
            postSourceIdentity=dict(guardFacts=len(admission['guardFacts']), allMatched=True))
        if supervisor['status'] == 'passed':
            need(supervisor['exitCode'] == 0 and source is not None and source['status'] == 'passed'
                and source['sourceProjectionQualified'] is True, 'Original complete three-stage source checker passed')
            need(worker is not None and worker['status'] == 'passed-source-and-export-boundary'
                and work is not None and phase is not None and work['status'] == phase['status'] == 'passed',
                'Source and export worker finalization passed')
            need(worker['sourceReceipt']['receipt'] == facts[str(source_dir/'qualification.json')],
                'Worker consumed the exact full source receipt independently read by post')
            need(len(partial['stages']) == len(source['projectionChecked']) == 3, 'All three actual source checker returns retained')
            for number, stage in enumerate(stages):
                producer = stage['producer-completed-stage']
                checked = stage['projection-stage']
                need(producer['status'] == checked['status'] == 'passed'
                    and producer['stage'] == checked['stage'] == number
                    and checked['checked'] == source['projectionChecked'][number]
                    and partial['stages'][number]['stage'] == number
                    and partial['stages'][number]['sourceCheckerReturned'] is True,
                    'Six original producer/checker stages and retained callbacks agree')
            template = read_json(profile['sourceTemplate']['path'],profile['sourceTemplate'])
            qualified = read_json(profile['sourceQualification']['path'],profile['sourceQualification'])
            need(source['sourceFreeze'] == profile['activeSourceFreeze']
                and all(source[key] == qualified[key] for key in ('checkpoint','constructor','proof')),
                'Original source freeze and immutable checkpoint/proof association')
            exported = worker['export']; consumer = exported['consumer']; independent = exported['independent']
            need(exported['originalR22StreamsMatched'] is True and consumer['fixtureExporter'] is False
                and consumer['sourceManagedBytes'] == profile['managedBytes']
                and consumer['exportManagedBytes'] == profile['export']['managedBytes'], 'Real public exporter and distinct caps')
            need(exported['counts'] == exported['census']['counts'], 'Same-source count and emission agree exactly')
            need(independent['status'] == 'passed-independent-connected-original-occurrence-mapping'
                and independent['sourceStages'] == 3 and independent['sourceParameterTableChecked'] is True,
                'Independent full original mapping and complete metadata passed')
            need(independent['contexts'] == exported['counts']['contexts']
                and independent['occurrences'] == exported['counts']['occurrences'], 'Independent context/occurrence counts agree')
            need(len(consumer['checkedStages']) == 3, 'Three fresh sparse checks retained')
            for number, checked in enumerate(consumer['checkedStages']):
                sparse = checked['sparse']; selected = profile['export']['streams'][number]
                need(checked['stage'] == number and sparse['status'] == 'passed-conditional-source-AD-stream'
                    and sparse['sha256'] == selected['sha256'] and sparse['bytes'] == selected['bytes'],
                    'Fresh sparse checker matches the exact selected original stream')
            program = exported['program']
            need(Path(program['path']) == Path(profile['exportOutput'])/'program.program'
                and 0 < program['bytes'] <= 2**31, 'Exact accepted program output and serialized bound')
            actual = exact(dict(path=program['path'],bytes=program['bytes'],sha256=program['sha256']), 2**31)
            need(not mismatches and actual['bytes'] == exported['counts']['tables']['bytes']
                and program['sections'] == exported['counts']['tables']['sections'], 'Bounded accepted program digest and table counts')
            descriptor = independent['descriptor']
            for name, expected in descriptor['artifacts'].items():
                pair = profile['export']['descriptorContract'][name]
                need(expected['path'] == pair[0] and expected['sha256'] == pair[1], 'Independent descriptor matches caller native identity')
            record.update(status='passed-original-source-and-independent-export',
                exportSummary=dict(program=program, tables=exported['counts']['tables'],
                    occurrences=exported['counts']['occurrences'], contexts=exported['counts']['contexts'],
                    priorCloneCount=len(exported['counts']['clones']), independentStatus=independent['status'],
                    publicRootIncidences=independent['publicRootIncidences'], parameterRows=independent['parameterRows'],
                    serializedSDKRoots=independent['serializedSDKRoots'], sparseStages=consumer['checkedStages'],
                    peakManagedBytes=exported['peakManagedBytes'], storage=exported['storage'], work=exported['work']),
                originalSourceCheckerPassed=True, freshSparseChecksPassed=True, independentMappingPassed=True)
        else:
            record['status'] = 'failed-original-export-attempt-preserved'
    except BaseException as error:
        primary = error
        record.update(status='failed-postcheck', postError=type(error).__name__, detail=str(error)[:8192], identityMismatches=mismatches)
    finally:
        record.update(supervisor=facts[str(terminal)], postWork=budget.used,
            additionalPostWork=budget.used-post_prefix, continuationCursor=conserved_cursor(supervisor,budget.used,post_prefix,post_maximum),
            postAllowance=post_maximum, postTool=tool_fact,
            outputIdentities=[fact for path,fact in facts.items() if Path(path).is_relative_to(HERE)
                and path not in {row['path'] for row in admission.get('guardFacts',())}])
        need(record['continuationCursor'] <= supervisor['maximumWork']+post_maximum, 'Global post continuation stays within admitted total')
        raw = encode_outcome(record)
        with target.open('xb') as output:
            output.write(raw)
        print(json.dumps(dict(status=record['status'],path=str(target),bytes=len(raw),
            sha256=hashlib.sha256(raw).hexdigest(),postWork=budget.used,continuationCursor=record['continuationCursor'])))
    if primary is not None:
        raise primary


if __name__ == '__main__':
    main()
