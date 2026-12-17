"""Independent C32 arithmetic oracle and bounded fixed-worker helper fixtures."""
import argparse
from fractions import Fraction
import hashlib
import importlib.util
import json
import math
from pathlib import Path
import random
import struct
import sys
import time

sys.dont_write_bytecode=True
HERE=Path(__file__).resolve().parent
SOURCE=HERE.parent
sys.path.insert(0,str(SOURCE))
from Budget import Refusal
from ProgramExport.CInteger import lower,TEMPLATE_LIMITS
from ProgramExport.Tables import NONE

KINDS={'int':2,'unsigned int':2,'_Bool':3,'bool':3,'double':1}
MASK=(1<<32)-1;MIN=-(1<<31);MAX=(1<<31)-1
POISON=object()


def word(value):
    value=int(value)&MASK
    return value if value<=MAX else value-(1<<32)


class Emitter:
    def __init__(self):self.types=[];self.constants=[];self.code=[]
    @property
    def current_instruction_count(self):return len(self.code)
    def register(self,kind):
        at=len(self.types);self.types.append(kind);return at
    def constant(self,value,kind=1):
        if kind==2:assert type(value)is int and MIN<=value<=MAX
        if kind==3:assert value in(0,1)
        at=self.register(kind);self.constants.append((at,value));return at
    def instruction(self,op,dst,a=NONE,b=NONE,aux=NONE):self.code.append((op,dst,a,b,aux,0))


def interpret(emitter):
    values={at:Fraction.from_float(float(value))if emitter.types[at]==1 else int(value)for at,value in emitter.constants}
    for op,dst,a,b,aux,_ in emitter.code:
        x=values[a]
        if op==74:
            values[dst]=POISON if x is POISON else values[b if x else aux];continue
        y=values[b]if b!=NONE else None
        if x is POISON or y is POISON:values[dst]=POISON;continue
        if op==1:value=word(~x)
        elif op==2:value=int(not x)
        elif op==4:value=word(-x)
        elif op==6:
            truncated=math.trunc(x);value=truncated if MIN<=truncated<=MAX else POISON
        elif op in(7,11):value=Fraction(x)
        elif op==8:value=int(x)
        elif op in(9,10):value=int(x!=0)
        elif op==12:value=x
        elif op==16:value=POISON if x<0 else Fraction(0)
        elif op==20:value=Fraction(math.floor(x))
        elif op==21:value=Fraction(math.ceil(x))
        elif op in(34,35,36):value=word(x+y if op==34 else x-y if op==35 else x*y)
        elif op in(37,38):
            if not y or x==MIN and y==-1:value=POISON
            else:
                quotient=abs(x)//abs(y);quotient=-quotient if(x<0)!=(y<0)else quotient
                value=quotient if op==37 else x-quotient*y
        elif op in(39,40):value=POISON if not 0<=y<32 else word((x&MASK)<<y if op==39 else(x&MASK)>>y)
        elif op in(41,42,43):value=word(x^y if op==41 else x&y if op==42 else x|y)
        elif op in(44,45,46,47):value=x+y if op==44 else x-y if op==45 else x*y if op==46 else POISON if y==0 else x/y
        elif op in(49,53):value=int(x<y)
        elif op in(50,54):value=int(x>y)
        elif op in(51,55):value=int(x>=y)
        elif op in(52,56):value=int(x<=y)
        elif op in(57,58):value=int(x==y)
        elif op in(61,62):value=int(x!=y)
        else:raise AssertionError(('Unexpected target opcode',op))
        values[dst]=value
    return values


def oracle(node,types,values):
    """Mathematical source oracle: no target template/opcode reuse."""
    op,ty,args=node['op'],node['type'],node['args'];a=values[0]
    def checked(value):return (MIN<=value<=MAX,value)if ty=='int'else(True,value&MASK)
    if op=='binary':
        b=values[1];operator=args[0]
        if operator in('<','>','<=','>=','==','!='):
            if 'unsigned int' in types:
                a,b=a%(1<<32),b%(1<<32)
            return True,int({'<':a<b,'>':a>b,'<=':a<=b,'>=':a>=b,'==':a==b,'!=':a!=b}[operator])
        if operator in('&&','||'):return True,int(bool(a)and bool(b)if operator=='&&'else bool(a)or bool(b))
        if operator in('<<','>>'):
            if not 0<=b<32 or a<0:return False,None
            return checked(a<<b if operator=='<<'else a>>b)
        if operator in('/','%'):
            if b==0 or ty=='int'and a==MIN and b==-1:return False,None
            q=abs(a)//abs(b);q=-q if(a<0)!=(b<0)else q
            return checked(q if operator=='/'else a-q*b)
        if operator in('&','|','^'):return True,word(a&b if operator=='&'else a|b if operator=='|'else a^b)if ty=='int'else(a&b if operator=='&'else a|b if operator=='|'else a^b)&MASK
        return checked(a+b if operator=='+'else a-b if operator=='-'else a*b)
    if op=='unary':
        operator=args[0]
        if operator=='!':return True,int(not a)
        if operator=='+':return checked(a)
        if operator=='-':return checked(-a)
        return checked(~a)
    if op=='bitfield_store':return True,int(a)&((1<<args[1])-1)
    source=types[0];kind=args[0]
    if kind=='Truth'or ty in('bool','_Bool'):return True,int(a!=0)
    if ty=='double':return True,Fraction(a)
    if source=='double':
        value=math.trunc(a);return(MIN<=value<=MAX,value)if ty=='int'else(0<=value<=MASK,value)
    if ty=='unsigned int':return True,int(a)&MASK
    return MIN<=a<=MAX,int(a)


def family(node,types):
    op,ty,args=node['op'],node['type'],node['args'];operator=args[0]
    if op=='bitfield_store':return'unsigned-bitfield'
    if op=='unary':return'logical-not'if operator=='!'else'unary-plus'if operator=='+'else'boolean-bit-not'if types[0]in('bool','_Bool')else'signed-negation'if operator=='-'and ty=='int'else'word-unary'
    if op=='binary':
        if operator in('&&','||'):return'logical'
        if operator in('<','>','<=','>=','==','!='):return'boolean-comparison'if types[0]in('bool','_Bool')else'unsigned-comparison'if 'unsigned int'in types and operator not in('==','!=')else'unsigned-equality'if 'unsigned int'in types else'comparison'
        if operator in('<<','>>'):return'unsigned-shift'if ty=='unsigned int'else'signed-left-shift'if operator=='<<'else'signed-right-shift'
        if operator in('/','%'):return'signed-division'if ty=='int'else'unsigned-division'if operator=='/'else'unsigned-remainder'
        return'signed-arithmetic'if ty=='int'and operator in('+','-','*')else'word-arithmetic'
    source=types[0]
    if operator=='Truth':return'truth-cast'
    if operator=='NoOp'and ty in('bool','_Bool')and source in('bool','_Bool'):return'word-cast'
    if ty in('bool','_Bool')and source!=ty:return'boolean-word-cast'
    if ty==source or source=='int'and ty=='unsigned int':return'word-cast'
    if source=='unsigned int'and ty=='int':return'unsigned-signed-cast'
    if source in('bool','_Bool')and ty in('int','unsigned int'):return'boolean-word-cast'
    if ty=='double':return'unsigned-real-cast'if source=='unsigned int'else'word-real-cast'
    return'real-signed-cast'if ty=='int'else'real-unsigned-cast'


def fixture(op,operator,ty,types,values,width=None):
    args=[0,width]if op=='bitfield_store'else[operator,*range(len(types))]
    return dict(op=op,type=ty,args=args,site=[7,11]),tuple(types),tuple(values)


def emit_case(case,emitter=None):
    node,types,values=case;emitter=Emitter()if emitter is None else emitter
    operands=[emitter.constant(word(v)if ty=='unsigned int'else float(v)if ty=='double'else v,KINDS[ty])for ty,v in zip(types,values)]
    destination=emitter.register(KINDS[node['type']]);before=(len(emitter.code),len(emitter.types),len(emitter.constants))
    first,end,guard=lower(node,operands,types,destination,emitter)
    actual=(end-first,len(emitter.types)-before[1],len(emitter.constants)-before[2]);name=family(node,types)
    assert first==before[0]and end==len(emitter.code)and emitter.code[-1][0:2]==(74,destination)
    assert emitter.types[guard]==3 and all(ins[0]!=73 for ins in emitter.code[first:end])
    assert all(a<=b for a,b in zip(actual,TEMPLATE_LIMITS[name])),(name,actual,TEMPLATE_LIMITS[name])
    return emitter,destination,guard,name,actual


def boolean_aliases():
    for source,target in (('_Bool','bool'),('bool','_Bool')):
        for value in (0,1):
            yield fixture('cast','NoOp',target,[source],[value])


def cases():
    edges={'int':[MIN,MIN+1,-7,-1,0,1,7,MAX-1,MAX], 'unsigned int':[0,1,7,MAX,1<<31,MASK-1,MASK]}
    for left,right in [('unsigned int','int'),('int','unsigned int')]:
        for a in edges[left]:
            for b in edges[right]:
                yield fixture('binary','+','unsigned int',[left,right],[a,b])
        for operator in ('==','!=','<','>','<=','>='):
            for result in ('_Bool','bool','int'):
                for a in edges[left]:
                    for b in edges[right]:
                        yield fixture('binary',operator,result,[left,right],[a,b])
    for ty,values in edges.items():
        for operator in('+','-','*','/','%','&','|','^','<','>','<=','>=','==','!=','&&','||'):
            result='int'if operator in('<','>','<=','>=','==','!=','&&','||')else ty
            for a in values:
                for b in values:yield fixture('binary',operator,result,[ty,ty],[a,b])
        for operator in('<<','>>'):
            for a in values:
                for b in(-1,0,1,30,31,32):yield fixture('binary',operator,ty,[ty,'int'],[a,b])
        for operator in('+','-','~','!'):
            for a in values:yield fixture('unary',operator,'int'if operator=='!'else ty,[ty],[a])
        for target in('int','unsigned int','double'):
            kind='IntegralToFloating'if target=='double'else'IntegralCast'
            for a in values:yield fixture('cast',kind,target,[ty],[a])
        for target in('bool','_Bool'):
            for a in values:yield fixture('cast','IntegralToBoolean',target,[ty],[a])
        for a in values:yield fixture('cast','Truth','int',[ty],[a])
    for ty in('bool','_Bool'):
        for a in(0,1):
            for target in('int','unsigned int','double'):
                yield fixture('cast','IntegralToFloating'if target=='double'else'IntegralCast',target,[ty],[a])
            yield fixture('unary','~','int',[ty],[a])
            for operator in COMPARE_OPS:
                for b in(0,1):yield fixture('binary',operator,'int',[ty,ty],[a,b])
    real_values=[-1e100,-2147483649.,-2147483648.75,-2147483648.,-1.,-.75,-0.,0.,.75,1.,2147483647.,2147483647.75,2147483648.,4294967295.,4294967295.75,4294967296.,1e100]
    for a in real_values:
        for target in('int','unsigned int'):yield fixture('cast','FloatingToIntegral',target,['double'],[a])
        for target in('bool','_Bool'):yield fixture('cast','FloatingToBoolean',target,['double'],[a])
        yield fixture('cast','Truth','int',['double'],[a])
    for operator in COMPARE_OPS:
        for a,b in[(-1.,0.),(0.,0.),(1.,-1.)]:yield fixture('binary',operator,'int',['double','double'],[a,b])
    for ty in KINDS:
        value=1.25 if ty=='double'else 1
        for kind in('Assignment','NoOp'):yield fixture('cast',kind,ty,[ty],[value])
    yield from boolean_aliases()
    yield fixture('cast','LValueToRValue','double',['double'],[1.25])
    for width in range(1,33):
        for source,values in [('unsigned int',[0,1,1<<31,MASK]),('int',[MIN,-1,0,MAX]),('bool',[0,1])]:
            for value in values:yield fixture('bitfield_store',None,'unsigned int',[source],[value],width)
    rng=random.Random(0xC32)
    for _ in range(200):
        a,b=rng.randrange(1<<32),rng.randrange(1<<32)
        yield fixture('binary','%','unsigned int',['unsigned int']*2,[a,b])
COMPARE_OPS=('<','>','<=','>=','==','!=')


def run_oracle():
    rows=0;maxima={};poisons=0
    for case in cases():
        emitter,dst,guard,name,counts=emit_case(case);values=interpret(emitter)
        valid,expected=oracle(*case)
        assert values[guard]==int(valid),(case,values[guard],valid)
        actual=values[dst]
        if valid:
            expected=word(expected)if case[0]['type']=='unsigned int'else expected
            assert actual==expected,(case,actual,expected)
        else:assert actual is POISON,case;poisons+=1
        maxima[name]=tuple(max(a,b)for a,b in zip(maxima.get(name,(0,0,0)),counts));rows+=1
    assert set(maxima)==set(TEMPLATE_LIMITS),(set(TEMPLATE_LIMITS)-set(maxima))
    assert maxima==TEMPLATE_LIMITS,(maxima,TEMPLATE_LIMITS)
    refusals=[]
    bad=[fixture('cast','IntegralCast','int',['unsigned long'],[0]),fixture('cast','PointerToBoolean','bool',['void *'],[0]),fixture('cast','BitCast','int',['double'],[0.]),fixture('cast','NoOp','double',['int'],[1]),fixture('bitfield_store',None,'int',['int'],[1],1),fixture('bitfield_store',None,'unsigned int',['int'],[1],0),fixture('bitfield_store',None,'unsigned int',['int'],[1],33)]
    bad.extend([fixture('binary','+','int',['unsigned int','int'],[1,1]),
        fixture('binary','==','_Bool',['unsigned long','int'],[1,1]),
        fixture('binary','<','int',['double','int'],[1,1])])
    for types in (['unsigned int','int'],['int','unsigned int']):
        bad.extend(fixture('binary',operator,'unsigned int',types,[1,1])for operator in('-','*','/','%','&','|','^'))
        bad.append(fixture('binary','+','int',types,[1,1]))
    for other in('bool','_Bool','unsigned long','double'):
        bad.append(fixture('binary','+','unsigned int',['unsigned int',other],[1,1]))
    for node,types,values in bad:
        emitter=Emitter();dst=emitter.register(KINDS.get(node['type'],2))
        try:lower(node,[dst+1]*len(types),types,dst,emitter)
        except Refusal as error:assert error.code=='export-incomplete';refusals.append(str(error))
        else:raise AssertionError(('Unsupported source admitted',node))
        assert not emitter.code and len(emitter.types)==1
    return dict(status='passed',oracleCases=rows,deferredInvalidCases=poisons,templateMaxima=maxima,typedRefusals=refusals)


def pack_cases(cases,mode):
    from verify_worker import blob,records,real
    emitter=Emitter();roots=[];metadata=[];expected=[];guards=[]
    for row,case in enumerate(cases):
        operand_ids=list(range(len(emitter.types),len(emitter.types)+len(case[1])))
        first=emitter.current_instruction_count
        emitter,dst,guard,name,counts=emit_case(case,emitter)
        end=emitter.current_instruction_count
        root=emitter.register(1)
        if mode=='unused':emitter.instruction(11,root,guard)
        else:
            kind=KINDS[case[0]['type']]
            emitter.instruction(12 if kind==1 else 11 if kind==3 else 7,root,dst)
        guard_real=emitter.register(1);emitter.instruction(11,guard_real,guard)
        roots.extend(((2,1,root,row,NONE,0),(2,2,guard_real,row,NONE,0)))
        valid,value=oracle(*case)
        expected.append(float(valid)if mode=='unused'else float(word(value)if case[0]['type']=='unsigned int'else value)if valid else None)
        guards.append(float(valid))
        metadata.append(dict(node=case[0],operandTypes=case[1],operandRegisters=operand_ids,
            destination=dst,firstInstruction=first,endInstruction=end,definedGuard=guard,
            template=name,counts=counts,sourceValues=[str(v)for v in case[2]],oracleValid=valid))
    functions=[(i+1,i,i,1,0,0)for i in range(3)]
    blocks=[(i,0,len(emitter.code)if i==2 else 0,0,0,0,NONE,NONE,NONE,0)for i in range(3)]
    constants=[(at,emitter.types[at],real(value)if emitter.types[at]==1 else int(value)&((1<<64)-1))for at,value in emitter.constants]
    raw=len(cases)
    sections=[(8,records('II',[(t,0)for t in emitter.types])),(16,records('IIQ',constants)),(24,b''),(24,records('IIIIII',functions)),(40,records('IIIIIIIIII',blocks)),(24,records('IIIIII',emitter.code)),(16,b''),(24,records('IIIIII',roots)),(32,b''),(16,records('IIII',[(i,0,1,0)for i in range(raw)])),(1,b'x')]
    data,descriptors=blob(248,sections);struct.pack_into('<8sIIQIIII32s',data,0,b'OSDIPR1\0',1,248,len(data),1,0,raw,0,bytes(32))
    for i,desc in enumerate(descriptors):struct.pack_into('<QII',data,72+16*i,*desc)
    return bytes(data),metadata,expected,guards


def run_worker(worker,transport,output):
    assert hashlib.sha256(worker.read_bytes()).hexdigest()=='8a3f8c831c761906df967092ffe338e8573d3d3635a70b469087755bf08e05fb'
    sys.path.insert(0,str(transport))
    from verify_worker import Worker
    valid=[fixture('binary',op,'int'if op in COMPARE_OPS else ty,[ty,ty],values)for op,ty,values in[
        ('+','int',[MAX-1,1]),('-','int',[MIN+1,1]),('*','int',[-46340,46340]),
        ('/','int',[MIN,2]),('%','int',[-7,3]),('+','unsigned int',[MASK,1]),
        ('-','unsigned int',[0,1]),('*','unsigned int',[MASK,MASK]),
        ('/','unsigned int',[MASK,1]),('/','unsigned int',[MASK,2]),
        ('%','unsigned int',[MASK,1<<31]),('<','int',[-1,0]),
        ('>','int',[MAX,MIN]),('<','unsigned int',[MASK,1<<31]),
        ('>','unsigned int',[MASK,1<<31])]]
    valid.extend(fixture('binary',op,ty,[ty,'int'],values)for op,ty,values in[
        ('<<','int',[1,30]),('>>','int',[MAX,31]),
        ('<<','unsigned int',[MASK,31]),('>>','unsigned int',[MASK,31])])
    invalid=[fixture('binary',op,'int',['int','int'],values)for op,values in[
        ('+',[MAX,1]),('-',[MIN,1]),('*',[MAX,2]),('/',[MIN,-1]),('%',[MIN,-1]),
        ('/',[1,0]),('<<',[1,31]),('<<',[1,32]),('>>',[-1,1])]]
    invalid.extend((fixture('cast','IntegralCast','int',['unsigned int'],[MASK]),
        fixture('cast','FloatingToIntegral','int',['double'],[2147483648.]),
        fixture('cast','FloatingToIntegral','unsigned int',['double'],[-1.])))
    conversions=[fixture('cast',kind,ty,[source],[value])for kind,ty,source,value in[
        ('IntegralToFloating','double','unsigned int',MASK),
        ('IntegralToFloating','double','unsigned int',1<<31),
        ('IntegralCast','unsigned int','int',-1),('IntegralCast','int','unsigned int',MAX),
        ('FloatingToIntegral','int','double',-2147483648.75),
        ('FloatingToIntegral','int','double',2147483647.75),
        ('FloatingToIntegral','unsigned int','double',-.75),
        ('FloatingToIntegral','unsigned int','double',4294967295.75),
        ('Truth','int','unsigned int',MASK),('IntegralToBoolean','bool','int',-1)]]
    conversions.extend(fixture('bitfield_store',None,'unsigned int',['unsigned int'],[MASK],width)for width in(1,31,32))
    mixed=[fixture('binary',op,result,types,values) for op,result,types,values in [
        ('==','_Bool',['unsigned int','int'],[MASK,-1]),
        ('!=','bool',['int','unsigned int'],[MIN,1<<31]),
        ('<','int',['int','unsigned int'],[-1,0]),
        ('>','_Bool',['unsigned int','int'],[0,-1]),
        ('<=','bool',['int','unsigned int'],[MIN,MAX]),
        ('>=','int',['unsigned int','int'],[1<<31,MAX])]]
    sums=[fixture('binary','+','unsigned int',types,values)
          for u,i in [(0,-1),(MASK,1),(1<<31,MIN),(MASK,MAX),(1,-1),(MAX,1)]
          for types,values in [(['unsigned int','int'],[u,i]),(['int','unsigned int'],[i,u])]]
    jobs=[('boolean-aliases',list(boolean_aliases()),'values',0),('mixed-word-addition',sums,'values',0),('mixed-word-comparisons',mixed,'values',0),('valid-word-boundaries',valid,'values',0),('unused-invalid-support',invalid,'unused',0),
        ('demanded-invalid',[invalid[0]],'values',4),('conversion-bitfield-boundaries',conversions,'values',0)]
    rows=[]
    for name,cases_,mode,status in jobs:
        tape,metadata,expected,guards=pack_cases(cases_,mode)
        program_path=output.with_name(output.stem+'-'+name+'.program');program_path.write_bytes(tape)
        metadata_path=program_path.with_suffix('.metadata.json')
        metadata_path.write_text(json.dumps(dict(programPath=str(program_path),programSHA256=hashlib.sha256(tape).hexdigest(),helpers=metadata,expectedF=expected,expectedGuard=guards,mode=mode),indent=2)+'\n')
        child=Worker(worker,tape,arena=1<<20,work=100000,precision=192)
        row=dict(case=name,programPath=str(program_path),programSHA256=hashlib.sha256(tape).hexdigest(),
            programBytes=len(tape),workerPID=child.pid,helpers=metadata,metadataPath=str(metadata_path),expectedStatus=status)
        try:
            row['startup']=child.start();assert row['startup']==0,row
            actual=child.evaluate_vectors([[0.]*len(cases_)for _ in range(4)])
            observed=0 if isinstance(actual,list)else actual
            row.update(status=observed,flags=child.control.flags,work=child.control.work,precision=child.control.usedBits)
            assert observed==status and row['flags']==0,row
            if status==0:
                # The point protocol publishes Q(candidate)-Q(reference).
                assert actual[0]==expected and actual[3]==[0.]*len(cases_),(name,actual,expected,guards)
                assert all(value==0 for index in(1,2,4,5,6,7)for value in actual[index]),(name,actual)
                row['outputs']=actual
        finally:
            row['exitCode']=child.close();row['reaped']=child.exit is not None;rows.append(row)
        assert row['exitCode']==0 and row['reaped'],row
    return rows


def main():
    parser=argparse.ArgumentParser();parser.add_argument('--output',type=Path,required=True);parser.add_argument('--worker',type=Path);parser.add_argument('--transport',type=Path);args=parser.parse_args()
    started=time.monotonic();result=run_oracle()
    if args.worker:
        assert args.transport is not None;result['workerCases']=run_worker(args.worker,args.transport,args.output)
    result.update(elapsedSeconds=time.monotonic()-started,sourceGraphRestores=0,wholeModelExportQualified=False,sourceFiles={str(p):hashlib.sha256(p.read_bytes()).hexdigest()for p in[HERE/'CInteger.py',Path(__file__)]})
    with args.output.open('x')as stream:json.dump(result,stream,indent=2,allow_nan=False);stream.write('\n')
    print(json.dumps({key:result[key]for key in('status','oracleCases','deferredInvalidCases','elapsedSeconds')}))


if __name__=='__main__':main()
