"""Independent finite-case Native interval checks; not a BSIM or all-input proof."""
from pathlib import Path
import argparse
from collections import Counter
from fractions import Fraction
import hashlib
import json
import math
import os
import platform
import random
import signal
import struct
import subprocess
import time
import mpmath as mp

HERE = Path(__file__).resolve().parent
HEADER = HERE.parent / 'EnclosureArithmetic/Interval.hpp'
CLANG = Path('/Users/1amageek/Library/Developer/Toolchains/swift-6.4.0-RELEASE.xctoolchain/usr/bin/clang++')
MAX = float.fromhex('0x1.fffffffffffffp1023')
TINY = float.fromhex('0x0.0000000000001p-1022')
NORMAL = float.fromhex('0x1p-1022')
STATUS = ['ok', 'invalid_interval', 'domain', 'nonfinite', 'overflow', 'not_certified', 'unsupported_environment']
SEED = 0xB451A7E
mp.mp.dps = 500


def bits(x):
    return struct.unpack('>Q', struct.pack('>d', x))[0]


def real(x):
    n, d = float(x).as_integer_ratio()
    return mp.mpf(n) / d


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def cases():
    result = []
    def add(op, a, b=(0., 0.), exponent=0, status='ok', alias=0, mode=0, group='finite'):
        if isinstance(a, (float, int)): a = (float(a), float(a))
        if isinstance(b, (float, int)): b = (float(b), float(b))
        result.append(dict(op=op, a=a, b=b, exponent=exponent, expected=status, alias=alias, mode=mode, group=group))
    add('environment', 0., group='environment')
    boundaries = [-MAX, -1., -NORMAL, -TINY, -0., 0., TINY, 2*TINY,
                  math.nextafter(NORMAL, 0.), NORMAL, math.nextafter(NORMAL, math.inf),
                  math.nextafter(1., 0.), 1., math.nextafter(1., math.inf), 2., MAX]
    for x in boundaries:
        add('point', x, group='boundary'); add('make', x, group='boundary'); add('abs', x, group='boundary')
    for a in [(0., TINY), (-TINY, TINY), (-0., 0.), (TINY, NORMAL), (-2., 3.)]:
        for op in ['make', 'abs', 'hull']:
            add(op, a, (-1., 1.), group='interval-boundary')
    for x in [float('nan'), float('inf'), -float('inf')]:
        for op in ['point', 'make', 'add', 'sqrt', 'exp', 'log']:
            add(op, (x, x), 1., status='nonfinite', group='invalid')
    for op in ['make', 'add', 'sub', 'mul', 'div', 'abs', 'sqrt', 'exp', 'log', 'hull', 'intersection', 'scale2', 'pow_positive']:
        add(op, (2., 1.), (1., 2.), status='invalid_interval', group='invalid')
    for op, a, b in [('sqrt', (-1., 1.), 0.), ('sqrt', -TINY, 0.), ('log', 0., 0.),
                      ('log', (-1., 2.), 0.), ('div', 1., (-TINY, TINY)), ('div', 0., (-0., 0.)),
                      ('intersection', (0., 1.), (2., 3.)), ('pow_positive', (0., 1.), 2.)]:
        add(op, a, b, status='domain', group='domain')
    for a,b in [((0.,1.),(1.,2.)),((-1.,2.),(-2.,1.)),((-0.,0.),(-0.,0.))]:
        add('intersection',a,b,group='intersection')
    for op,a,b in [('add',MAX,MAX),('sub',-MAX,MAX),('mul',MAX,2.),('div',MAX,TINY),
                   ('exp',1000.,0.),('exp',MAX,0.),('pow_positive',2.,1024.)]:
        add(op,a,b,status='overflow',group='overflow')
    add('scale2',MAX,exponent=1,status='overflow',group='overflow')
    for x in [-MAX,-10000.,-1000.,-750.]:add('exp',x,group='underflow')
    for x in [TINY,-TINY,NORMAL,-NORMAL,1.,-1.]:
        for k in [-1074,-53,-1,0,1,53]:add('scale2',x,exponent=k,group='binary-scale')
    for op in ['point','make','add','sub','mul','div','abs','sqrt','exp','log','hull','intersection','scale2','pow_positive','environment']:
        for mode in [1,2,3]:add(op,1.,2.,status='unsupported_environment',mode=mode,group='environment')
    control_modes=range(4,11) if platform.machine() in ['arm64','aarch64'] else range(4,18)
    for mode in control_modes:
        for op in ['point','make','add','sub','mul','div','abs','sqrt','exp','log','hull','intersection','scale2','pow_positive','environment']:
            # MAX*2 concretely traps if an enabled exception is checked after arithmetic.
            a=MAX if op=='mul' else 1.
            add(op,a,2.,status='unsupported_environment',mode=mode,group='darwin-control')
    rng = random.Random(SEED)
    points = [math.ldexp(rng.uniform(1., 1.999),rng.randrange(-1074,1024)) * rng.choice([-1,1]) for _ in range(128)]
    pairs = [(points[i],points[(i*37+11)%len(points)]) for i in range(len(points))]
    pairs += [(MAX,0.),(-MAX,0.),(TINY,TINY),(NORMAL,-math.nextafter(NORMAL,0.)),(1.,TINY),(TINY,2.)]
    for x,y in pairs:
        for op in ['add','sub','mul','div']:add(op,x,y,group='rational-point')
    for _ in range(64):
        a=tuple(sorted((rng.uniform(-10.,10.),rng.uniform(-10.,10.))))
        b=tuple(sorted((rng.uniform(.125,10.),rng.uniform(.125,10.))))
        for op in ['add','sub','mul','div','hull','intersection']:
            expected='domain' if op=='intersection' and max(a[0],b[0])>min(a[1],b[1]) else 'ok'
            add(op,a,b,status=expected,group='rational-interval')
    positives = sorted(set([abs(x) for x in points if x != 0] + [TINY,2*TINY,NORMAL,MAX,1.,2.,.5,
        math.nextafter(1.,0.),math.nextafter(1.,math.inf),math.nextafter(2.,0.),math.nextafter(2.,math.inf)]))
    for x in positives:
        add('sqrt',x,group='sqrt-residual');add('log',x,group='log-exponent-regimes')
    for lo,hi in [(0.,TINY),(TINY,2*TINY),(NORMAL,math.nextafter(NORMAL,math.inf)),(.5,2.),(1.,MAX)]:
        add('sqrt',(lo,hi),group='monotone-interval')
        if lo>0:add('log',(lo,hi),group='monotone-interval')
    exp_points=[-745.2,-745.1332191019411,-744.5,-744.4400719213812,-710.,-709.,-1.,-TINY,-0.,0.,TINY,1.,
                709.,709.7,709.78,math.nextafter(math.log(MAX),0.)]
    exp_points += [rng.uniform(-740.,709.) for _ in range(128)]
    exp_points += [math.nextafter(x,d) for x in [.5,1.,-1.,math.log(2.),-math.log(2.)] for d in [-math.inf,math.inf]]
    for x in exp_points:add('exp',x,group='exp-range-reduction')
    for a in [(-745.2,-744.),(-1.,1.),(-TINY,TINY),(0.,1.),(709.,709.7)]:add('exp',a,group='monotone-interval')
    for a in [(.125,.25),(.5,2.),(.9,1.1),(1.,2.),(2.,4.)]:
        for b in [(-2.,-1.),(-1.,1.),(0.,0.),(.5,.5),(1.,3.)]:add('pow_positive',a,b,group='positive-power')
    for a in [(.125,.25),(.9,1.1),(1.,2.),(10.,11.)]:
        add('exp_log',a,group='composition');add('multiply_divide',a,(.5,2.),group='composition')
    for a in [(-10.,-9.),(-1.,1.),(0.,1.),(10.,11.)]:add('log_exp',a,group='composition')
    for op in ['make','point','add','sub','mul','div','abs','sqrt','exp','log','hull','intersection','scale2','pow_positive']:
        a=(1.,2.);b=(1.5,3.)
        for alias in [1,2]:add(op,a,b,alias=alias,group='alias-success')
    for op,a,b,status in [('div',(1.,2.),(-1.,1.),'domain'),('log',(-1.,1.),(1.,2.),'domain'),
                           ('intersection',(0.,1.),(2.,3.),'domain'),('mul',(MAX,MAX),(2.,2.),'overflow')]:
        for alias in [1,2]:add(op,a,b,status=status,alias=alias,group='alias-failure')
    return result


def reference(case):
    a,b=case['a'],case['b'];op=case['op']
    f=lambda x: Fraction.from_float(float(x))
    al,au,bl,bu=map(f,[*a,*b])
    if op in ['make','abs','hull','intersection','point','add','sub','mul','div','scale2','multiply_divide']:
        if op=='point':return al,al
        if op=='make':return al,au
        if op=='add':return al+bl,au+bu
        if op=='sub':return al-bu,au-bl
        if op in ['mul','div']:
            values=[x*y if op=='mul' else x/y for x in [al,au] for y in [bl,bu]]
            return min(values),max(values)
        if op=='abs':return (Fraction(0) if al<=0<=au else min(abs(al),abs(au))),max(abs(al),abs(au))
        if op=='hull':return min(al,bl),max(au,bu)
        if op=='intersection':return max(al,bl),min(au,bu)
        if op=='scale2':return al*Fraction(2)**case['exponent'],au*Fraction(2)**case['exponent']
        return al,au
    if op in ['exp_log','log_exp']:return real(a[0]),real(a[1])
    if op=='exp' and a[1]<-750:return mp.mpf(0),real(TINY)
    if op in ['sqrt','log','exp']:
        function={'sqrt':mp.sqrt,'log':mp.log,'exp':mp.exp}[op]
        return function(real(a[0])),function(real(a[1]))
    if op=='pow_positive':
        values=[mp.power(real(x),real(y)) for x in a for y in b]
        return min(values),max(values)
    raise AssertionError(op)


def run(command, output, label, input_text=None, timeout=60):
    start=time.monotonic()
    process=subprocess.Popen([str(x) for x in command],stdin=subprocess.PIPE if input_text is not None else None,
        stdout=subprocess.PIPE,stderr=subprocess.PIPE,text=True,start_new_session=True)
    try:stdout,stderr=process.communicate(input_text,timeout=timeout)
    except subprocess.TimeoutExpired:
        os.killpg(process.pid,signal.SIGKILL);process.communicate();raise
    if len(stdout.encode())+len(stderr.encode())>4*1024**2:raise RuntimeError('Bounded proof output exceeded')
    (output/(label+'.stdout')).write_text(stdout);(output/(label+'.stderr')).write_text(stderr)
    receipt={'label':label,'command':[str(x) for x in command],'exitCode':process.returncode,'seconds':time.monotonic()-start}
    if process.returncode:raise RuntimeError(str(receipt)+'\n'+stderr[-4000:])
    return stdout,receipt


def main():
    parser=argparse.ArgumentParser();parser.add_argument('--output',type=Path,required=True);parser.add_argument('--sanitize',action='store_true')
    args=parser.parse_args();output=args.output.resolve();output.mkdir(parents=True,exist_ok=False)
    started=time.monotonic();report={'scope':__doc__,'status':'running','seed':SEED,'mpmathDecimalDigits':mp.mp.dps,'mpmathVersion':mp.__version__,'sanitized':args.sanitize,'commands':[]}
    try:
        sources=[Path(__file__).resolve(),HERE/'enclosure_arithmetic.cpp',HEADER,HEADER.parent/'DESIGN.md']
        before={str(p):digest(p) for p in sources};report['sourceSHA256']=before
        if not CLANG.is_file():raise RuntimeError('Fixed Swift6.4 clang++ is unavailable')
        sdk_text,receipt=run(['/usr/bin/xcrun','--sdk','macosx','--show-sdk-path'],output,'sdk-path');report['commands'].append(receipt)
        sdk_version,receipt=run(['/usr/bin/xcrun','--sdk','macosx','--show-sdk-version'],output,'sdk-version');report['commands'].append(receipt)
        compiler_version,receipt=run([CLANG,'--version'],output,'compiler-version');report['commands'].append(receipt)
        sdk=Path(sdk_text.strip());standard_headers=sdk/'usr/include/c++/v1'
        if not sdk.is_absolute() or not (standard_headers/'algorithm').is_file():
            raise RuntimeError('Resolved macOS SDK lacks the required C++ standard headers')
        report['environment']={'compilerPath':str(CLANG),'compilerVersion':compiler_version.strip(),
            'sdkPath':str(sdk),'sdkVersion':sdk_version.strip(),'standardHeaderPath':str(standard_headers)}
        fixture=cases();assert len(fixture)<4096
        # The independent checker must reject plausible but unjustified point-libm output.
        assert not real(math.log(2.))<=mp.log(2)<=real(math.log(2.))
        assert not real(math.exp(1.))<=mp.exp(1)<=real(math.exp(1.))
        text=''.join(f"{i} {c['op']} {c['alias']} {c['mode']} "+' '.join(f'{bits(x):016x}' for x in [*c['a'],*c['b']])+f" {c['exponent']}\n" for i,c in enumerate(fixture))
        (output/'inputs.txt').write_text(text)
        binary=output/'enclosure-arithmetic'
        flags=['-std=c++20','-fno-fast-math','-ffp-contract=off','-frounding-math',
               '-isysroot',str(sdk),'-isystem',str(standard_headers)]
        flags+=['-O1','-gline-tables-only','-fsanitize=address,undefined','-fno-omit-frame-pointer'] if args.sanitize else ['-O2']
        _,receipt=run([CLANG,*flags,HERE/'enclosure_arithmetic.cpp','-o',binary],output,'compile');report['commands'].append(receipt)
        raw,receipt=run([binary],output,'native',text,timeout=30);report['commands'].append(receipt)
        lines=raw.splitlines();assert len(lines)==len(fixture),(len(lines),len(fixture))
        counts=Counter();refusals=[];maximum_relative_width={};deadline=time.monotonic()+45
        for i,(case,line) in enumerate(zip(fixture,lines)):
            if time.monotonic()>deadline:raise TimeoutError('45s reference verification budget')
            fields=line.split();assert len(fields)==7 and int(fields[0])==i,line
            status=STATUS[int(fields[1])];lb,ub=int(fields[2],16),int(fields[3],16)
            lo,hi=[struct.unpack('>d',struct.pack('>Q',x))[0] for x in [lb,ub]]
            assert fields[4]=='1',('rounding mode mutated',i,case)
            assert fields[6]=='1',('original FP environment was not restored',i,case)
            counts[case['group']+':'+status]+=1
            expected=case['expected']
            # Generated boundary pairs also include zero denominators. Classify their real domain
            # before constructing Fraction quotients; retain every original input case.
            if expected=='ok' and case['op'] in ['div','multiply_divide'] and case['b'][0]<=0<=case['b'][1]:
                expected='domain'
            if expected!='ok':
                assert status==expected,(i,case,status,expected)
                assert fields[5]=='1',('failure changed output',i,case)
                continue
            if case['op']=='environment':assert status=='ok';continue
            exact=reference(case)
            if status!='ok':
                # Documented conservative finite-extreme overflow is observable, never treated as inclusion.
                near_extreme=any(abs(x)>=Fraction.from_float(MAX)-2*Fraction.from_float(math.ulp(MAX)) for x in exact) if isinstance(exact[0],Fraction) else False
                mathematically_overflow=any(abs(x)>real(MAX) for x in exact) if not isinstance(exact[0],Fraction) else any(abs(x)>Fraction.from_float(MAX) for x in exact)
                assert status=='overflow' and (near_extreme or mathematically_overflow),(i,case,status)
                assert fields[5]=='1',('overflow changed output',i,case)
                refusals.append({'id':i,'op':case['op'],'group':case['group'],'status':status})
                continue
            assert math.isfinite(lo) and math.isfinite(hi) and lo<=hi,(i,case,lo,hi)
            if lo==0:assert lb==bits(-0.),('lower zero sign',i,case,hex(lb))
            if hi==0:assert ub==bits(0.),('upper zero sign',i,case,hex(ub))
            if isinstance(exact[0],Fraction):included=Fraction.from_float(lo)<=exact[0] and Fraction.from_float(hi)>=exact[1]
            else:included=real(lo)<=exact[0] and real(hi)>=exact[1]
            assert included,('NOT ENCLOSED',i,case,lo,hi,str(exact[0])[:110],str(exact[1])[:110])
            if case['op']=='sqrt':
                assert lo>=0
                assert Fraction.from_float(lo)**2<=Fraction.from_float(case['a'][0]),('sqrt lower residual',i)
                assert Fraction.from_float(hi)**2>=Fraction.from_float(case['a'][1]),('sqrt upper residual',i)
            if case['op']=='exp' and case['a'][1]<-750:assert lo==0 and 0<hi<=TINY,(i,case,lo,hi)
            scale=max(abs(lo),abs(hi),TINY)
            width=float((real(hi)-real(lo))/real(scale))
            maximum_relative_width[case['op']]=max(maximum_relative_width.get(case['op'],0),width)
        assert all(any(k.startswith(group+':ok') and v>0 for k,v in counts.items()) for group in ['rational-point','rational-interval','sqrt-residual','log-exponent-regimes','exp-range-reduction','monotone-interval','positive-power','composition','alias-success'])
        assert {str(p):digest(p) for p in sources}==before,'Source changed during proof'
        report.update(status='passed',caseCount=len(fixture),counts=dict(counts),explicitConservativeOverflowRefusals=refusals,maximumRelativeWidths=maximum_relative_width,sourceUnchanged=True)
    except BaseException as error:
        report.update(status='failed',error=repr(error));raise
    finally:
        report['seconds']=time.monotonic()-started
        (output/'report.json').write_text(json.dumps(report,indent=2,allow_nan=False)+'\n')
    print(json.dumps({'status':report['status'],'caseCount':report['caseCount'],'seconds':report['seconds'],'report':str(output/'report.json')}))

if __name__=='__main__':main()
