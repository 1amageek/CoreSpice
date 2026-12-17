"""Bind the checked fixture and input-selection evidence to the R23 source archive."""
import hashlib,json,tarfile
from pathlib import Path
here=Path(__file__).resolve().parent
root=here.parents[5]
prior=here.parent/'original-export-r23'
source=root/'tools/OfficialBSIM4Provider/SourcePrecision/ProgramExport'
review=root/'.verification/runs/20261214-review/r24'

def fact(path):
    with path.open('rb') as f:digest=hashlib.file_digest(f,'sha256').hexdigest()
    return dict(bytes=path.stat().st_size,sha256=digest)

def check(condition,label):
    if not condition:raise ValueError(label)

def qualify():
    from prepare_export import checked_streams,check_terminal,PREDECESSOR_SHA,AD_OWNER,AD_SHA
    receipts=[]
    def read(path,pin=None):
        data=path.read_bytes()
        digest=hashlib.sha256(data).hexdigest()
        check(pin is None or digest==pin,str(path))
        receipts.append(dict(path=str(path),bytes=len(data),sha256=digest))
        return json.loads(data)
    base=read(prior/'qualification.json','c69b1f74605761ffd9e9a382bfe6c376bd3c245e350d4dfa899ef931a04d6bb5')
    check_terminal(read(prior/'outcome-metadata-r1.json',PREDECESSOR_SHA))
    prior_record=read(AD_OWNER/'outcome-metadata-r1.json',AD_SHA)
    archive=prior/'prepared-r1/reviewed-source.tar'
    archive_fact=fact(archive)
    check(archive_fact['sha256']=='5c6b2a35fed826a26aae74b0a9996d15f496c66d8caf9dbd6c113ed6e1885f0d','prior archive')
    pins=base['sourcePins'].copy()
    changed=set()
    with tarfile.open(archive,'r:') as tar:
        for name,old in pins.items():
            path=Path(name)
            data=tar.extractfile(str(path.relative_to(root))).read()
            check(old==dict(bytes=len(data),sha256=hashlib.sha256(data).hexdigest()),name)
            new=fact(path)
            if new!=old:
                check(path.parent==source and fact(review/'before'/path.name)==old,name)
                pins[name]=new
                changed.add(path.name)
    check(changed=={'SourceLowering.py','CheckMapping.py','TestProgramExport.py','SPEC.md','DESIGN.md'} and len(pins)==32,'reviewed changes')
    helper='TestOriginalPriorFixture.py'
    check(fact(review/'before'/helper)['sha256']=='cf3fa47e0b8af0c353a69699b51700282ba95d5b459e01aca8d5f3e8da5dea9f','original fixture identity')
    pins[str(source/helper)]=fact(source/helper)
    changed.add(helper)
    evidence=read(review/'stage-check.json','c127ba416f6c29cb3a0569e1cf60a035826d51fc318bb72c97bdf92bc0df6a4d')
    check([stage['sha256'] for stage in evidence['stages']]==[item['sha256'] for item in checked_streams(prior_record)]
        and evidence['negativeChecks']==18 and evidence['originalExport'] is False,'saved AD predecessor check')
    check(read(review/'input/qualification.json')['status']=='passed-exclusive-region-original-input-copies','input')
    check(read(review/'mapping/qualification.json')['status']=='passed-independent-cross-arm-input-snapshot-mapping','mapping')
    join=read(review/'join/qualification.json')
    check(join['status']=='passed-diagnostic-join' and 'requires mapped dominance' in join['bypass']
        and not (review/'join/bypass/fixture.program').exists(),'bypass')
    expected=dict(bytes=108927,sha256='9dad575c9523fa7abca2b018e235ef4257c3a667ed53d38d67df52233e6d93eb')
    check(fact(review.parent/'r23/implicit/join-phi-direct/fixture.program')==expected,'pre-change direct control')
    for profile in ('join/direct','join/implicit','mutations'):
        result=read(review/profile/'qualification.json')
        check(result['originalModelQualified'] is False and result['originalR22StreamsMatched'] is False
            and result['independent']['status']=='passed-independent-connected-original-occurrence-mapping'
            and fact(review/profile/'fixture.program')==expected and result['program']['sha256']==expected['sha256'],'joined result')
    altered=read(review/'mutations/mutations.json')
    check(set(altered)=={'effect-field','selected-arm','guard-owner','predicate-parent','wrong-ordinal','wrong-source-block','result-substitution'}
        and all(row['reason'].startswith('export-pure-occurrence-check:') for row in altered.values()),'mutations')
    fixture=read(review/'connected/qualification.json')
    check(fixture['status']=='passed-shared-genuine-source-count-emission-and-independent-mapping'
        and fixture['independent']['status']=='passed-independent-connected-original-occurrence-mapping'
        and fixture['originalR22StreamsMatched'] is False and fixture['originalModelQualified'] is False
        and fixture['SDKWorkers']==0,'fixture scope')
    program=review/'connected/fixture.program'
    check(fact(program)['sha256']==fixture['program']['sha256']=='900686c664722a554e7f00bec6ddb0b991a7ab0cf8d3b949496861788ebd2578','fixture bytes')
    refused={row['name'] for row in fixture['negatives'] if row['code']=='export-sparse-claim-stream'}
    check(refused=={'fixture-refused-by-original',*('original-stream-association-'+str(i) for i in range(3))}
        and not (review/'connected/forbidden-original.program').exists(),'refusals before publication')
    selection=read(review/'streams.json')
    check(selection['status']=='passed-r22-stream-selection' and len(set(selection['cases']))==18
        and selection['streams']==checked_streams(prior_record),'input selection')
    result=dict(status='qualified-unsigned-diagnostic-join',sourceStages=3,pythonHashSeed=0,
        sourcePins=pins,changed=sorted(changed),evidence=receipts,priorArchive=dict(path=str(archive),**archive_fact),
        fixtureSHA256=fixture['program']['sha256'],fixtureNegatives=len(fixture['negatives']),
        selectionNegatives=len(selection['cases']),originalModelExportQualified=False,originalSDKRuns=0,releaseQualified=False)
    with (here/'qualification.json').open('x') as f:json.dump(result,f,indent=2,sort_keys=True)
    print(result['status'],fact(here/'qualification.json'))

if __name__=='__main__':qualify()
