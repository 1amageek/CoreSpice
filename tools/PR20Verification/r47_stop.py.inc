def check_stop(receipt):
    require(receipt.get('supervisor') == PRIOR_SUPERVISOR and receipt.get('supervisorReason') == 'disk-floor-stop',
            'Only the exact interrupted source attempt qualifies')
    failure = receipt.get('workerFailure')
    require(type(failure) is dict and failure.get('error') == 'KeyboardInterrupt'
            and failure.get('detail') == '' and failure.get('position') == {}
            and failure.get('globalQualification') is False and failure.get('status') == 'failed',
            'Source interruption before export')
    observed = receipt['completedSourceObservations']
    require(receipt['sourceSummary'] is None and receipt['phaseWork'] is None
            and observed['attemptStatus'] == 'failed' and observed['status'] == 'source-return-observations-only'
            and observed['ADQualified'] is False and observed['SDKExportQualified'] is False
            and [s['stage'] for s in observed['stages']] == [0, 1]
            and all(s['sourceCheckerReturned'] is True for s in observed['stages']),
            'Only the first two source checks returned')
    a = receipt['accounting']
    require(a['carriedWork'] == 21128492755456 and a['workerCursor'] is None
            and a['unknownInnerExtraUpperBound'] == 2343730978990
            and a['completedSupervisorCursor'] == 23551428838339
            and a['completedSupervisorCursor'] + receipt['postWork'] == receipt['continuationCursor'] == FINAL
            and a['noRefund'] is True, 'Full supervisor reservation plus post work')


def check_supervisor(record):
    require(record['reason'] == 'disk-floor-stop' and record['status'] == 'failed'
            and record['exitCode'] == -15 and record['diskFloorBytes'] == 5368709120
            and [item['signal'] for item in record['cleanupSignals']] == [2, 15]
            and record['ownedPGID'] == 6151 and record['cleanupConfirmed'] is True
            and record['finalOwnedLivePIDs'] == [] and record['secondaryFailures'] == []
            and record['savedInnerCursor'] is None and record['innerWork'] is None
            and record['lastObservedInnerCursor'] == 21207550682044
            and record['unknownInnerExtraUpperBound'] == 23551281661034 - record['lastObservedInnerCursor']
            and record['accountingCursor'] == record['maximumWork'] == 23551428838339,
            'Reaped R47 worker and full missing-work reservation')
