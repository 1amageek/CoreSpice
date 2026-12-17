"""Bounded preparation and startup guard for one original source/export attempt."""
import argparse
import ast
import tarfile
import hashlib
import importlib.util
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys

HERE=Path(__file__).resolve().parent;ADM=HERE.parent/'original-source-admission-r1';sys.path.insert(1,str(ADM))
from placement import PreparationBudget,require_environment,guard_fact,physical
from prepare_original import ROOT,SOURCE,immutable_locations,resource_sibling as historical_resource_sibling
from prepare_launch import read_json,fact,write,encoded,need
from Budget import Budget
import reservation
from placement import PROJECTED, PROJECTED_PINS, check_projection
from ProgramExport.FreshSourceRetention import FreshSourceRetention
from ownership_inventory import inventory_work_bound

PREVIOUS_EXPORT=HERE.parent/'original-export-r5'
CUMULATIVE_PREDECESSOR=HERE.parent/'original-export-r45'
AD_OWNER=HERE.parent/'original-ad-r22'
CHECKED_SOURCE=HERE.parent/'original-export-r16'
EXPORT_EVIDENCE=HERE.parent/'original-export-r10/outcome-metadata-r1.json'
EXPORT_EVIDENCE_SHA='ae36d14ba15e9af346ca6b34e989f0e82a1df12d967f1c93e9e21210f66580b6'
QUALIFIED_CONSUMER=HERE/'export_consumer.py'
PREDECESSOR_SHA='c622fab68fd6958572d2929e47dcf745a59759b52521899cdfb1f5efbaf95c85'
AD_SHA='8163dddb2de6642308aa2c85c78703a5abf51267dd9d9899031f90d8fdcc1636'
PRIOR=20459871722754
SOURCE_FLOOR=2018545028
SOURCE_EVIDENCE_SHA='44cfc3340dd7c0937b03a27755d820670ad12e7d7deb3f09f7e0f966215e377a'
POST_SHA='f26f02e4018f66562d4f3032ba76970d843f2c6712087141a17def584c361c66'
CONSUMER_SHA='bd981e84fddb8f1a36df251c47ea094923ba0dfa121e32fa82bcef8d3b966454'
CONSUMER_QUALIFICATION_SHA='db0e786c532999a75a9aab073a152f44dfd9d0988ea1f18be680d846a6c4074f'
NONVALUE_QUALIFICATION_SHA='8c36eecda9a3a1bf42dc9340b1ff104744d7808821f58b7a928c9a9b1d81b0f1'
NONVALUE_QUALIFICATION_PATH=HERE/'qualification.json'
PREP=24000000
SOURCE_WORK=241394990064
OBSERVATION=13784082306
MEASURED_EXPORT_PREFIX=216958451463
UNMEASURED_TARGET_WORK=1036808522375
EXPORT_WORK=1036808522375+93992788458+UNMEASURED_TARGET_WORK
ROOT_CONTROL_METADATA_BYTES=2*1048576
ROOT_CONTROL_MONITOR_WORK=8388608
ROOT_MONITOR_MAXIMUM_CALLS=318
ROOT_MONITOR_MINIMUM_INTERVAL=140
ROOT_MONITOR_WORK_PER_CALL=20484
SUPERVISOR_WORK=147177305


REPLACEMENT_NAMES=('SourceStageRematerialization.py','SourceStageRematerializationChecker.py','DESIGN.md','TestSourceStageRematerialization.py','TestSourceCStringCycles.py')


def validate_active_freeze(historical,active,association,qualification):
    need(association['schema']=='qualified-NONVALUE-source-premise-replacements-v1'
        and association['qualification']==qualification,'Explicit qualified checker metadata association')
    rows=association['replacements']
    need(type(rows)is list and len(rows)==5,'Only the five identified historical source facts change')
    paths={str(SOURCE/name)for name in REPLACEMENT_NAMES}
    need({row['historical']['path']for row in rows}==paths,'Exact producer, checker and parent-design replacements')
    by_path={row['historical']['path']:row for row in rows}
    for row in rows:
        old=row['historical'];archive=row['historicalArchive'];current=row['current']
        need(current['path']==old['path']and archive['bytes']==old['bytes']and archive['sha256']==old['sha256'],
            'Historical bytes remain independently available, without replacing the historical fact')
    expected=dict(historical,sourceFacts=[by_path[row['path']]['current']if row['path']in by_path else row for row in historical['sourceFacts']])
    need(all(row['historical']in historical['sourceFacts']for row in rows)and active==expected,
        'Every original C, checkpoint, mathematical and other source-freeze fact remains unchanged')


def source_sibling(raw):
    base,association=historical_resource_sibling(raw);text=base.decode('utf8')
    old="stage_owned=result['adapter'].bytes+result['plan']['managedBytes']+result['inventory']['managedBytes']"
    new=old+"+stage_check['scheduledNonvalueDeclarationBytes']"
    need(text.count(old)==1 and new not in text,'One exact checked tuple retained-owner accounting site')
    text=text.replace(old,new)
    need(text.replace(new,old).encode('utf8')==base,'Only detached metadata retention changes the resource sibling')
    def calls(value):
        names={'scalarize_complete_stage','check_complete_stage_wiring','read_checkpoint','rematerialize','check_rematerialization'}
        return[ast.dump(n,include_attributes=False)for n in ast.walk(ast.parse(value))if isinstance(n,ast.Call)and isinstance(n.func,ast.Name)and n.func.id in names]
    need(calls(text)==calls(raw),'All original source/checker calls and arguments remain byte-structurally unchanged')
    return text.encode('utf8'),dict(association,siblingSHA256=hashlib.sha256(text.encode('utf8')).hexdigest(),
        resourceEdits=association['resourceEdits']+1,checkedNonvalueBytesRetainedExactlyOnce=True)


def check_terminal(outcome):
    need(outcome['continuationCursor']==PRIOR and outcome['status']=='failed-original-export-attempt-preserved'
        and outcome['supervisorStatus']=='failed' and outcome['supervisorReason']=='disk-floor-stop'
        and outcome['runtime']['cleanupConfirmed'] is True and outcome['runtime']['finalOwnedLivePIDs']==[]
        and outcome['SDKRuns']==0 and outcome['releaseQualified'] is False,
        'Exact R45 terminal cursor and cleanup')
    reservation.check_stop(outcome)


def checked_streams(outcome):
    from ProgramExport.ActualBoundary import R22_STREAMS
    need(outcome['status']=='passed-original-source-and-conditional-AD'
        and outcome['continuationCursor']==8004214996281 and outcome['supervisorStatus']=='passed'
        and outcome['sourceSummary']['sourceProjectionQualified'] is True
        and outcome['runtime']['cleanupConfirmed'] is True and outcome['runtime']['finalOwnedLivePIDs']==[]
        and outcome['originalSourceCheckerPassed'] is True and outcome['freshSparseChecksPassed'] is True
        and outcome['SDKRuns']==0 and all(outcome[k] is False for k in ('independentMappingPassed',
            'programExported','historyQualified','runtimeDomainQualified','releaseQualified','runtimeEquivalent')),
        'R22 terminal source and AD scope only')
    stages=outcome['ADStages']
    need(type(stages) is list and len(stages)==len(R22_STREAMS)==3,'Three original stages')
    selected=[]
    for i,size in enumerate((105245782,197937962,266976190)):
        row=stages[i]
        path=AD_OWNER/'attempt-r1/export-output'/f'stage-{i}-candidate.jsonl'
        need(type(row['stage']) is int and row['stage']==i and row['output']==str(path)
            and all(type(row[key]['bytes']) is int and row[key]['bytes']==size
                and row[key]['sha256']==R22_STREAMS[i] for key in ('writer','stream')),
            'Exact ordered R22 writer and independent check')
        selected.append(dict(path=str(path),bytes=size,sha256=R22_STREAMS[i]))
    return selected


def prepare(nonvalue_path,nonvalue_sha):
    need(type(PRIOR)is int and type(PREDECESSOR_SHA)is str and len(PREDECESSOR_SHA)==64,
        'R46 requires the verified R45 terminal')
    require_environment();budget=PreparationBudget(PREP);cache={}
    def fact(path,owner):
        key=str(Path(path))
        if key in cache:owner.charge();return cache[key]
        unused,result=owner.read(Path(path),retain=False,maximum_bytes=1048576);cache[key]=result;return result
    prepared=HERE/'prepared-r1';prepared.mkdir(exist_ok=False);status='failed'
    try:
        reservation.check_history()
        historical_cost,increment=reservation.evidence(budget)
        check_projection()
        for name,pin in PROJECTED_PINS.items():
            need(fact(PROJECTED/name,budget)['sha256']==pin,'Exact projection control')
        template_path=ADM/'attempt-r3/invocation-profile.json';qualification_path=ADM/'attempt-r3/source-output/qualification.json'
        template=read_json(template_path,budget);predecessor=fact(CUMULATIVE_PREDECESSOR/'outcome-metadata-r1.json',budget)
        need(predecessor['sha256']==PREDECESSOR_SHA,'Exact preserved R45 predecessor outcome')
        check_terminal(read_json(Path(predecessor['path']),budget))
        previous_stop=reservation.PRIOR_SUPERVISOR
        need(fact(Path(previous_stop['path']),budget)==previous_stop,'Prior supervisor identity')
        reservation.check_supervisor(read_json(Path(previous_stop['path']),budget))
        conditional=fact(AD_OWNER/'outcome-metadata-r1.json',budget)
        need(conditional['sha256']==AD_SHA,'Exact preserved R22 AD receipt')
        outcome=read_json(Path(conditional['path']),budget)
        need(outcome['sourceSummary']['status']=='passed'and outcome['sourceSummary']['sourceProjectionQualified']is True,
            'R22 completed prior source qualification')
        export_evidence=fact(EXPORT_EVIDENCE,budget)
        need(export_evidence['sha256']==EXPORT_EVIDENCE_SHA,'Exact separate measured R10 export evidence')
        export_measured=read_json(Path(export_evidence['path']),budget)
        need(export_measured['phaseWork']['observationWork']==MEASURED_EXPORT_PREFIX
            and export_measured['sourceSummary']['status']=='passed'and export_measured['sourceSummary']['sourceProjectionQualified']is True,
            'R10 actual source completion and observed export prefix are retained operating evidence')
        evidence=fact(PREVIOUS_EXPORT/'outcome-r1.json',budget)
        need(evidence['sha256']==SOURCE_EVIDENCE_SHA,'Exact retained R5 source/count/export-prefix evidence')
        source_evidence=read_json(Path(evidence['path']),budget)
        nonvalue=fact(nonvalue_path,budget)
        need(nonvalue_path.resolve()==NONVALUE_QUALIFICATION_PATH.resolve()and type(nonvalue_sha)is str and nonvalue['sha256']==nonvalue_sha==NONVALUE_QUALIFICATION_SHA,'Explicit caller-selected qualified source-owned NONVALUE declaration identity')
        nonvalue_record=read_json(nonvalue_path,budget)
        need(type(nonvalue_record)is dict and nonvalue_record.get('status')=='qualified-unsigned-diagnostic-join'
            and nonvalue_record.get('sourceStages')==3 and nonvalue_record.get('pythonHashSeed')==0,'Qualified narrow source-owned NONVALUE declaration receipt')
        pins=nonvalue_record.get('sourcePins')
        need(type(pins)is dict and len(pins)==33,'Bounded exact qualified NONVALUE and retained-owner source pins')
        need(all(str(SOURCE/'ProgramExport'/name)in pins for name in('ActualBoundary.py','SourceLowering.py','CheckMapping.py','SourceMap.py','ForwardValidity.py','CInteger.py','FreshSourceRetention.py','TestRewrittenNonvalueMapping.py','TestCrossBlockStoreResult.py','TestCrossBlockStoreMapping.py','TestDiagnosticCounter.py','TestOriginalPriorFixture.py')),'Corrected boundary, producer and independent source-owned NONVALUE declaration owner identities')
        for path,pinned in pins.items():
            current=fact(Path(path),budget)
            need(type(pinned)is dict and set(pinned)=={'bytes','sha256'}and current['bytes']==pinned['bytes']and current['sha256']==pinned['sha256'],'Qualified exact source-owned NONVALUE source bytes still match')
        inventory_qualification=fact(HERE/'inventory-qualification.json',budget)
        need(inventory_qualification['sha256']=='38e1426097fbf55d380cf577967304ec09295ffa9e48a871faadc855bfd04987','Exact scoped streaming inventory qualification')
        inventory_checked=read_json(Path(inventory_qualification['path']),budget)
        need(inventory_checked['status']=='qualified-task-local-streamed-ownership-inventory'and inventory_checked['cases']==21 and inventory_checked['children']==inventory_checked['reaped']and inventory_checked['fdBefore']==inventory_checked['fdAfter'],'Qualified complete ownership matching and observer release')
        for path,expected in inventory_checked['sourcePins'].items():
            current=fact(Path(path),budget)
            need(current['bytes']==expected['bytes']and current['sha256']==expected['sha256'],'Exact tested inventory implementation, regression and contract')
        tested_inventory=next(row for path,row in inventory_checked['sourcePins'].items() if physical(Path(path))==CHECKED_SOURCE/'ownership_inventory.py')
        local_inventory=fact(HERE/'ownership_inventory.py',budget)
        need(all(local_inventory[key]==tested_inventory[key]for key in('bytes','sha256')),
            'R13 inventory retains byte identity with the qualified R13 512 KiB implementation')
        frozen=read_json(Path(template['currentSourceFreeze']['path']),budget)
        options=dict(zip(template['r76Argv'][::2],template['r76Argv'][1::2]));old=read_json(Path(options['--old-admission']),budget);old_options=dict(zip(old['command'][2::2],old['command'][3::2]))
        constructor=read_json(Path(old_options['--checkpoint-receipt']),budget)
        need(not any(str(Path(row['path']).resolve())in pins for row in constructor['binding']['sourcePins']),
            'The unchanged original constructor/checkpoint source pins need no new replacement')
        before=list({f['path']:f for f in frozen['sourceFacts']+list(immutable_locations(constructor,frozen,old_options))}.values())
        replacements=[];archive_path=PREVIOUS_EXPORT/'prepared-r1/reviewed-source.tar'
        archive_expected=dict(path=str(archive_path),bytes=5969920,sha256='bcaf0122df349a2ee0373b159934c4dc47d333d7ec7a33158596240b6c925680')
        historical=[row for row in frozen['sourceFacts']if row['path']in {str(SOURCE/name)for name in REPLACEMENT_NAMES}]
        need(len(historical)==5,'Producer, checker, contract and two fixture source files')
        # Retain the authenticated R5 archive and detached historical members
        # only where each member matches the historical source freeze exactly.
        archive_read_bytes=0
        unused,observed_archive=budget.read(archive_path,archive_expected['sha256'],retain=False,maximum_bytes=archive_expected['bytes'])
        need(observed_archive==archive_expected,'Genuine retained R5 source archive')
        for old_fact in historical:
            name=Path(old_fact['path']).name
            test=name.startswith('Test')
            location=HERE/('original-'+name) if test or name=='SourceStageRematerialization.py' else CHECKED_SOURCE/'prepared-r1'/('historical-'+name)
            detached=fact(location,budget)
            need(detached==dict(old_fact,path=str(location)),'Exact archived historical member')
            current=dict(path=old_fact['path'],**pins[old_fact['path']])
            need(fact(Path(current['path']),budget)==current,'Exact qualified replacement')
            replacements.append(dict(historical=old_fact,historicalArchive=detached,current=current,
                reason='Workspace fixture relocation' if test else 'Qualified diagnostic count and NONVALUE metadata contract'))
        association=dict(schema='qualified-NONVALUE-source-premise-replacements-v1',qualification=nonvalue,
            historicalSourceFreeze=template['currentSourceFreeze'],genuineArchiveVerifiedAtPreparation=archive_expected,
            replacements=replacements,freshOriginalThreeStageCompletionRequired=True,historicalSuccessUsedCurrentChecker=False)
        by_path={row['historical']['path']:row for row in replacements}
        active=dict(frozen,sourceFacts=[by_path[row['path']]['current']if row['path']in by_path else row for row in frozen['sourceFacts']])
        validate_active_freeze(frozen,active,association,nonvalue)
        active_fact=write(prepared/'active-source-freeze.json',active,budget)
        association_fact=write(prepared/'source-premise-replacements.json',association,budget)
        immutable=[by_path[row['path']]['historicalArchive']if row['path']in by_path else row for row in before]
        for expected in immutable:need(fact(Path(expected['path']),budget)==expected,'All unchanged constructor and archived historical source premises still match')
        # The recorded original graph bounds unique source-ID declaration rows.
        counts=source_evidence['sourceSummary']['counts'];maximum=counts['opCounts']['uninitialized']
        need(maximum==2720 and counts['checkpoint']==source_evidence['sourceSummary']['checkpoint'],'Recorded authenticated original UNINIT count and checkpoint')
        prior_profile=read_json(Path(source_evidence['invocationProfile']['path']),budget)
        prior_runtime=read_json(Path(source_evidence['runtimeFreeze']['path']),budget)
        old_outcome=read_json(ADM/'r3-outcome.json',budget)
        old_header=old_outcome['stages'][0]['census']['collectorHeaderBytes']
        need(all(row['census']['collectorHeaderBytes']==old_header for row in old_outcome['stages']), 'Measured original collector baseline is common to all stages')
        header=FreshSourceRetention.measured_header_bytes();header_delta=max(0,header-old_header)
        retention=dict(originalNodeCount=counts['nodes'],maximumScheduledDeclarationsPerStage=maximum,
            maximumCheckedBytesPerStage=512+256*maximum,collectorHeaderBytes=header,previousCollectorHeaderBytes=old_header,
            measuredCollectorHeaderDelta=header_delta,previousSourceOfferBytes=prior_profile['export']['occupiedSourceBytes'],
            maximumAdditionalTupleBytes=3*(512+256*maximum),boundFromOutcome=evidence,
            boundMeaning='Unique independently checked declaration source IDs are a subset of original UNINIT nodes; each stage checks the bound at capture')
        source_offer=retention['previousSourceOfferBytes']+retention['maximumAdditionalTupleBytes']+header_delta
        need(source_offer==SOURCE_FLOOR and outcome['invocationProfile']['path']!=source_evidence['invocationProfile']['path'],
            'R5 evidence adds metadata once; R45 supplies the cumulative cursor and R22 supplies streams; R10 remains historical and R42 supplies the measured prefixes')
        need(source_offer<2**32,'Explicit source envelope coexists within export managed cap')
        paths=sorted(p for p in(SOURCE/'ProgramExport').glob('*.py')if not p.name.startswith('Test'))+[SOURCE/'ProgramExport/DESIGN.md']
        paths += [HERE/n for n in('placement.py','prepare_original.py','qualify_inputs.py','run_export.py','prepare_export.py','post_export.py','ownership_inventory.py','archive_review.py')]+[QUALIFIED_CONSUMER]+[ADM/n for n in('prepare_original.py','prepare_launch.py','resource_observer.py')]
        paths += [Path(f['path'])for f in template['callerFacts']if '/ProgramExport/'not in f['path']and '/original-source-admission-r1/'not in f['path']]
        paths += [HERE/'SPEC.md',HERE/'DESIGN.md',HERE/'reservation.py',reservation.HISTORY]
        paths += [PROJECTED/name for name in sorted(PROJECTED_PINS)]
        paths += [Path(path)for path in pins]
        paths += [Path(path)for path in inventory_checked['sourcePins']]
        runtime=[fact(p,budget)for p in dict.fromkeys(paths)]+[nonvalue,inventory_qualification]
        need(next(row['sha256']for row in runtime if row['path']==str(HERE/'post_export.py'))==POST_SHA,
            'Exact reviewed standalone metadata post tool')
        need(next(row['sha256']for row in runtime if row['path']==str(QUALIFIED_CONSUMER))==CONSUMER_SHA,
            'Exact source-envelope and cleanup-qualified local consumer')
        consumer_qualification=fact(HERE/'consumer-floor-qualification.json',budget)
        need(consumer_qualification['sha256']==CONSUMER_QUALIFICATION_SHA,'Exact local consumer boundary qualification')
        old_runtime={str(physical(Path(row['path']))):guard_fact(row) for row in prior_runtime['runtimeFacts']}
        for original_row in runtime:
            row=guard_fact(original_row)
            if row['path']in old_runtime and row!=old_runtime[row['path']]:
                need(row['path']in pins and row==dict(path=row['path'],**pins[row['path']]),'Only qualified current runtime source replacements')
            elif row['path']not in old_runtime:
                need(Path(row['path']).is_relative_to(HERE)or row==historical_cost[0] or row['path']in pins or row==nonvalue
                    or original_row['path']in inventory_checked['sourcePins']and original_row==dict(path=original_row['path'],**inventory_checked['sourcePins'][original_row['path']]),
                    'Only owned controls or exact qualified source/inventory runtime facts')
        source_template=fact(template_path,budget);source_qualification=fact(qualification_path,budget)
        semantic=write(prepared/'semantic-profile.json',dict(kind='official-bsim450-original-source-osdipr1',sourceFreeze=active_fact,historicalSourceFreeze=template['currentSourceFreeze'],qualifiedMetadataCorrection=association_fact,rawColumns=11,
            sdkCommit='d8b79384183781efee4e91458e5d0ab71d837e43',domain='checked-original-source-real',ADSource='checked-sparse-v3',globalQualification=False),budget)
        native=ROOT/'.verification/official-bsim450-diagnostic-r1'
        selected={'nativeImage':(native/'libofficial_bsim450.dylib','20b564f4997f61673a69ee450b89dca846ab876ce3fc5abfeee4eea67c594d76'),
            'libraryManifest':(native/'library-manifest.json','a89834066b1ceb49b922bc16b0c600e2a5ed621137b92d57324f4cad332b23a8'),
            'sourceManifest':(native/'generated/source-manifest.json','e4c804da136a395109184c434d15121ff77c2aba97a63a46cd3090f891bc4f4d'),
            'descriptorSource':(native/'generated/Descriptor.inc','64e634ee3b401c83563e35b89de2b6a7a9985124452b7e9c8bc125daaf32ca66'),
            'providerSource':(ROOT/'tools/OfficialBSIM4Provider/src/Provider.c','566d66c13cd8a64deb9b51d8bd6bca2125db293e9eaeda40325783f84f494bcf'),
            'preparationSource':(ROOT/'tools/OfficialBSIM4Provider/prepare.py','b8b1dd437a002a1c330b9dffb2f8b385ac666dd7678c5f036132a207eeeb86a6')}
        native_facts=[]
        for p,sha in selected.values():
            f=fact(p,budget);need(f['sha256']==sha,'Exact trusted native descriptor identity');native_facts.append(f)
        descriptor=dict({key:[str(p),sha]for key,(p,sha)in selected.items()},descriptorIndex=0,profileSHA256=semantic['sha256'])
        supervisor=fact(HERE/'supervisor-r4.py',budget)
        need(supervisor['sha256']==reservation.SUPERVISOR_SHA,'Qualified supervisor with bounded wait and final observation')
        legacy=HERE/'ownership_inventory.py'
        controls=list({f['path']:f for f in immutable+runtime+native_facts+historical_cost+[source_template,source_qualification,template['currentSourceFreeze'],active_fact,association_fact,predecessor,previous_stop,conditional,export_evidence,evidence,consumer_qualification]+[row['historicalArchive']for row in replacements]+[semantic,supervisor,fact(legacy,budget)]}.values())
        canonical={}
        for item in controls:
            current=guard_fact(item)
            need(canonical.setdefault(current['path'],current)==current,'One identity per current path')
        controls=list(canonical.values())
        historical_copies={str(Path(row['historicalArchive']['path']).resolve())for row in replacements}
        archive_selection={str(Path(row['path']).resolve()):row for row in controls if str(Path(row['path']).resolve())not in historical_copies}
        archive_bytes=sum(row['bytes']for row in archive_selection.values());archive_count=len(archive_selection)
        root_control=5*archive_bytes+512*(2*archive_count+20)+ROOT_CONTROL_METADATA_BYTES+ROOT_CONTROL_MONITOR_WORK
        root_archive=dict(payloadBytes=archive_bytes,entries=archive_count,excludedHistoricalCopies=sorted(historical_copies),
            historicalCopiesRemainBoundBy=association_fact,metadataWork=ROOT_CONTROL_METADATA_BYTES,monitorWork=ROOT_CONTROL_MONITOR_WORK,
            monitorAdmission=dict(maximumCalls=ROOT_MONITOR_MAXIMUM_CALLS,minimumIntervalSeconds=ROOT_MONITOR_MINIMUM_INTERVAL,
                workPerCall=ROOT_MONITOR_WORK_PER_CALL,exactUpper=ROOT_MONITOR_MAXIMUM_CALLS*ROOT_MONITOR_WORK_PER_CALL,
                selectedWork=ROOT_CONTROL_MONITOR_WORK,ledgerBytes=4096,tailFiles=4,tailBytesPerFile=1024),
            formula='5*payloadBytes+512*(2*entries+20)+metadataWork+monitorWork',selectedWork=root_control)
        attempt=HERE/'attempt-r1'
        inventory_selection=dict(storageBytes=131072,totalReadBytes=524288,candidates=64,candidateStorageBytes=32768,lineBytes=4096,chunkBytes=16384,argumentBytes=4096)
        inventory_identity=dict(command=[str(Path(sys.executable).resolve()),'-B',str(HERE/'run_export.py')],prefix=str(attempt/'actual-original-export'),invocationProfile=dict(path=str(attempt/'invocation-profile.json')),inventorySelection=inventory_selection)
        inventory_work=inventory_work_bound(inventory_identity)
        qualified_identity=inventory_checked['selectedIdentity'];qualified_parent=ROOT/'CoreSpice/.verification/guarantee-completion-20261025/program-export/original-export-r16'
        def transported(path):return str(HERE/Path(path).relative_to(qualified_parent))
        need(inventory_identity['command'][2]==transported(qualified_identity['command'][2])
            and inventory_identity['prefix']==transported(qualified_identity['prefix'])
            and inventory_identity['invocationProfile']['path']==transported(qualified_identity['invocationProfile']['path'])
            and inventory_identity['inventorySelection']==qualified_identity['inventorySelection'],
            'Exact qualified R13 512 KiB inventory identity and selection')
        control=sum(f['bytes']+1 for f in controls);guard=reservation.GROUP_OFFER+2*(4*65536+1)+control+inventory_work+3*(1024+65536)+2+65536
        carry=PRIOR+increment+PREP+guard;maximum=carry+SOURCE_WORK+OBSERVATION+EXPORT_WORK
        attempt.mkdir(exist_ok=False)
        export=dict(managedBytes=2**32,outputBytes=2**31,maximumRows=165657184,projection=dict(nodes=8000000,edges=64000000,roots=[31423,38818,38192]),
            streams=checked_streams(outcome),encodedRowBytes=220224,
            rowLimits=dict(decoded_bytes=49038,source_units=6913,phi_args=2294,children=2294,phi_cursors=860),sparseRowBytes=1048576,
            maximumOccurrences=41414296,maximumOccurrenceDepth=65536,maximumTargetBlocks=36*2**20,maximumControlPairs=1048576,
            maximumStorageBytes=6*2**30,occupiedStorageBytes=0,occupiedSourceBytes=source_offer,descriptorContract=descriptor)
        profile=dict(schema='original-export-operating-v1',pythonHashSeed=0,pythonExecutable=str(Path(sys.executable).resolve()),carriedWork=carry,maximumWork=maximum,sourceAllowance=SOURCE_WORK,sourceObservationAllowance=OBSERVATION,
            exportAllowance=EXPORT_WORK,nonSourceAllowance=OBSERVATION+EXPORT_WORK,managedBytes=2440981114,rssStopBytes=2**33,sourceSeconds=7200,exportSeconds=36000,totalWallSeconds=43260,
            sourceTemplate=source_template,sourceQualification=source_qualification,sourceOperatingEvidence=evidence,exportOperatingEvidence=export_evidence,activeSourceFreeze=active_fact,sourcePremiseReplacements=association_fact,retentionAdmission=retention,nonvalueQualification=nonvalue,runtimeFacts=runtime,immutableFacts=immutable,export=export,
            output=str(attempt/'worker-output'),sourceOutput=str(attempt/'source-output'),exportOutput=str(attempt/'export-output'),
            preExecutionAccounting=dict(priorCursor=PRIOR,abandonedUpperIncrement=increment,preparationAllowance=PREP,startupGuardAllowance=guard,prepaidNoRefund=True,predecessorOutcome=predecessor,conditionalAD=conditional),
            operationalBasis=dict(exportWork='R42Prefix+isolatedDecode+mappingReserve',measuredExportPrefix=1036808522375,isolatedDecode=93992788458,decodeEvidenceSHA256='3c1fdda87d234e584c9f843301c8d21c64e81b50b8fa3e1e436bb2a089d65f59',historicalR10=MEASURED_EXPORT_PREFIX,unmeasuredTargetAllowance=UNMEASURED_TARGET_WORK,exportSeconds='2*16200+3600',
                sourceSeconds='ceil((1919.359988*max((955.412-400.332)/152.751,(1841.962-955.413)/290.847))/900)*900',
                supervisorWork='4000000+ceil(28000000*43260/8460)',
                dynamicCountsUnknown=True,originalExportFitProven=False,supervisorAllowance=SUPERVISOR_WORK))
        runtime_freeze=write(prepared/'runtime-freeze.json',dict(historicalSourceFreeze=template['currentSourceFreeze'],sourceFreeze=active_fact,sourcePremiseReplacements=association_fact,runtimeFacts=runtime,immutableFacts=immutable),budget);profile['runtimeFreeze']=runtime_freeze
        invocation=write(attempt/'invocation-profile.json',profile,budget);post=root_control+2**31+2*control+4*1048576+10*65536+32768
        admission=dict(schema='task-local-full-binding-supervisor-v1',command=[str(Path(sys.executable).resolve()),'-B',str(HERE/'run_export.py'),'--profile',invocation['path'],'--profile-sha256',invocation['sha256']],
            cwd=str(ROOT),prefix=str(attempt/'actual-original-export'),timeoutSeconds=43260,selectedMaximumWallSeconds=43260,sampleSeconds=.2,rssStopBytes=2**33,diskFloorBytes=5*2**30,selectedDiskFloorBytes=5*2**30,
            invocationProfile=invocation,work=dict(carriedCursor=carry,maximumWork=maximum+SUPERVISOR_WORK,supervisorAllowance=SUPERVISOR_WORK,priorConservativeGap=carry,innerWorkFile=str(attempt/'worker-output/work.json')),
            postAccounting=dict(rootControlAllowance=root_control,rootArchiveSelection=root_archive,rootControlLedger=str(prepared/'root-control-work.json'),
                outputHashBytes=2**31,controlReadBytes=2*control,codecErrorAndReceiptBytes=4*1048576+10*65536+32768,
                formula='rootControlAllowance+outputHashBytes+controlReadBytes+codecErrorAndReceiptBytes',
                rootControlBasis='Exact normalized unique guard bytes, original duplicates excluded via retained R5 archive association; prepaid archive/metadata/monitor offer, no reset or refund'),
            guardFacts=controls,guardAllowance=guard,controlReadBound=control,startDiskFloorBytes=11*2**30+64*2**20,startAvailableMemoryBytes=16*2**30,postAllowance=post,selectedGlobalMaximumWork=maximum+SUPERVISOR_WORK+post,
            inventorySelection=inventory_selection,inventoryWorkAllowance=inventory_work)
        need(inventory_work_bound(admission)==inventory_work,'Final launch identity preserves the prepaid streaming inventory work bound')
        reservation.check_admission(profile,admission)
        authorization=write(prepared/'admission.json',admission,budget);need(invocation['bytes']<=65536 and authorization['bytes']<=65536,'Bounded worker and supervisor JSON')
        result=dict(status='prepared-heavy-HOLD',profile=invocation,authorization=authorization,runtimeFreeze=runtime_freeze,semanticProfile=semantic,supervisor=supervisor,
            preparationActualWork=budget.used,preparationPrepaid=PREP,preparationIOBasis=dict(selectedUpper=PREP,actualWorkBeforeReceipt=budget.used,archiveRequestedBytes=archive_read_bytes,prepaidNoRefund=True),rootArchiveSelection=root_archive,sourcePremiseReplacements=association_fact,activeSourceFreeze=active_fact,retentionAdmission=retention,occupiedSourceBytes=source_offer,startupGuardPrepaid=guard,carriedWork=carry,postAllowance=post,originalRestores=0,SDKRuns=0,workerStarted=False,
            launchCommand=[str(Path(sys.executable).resolve()),'-B',str(HERE/'prepare_export.py'),'--launch',authorization['path'],'--sha256',authorization['sha256']])
        write(prepared/'preparation.json',result,budget);status='passed';print(json.dumps(result))
    finally:(prepared/'preparation-work.json').write_text(json.dumps(dict(status=status,actualWork=budget.used,prepaidWork=PREP,noRefund=True))+'\n')


def launch(path,sha):
    require_environment()
    need(type(PRIOR)is int and type(PREDECESSOR_SHA)is str and len(PREDECESSOR_SHA)==64,
        'R46 requires the verified R45 terminal')
    bootstrap=Budget(4*65536+1);raw,admission_fact=bootstrap.read(path,sha,maximum_bytes=65536);bootstrap.charge(len(raw));a=json.loads(raw)
    budget=Budget(a['guardAllowance'],used=bootstrap.used);record=dict(status='failed',workerStarted=False)
    try:
        raw,f=budget.read(Path(a['invocationProfile']['path']),a['invocationProfile']['sha256'],maximum_bytes=65536);budget.charge(len(raw));p=json.loads(raw)
        need(f==a['invocationProfile']and p['schema']=='original-export-operating-v1','Exact export invocation profile')
        reservation.check_admission(p,a)
        reservation.check_group(budget)
        check_projection()
        for expected in a['guardFacts']:need(fact(Path(expected['path']),budget)==expected,'Fresh exact source/control/native bytes')
        need(sum(f['bytes']+1 for f in a['guardFacts'])==a['controlReadBound'],'Actual startup control byte bound')
        legacy=next(f for f in a['guardFacts']if f['path'].endswith('/ownership_inventory.py'));spec=importlib.util.spec_from_file_location('export_startup_inventory',legacy['path']);module=importlib.util.module_from_spec(spec);spec.loader.exec_module(module)
        need(not module.inventory(a,budget,record),'No conflicting selected invocation')
        physical=subprocess.run(['/usr/sbin/sysctl','-n','hw.memsize'],capture_output=True,timeout=3);pressure=subprocess.run(['/usr/bin/memory_pressure','-Q'],capture_output=True,timeout=3)
        need(physical.returncode==pressure.returncode==0 and len(physical.stdout)+len(physical.stderr)<=1024 and len(pressure.stdout)+len(pressure.stderr)<=65536,'Bounded startup memory observations')
        budget.charge(3*(len(physical.stdout)+len(physical.stderr)+len(pressure.stdout)+len(pressure.stderr))+2)
        percent=re.search(rb'System-wide memory free percentage: (\d+)%',pressure.stdout);need(percent is not None,'Explicit memory capacity observation')
        available=int(physical.stdout)*max(0,int(percent[1])-1)//100;free=shutil.disk_usage(HERE).free
        record.update(freeBytes=free,availableMemoryBytes=available)
        need(available>=a['startAvailableMemoryBytes']and free>=a['startDiskFloorBytes'],'Selected startup memory/disk floors')
        need(not Path(a['work']['innerWorkFile']).parent.exists()and all(not Path(a['prefix']+s).exists()for s in('.stdout','.stderr','.samples.jsonl','.json')),'No previous output authority')
        need(HERE.name == 'original-export-r46', 'Rehearsal cannot launch a worker')
        record.update(status='passed',freeBytes=free,availableMemoryBytes=available,admission=admission_fact)
    finally:
        budget.charge(65536);record.update(work=budget.used,prepaid=a['guardAllowance'],noRefund=True);raw=encoded(record);need(len(raw)<=16384,'Bounded guard receipt')
        with (Path(path).parent/'startup-guard.json').open('xb')as stream:stream.write(raw)
    command=[str(Path(sys.executable).resolve()),'-B',str(HERE/'supervisor-r4.py'),'--admission',str(path),'--sha256',sha];os.execv(command[0],command)


if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--launch',type=Path);p.add_argument('--sha256');p.add_argument('--nonvalue-qualification',type=Path);p.add_argument('--nonvalue-sha256');a=p.parse_args()
    if a.launch is None:
        need(a.nonvalue_qualification is not None and a.nonvalue_sha256 is not None,'Preparation waits for qualified narrow source-owned NONVALUE declaration source and root GO')
        prepare(a.nonvalue_qualification,a.nonvalue_sha256)
    else:launch(a.launch,a.sha256)
