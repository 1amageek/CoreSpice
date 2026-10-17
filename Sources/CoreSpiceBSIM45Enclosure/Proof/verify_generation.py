"""Independent checks of the source-specific BSIM45 generator, not physical I/Q qualification."""
from pathlib import Path
import argparse
import copy
import hashlib
import importlib.util
import json
import os
import signal
import subprocess
import sys
import time
sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
COMPONENT = HERE.parent / 'CausalEnclosure'
KERNEL = HERE.parents[1] / 'CoreSpiceBSIM45/Kernel'


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def run(command, folder, label, timeout=120, expected_success=True):
    started=time.monotonic()
    child=subprocess.Popen([str(x) for x in command],stdout=subprocess.PIPE,stderr=subprocess.PIPE,
        text=True,start_new_session=True)
    try:stdout,stderr=child.communicate(timeout=timeout)
    except subprocess.TimeoutExpired:
        os.killpg(child.pid,signal.SIGKILL);child.communicate();raise
    if len(stdout.encode())+len(stderr.encode())>4*1024**2:raise RuntimeError('Proof output bound exceeded')
    (folder/(label+'.stdout')).write_text(stdout);(folder/(label+'.stderr')).write_text(stderr)
    receipt={'label':label,'command':[str(x) for x in command],'exitCode':child.returncode,
        'seconds':time.monotonic()-started,'stdoutSHA256':hashlib.sha256(stdout.encode()).hexdigest(),
        'stderrSHA256':hashlib.sha256(stderr.encode()).hexdigest()}
    if (child.returncode==0)!=expected_success:raise RuntimeError(str(receipt)+'\n'+stderr[-4000:])
    return stdout,stderr,receipt


def main():
    parser=argparse.ArgumentParser();parser.add_argument('--output',required=True,type=Path)
    args=parser.parse_args();out=args.output.resolve();out.mkdir(parents=True,exist_ok=False)
    start=time.monotonic();report={'scope':__doc__,'status':'running','commands':[]}
    try:
        canonical=json.loads((COMPONENT/'Generated/GenerationReceipt.json').read_text())
        lock=json.loads((COMPONENT/'CanonicalSource.json').read_text())
        assert lock['schema']==2
        source_root=KERNEL.parent.resolve()
        for name in lock['files']:
            relative=Path(name)
            assert not relative.is_absolute() and relative.parts and relative.parts[0] in ['Kernel','include']
            assert all(part not in ['.','..'] for part in relative.parts),'Unsafe source-lock path'
            assert (source_root/relative).resolve().is_relative_to(source_root),'Source lock escapes its root'
        captured={name:(source_root/name).read_bytes() for name in lock['files']}
        assert {name:hashlib.sha256(data).hexdigest() for name,data in captured.items()}==lock['files']
        def copy_source(destination):
            destination.mkdir()
            for name,data in captured.items():
                target=destination/name
                target.parent.mkdir(parents=True,exist_ok=True);target.write_bytes(data)
        generator=COMPONENT/'GenerateReplay.py'
        before={str(p):digest(p) for p in [Path(__file__).resolve(),generator,COMPONENT/'CanonicalSource.json',
            *[source_root/name for name in lock['files']],*[COMPONENT/'Generated'/name for name in canonical['outputs']]]}
        report['sourceSHA256']=before
        assert {name:before[str(source_root/name)] for name in lock['files']}==lock['files']
        assert digest(generator)==canonical['generatorSHA256'],'Canonical generation uses different generator bytes'
        clang=canonical['commands'][0]['command'][0]
        version,_,receipt=run([clang,'--version'],out,'compiler',timeout=15)
        report['commands'].append(receipt)
        assert version==canonical['compiler'],'Generator compiler identity changed'
        report['compiler']=version;report['compilerPath']=clang
        outputs=[]
        for number in [1,2]:
            directory=out/('generation-'+str(number))
            _,_,receipt=run([sys.executable,generator,'--kernel',KERNEL,'--output',directory,
                '--clang',clang,'--timeout','60'],out,'generation-'+str(number))
            report['commands'].append(receipt)
            manifest=json.loads((directory/'GenerationReceipt.json').read_text())
            actual={p.name:digest(p) for p in directory.glob('*.inc')}
            assert actual==manifest['outputs'],'Emitted source differs from its receipt'
            assert actual==canonical['outputs'],'Regeneration differs from checked-in source'
            assert {'GeneratedRecords.inc','GeneratedReplay.inc'}<=actual.keys()
            assert manifest['source']==lock['files']
            outputs.append(actual)
        assert outputs[0]==outputs[1]
        # Timings, AST allocation identities and command output directories are audit data, not generated-code identity.
        report['deterministicOutputs']=outputs[0]
        changed=out/'changed-source';copy_source(changed)
        with (changed/'Kernel/b4ld.c').open('ab') as stream:stream.write(b'\n/* Source identity challenge only. */\n')
        denied=out/'denied-generation'
        _,stderr,receipt=run([sys.executable,generator,'--kernel',changed/'Kernel','--output',denied,
            '--clang',clang,'--timeout','60'],out,'source-lock-refusal',expected_success=False)
        report['commands'].append(receipt)
        assert 'Canonical source hashes differ' in stderr
        assert not list(denied.glob('*.inc')),'A mismatched source published executable replay'
        # Change only an isolated live source after immutable capture. Reopening it for a later AST
        # would encounter #error, while a captured-source replay must produce the same executable bytes.
        race_source=out/'race-source';copy_source(race_source)
        live=race_source/'Kernel/b4ld.c';marker=out/'mutation-observed.json';wrapper=out/'capture-race-clang.py'
        wrapper.write_text('#!/usr/bin/env python3\nimport hashlib,json,pathlib,subprocess,sys\n'
            +'live=pathlib.Path('+repr(str(live))+');marker=pathlib.Path('+repr(str(marker))+')\n'
            +'if "-ast-dump=json" in sys.argv[1:] and not marker.exists():\n'
            +'    original=live.read_bytes();changed=original+b"\\n#error LIVE_SOURCE_REOPENED_AFTER_CAPTURE\\n"\n'
            +'    live.write_bytes(changed)\n'
            +'    marker.write_text(json.dumps({"beforeSHA256":hashlib.sha256(original).hexdigest(),"changedSHA256":hashlib.sha256(changed).hexdigest(),"firstASTArguments":sys.argv[1:]}))\n'
            +'raise SystemExit(subprocess.run(['+repr(str(clang))+',*sys.argv[1:]]).returncode)\n')
        wrapper.chmod(0o700);race_output=out/'capture-race-generation'
        try:
            _,_,receipt=run([sys.executable,generator,'--kernel',race_source/'Kernel','--output',race_output,
                '--clang',wrapper,'--timeout','60'],out,'captured-source-race')
            report['commands'].append(receipt)
            observed=json.loads(marker.read_text())
            assert observed['beforeSHA256']==lock['files']['Kernel/b4ld.c']
            assert observed['changedSHA256']==digest(live)!=observed['beforeSHA256']
            assert {p.name:digest(p) for p in race_output.glob('*.inc')}==canonical['outputs']
            report['capturedSourceRace']={'mutation':observed,'outputsUnchanged':True,
                'captureReceipt':json.loads((race_output/'GenerationReceipt.json').read_text())['sourceCapture']}
        finally:
            live.write_bytes(captured['Kernel/b4ld.c'])
        assert digest(live)==lock['files']['Kernel/b4ld.c'],'Isolated source was not restored'
        spec=importlib.util.spec_from_file_location('owned_bsim45_generator',generator)
        owned=importlib.util.module_from_spec(spec);spec.loader.exec_module(owned)
        audit_source=out/'audit-source';copy_source(audit_source)
        functions,ast_receipt=owned.ast(clang,audit_source/'Kernel/b4ld.c','cs_bsim45_load',60)
        report['convergenceAuditAST']=ast_receipt
        load=[node for node in functions if node.get('kind')=='FunctionDecl' and node.get('name')=='cs_bsim45_load'
              and any(child.get('kind')=='CompoundStmt' for child in owned.children(node))]
        assert len(load)==1
        owned.audit_convergence(load[0])
        audit_refusals=[]
        for mutation in ['observable-write','unknown-call','control-escape','later-local-read']:
            function=copy.deepcopy(load[0]);scope=owned.audit_convergence(function)
            scope_nodes=list(owned.walk(scope))
            if mutation=='observable-write':
                assignment=next(node for node in scope_nodes if node.get('kind')=='BinaryOperator'
                    and node.get('opcode')=='=' and owned.children(node)[0].get('referencedDecl',{}).get('name')=='Idtot')
                member=next(node for node in scope_nodes if node.get('kind')=='MemberExpr' and node.get('name')=='BSIM4cd')
                assignment['inner'][0]=copy.deepcopy(member)
            elif mutation=='unknown-call':
                call=next(node for node in scope_nodes if node.get('kind')=='CallExpr')
                callee=next(node for node in owned.walk(owned.children(call)[0]) if node.get('kind')=='DeclRefExpr')
                callee['referencedDecl']['name']='unproved_side_effect'
            elif mutation=='control-escape':
                body=next(node for node in scope_nodes if node.get('kind')=='CompoundStmt')
                body.setdefault('inner',[]).append({'kind':'ReturnStmt'})
            else:
                local=next(node for node in scope_nodes if node.get('kind')=='DeclRefExpr'
                    and node.get('referencedDecl',{}).get('name')=='Idtot')
                body=next(node for node in owned.children(function) if node.get('kind')=='CompoundStmt')
                body.setdefault('inner',[]).append(copy.deepcopy(local))
            try:owned.audit_convergence(function)
            except owned.GenerationFailure as error:audit_refusals.append({'mutation':mutation,'error':str(error)})
            else:raise AssertionError('Non-observability audit accepted '+mutation)
        assert len(audit_refusals)==4
        report['convergenceAuditRefusals']=audit_refusals
        owned.audit_vdseff(load[0])
        stability_refusals=[]
        for mutation in ['observable-expression','tail-scratch-read']:
            function=copy.deepcopy(load[0]);scope=owned.audit_vdseff(function)
            if mutation=='observable-expression':
                assignment=next(node for node in owned.walk(scope) if node.get('kind')=='BinaryOperator'
                    and node.get('opcode')=='=' and owned.children(node)[0].get('referencedDecl',{}).get('name')=='Vdseff')
                expression=next(node for node in owned.walk(owned.children(assignment)[1])
                    if node.get('kind')=='BinaryOperator' and node.get('opcode')=='-')
                expression['opcode']='+'
            else:
                scratch=next(node for node in owned.walk(scope) if node.get('kind')=='DeclRefExpr'
                    and node.get('referencedDecl',{}).get('name')=='T4')
                parent=next(node for node in owned.walk(function) if node.get('kind')=='CompoundStmt'
                    and any(child is scope for child in owned.children(node)))
                index=next(index for index,child in enumerate(parent['inner']) if child is scope)
                parent['inner'].insert(index+1,copy.deepcopy(scratch))
            try:owned.audit_vdseff(function)
            except owned.GenerationFailure as error:stability_refusals.append({'mutation':mutation,'error':str(error)})
            else:raise AssertionError('Vdseff source audit accepted '+mutation)
        assert len(stability_refusals)==2
        report['vdseffAuditRefusals']=stability_refusals
        owned.audit_vdseff_upper_bound(load[0])
        upper_refusals=[]
        for mutation in ['zero-override','intervening-observable-write','upper-tail-comparison']:
            function=copy.deepcopy(load[0]);scope=owned.audit_vdseff_upper_bound(function)
            parent=next(node for node in owned.walk(function) if node.get('kind')=='CompoundStmt'
                and any(child is scope for child in owned.children(node)))
            index=next(index for index,child in enumerate(parent['inner']) if child is scope)
            if mutation=='zero-override':
                zero=parent['inner'][index-1]
                assignment=next(node for node in owned.walk(zero) if node.get('kind')=='BinaryOperator'
                    and node.get('opcode')=='=' and owned.children(node)[0].get('referencedDecl',{}).get('name')=='Vdseff')
                literal=next(node for node in owned.walk(owned.children(assignment)[1]) if node.get('kind')=='FloatingLiteral')
                literal['value']='1'
            elif mutation=='intervening-observable-write':
                assignment=next(node for node in owned.walk(scope) if node.get('kind')=='BinaryOperator'
                    and node.get('opcode')=='=' and owned.children(node)[0].get('referencedDecl',{}).get('name')=='Vdseff')
                parent['inner'].insert(index,copy.deepcopy(assignment))
            else:
                comparison=next(node for node in owned.walk(owned.children(scope)[0])
                    if node.get('kind')=='BinaryOperator' and node.get('opcode')=='>')
                comparison['opcode']='>='
            try:owned.audit_vdseff_upper_bound(function)
            except owned.GenerationFailure as error:upper_refusals.append({'mutation':mutation,'error':str(error)})
            else:raise AssertionError('Vdseff upper-bound audit accepted '+mutation)
        assert len(upper_refusals)==3
        report['vdseffUpperBoundAuditRefusals']=upper_refusals
        owned.audit_vdseff_difference(load[0])
        difference_refusals=[]
        for mutation in ['difference-rhs-operator','difference-operand-provenance']:
            function=copy.deepcopy(load[0]);difference=owned.audit_vdseff_difference(function)
            assert difference.get('kind')=='BinaryOperator' and difference.get('opcode')=='-'
            if mutation=='difference-rhs-operator':
                difference['opcode']='+'
            else:
                operand=next(node for node in owned.walk(owned.children(difference)[0])
                    if node.get('kind')=='DeclRefExpr' and node.get('referencedDecl',{}).get('name')=='Vds')
                operand['referencedDecl']['name']='Vdsat'
            try:owned.audit_vdseff_difference(function)
            except owned.GenerationFailure as error:difference_refusals.append({'mutation':mutation,'error':str(error)})
            else:raise AssertionError('Vdseff difference audit accepted '+mutation)
        assert len(difference_refusals)==2
        report['vdseffDifferenceAuditRefusals']=difference_refusals
        emitter=owned.Emitter([]);refusals=[]
        for method,node in [('expression',{'kind':'CXXNewExpr'}),('statement',{'kind':'AsmStmt'})]:
            try:getattr(emitter,method)(node)
            except owned.GenerationFailure as error:refusals.append({'method':method,'kind':node['kind'],'error':str(error)})
            else:raise AssertionError('Unsupported AST was accepted: '+node['kind'])
        assert len(refusals)==2
        report['unsupportedASTRefusals']=refusals
        assert {p:digest(Path(p)) for p in before}==before,'Owned source changed while checking generation'
        report.update(status='passed',sourceUnchanged=True,sourceLockRefused=True)
    except BaseException as error:
        report.update(status='failed',error=repr(error));raise
    finally:
        report['seconds']=time.monotonic()-start
        (out/'report.json').write_text(json.dumps(report,indent=2,allow_nan=False)+'\n')
    print(json.dumps({'status':report['status'],'seconds':report['seconds'],'report':str(out/'report.json')}))

if __name__=='__main__':main()
