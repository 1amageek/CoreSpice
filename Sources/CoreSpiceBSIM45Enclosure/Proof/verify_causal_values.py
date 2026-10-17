"""Source-specific Native TT raw-parameter/IQ proof; point comparisons are differential only."""
from pathlib import Path
import argparse
import hashlib
import json
import math
import os
import signal
import struct
import subprocess
import time
HERE=Path(__file__).resolve().parent
COMPONENT=HERE.parent/'CausalEnclosure'
POINT=HERE.parents[1]/'CoreSpiceBSIM45'
TOOLCHAIN=Path('/Users/1amageek/Library/Developer/Toolchains/swift-6.4.0-RELEASE.xctoolchain/usr/bin')


def sha(path):return hashlib.sha256(path.read_bytes()).hexdigest()

def scalar(record):
    bits=record['bitsHex'];assert len(bits)==16
    assert record['singleton']=={'lowerBitsHex':bits,'upperBitsHex':bits},'Not an exact-binary canonical singleton'
    value=struct.unpack('>d',bytes.fromhex(bits))[0]
    assert math.isfinite(value)
    assert struct.pack('>d',float(record['value'])).hex()==bits,'JSON value does not preserve authoritative bits'
    return 'binary(0x'+bits+'ULL)'


def fixtures(document):
    assert document['schemaVersion']==1 and document['numericProfile']=='resolved-binary64-parameters-v1'
    assert len(document['instances'])==2
    assert {i['polarity'] for i in document['instances']}=={'nmos','pmos'}
    text=[];summary=[]
    for index,instance in enumerate(document['instances']):
        assert instance['release']=='4.5.0' and instance['schemaRevision']==2
        expected='nfet_01v8' if instance['polarity']=='nmos' else 'pfet_01v8_hvt'
        assert expected in instance['selectedModelName'],'The original TT device declaration was not retained'
        rows=[];keys=set();special=[]
        for assignment in instance['assignments']:
            assert assignment['given'] is True
            value=scalar(assignment)
            if assignment['authority']!='native':
                assert assignment['authority']=='parallelMultiplicity','Initial conditions need an explicit static-input admission'
                assert assignment['role']=='instance'
                assert assignment['bitsHex']==instance['multiplier']['bitsHex']
                special.append(assignment['canonicalName']);continue
            assert assignment['role'] in ['instance','model']
            assert assignment['kind'] in ['real','integer','flag']
            selector=assignment['numericID'];assert isinstance(selector,int) and -(2**31)<=selector<2**31
            key=(assignment['role'],selector);assert key not in keys;keys.add(key)
            rows.append('{C::Role::'+assignment['role']+','+str(selector)+',C::Kind::'+assignment['kind']+',{'+value+','+value+'}}')
        assert rows,'Missing actual resolved assignments'
        text.append('static const C::Assignment assignments_'+str(index)+'[] = {\n'+',\n'.join(rows)+'\n};')
        summary.append({'instance':instance['instance'],'polarity':instance['polarity'],'selectedModelName':instance['selectedModelName'],
            'declarationID':instance['declarationID'],'nativeAssignmentCount':len(rows),'separateMultiplierAssignments':special,
            'ambientKelvin':instance['ambientKelvin'],'nominalKelvin':instance['nominalKelvin'],'nf':instance['nf'],'multiplier':instance['multiplier']})
    text.append('static const std::array<RawFixture,2> actual_fixtures = {{')
    for index,instance in enumerate(document['instances']):
        name=json.dumps(instance['instance']);polarity=1 if instance['polarity']=='nmos' else -1
        text.append('{'+name+','+str(polarity)+',assignments_'+str(index)+','+','.join(scalar(instance[k]) for k in ['ambientKelvin','nominalKelvin','multiplier'])+'},')
    text.append('}};')
    return '\n'.join(text)+'\n',summary


def run(command,out,label,timeout=120):
    start=time.monotonic();process=subprocess.Popen([str(x) for x in command],stdout=subprocess.PIPE,stderr=subprocess.PIPE,text=True,start_new_session=True)
    try:stdout,stderr=process.communicate(timeout=timeout)
    except subprocess.TimeoutExpired:
        os.killpg(process.pid,signal.SIGKILL)
        stdout,stderr=process.communicate()
        (out/(label+'.stdout')).write_text(stdout)
        (out/(label+'.stderr')).write_text(stderr)
        (out/(label+'.timeout.json')).write_text(json.dumps({'command':[str(x) for x in command],
            'timeoutSeconds':timeout,'elapsedSeconds':time.monotonic()-start},indent=2)+'\n')
        raise
    if len(stdout.encode())+len(stderr.encode())>8*1024**2:raise RuntimeError('Proof process output bound')
    (out/(label+'.stdout')).write_text(stdout);(out/(label+'.stderr')).write_text(stderr)
    receipt={'label':label,'command':[str(x) for x in command],'exitCode':process.returncode,'seconds':time.monotonic()-start}
    if process.returncode:raise RuntimeError(str(receipt)+'\n'+stdout[-2000:]+'\n'+stderr[-4000:])
    return stdout,receipt


def main():
    parser=argparse.ArgumentParser();parser.add_argument('--inputs',required=True,type=Path);parser.add_argument('--output',required=True,type=Path);parser.add_argument('--sanitize',action='store_true')
    args=parser.parse_args();out=args.output.resolve();out.mkdir(parents=True,exist_ok=False)
    started=time.monotonic();report={'scope':__doc__,'status':'running','commands':[],'sanitized':args.sanitize}
    try:
        raw=args.inputs.resolve();captured=raw.read_bytes();captured_sha=hashlib.sha256(captured).hexdigest()
        document=json.loads(captured)
        generated,summary=fixtures(document);report['actualInputs']=summary;report['numericProfile']=document['numericProfile']
        report['sourceInputIdentity']=document['sourceInputIdentity'];report['configurationIdentity']=document['configurationIdentity']
        (out/'actual_inputs.inc').write_text(generated);(out/'actual-input-source.json').write_bytes(captured)
        files=[raw,Path(__file__).resolve(),HERE/'causal_values.cpp',*sorted(COMPONENT.rglob('*.hpp')),*sorted(COMPONENT.rglob('*.cpp')),*sorted((COMPONENT/'Generated').glob('*.inc')),
            *sorted((POINT/'Kernel').glob('*')),*sorted((POINT/'include').rglob('*.h')),*sorted((POINT/'EnclosureArithmetic').glob('*.hpp')),
            COMPONENT/'GenerateReplay.py',COMPONENT/'CanonicalSource.json',COMPONENT/'Generated/GenerationReceipt.json',
            COMPONENT/'DESIGN.md',COMPONENT.parent/'DESIGN.md',POINT/'EnclosureArithmetic/DESIGN.md']
        files=[p for p in files if p.is_file()];before={str(p):sha(p) for p in files}
        assert before[str(raw)]==captured_sha,'Live input changed after its immutable capture'
        report['sourceSHA256']=before
        sdk_text,receipt=run(['/usr/bin/xcrun','--sdk','macosx','--show-sdk-path'],out,'sdk-path',15);report['commands'].append(receipt)
        sdk=Path(sdk_text.strip());headers=sdk/'usr/include/c++/v1';assert (headers/'algorithm').is_file()
        sdk_version,receipt=run(['/usr/bin/xcrun','--sdk','macosx','--show-sdk-version'],out,'sdk-version',15);report['commands'].append(receipt)
        compiler,receipt=run([TOOLCHAIN/'clang++','--version'],out,'compiler-version',15);report['commands'].append(receipt)
        report['environment']={'sdk':str(sdk),'sdkVersion':sdk_version.strip(),'compiler':compiler.strip()}
        shared=['-isysroot',str(sdk),'-fno-fast-math','-ffp-contract=off','-frounding-math']
        # Keep sanitizer builds unoptimized: the original monolithic load function exceeded the measured O1 compile budget.
        optimization=['-O0','-gline-tables-only','-fsanitize=address,undefined','-fno-omit-frame-pointer'] if args.sanitize else ['-O1']
        objects=[]
        for source in sorted((POINT/'Kernel').glob('*.c')):
            target=out/(source.name+'.o')
            _,receipt=run([TOOLCHAIN/'clang','-std=gnu17','-Wno-deprecated-non-prototype',*shared,*optimization,
                '-I'+str(POINT/'Kernel'),'-I'+str(POINT/'include'),'-c',source,'-o',target],out,'point-'+source.stem)
            report['commands'].append(receipt);objects.append(target)
        binary=out/'causal-values'
        _,receipt=run([TOOLCHAIN/'clang++','-std=c++20',*shared,*optimization,'-isystem',headers,'-I'+str(out),
            COMPONENT/'CausalEnclosure.cpp',HERE/'causal_values.cpp',*objects,'-o',binary],out,'compile-native',240)
        report['commands'].append(receipt)
        stdout,receipt=run([binary],out,'native-runtime',240 if args.sanitize else 60);report['commands'].append(receipt)
        assert 'PASSED pointCases=14 nonzeroSmoothBoxes=2 sampledCorners=16' in stdout
        assert len([line for line in stdout.splitlines() if line.startswith('RESULT ')])>=16
        assert {p:sha(Path(p)) for p in before}==before,'Source changed during proof'
        report['conditionalKernelProofBinding']={'inputJSON':{'path':str(raw),'sha256':before[str(raw)]},
            'sourceDeckBinResolverAndParameterBinding':'The complete exact input JSON is retained as actual-input-source.json; its SHA is the authority boundary, not the bare C++ Input.numericProfile.',
            'copiedInputJSONSHA256':sha(out/'actual-input-source.json'),'generatedFixtureSHA256':sha(out/'actual_inputs.inc'),
            'binarySHA256':sha(binary),'outputBitRecordSHA256':sha(out/'native-runtime.stdout'),
            'sourceGeneratorArithmeticRuntimeSHA256':before,
            'gmin':{'bitsHex':struct.pack('>d',1e-12).hex(),'meaning':'Exact binary64 A/V point source contract'},
            'conditionAndResultFormat':'RESULT rows contain exact binary64 lower/upper bias, current and charge bits plus original topology. Conditions/M/Given/assignments are in the bound input JSON.'}
        report.update(status='passed',requiredPointCases=14,requiredNonzeroSmoothBoxes=2,independentSampledCorners=16,sourceUnchanged=True,
            limitation='Only same-source raw preparation/IQ boxes; no derivative, all-history, crossing, descriptor, unrounded-expression or foundry claim.')
    except BaseException as error:
        report.update(status='failed',error=repr(error));raise
    finally:
        report['seconds']=time.monotonic()-started
        (out/'report.json').write_text(json.dumps(report,indent=2,allow_nan=False)+'\n')
    print(json.dumps({'status':report['status'],'seconds':report['seconds'],'report':str(out/'report.json')}))

if __name__=='__main__':main()
