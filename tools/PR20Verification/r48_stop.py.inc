def check_stop(receipt):
    require(receipt.get('supervisor') == PRIOR_SUPERVISOR
            and receipt.get('supervisorReason') == 'supervisor-TimeoutExpired'
            and receipt['workerFailure'] is None and receipt['phaseWork'] is None
            and receipt['completedSourceObservations'] is None and 'exportSummary' not in receipt,
            'Only the preserved monitor failure without worker receipts qualifies')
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
    require(a['carriedWork'] == 23551548206608 and a['workerCursor'] is None
            and a['unknownInnerExtraUpperBound'] == 2282839713608
            and a['completedSupervisorCursor'] == 25974484289491 and receipt['postWork'] == 52171230
            and a['completedSupervisorCursor'] + receipt['postWork'] == receipt['continuationCursor'] == FINAL
            and a['noRefund'] is True, 'Full supervisor reservation plus post work')


def check_supervisor(record):
    failure = record['primaryFailure']
    require(record['reason'] == 'supervisor-TimeoutExpired' and record['status'] == 'failed'
            and type(failure) is dict and failure.get('error') == 'TimeoutExpired'
            and "'/bin/ps', '-g', '41595'" in failure['detail']
            and record['exitCode'] == -15 and record['diskFloorBytes'] == 5368709120
            and [item['signal'] for item in record['cleanupSignals']] == [2, 15]
            and all(item['attempted'] is True and item['status'] == 'sent' for item in record['cleanupSignals'])
            and record['ownedPGID'] == 41595 and record['cleanupConfirmed'] is True
            and record['finalOwnedLivePIDs'] == [] and record['secondaryFailures'] == []
            and record['savedInnerCursor'] is None and record['innerWork'] is None
            and record['lastObservedInnerCursor'] == 23691497398578
            and record['unknownInnerExtraUpperBound'] == 25974337112186 - record['lastObservedInnerCursor']
            and record['accountingCursor'] == record['maximumWork'] == 25974484289491,
            'Reaped R48 worker and full missing-work reservation')
