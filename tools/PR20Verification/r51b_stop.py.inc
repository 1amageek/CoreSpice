def check_stop(receipt):
    require(receipt.get('supervisor') == PRIOR_SUPERVISOR
            and receipt.get('supervisorReason') == 'disk-floor-stop'
            and receipt.get('status') == 'failed-original-export-attempt-preserved'
            and receipt.get('supervisorStatus') == 'failed' and 'exportSummary' not in receipt
            and receipt['SDKRuns'] == 0 and receipt['globalQualification'] is False
            and all(receipt[key] is None for key in ('phaseWork', 'workerFailure',
                    'completedSourceObservations', 'sourceSummary')), 'R51b stopped before the worker summary')
    stages = receipt['sourceStages']
    require(type(stages) is list and len(stages) == 3 and stages[1:] == [{'stage': 1}, {'stage': 2}]
            and set(stages[0]) == {'stage', 'producer-completed-stage', 'projection-stage'}
            and stages[0]['stage'] == 0, 'Only the stage zero pair returned')
    producer = stages[0]['producer-completed-stage']
    checker = stages[0]['projection-stage']
    require(producer['status'] == checker['status'] == 'passed'
            and producer['stage'] == checker['stage'] == 0
            and producer['candidatePairs'] == 6413444 and checker['checkerPairs'] == 22894918
            and all(producer[k] == checker[k] for k in ('inventoryBytes', 'planBytes', 'adapterBytes',
                    'publicRoots', 'candidatePairs', 'candidateStagePairs', 'sourceDemands')),
            'R51b matching source group')
    a = receipt['accounting']
    require(a['priorCursor'] == 29470251719747 and a['carriedWork'] == 29470320263117
            and a['workerCursor'] is None and a['supervisorChargedWork'] == 7382667
            and a['unknownInnerExtraUpperBound'] == 2404031312753
            and a['completedSupervisorCursor'] == 31893256346000 and a['noRefund'] is True
            and receipt['postWork'] == 50408073
            and a['completedSupervisorCursor'] + receipt['postWork'] == receipt['continuationCursor'] == FINAL,
            'Reserve the full interruption and add post work once')


def check_supervisor(record):
    require(record['reason'] == 'disk-floor-stop' and record['status'] == 'failed'
            and record['primaryFailure'] is None and record['supervisor']['sha256'] == SUPERVISOR_SHA
            and record['sampleCount'] == 4236 and record['exitCode'] == -15
            and record['diskFloorBytes'] == 5368709120 and record['rssStopBytes'] == 8589934592
            and [item['signal'] for item in record['cleanupSignals']] == [2, 15]
            and all(item['attempted'] is True and item['status'] == 'sent' for item in record['cleanupSignals'])
            and record['ownedPGID'] == 97436 and record['cleanupConfirmed'] is True
            and record['finalOwnedLivePIDs'] == [] and record['secondaryFailures'] == []
            and record['savedInnerCursor'] is None and record['innerWork'] is None
            and record['lastObservedInnerCursor'] == 29489077855942
            and record['supervisorChargedWork'] == 7382667
            and record['unknownInnerExtraUpperBound'] == 2404031312753
            and record['maximumWork'] == record['accountingCursor'] == 31893256346000,
            'Reaped R51b group with the full debit')
