def check_stop(receipt):
    require(receipt.get('supervisor') == PRIOR_SUPERVISOR
            and receipt.get('supervisorReason') == 'disk-floor-stop'
            and receipt.get('status') == 'failed-original-export-attempt-preserved'
            and receipt.get('supervisorStatus') == 'failed' and 'exportSummary' not in receipt
            and receipt['SDKRuns'] == 0 and receipt['globalQualification'] is False,
            'R50 is an interruption only')
    observation = receipt['completedSourceObservations']
    require(type(observation) is dict and observation.get('status') == 'source-return-observations-only'
            and observation.get('attemptStatus') == 'failed'
            and observation.get('ADQualified') is False and observation.get('SDKExportQualified') is False
            and [s['stage'] for s in observation['stages']] == [0, 1, 2]
            and all(s['sourceCheckerReturned'] is True for s in observation['stages']),
            'All original source stages returned before interruption')
    summary = receipt['sourceSummary']
    stages = receipt['sourceStages']
    require(type(summary) is dict and summary.get('status') == 'passed'
            and summary.get('sourceProjectionQualified') is True and summary.get('ADQualified') is False
            and summary.get('SDKExportQualified') is False and [s['stage'] for s in stages] == [0, 1, 2],
            'Only the three original source checks passed')
    for stage in stages:
        producer = stage['producer-completed-stage']
        projection = stage['projection-stage']
        require(producer['status'] == projection['status'] == 'passed'
                and producer['stage'] == projection['stage'] == stage['stage']
                and all(producer[k] == projection[k] for k in ('inventoryBytes', 'planBytes', 'adapterBytes',
                        'publicRoots', 'candidatePairs', 'candidateStagePairs', 'sourceDemands')),
                'Matching producer and projection')
    a = receipt['accounting']
    phase = receipt['phaseWork']
    failure = receipt['workerFailure']
    require(phase == dict(status='failed', cumulativeWork=29470140318003, maximumWork=30820451086915,
                          sourceWork=139889050166, sourceAllowance=241394990064,
                          observationWork=932589086500, observationAllowance=2181393915514)
            and type(failure) is dict and failure.get('error') == 'KeyboardInterrupt'
            and failure.get('status') == 'failed' and failure.get('globalQualification') is False
            and failure.get('work') == {k: v for k, v in phase.items() if k != 'status'}, 'Saved failed phase and worker work')
    pos = failure.get('position')
    require(type(pos) is dict and pos.get('consumerStart') == 28537651240747
            and pos.get('check_occurrences.count') == 7253405
            and pos.get('check_occurrences.at') == 2601100
            and pos.get('check_occurrences.stage') == pos.get('check_occurrences.function') == 1,
            'Interrupted independent occurrence read')
    require(a['carriedWork'] == 28397662181337 and a['workerCursor'] == phase['cumulativeWork']
            and a['workerCursor'] == a['carriedWork'] + phase['sourceWork'] + phase['observationWork']
            and a['unknownInnerExtraUpperBound'] is None and a['supervisorChargedWork'] == 58538190
            and a['completedSupervisorCursor'] == a['workerCursor'] + a['supervisorChargedWork']
            and receipt['postWork'] == 52863554 and a['noRefund'] is True
            and a['completedSupervisorCursor'] + receipt['postWork'] == receipt['continuationCursor'] == FINAL,
            'Carry saved work plus supervisor and post charges once')


def check_supervisor(record):
    inner = dict(path=str(HERE.parent/'original-export-r50/attempt-r1/worker-output/work.json'),
                 bytes=86, sha256='0162ccf9c0df07c306b585a8c36c819ddc6d94e029d3bc069541379b3599b067')
    require(record['reason'] == 'disk-floor-stop' and record['status'] == 'failed'
            and record['primaryFailure'] is None and record['supervisor']['sha256'] == SUPERVISOR_SHA
            and record['sampleCount'] == 85588 and record['exitCode'] == -15
            and record['diskFloorBytes'] == 5368709120 and record['rssStopBytes'] == 8589934592
            and [item['signal'] for item in record['cleanupSignals']] == [2, 15]
            and all(item['attempted'] is True and item['status'] == 'sent' for item in record['cleanupSignals'])
            and record['ownedPGID'] == 49906 and record['cleanupConfirmed'] is True
            and record['finalOwnedLivePIDs'] == [] and record['secondaryFailures'] == []
            and record['savedInnerCursor'] == 29470140318003 and record['innerWork'] == inner
            and record['lastObservedInnerCursor'] == 28537611419339
            and record['unknownInnerExtraUpperBound'] is None and record['supervisorChargedWork'] == 58538190
            and record['accountingCursor'] == 29470198856193 and record['maximumWork'] == 30820598264220,
            'Reaped R50 worker and exact measured charge')
