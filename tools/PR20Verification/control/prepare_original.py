"""Verify the immutable R76 kernel and generate its resource-only sibling."""
import ast
import copy
import hashlib
import json
from pathlib import Path
import sys

ROOT=Path(__file__).resolve().parents[6]
SOURCE=ROOT/'tools/OfficialBSIM4Provider/SourcePrecision'
sys.path.insert(0,str(SOURCE))
from Budget import Refusal
from ProgramExport.SourcePhaseBudget import SOURCE_OFFER

R76_SHA='3419c32b951ed0e6d8b5071fd6046b00649550bf1f34822b396b7db0dcbc3b66'
CURSOR=2804377390183
FAILED_CURSOR=2859061458063
SELECTED_MANAGED=2440981114
R4_CALLER_SHA='d4b51269a67baef618cd54a66a71cb265d52ed78d3db3433f0a057ce2daab51e'
R76_FREEZE='13a3c311ff01e66045a8ccc9b287581e6435eb08a06762628f16c8b60e18054c'
R76_QUALIFICATION='2ba93f4f5c9d81162b6109367425bc81e1ed1127522e3b1e29ff3b1c28f764e1'
CHILD_INDEX=b'| [ProgramExport](ProgramExport/DESIGN.md) | child | Checked provider source/control/state and sparse-AD lowering to existing OSDIPR1 | Fresh source-checker binding and exact r4 reconstruction remain mandatory |\n'
CONTROL_DIR=ROOT/'CoreSpice/.verification/guarantee-completion-20261025/program-export/source-availability-control-budget-r1'
CONTROL_QUAL=dict(path=str(CONTROL_DIR/'completion.json'),bytes=7191,sha256='6319c4e127d7c6b14978a7c3747e766760ba8e1b9098c6cb6452829e49e5f284')
CONTROL_ROWS=(('SourceCellControlChecker.py',4740,'25cda4bdf15da5ffae4ec6758fe047aa5f71bada3d96893d5f6181f328ca5c29',5116,'b8b2fbe6b08ad917478b464924d1dd60a56fcbefa6cdfcf83dc8bc84d52aa42c'),
    ('SourceCellDominance.py',4094,'dd89c0af781412978e4ab0bb399b64ce5462765c742845e3fb95a992f62eee56',4772,'03e71b44ca9b3f0e5b75da57ec3e3684bdf9287d3739bcf7931bd9c2e0c5c34d'))


def control_contract():
    return [dict(historical=dict(path=str(SOURCE/name),bytes=old_bytes,sha256=old_sha),
        archive=dict(path=str(CONTROL_DIR/('before-'+name)),bytes=old_bytes,sha256=old_sha),
        current=dict(path=str(SOURCE/name),bytes=new_bytes,sha256=new_sha))for name,old_bytes,old_sha,new_bytes,new_sha in CONTROL_ROWS]


def verify_control_premise(fact,profile,budget):
    require(profile['controlPremises']==control_contract()and profile['controlQualification']==CONTROL_QUAL,'Exact historical and qualified current control association')
    match=[row for row in profile['controlPremises']if row['historical']==fact]
    require(len(match)==1,'Only the two identified immutable constructor control pins')
    qualification=json.loads(read_fact(CONTROL_QUAL,budget,16384))
    require(qualification['status']=='focused-repair-qualified'and qualification['wholeModelQualified']is False,'Existing budget-only control qualification is scoped')
    row=match[0]
    require(any(item['path']==row['current']['path']and item['byteCount']==row['current']['bytes']and item['sha256']==row['current']['sha256']for item in qualification['sources']), 'Current control belongs to qualified revision')
    read_fact(row['archive'],budget);read_fact(row['current'],budget)


def immutable_locations(constructor,current,options):
    for fact in constructor['binding']['sourcePins']:
        name=Path(fact['path']).name
        if name in('SourceCellControlChecker.py','SourceCellDominance.py'):
            match=[row for row in control_contract()if row['historical']==fact];require(len(match)==1,'Exact constructor control pin');yield match[0]['archive']
        elif name=='SourceCellCheckpoint.py':yield dict(fact,path=options['--original-codec'])
        elif name in('SetupExecution.py','SourceCellExecution.py','SourceDiagnosticEffect.py'):
            field={'SetupExecution.py':'historicalConstructorSetup','SourceCellExecution.py':'historicalConstructorEvaluator','SourceDiagnosticEffect.py':'historicalConstructorDiagnostic'}[name]
            historical=current['artifactComposition'][field];require(historical['historical']==fact,'Exact archived historical pin');yield dict(fact,path=historical['readLocation'])
        else:yield fact


def require(condition,detail):
    if not condition:raise Refusal('original-source-profile',detail)


def resource_sibling(raw):
    require(hashlib.sha256(raw).hexdigest()==R76_SHA,'Exact immutable R76 caller')
    text=raw.decode('utf8')
    changes=(
        ("require(0<a.maximum_work-a.carried_work<=projection_full_work,'Reduced cumulative worker offer preserves the original projection envelope','identity')",
         "require(resource_hooks.source_offer==projection_full_work,'Separate original source phase preserves the original projection envelope','identity')"),
        ("retained=claim_bytes+template_bytes+fact_bytes+4096\n",
         "retained=claim_bytes+template_bytes+fact_bytes+4096+resource_hooks.header_bytes\n"),
        ("old_prior_bytes=0 if prior_owner is None else prior_owner.retainedBytes",
         "old_prior_bytes=0 if prior_owner is None else StagePriorOwnership.HEADER_BYTES"),
        ("bytes=2147483648,pairs=241394990064",
         "bytes=resource_hooks.managed_bytes,pairs=241394990064"),
        ("            else:\n                unused,current=budget.read(Path(fact['path']),fact['sha256'],retain=False);require(current==fact,'Immutable original source/checker premise','identity')",
         "            elif Path(fact['path']).name in('SourceCellControlChecker.py','SourceCellDominance.py'):\n                resource_hooks.control_premise(fact,budget)\n            else:\n                unused,current=budget.read(Path(fact['path']),fact['sha256'],retain=False);require(current==fact,'Immutable original source/checker premise','identity')"))
    for old,new in changes:
        require(text.count(old)==1 and new not in text,'Unique resource-only sibling edit')
        text=text.replace(old,new)
    restored=text
    for old,new in reversed(changes):restored=restored.replace(new,old)
    require(restored.encode('utf8')==raw,'Every non-resource byte is unchanged')
    def kernels(value):
        names={'scalarize_complete_stage','check_complete_stage_wiring','read_checkpoint','rematerialize','check_rematerialization'}
        return [ast.dump(n,include_attributes=False)for n in ast.walk(ast.parse(value))if isinstance(n,ast.Call)and isinstance(n.func,ast.Name)and n.func.id in names]
    require(kernels(text)==kernels(raw),'Original source construction and P/C call arguments unchanged')
    return text.encode('utf8'),dict(originalSHA256=R76_SHA,siblingSHA256=hashlib.sha256(text.encode('utf8')).hexdigest(),
        exactReversePatch=True,originalSourceCallsUnchanged=True,resourceEdits=len(changes),projectionWork=SOURCE_OFFER)


def read_fact(fact,budget,maximum=1048576):
    require(type(fact)is dict and set(fact)=={'path','bytes','sha256'},'Exact bounded fact shape')
    raw,observed=budget.read(Path(fact['path']),fact['sha256'],maximum_bytes=maximum)
    require(observed==fact,'Exact caller-selected fact bytes')
    return raw


def validate_profile_limits(profile):
    require(profile['schema']=='original-source-admission-v1','Explicit resource observation profile')
    account=profile['preExecutionAccounting']
    require(account['priorCursor']==FAILED_CURSOR and account['preparationAllowance']==24000000 and account['prepaidNoRefund']is True,
        'Original cursor and explicit prepaid preparation')
    guard=account['startupGuardAllowance']
    require(type(guard)is int and guard>0 and profile['carriedWork']==FAILED_CURSOR+24000000+guard and profile['sourceAllowance']==SOURCE_OFFER,
        'Preparation and startup guard are carried before original source work')
    require(profile['managedBytes']==SELECTED_MANAGED and profile['outputBytes']==2**31 and profile['rssStopBytes']==2**33 and profile['totalWallSeconds']==3000,'Exact user-selected managed profile and unchanged output/RSS/wall ceilings')
    require(profile['observationAllowance']==13784082306 and profile['maximumWork']==profile['carriedWork']+SOURCE_OFFER+profile['observationAllowance'],'One supplemental global work offer with explicit observation cap')


def prepare(profile,budget):
    validate_profile_limits(profile)
    previous=json.loads(read_fact(profile['preExecutionAccounting']['predecessorSupervisor'],budget,65536))
    require(previous['accountingCursor']==FAILED_CURSOR and previous['cleanupConfirmed']is True and previous['finalOwnedLivePIDs']==[],
        'Stopped predecessor supervisor work and cleanup are carried exactly once')
    raw=read_fact(profile['r76Caller'],budget,1048576);sibling,association=resource_sibling(raw)
    require(profile['r76Qualification']['sha256']==R76_QUALIFICATION and profile['r76SourceFreeze']['sha256']==R76_FREEZE,'Original qualification and source freeze identities')
    lower=json.loads(read_fact(profile['r76Qualification'],budget,16384))
    require(lower['status']=='passed'and lower['sourceProjectionQualified']is True and lower['ADQualified']is False,'Original qualified source is not new-object authority')
    argv=profile['r76Argv'];require(type(argv)is list and len(argv)%2==0 and all(type(v)is str for v in argv),'Structured original arguments')
    options=dict(zip(argv[::2],argv[1::2]));require(len(options)*2==len(argv),'Unique caller arguments')
    for key,field in(('old-admission','oldStructuredAdmission'),('proof','proof'),('proof-qualification','qualifiedLiveBinding')):
        require(options['--'+key]==lower[field]['path']and options['--'+key+'-sha256']==lower[field]['sha256'],'Original exact proof and input arguments')
    freeze=profile['currentSourceFreeze'];require(options['--source-freeze']==freeze['path']and options['--source-freeze-sha256']==freeze['sha256'],'Explicit current source freeze')
    current=json.loads(read_fact(freeze,budget,65536))
    old=json.loads(read_fact(profile['r76SourceFreeze'],budget,65536));expected=copy.deepcopy(old)
    old_doc=next(row for row in old['sourceFacts']if row['path']==str(SOURCE/'DESIGN.md'))
    new_doc=next(row for row in current['sourceFacts']if row['path']==old_doc['path'])
    archive=profile['r76ParentDesignArchive'];require(archive['sha256']==old_doc['sha256']and archive['bytes']==old_doc['bytes'],'Archived original owning design')
    old_text=read_fact(archive,budget);new_text=read_fact(new_doc,budget)
    # These two already-authorized documentation changes are owned by the
    # archived R4 invocation and the parent's child-index addition respectively.
    legacy=ROOT/'CoreSpice/.verification/guarantee-completion-20261025/source-ad/actual-intake-01/run_actual.py'
    legacy_raw=read_fact(profile['r4Caller'],budget)
    require(profile['r4Caller']['path']==str(legacy)and profile['r4Caller']['sha256']==R4_CALLER_SHA,'Exact original R4 documentation rebase owner')
    tree=ast.parse(legacy_raw);literals={}
    for node in tree.body:
        if isinstance(node,ast.Assign)and len(node.targets)==1 and isinstance(node.targets[0],ast.Name)and node.targets[0].id in('OLD_DOC','NEW_DOC'):
            literals[node.targets[0].id]=ast.literal_eval(node.value)
    require(set(literals)=={'OLD_DOC','NEW_DOC'}and old_text.count(literals['OLD_DOC'])==1,'Original R4 exact documentation transformation')
    r4_text=old_text.replace(literals['OLD_DOC'],literals['NEW_DOC'])
    require(new_text.count(CHILD_INDEX)==1 and new_text.replace(CHILD_INDEX,b'')==r4_text,'Only authorized ProgramExport child-index addition after R4')
    for rows in(expected['sourceFacts'],expected['artifactComposition']['currentInventory']):
        for at,row in enumerate(rows):
            if row['path']==old_doc['path']:rows[at]=new_doc
    require(profile['controlPremises']==control_contract()and profile['controlQualification']==CONTROL_QUAL,'Explicit qualified control resource premise')
    expected['resourcePremises']=profile['controlPremises']
    expected['sourceFacts'] += [row['current']for row in profile['controlPremises']]
    require(current==expected,'All mathematical source facts and freeze fields remain identical')
    composition=dict(sourceArtifactComposition=dict(lower['sourceArtifactComposition'],retainedR76SourceProof=profile['r76Qualification'],
        newOriginalStageCompletionRequired=True,ADQualified=False,SDKExportQualified=False))
    for fact in current['sourceFacts']:read_fact(fact,budget)
    # Check the same actual constructor premises before a source worker starts.
    old_admission=json.loads(read_fact(lower['oldStructuredAdmission'],budget,16384))
    original_options=dict(zip(old_admission['command'][2::2],old_admission['command'][3::2]))
    constructor_raw,unused=budget.read(Path(original_options['--checkpoint-receipt']),original_options['--checkpoint-receipt-sha256'],maximum_bytes=1048576)
    constructor=json.loads(constructor_raw)
    checked={f['path']:f for f in current['sourceFacts']}
    for fact in constructor['binding']['sourcePins']:
        name=Path(fact['path']).name
        if name in('SourceCellControlChecker.py','SourceCellDominance.py'):verify_control_premise(fact,profile,budget)
        elif name=='SourceCellCheckpoint.py':
            raw,observed=budget.read(Path(original_options['--original-codec']),fact['sha256'],maximum_bytes=1048576);require(observed['bytes']==fact['bytes'],'Original codec archive bytes')
        elif name in('SetupExecution.py','SourceCellExecution.py','SourceDiagnosticEffect.py'):
            field={'SetupExecution.py':'historicalConstructorSetup','SourceCellExecution.py':'historicalConstructorEvaluator','SourceDiagnosticEffect.py':'historicalConstructorDiagnostic'}[name]
            historical=current['artifactComposition'][field];require(historical['historical']==fact,'Existing exact historical exception')
            raw,observed=budget.read(Path(historical['readLocation']),fact['sha256'],maximum_bytes=1048576);require(observed['bytes']==fact['bytes'],'Historical constructor bytes remain genuine')
        elif checked.get(fact['path'])!=fact:read_fact(fact,budget)
    count=json.loads(read_fact(profile['precount'],budget,65536));require(count==lower['counts'],'Reuse exact precount without another restore')
    require(options['--precount']==profile['precount']['path']and options['--precount-sha256']==profile['precount']['sha256'],'Original precount arguments')
    for fact in profile['callerFacts']:read_fact(fact,budget)
    require(any(f['path']==str(Path(__file__).resolve())for f in profile['callerFacts']),'Preparer is pinned')
    return sibling,association,lower,current,composition
