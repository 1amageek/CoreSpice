"""Independent bounded source/control/raw/calculus to decoded SDK mapping check."""
import math
import struct
import json
import re
import sys
from pathlib import Path
from contextlib import contextmanager
from Budget import Refusal
from .FileIndex import FileIndex
from .Tables import plan_phi_tiles, phi_word, phi_address
from .Decode import _close_owned
from SourceAD.Contract import Operand,Primitive,ProjectionRoot
from SourceAD.PrimitiveChecker import check as check_primitive
from SourceAD.SourceRecordCodec import source_digest

NONE=0xffffffff
TYPES={'double':1,'int':2,'unsigned int':2,'unsigned long':2,'bool':3,'_Bool':3,'string':4}
REAL={'+':44,'-':45,'*':46,'/':47,'<':53,'>':54,'>=':55,'<=':56,'==':58,'!=':62}


def _storage_owner(program,storage,budget):
    if storage is None and getattr(program,'storage',None)is None:return
    budget.charge()
    if getattr(program,'storage',None)is not storage or storage is None or getattr(storage,'budget',None)is not budget or getattr(program,'budget',None)is not budget:
        raise Refusal('export-storage-owner','Decoder and checker share one aggregate storage and cumulative work owner')


def _formal_declarations(source,budget):
    """Consume fresh checked declaration authority, then check exact source incidence."""
    from bisect import bisect_left
    def require(condition,detail):
        budget.charge()
        if not condition:raise Refusal('export-formal-declaration-check',detail)
    plan=source['plan'];inventory=source['inventory'];original=source['original'];stage=source['stage'];nodes=source['adapter'].nodes
    if plan.get('version')!=5:
        require('formalDeclarations'not in plan and 'formalDeclarations'not in inventory,'Legacy source cannot invent formal declaration authority')
        return()
    budget.charge(1024)
    declared=inventory.get('formalDeclarations');claimed=plan.get('formalDeclarations')
    require(type(declared)is list and len(declared)==2 and type(claimed)is list and claimed==declared,'Complete fresh checked numeric formal declaration inventory')
    entry=stage['graph']['entry'];blocks=original['blocks'];require(type(entry)is int and 0<=entry<len(blocks),'Original formal entry namespace')
    original_code=blocks[entry]['code'];stage_code=stage['graph']['blocks'][entry]['code'];budget.charge(len(original_code)+len(stage_code))
    require(len(original_code)>=7 and stage_code==original_code,'Original formal entry schedule remains unchanged')
    arguments=source['proof']['inputs']['arguments'];require(type(arguments)is list and len(arguments)==2,'Both original public scalar argument bindings')
    demands=inventory['sourceDemands'];answer=[]
    for ordinal,record in zip((2,3),declared):
        require(type(record)in(tuple,list)and len(record)==4 and all(type(word)is int and 0<=word<NONE for word in record),'Bounded original formal incidence words')
        block,position,node,argument=record;ty='double'if ordinal==2 else'unsigned int'
        require((block,position,argument)==(entry,ordinal,ordinal)and original_code[position]==node and 0<=node<len(original['nodes'])and node<len(nodes),'Original formal block/code/node/argument incidence')
        expected=dict(op='argument',type=ty,args=[ordinal,dict(sourceArgument=ordinal)],site=[entry,0])
        require(original['nodes'][node]==expected,'Original numeric ABI declaration is its exact typed placeholder')
        binding=dict(kind='sdk',input=3,type=1)if ordinal==2 else dict(kind='sum-port-connected',input=7,indices=list(range(11)),type=2)
        matches=0
        for supplied in arguments:
            budget.charge()
            if supplied.get('ordinal')==ordinal:
                require(supplied==dict(node=node,ordinal=ordinal,type=ty,binding=binding),'Original formal has its unchanged authenticated argument binding');matches+=1
        require(matches==1,'One original argument binding per formal')
        budget.charge(len(demands).bit_length()+1);at=bisect_left(demands,node)
        if (at==len(demands)or demands[at]!=node)and nodes[node]==original['nodes'][node]:answer.append((block,position,node))
    return tuple(answer)


def _scheduled_nonvalue_declarations(source,budget):
    """Borrow independent checker facts only after the caller checks its binding."""
    def require(condition,detail):
        budget.charge()
        if not condition:raise Refusal('export-nonvalue-declaration-check',detail)
    rows=source['checked'].get('scheduledNonvalueDeclarations')
    require(type(rows)is tuple,'Immutable checked NONVALUE scheduled incidences')
    original=source['original'];blocks=original['blocks'];graph=source['stage']['graph'];previous=None
    require(len(rows)<=len(original['nodes']),'NONVALUE scheduled incidence count fits its source namespace')
    for record in rows:
        require(type(record)is tuple and len(record)==3 and all(type(word)is int and 0<=word<NONE for word in record),'Exact NONVALUE scheduled incidence words')
        require(previous is None or previous<record,'Strict ordered unique NONVALUE scheduled incidences');previous=record
        block,ordinal,at=record
        require(block<len(blocks)and block<len(graph['blocks'])and ordinal<len(blocks[block]['code'])and ordinal<len(graph['blocks'][block]['code'])and at<len(original['nodes']), 'NONVALUE original schedule namespace')
        require(blocks[block]['code'][ordinal]==graph['blocks'][block]['code'][ordinal]==at,'NONVALUE incidence retains the original scheduled node')
        node=original['nodes'][at]
        require(node['op']=='uninitialized'and node['args']==[],'NONVALUE fact retains the original UNINIT definition')
    return rows


def _omit_scheduled_nonvalue(source,rows,block,ordinal,at,budget):
    """Exclude one declaration reference, never its value or later consumers."""
    from bisect import bisect_left
    budget.charge(len(rows).bit_length()+1)
    position=bisect_left(rows,(block,ordinal,at))
    return position<len(rows)and rows[position]==(block,ordinal,at)and at<len(source['adapter'].nodes)and source['adapter'].nodes[at]==source['original']['nodes'][at]


def _claim_activity(claim,source,budget):
    """None means outside the AD proof, never a mathematical zero."""
    budget.charge();membership=getattr(claim,'projected',None)
    if membership is not None:
        projected=membership(source)
        if type(projected)is not bool:raise Refusal('export-claim-scope','Explicit checked projection membership')
        if not projected:return None
    query=getattr(claim,'activity',None);activity=query(source)if query is not None else claim.nodes[source].activity
    if type(activity)is not int or not 0<=activity<2048:raise Refusal('export-claim-scope','Qualified projected raw11 activity')
    return activity


@contextmanager
def _claim_children(claim,source,node):
    """Close the source cursor on normal exhaustion and a consumer refusal."""
    query=getattr(claim,'qualified_children',None);iterator=iter(query(source)if query is not None else _children(node))
    try:yield iterator
    finally:
        close=getattr(iterator,'close',None)
        if close is not None:close()


@contextmanager
def _claim_phi_arms(claim,source,node):
    query=getattr(claim,'phi_arms',None)
    iterator=iter(query(source)if query is not None else((ordinal,pred,payload)for ordinal,(pred,payload)in enumerate(node['args'])))
    try:yield iterator
    finally:
        close=getattr(iterator,'close',None)
        if close is not None:close()


def _children(node):
    op,a=node['op'],node['args']
    if op in('constant','entry_cell','uninitialized','source_nan'):return
    if op in('move','aggregate_copy','bitfield_store'):yield a[0]
    elif op in('phi','cell_phi'):
        for pred,value in a:yield value
    elif op in('checked_load','checked_store','aggregate_store','store_if'):
        yield a[0];yield a[2]
        if op=='store_if':yield a[3]
    elif op=='binary':yield a[1];yield a[2]
    elif op in('unary','cast'):yield a[1]
    elif op=='builtin':yield from a[1]
    else:raise Refusal('export-check-incomplete','Unsupported original operand semantics '+op)


def _validity_children(node,graph):
    """Original flag dependence; selectors remain primal/control dependencies."""
    op,ty,args=node['op'],node['type'],node['args']
    if op in('constant','entry_cell','uninitialized','source_nan'):return
    if op in('binary','unary')and ty!='double'or op=='bitfield_store':return
    if op=='cast':
        source=graph['nodes'][args[1]]['type']
        if ty!='double'or source!='double':return
    if op=='builtin'and args[0]in('isfinite','__builtin_isfinite','__inline_isfinited'):return
    if op in('checked_load','checked_store','aggregate_store'):yield args[2]
    elif op=='store_if':yield args[2];yield args[3]
    elif op in('phi','cell_phi'):
        for predecessor,value in args:yield value
    else:yield from _children(node)


def structural_bits(node,budget):
    """Validate the exact decimal source before interpreting any target bits."""
    args=node['args']
    if node['op']!='constant'or node['type']!='unsigned long'or len(args)!=1 or type(args[0])is not str or not 1<=len(args[0])<=10:
        raise Refusal('export-integer-check','Expected one bounded unsigned long literal')
    text=args[0];budget.charge(len(text))
    if any(c<'0'or c>'9'for c in text)or str(int(text))!=text or int(text)>0xffffffff:
        raise Refusal('export-integer-check','Noncanonical or wide structural literal')
    value=int(text)
    return value | (0xffffffff00000000 if value & 0x80000000 else 0)


def checked_operand_types(program,node,nodes,children,registers,budget):
    types=tuple(nodes[child]['type']for child in children)
    if types!=('unsigned long','unsigned long'):return types
    if node['op']!='binary'or node['type']!='int'or tuple(node['args'])!=('==',*children):
        return types
    for child,register in zip(children,registers,strict=True):
        bits=structural_bits(nodes[child],budget)
        if program.constant(register)!=(2,bits):
            raise Refusal('export-integer-check','Structural equality must read its exact source literal')
    return ('unsigned int','unsigned int')


def check_integer(program,node,operand_registers,operand_types,destination,begin,end,budget,*,consume=None):
    """Independent closed C32 support/candidate clauses; never imports its producer."""
    kinds={'double':1,'int':2,'unsigned int':2,'bool':3,'_Bool':3};boolean=('bool','_Bool');integer=('int','unsigned int',*boolean)
    mixed_add=False
    def require(condition,detail):
        budget.charge()
        if not condition:raise Refusal('export-integer-check',detail)
    types=tuple(operand_types);registers=tuple(operand_registers);op,ty,args=node['op'],node['type'],node['args']
    require(ty in kinds and all(value in kinds for value in types)and len(types)==len(registers),'Original C scalar source types')
    require(type(begin)is int and type(end)is int and 0<=begin<end<=program.count('instructions')and end-begin<=20,'Bounded original C integer source span')
    require(program.type(destination)==kinds[ty]and destination not in registers,'Caller source destination type and identity')
    for register,source_type in zip(registers,types):require(program.type(register)==kinds[source_type],'Source operand primitive kind')
    # These are acceptance clauses over existing SDK operations, not a compiler IR.
    def constant(value,kind=2):
        bits=struct.unpack('<Q',struct.pack('<d',float(value)))[0]if kind==1 else int(value)&((1<<64)-1)
        return ('constant',kind,bits)
    def term(opcode,kind,*values):return (opcode,kind,*values)
    operands=tuple(('constant',*program.constant(register))if program.constant(register)is not None else('operand',kinds[source_type],register)for register,source_type in zip(registers,types))
    def both(a,b):return term(74,3,a,b,constant(0,3))
    def truth(value,source):return value if source in boolean else term(10 if source=='double'else 9,3,value)
    def word(value,source):return term(8,2,value)if source in boolean else value
    def real(value,source):
        if source=='double':return value
        signed=term(11 if source in boolean else 7,1,value)
        if source!='unsigned int':return signed
        return term(74,1,term(49,3,value,constant(0)),term(44,1,signed,constant(4294967296.,1)),signed)
    def unsigned_word(value):return term(6,2,term(74,1,term(55,3,value,constant(2147483648.,1)),term(45,1,value,constant(4294967296.,1)),value))
    def bounds(value,low,high,strict=False):return both(term(54 if strict else 55,3,value,constant(low,1)),term(53 if strict else 56,3,value,constant(high,1)))
    def result(value):return term(8,2,value)if ty=='int'else value
    comparison={'<':49,'>':50,'>=':51,'<=':52,'==':57,'!=':61};floating={'<':53,'>':54,'>=':55,'<=':56,'==':58,'!=':62}
    guard=constant(1,3);family=None;ceiling=None;candidate=None
    if op=='binary':
        require(len(args)==3 and len(types)==2,'Original binary source arity');operator=args[0];a,b=operands
        if operator in('&&','||'):
            require(ty in('int',*boolean),'Original logical source result');left,right=truth(a,types[0]),truth(b,types[1]);candidate=result(both(left,right)if operator=='&&'else term(74,3,left,constant(1,3),right));family='logical';ceiling=(7,9,3)
        elif operator in comparison:
            mixed=types in (('int','unsigned int'),('unsigned int','int'))
            unsigned=mixed or types==('unsigned int','unsigned int')
            require(ty in('int',*boolean)and(mixed or types[0]==types[1]or all(value in boolean for value in types)),'Original comparison signature')
            if types[0]=='double':candidate=term(floating[operator],3,a,b);family='signed-or-real-comparison';ceiling=(5,6,2)
            elif unsigned and operator not in('==','!='):candidate=term(floating[operator],3,real(a,'unsigned int'),real(b,'unsigned int'));family='unsigned-order';ceiling=(13,18,6)
            else:
                candidate=term(comparison[operator],3,word(a,types[0]),word(b,types[1]));family='boolean-order'if types[0]in boolean else'unsigned-equality'if unsigned else'signed-or-real-comparison';ceiling=(7,8,2)if types[0]in boolean else(5,6,2)
            candidate=result(candidate)
        elif operator in('<<','>>'):
            require(ty in('int','unsigned int')and types[0]==ty and types[1]in('int','unsigned int'),'Original shift signature')
            guard=both(term(51,3,b,constant(0)),term(52,3,b,constant(31)));candidate=term(39 if operator=='<<'else 40,2,a,b)
            family='unsigned-shift';ceiling=(7,10,4)
            if ty=='int':
                positive=term(51,3,a,constant(0));supported=positive
                if operator=='<<':supported=both(both(positive,term(57,3,term(40,2,candidate,b),a)),term(51,3,candidate,constant(0)))
                guard=both(guard,supported);family='checked-signed-left-shift'if operator=='<<'else'checked-nonnegative-right-shift';ceiling=(14,22,9)if operator=='<<'else(9,14,6)
        else:
            mixed_add=operator=='+'and ty=='unsigned int'and types in (
                ('unsigned int','int'),('int','unsigned int'))
            require(operator in('+','-','*','/','%','&','|','^')and ty in('int','unsigned int')
                    and(types==(ty,ty)or mixed_add),'Original arithmetic/word source signature')
            if operator in('/','%')and ty=='unsigned int':
                left,right=real(a,ty),real(b,ty);quotient=term(20,1,term(47,1,left,right));candidate=unsigned_word(quotient if operator=='/'else term(45,1,left,term(46,1,quotient,right)))
                guard=term(61,3,b,constant(0));family='unsigned-division'if operator=='/'else'unsigned-remainder';ceiling=(18,25,8)if operator=='/'else(20,27,8)
            elif operator in('/','%'):
                guard=both(term(61,3,b,constant(0)),term(2,3,both(term(57,3,a,constant(-(1<<31))),term(57,3,b,constant(-1)))))
                candidate=term(37 if operator=='/'else 38,2,a,b);family='signed-division';ceiling=(10,15,6)
            else:
                candidate=term({'+':34,'-':35,'*':36,'&':42,'|':43,'^':41}[operator],2,a,b);family='modular-word';ceiling=(4,5,2)
                if ty=='int'and operator in('+','-','*'):guard=bounds(term({'+':44,'-':45,'*':46}[operator],1,real(a,ty),real(b,ty)),-2147483648.,2147483647.);family='signed-arithmetic';ceiling=(10,13,4)
    elif op=='unary':
        require(len(args)==2 and len(types)==1,'Original unary source arity');operator=args[0];a=operands[0]
        if operator=='!':require(ty in('int',*boolean),'Original truth result');candidate=result(term(2,3,truth(a,types[0])));family='logical-not';ceiling=(6,7,2)
        else:
            require(operator in('+','-','~')and ty in('int','unsigned int')and(types[0]==ty or operator=='~'and ty=='int'and types[0]in boolean),'Original word unary signature')
            if operator=='+':candidate=a;family='unary-plus';ceiling=(3,4,2)
            elif operator=='~':candidate=term(1,2,word(a,types[0]));family='boolean-bit-not'if types[0]in boolean else'word-unary';ceiling=(5,6,2)if types[0]in boolean else(4,5,2)
            else:
                candidate=term(4,2,a);family='word-unary';ceiling=(4,5,2)
                if ty=='int':guard=term(61,3,a,constant(-(1<<31)));family='signed-negation';ceiling=(5,6,2)
    elif op=='bitfield_store':
        require(len(args)==2 and len(types)==1 and ty=='unsigned int'and types[0]in integer and type(args[1])is int and 1<=args[1]<=32,'Original unsigned bitfield width/type')
        mask=(1<<args[1])-1;candidate=term(42,2,word(operands[0],types[0]),constant(mask if mask<2**31 else mask-2**32));family='unsigned-bitfield';ceiling=(5,7,3)
    else:
        require(op=='cast'and len(args)==2 and len(types)==1,'Original cast source arity');kind=args[0];source=types[0];a=operands[0]
        boolean_alias=kind=='NoOp'and (source,ty)in(('_Bool','bool'),('bool','_Bool'))
        admitted=(boolean_alias or kind in('Assignment','NoOp')and source==ty or kind=='LValueToRValue'and source==ty=='double'or kind=='IntegralCast'and source in integer and ty in('int','unsigned int')or kind=='IntegralToFloating'and source in integer and ty=='double'or kind=='FloatingToIntegral'and source=='double'and ty in('int','unsigned int')or kind=='IntegralToBoolean'and source in('int','unsigned int')and ty in boolean or kind=='FloatingToBoolean'and source=='double'and ty in boolean or kind=='Truth'and ty=='int')
        require(admitted,'Exact original C cast whitelist')
        if kind=='Truth':candidate=result(truth(a,source));family='truth-cast';ceiling=(5,6,2)
        elif source==ty or boolean_alias:candidate=a;family='word-cast';ceiling=(3,4,2)
        elif ty in boolean:candidate=truth(a,source);family='boolean-word-cast';ceiling=(4,5,2)
        elif source in boolean and ty in('int','unsigned int'):candidate=word(a,source);family='boolean-word-cast';ceiling=(4,5,2)
        elif ty=='double':candidate=real(a,source);family='unsigned-real-cast'if source=='unsigned int'else'word-real-cast';ceiling=(6,9,4)if source=='unsigned int'else(3,4,2)
        elif source=='double':
            if ty=='int':guard=bounds(a,-2147483649.,2147483648.,True);candidate=term(6,2,a);family='real-signed-cast';ceiling=(7,10,4)
            else:
                candidate=unsigned_word(term(74,1,term(53,3,a,constant(0.,1)),term(21,1,a),term(20,1,a)));guard=bounds(a,-1.,4294967296.,True);family='real-unsigned-cast';ceiling=(14,20,7)
        else:
            candidate=a;family='word-cast';ceiling=(3,4,2)
            if source=='unsigned int'and ty=='int':guard=term(51,3,a,constant(0));family='unsigned-signed-cast';ceiling=(4,5,2)
    poison=term(16,1,constant(-1.,1))
    if kinds[ty]!=1:poison=term(10 if kinds[ty]==3 else 6,kinds[ty],poison)
    expected=term(74,kinds[ty],guard,candidate,poison);memo={};visited=set();extra=set();literals=set()
    def read(register,ceiling_ordinal,depth=0):
        require(depth<=32,'Bounded C integer target DAG')
        literal=program.constant(register)
        if literal is not None:
            if register not in registers:literals.add(register)
            return ('constant',*literal)
        if register in registers:return ('operand',program.type(register),register)
        require(program.type(register)!=0 and program.definitions[register]>=0,'C helper register has a real definition')
        ordinal=program.definitions[register];require(begin<=ordinal<ceiling_ordinal and ordinal<end,'C helper is acyclic and inside its source span')
        if register in memo:return memo[register]
        row=program.row('instructions',ordinal);opcode,dst,a,b,aux,reserved=row
        if mixed_add and opcode==34:
            # Signed MIN and unsigned 2^31 have identical bits but distinct source edges.
            require((a,b)==registers,'Mixed addition must retain ordered source registers')
        require(opcode!=73 and dst==register and reserved==0,'Support domain does not emit physical MODEL_STATUS')
        require(opcode==74 or aux==NONE,'C helper unused operand encoding')
        values=[read(a,ordinal,depth+1)]
        if b!=NONE:values.append(read(b,ordinal,depth+1))
        if opcode==74:values.append(read(aux,ordinal,depth+1))
        value=(opcode,program.type(register),*values);memo[register]=value;visited.add(ordinal)
        if register!=destination:extra.add(register)
        return value
    found=read(destination,end)
    require(found==expected,'Original C support domain, candidate, signedness and deferred poison')
    require(program.definitions[destination]==end-1 and program.row('instructions',end-1)[0]==74,'Source destination is the final checked SELECT')
    require(visited==set(range(begin,end)),'Every C helper instruction is explained by the source operation')
    block=program.instruction_blocks[begin]
    for ordinal in range(begin,end):
        require(program.instruction_blocks[ordinal]==block,'C helper does not insert source control/status')
        if consume is not None:consume(ordinal)
    instruction_count=end-begin;register_count=len(extra|literals);constant_count=len(literals)
    require(instruction_count<=ceiling[0]and register_count<=ceiling[1]and constant_count<=ceiling[2],'Declared C template I/R/C ceiling')
    return dict(status='passed-independent-C32-template',family=family,definedGuard=program.row('instructions',end-1)[2],instructions=instruction_count,reachableExtraRegisters=register_count,reachableConstants=constant_count,ceiling=ceiling,
        countScope='source span and reachable extra registers/constants; complete blob geometry admitted separately',sourceDomainQualified=False,payloadValidityClassified=False,physicalStatusEmitted=False)


def check_forward(program,node,operand_registers,operand_types,operand_validity,primal,destination,begin,end,budget,*,integer_exponent_bits=None,consume=None):
    """Check source-real domain clauses over actual typed flags, never producer decisions."""
    kinds={'double':1,'int':2,'unsigned int':2,'bool':3,'_Bool':3};boolean=('bool','_Bool')
    def require(condition,detail):
        budget.charge()
        if not condition:raise Refusal('export-forward-check',detail)
    op,ty,args=node['op'],node['type'],node['args'];registers=tuple(operand_registers);types=tuple(operand_types);flags=tuple(operand_validity)
    require(ty in kinds and all(value in kinds for value in types)and len(registers)==len(types)==len(flags),'Original forward scalar signature')
    require(type(begin)is int and type(end)is int and 0<=begin<end<=program.count('instructions')and end-begin<=12,'Bounded forward flag source span')
    require(program.type(destination)==3 and destination not in(*registers,*flags,primal),'Independent caller-owned BOOL flag destination')
    leaves=set();flag_leaves=set()
    def leaf(register,kind):
        require(type(register)is int and register!=NONE and program.type(register)==kind,'Actually consumed forward register has original primitive type')
        leaves.add(register);literal=program.constant(register)
        return ('constant',*literal)if literal is not None else('input',kind,register)
    def value(index):return leaf(registers[index],kinds[types[index]])
    def flag(index):
        flag_leaves.add(flags[index]);return leaf(flags[index],3)
    def constant(value,kind=3):
        bits=struct.unpack('<Q',struct.pack('<d',float(value)))[0]if kind==1 else int(value)&((1<<64)-1)
        return ('constant',kind,bits)
    def term(opcode,kind,*values):return (opcode,kind,*values)
    def strict_flags():return term(9,3,term(42,2,term(8,2,flag(0)),term(8,2,flag(1))))
    def self_value():
        item=leaf(primal,kinds[ty]);return term({1:58,2:57,3:60}[kinds[ty]],3,item,item)
    exponent=None
    if integer_exponent_bits is not None:
        require(op=='builtin'and len(args)==3 and args[0]=='pow'and type(integer_exponent_bits)is str and len(integer_exponent_bits)==16 and all(char in '0123456789abcdef'for char in integer_exponent_bits),'Exact original pow literal evidence')
        exponent=struct.unpack('>d',bytes.fromhex(integer_exponent_bits))[0]
        require(math.isfinite(exponent)and exponent.is_integer(),'Finite exact integer source exponent')
    family=None;ceiling=None;expected=None
    if op=='uninitialized':
        require(len(registers)==0,'UNINIT metadata is not a numeric operand');expected=term({1:10,2:9,3:12}[kinds[ty]],3,leaf(primal,kinds[ty]));family='uninitialized';ceiling=(1,1,0)
    elif op in('move','aggregate_copy'):
        require(len(args)==len(registers)==1 and types==(ty,),'Original forward payload copy');expected=term(12,3,flag(0));family='transfer';ceiling=(1,1,0)
    elif op in('checked_load','checked_store','aggregate_store'):
        require(len(args)==3 and args[1]==1 and len(registers)==2 and types[0]in boolean and types[1]==ty and flags[0]==NONE,'Original ordered transfer and payload flag')
        expected=term(12,3,flag(1));family='transfer';ceiling=(1,1,0)
    elif op=='store_if':
        require(len(args)==4 and args[1]==1 and len(registers)==3 and types[0]in boolean and types[1:]==(ty,ty)and flags[0]==NONE,'Original selector and payload flag choices')
        expected=term(74,3,value(0),flag(1),flag(2));family='store-if';ceiling=(1,1,0)
    elif op=='builtin'and len(args)==3 and args[0]in('isfinite','__inline_isfinited','__builtin_isfinite'):
        require(ty=='int'and len(registers)==1 and types==('double',)and tuple(args[2])==types,'Original finite-classification source signature')
        expected=self_value();family='isfinite-self';ceiling=(1,1,0)
    elif op in('binary','unary','bitfield_store')and ty!='double'or op=='cast'and(len(types)==1 and(ty!='double'or types[0]!='double')):
        require(len(registers)==(2 if op=='binary'else 1),'Original word result source arity')
        expected=self_value();family='word-self';ceiling=(1,1,0)
    elif op=='cast':
        require(len(args)==2 and args[0]in('NoOp','Assignment','LValueToRValue')and ty=='double'and types==('double',),'Original same-REAL transport')
        expected=term(12,3,flag(0));family='transfer';ceiling=(1,1,0)
    elif op=='unary':
        require(len(args)==2 and args[0]in('+','-')and ty=='double'and types==('double',),'Original REAL unary sign')
        expected=term(12,3,flag(0));family='real-unary';ceiling=(1,1,0)
    elif op=='binary':
        require(len(args)==3 and args[0]in('+','-','*','/')and ty=='double'and types==('double','double'),'Original source-real arithmetic')
        valid=strict_flags()
        if args[0]=='/':expected=term(74,3,valid,term(62,3,value(1),constant(0.,1)),constant(0));family='division';ceiling=(6,6,2)
        else:expected=valid;family='real-binary';ceiling=(4,4,0)
    elif op=='builtin':
        require(len(args)==3 and ty=='double'and tuple(args[2])==types and all(value=='double'for value in types),'Original source-real builtin signature')
        name=args[0]
        if name in('exp','atan','fabs'):
            require(len(registers)==1,'Original elementary arity');expected=term(12,3,flag(0));family='real-unary';ceiling=(1,1,0)
        elif name in('sqrt','log'):
            require(len(registers)==1,'Original domain builtin arity');domain=term(55 if name=='sqrt'else 54,3,value(0),constant(0.,1))
            expected=term(74,3,flag(0),domain,constant(0));family='sqrt-log';ceiling=(2,2,2)
        else:
            require(name=='pow'and len(registers)==2,'Original power signature')
            if exponent is not None:
                expected=term(12,3,flag(0))if exponent>=0 else term(74,3,flag(0),term(10,3,value(0)),constant(0));family='fixed-integer-pow';ceiling=(2,2,1)
            else:
                # Real x**y exists for x>0; x=0,y>=0; or x<0 with y integer.
                # The finite operand flags exclude NaN/infinity before this domain.
                zero=constant(0.,1);x,y=value(0),value(1)
                nonpositive=term(74,3,term(58,3,x,zero),term(55,3,y,zero),term(58,3,term(20,1,y),y))
                domain=term(74,3,term(54,3,x,zero),constant(1),nonpositive)
                expected=term(74,3,strict_flags(),domain,constant(0));family='pow';ceiling=(12,12,3)
    else:raise Refusal('export-forward-check','Caller-owned leaf/phi or unprovided source validity operation')
    memo={};visited=set();literals=set();value_registers=set()
    def read(register,ordinal_limit,depth=0):
        require(depth<=24,'Bounded forward target DAG')
        literal=program.constant(register)
        if literal is not None:
            if register not in leaves:literals.add(register)
            return ('constant',*literal)
        if register in leaves:return ('input',program.type(register),register)
        require(program.type(register)!=0 and program.definitions[register]>=0,'Forward helper has an actual typed definition')
        ordinal=program.definitions[register];require(begin<=ordinal<ordinal_limit and ordinal<end,'Forward helper is acyclic and source-local')
        if register in memo:return memo[register]
        opcode,dst,a,b,aux,reserved=program.row('instructions',ordinal)
        require(opcode!=73 and dst==register and not reserved and(opcode==74 or aux==NONE),'Validity does not create physical status or hidden operands')
        values=[read(a,ordinal,depth+1)]
        if b!=NONE:values.append(read(b,ordinal,depth+1))
        if opcode==74:values.append(read(aux,ordinal,depth+1))
        found=(opcode,program.type(register),*values);memo[register]=found;visited.add(ordinal);value_registers.add(register);return found
    require(read(destination,end)==expected,'Original source-real finite/domain flags, strict poison and selected payload')
    require(program.definitions[destination]==end-1 and visited==set(range(begin,end)),'Complete forward flag span and final destination')
    block=program.instruction_blocks[begin]
    for ordinal in range(begin,end):
        require(program.instruction_blocks[ordinal]==block,'Forward helper retains its source path')
        if consume is not None:consume(ordinal)
    require(end-begin<=ceiling[0]and len(value_registers)<=ceiling[1]and len(literals)<=ceiling[2],'Forward I/R/C admission with constants separate from value registers')
    return dict(status='passed-independent-source-real-forward-template',family=family,instructions=end-begin,valueRegistersIncludingDestination=len(value_registers),extraConstants=len(literals),ceiling=ceiling,
        mathematicalDomain='source-real;no-binary64-step-overflow',poisonIsNotFalse=True,derivativeRegularityQualified=False,sourceLeafPremisesQualified=False)






def _snapshot_binding(authority,graph,source,boundary,budget):
    """Reconstruct the private capture path from the checked stage."""
    from SourceOwners import Address
    def need(ok):
        if not ok:raise Refusal('export-snapshot-check','Invalid aggregate capture, copy or store')
    budget.charge(80)
    try:
        adapter=authority['adapter'];nodes=graph['nodes']
        before=authority['stage']['graph'];original=authority['original']
        need(nodes is adapter.nodes)
        node=nodes[source];op=node['op'];origin=node.get('origin',{})
        owner=source if source<boundary else origin.get('sourceAggregateSnapshot',origin.get('orderedSource'))
        need(type(owner)is int and 0<=owner<boundary)
        statement=before['nodes'][owner];kind=statement['op'];site=statement['site']
        need(statement==original['nodes'][owner] and len(site)==2 and all(type(i)is int and i>=0 for i in site))
        block=site[0];schedule=before['blocks'][block]['code']
        budget.charge(3*len(schedule)+1)
        need(schedule==original['blocks'][block]['code']==graph['blocks'][block]['code']
            and schedule.count(owner)==1)
        if kind=='aggregate_initializer':
            import re
            need(source==owner and node==statement and len(node['args'])==1)
            supplied,=node['args']
            budget.charge(16+len(node['type'])+8*len(supplied))
            match=re.fullmatch(r'(int|unsigned int|_Bool|bool|double)\s*\[([0-9]+)\]',node['type'])
            need(match and int(match[2])>0 and type(supplied)is list and len(supplied)<=int(match[2]))
            for operand in supplied:
                need(type(operand)is int and 0<=operand<boundary and before['nodes'][operand]==original['nodes'][operand]
                    and before['nodes'][operand]['type']==match[1] and nodes[operand]['type']==match[1])
            return ('initializer',owner,NONE,NONE)
        if kind=='aggregate_copy':
            need(source==owner and node==statement and len(node['args'])==1)
            return ('copy',owner,node['args'][0],NONE)
        need(kind in ('aggregate_snapshot','aggregate_store'))
        capture=kind=='aggregate_snapshot'
        if capture:
            cell,block_id,point,ptr=statement['args']
            need([block_id,point]==list(site) and statement['type'] not in TYPES
                and statement['type'] not in ('void','source_effect'))
        else:
            ptr,cell,payload=statement['args']
            need(statement['type']=='void' and type(payload)is int and 0<=payload<boundary)
        need(type(cell)is Address and type(ptr)is int and 0<=ptr<boundary and nodes[ptr]['type']=='int'
            and '*' in original['nodes'][ptr]['type'])
        budget.charge(len(cell.path)+1)
        tag=adapter.tags[cell]
        need(type(tag)is int and 0<=tag<2**31 and type(adapter.domains[ptr])is frozenset and cell in adapter.domains[ptr])
        record=adapter.rewrites[owner];guards=record['guards']
        state=adapter.pointer_states.get(ptr)
        need(len(guards)==int(state is not None)+int(not capture))
        if state is not None:need(guards[0]['predicate']==state and nodes[state]['type']=='_Bool')
        if capture:
            wrapper=nodes[owner];head=record['value']
            need(record['kind']=='aggregate-snapshot' and wrapper['site']==site and wrapper['type']==statement['type']
                and wrapper['origin']==dict(orderedSource=owner,kind='aggregate-snapshot')
                and _literal_store_if_arm(wrapper,graph,budget)==2 and wrapper['targetOpcodes']==[74]
                and wrapper['args'][2:]==[head,head] and boundary<=head<wrapper['args'][0])
            selector=nodes[wrapper['args'][0]]
            need(selector['origin']==wrapper['origin'] and selector['type']=='_Bool')
            selected=('capture',owner,head,NONE) if source==owner else None
        else:
            root=payload
            for _ in range(boundary):
                budget.charge(12)
                need(type(root)is int and 0<=root<boundary)
                raw=original['nodes'][root]
                need(raw==before['nodes'][root] and raw['type']==before['nodes'][payload]['type'])
                if raw['op']!='aggregate_copy':break
                need(nodes[root]==raw and len(raw['args'])==1)
                root=raw['args'][0]
            else:need(False)
            need(raw['op'] in ('aggregate_initializer','aggregate_snapshot'))
            initializer=raw['op']=='aggregate_initializer'
            store_kind='initializer-store' if initializer else 'snapshot-store'
            expected_origin=dict(sourceInitializerStore=owner) if initializer else dict(sourceAggregateSnapshotStore=owner)
            need(record['kind']==store_kind and record['value']==payload and (not initializer or state is None))
            comparison=guards[-1]['predicate'];check=nodes[comparison]
            symbol,base,constant=check['args'];literal=nodes[constant]
            need(check['op']=='binary' and check['type']=='_Bool' and symbol=='==' and base==ptr
                and boundary<=constant<comparison and check['targetOpcodes']==[57]
                and check['origin']==literal['origin']==expected_origin
                and literal['op']=='constant' and literal['type']=='int' and literal['args']==[str(tag)])
            head=owner;selected=None
        for guard in guards:
            budget.charge(16)
            need(head==owner or boundary<=head<len(nodes))
            item=nodes[head];predicate,truth,child=item['args']
            need(guard==dict(predicate=predicate,sourceSite=site,beforeDemand=True,failureOpcode=73)
                and guard['beforeDemand']is True and type(truth)is int and truth==1
                and item['op']=='checked_load' and item['type']==statement['type'] and item['targetOpcodes']==[])
            if head==owner:
                need(item['site']==site and item['origin']==dict(orderedSource=owner,kind=store_kind))
            else:
                need(item['site']is None and item['origin']==dict(orderedSource=owner,sourceSite=site,failureOpcode=73))
            if head==source:selected=('guard',owner,child,NONE)
            head=child
        if capture:
            need(boundary<=head<len(nodes))
            tail=nodes[head]
            need(tail['op']=='effect_pointer' and tail['site']is None and tail['type']==statement['type']
                and tail['origin']==dict(sourceAggregateSnapshot=owner) and tail['targetOpcodes']==[]
                and tail['args']==[[[ptr,tag]],(cell,block,site[1])])
            if source==head:selected=('address',owner,ptr,tag)
        else:need(head==payload)
        need(selected is not None)
        return selected
    except (KeyError,IndexError,TypeError,AttributeError,ValueError) as error:
        raise Refusal('export-snapshot-check','Malformed aggregate transport') from error


def _snapshot_address_check(program,value,pointer,tag,begin,number,budget,mark):
    """Prove that the address comparison either continues or forces a failed read."""
    def need(ok):
        if not ok:raise Refusal('export-snapshot-check','Invalid address test or failure region')
    budget.charge(40)
    fail,test,success,failure,join=value[18:23]
    need(test==begin and fail==begin+1 and value[16]==value[17]==begin+3 and join==NONE)
    need(value[11]==success and success!=failure)
    prefix=program.instruction_blocks[test]
    block=program.row('blocks',prefix);compare=program.row('instructions',test)
    need(prefix not in (success,failure) and block[0]==number and block[1]+block[2]==test+1
        and block[5:9]==(2,compare[1],success,failure))
    need(compare==(57,compare[1],pointer,compare[3],NONE,0) and program.type(compare[1])==3
        and program.type(pointer)==2 and program.constant(compare[3])==(2,tag))
    good=program.row('blocks',success);bad=program.row('blocks',failure)
    need(good[0]==bad[0]==number and good[1]==begin+3 and bad[1:3]==(fail,2)
        and bad[4]==0 and bad[5]==2 and bad[7:9]==(failure,failure))
    poison=program.row('instructions',fail);read=program.row('instructions',fail+1)
    need(program.instruction_blocks[fail]==program.instruction_blocks[fail+1]==failure
        and poison==(16,poison[1],poison[2],NONE,NONE,0) and program.type(poison[1])==1
        and program.constant(poison[2])==(1,0xbff0000000000000)
        and read==(10,bad[6],poison[1],NONE,NONE,0) and program.type(read[1])==3)
    mark(test);mark(fail);mark(fail+1)



def _bitfield_schedule(authority,graph,actual,row,count,boundary,stage,function,context,budget):
    """Recover the write from its checked source and the sealed payload path."""
    budget.charge(64)
    try:
        value,owner,root_id=actual[1],actual[4],actual[7]
        if (not (value<boundary and owner<boundary and root_id<actual[8]<count)
            or actual[3:7]!=(4,owner,2,NONE)):return None
        adapter=authority['adapter'];nodes=graph['nodes']
        original=authority['original'];before=authority['stage']['graph']
        field=before['nodes'][value];store=before['nodes'][owner]
        if (nodes is not adapter.nodes or field['op']!='bitfield_store'
            or store['op']!='checked_store' or store['type']!=field['type']
            or field!=nodes[value] or store['site']!=field['site']
            or field!=original['nodes'][value] or store!=original['nodes'][owner]):return None
        address,cell,payload=store['args']
        if payload!=value or not 0<=address<boundary:return None
        site=field['site'];block=site[0];root=row(root_id)
        if (root[:5]!=(stage,owner,function,0,block) or root[6:9]!=(NONE,context,context)
            or root[12]==NONE or root[23]!=1):return None
        code=before['blocks'][block]['code']
        budget.charge(3*len(code)+len(cell.path)+1)
        if (code.count(owner)!=1 or code[root[5]]!=owner or code!=original['blocks'][block]['code']
            or code!=graph['blocks'][block]['code']):return None
        wrapper=nodes[owner];rewrite=adapter.rewrites[owner]
        top=rewrite['value'];choice=wrapper['args'][0]
        if (rewrite['kind']!='finite' or not boundary<=top<choice<len(nodes)
            or _literal_store_if_arm(wrapper,graph,budget)!=2 or wrapper['args'][2:]!=[top,top]
            or wrapper['type']!=field['type'] or wrapper['site']!=site or wrapper['targetOpcodes']!=[74]
            or wrapper['origin']!=dict(orderedSource=owner,kind='finite')
            or nodes[choice]['origin']!=wrapper['origin'] or nodes[choice]['site']is not None
            or nodes[choice]['type']!='_Bool'):return None
        # Derive the address comparison from the source cell, independently of
        # the register chosen by the emitter or the predicate named by the load.
        guards=rewrite['guards'];state=adapter.pointer_states.get(address)
        if len(guards)!=(1 if state is None else 2):return None
        if state is not None and guards[0]['predicate']!=state:return None
        comparison=guards[-1]['predicate']
        if not boundary<=comparison<top:return None
        test=nodes[comparison];literal=test['args'][2];tag=adapter.tags[cell]
        if (type(tag)is not int or not 0<=tag<2**31 or not boundary<=literal<comparison
            or test['op']!='binary' or test['args']!=['==',address,literal]
            or test['type']!='_Bool' or test['targetOpcodes']!=[57]
            or nodes[literal]['op']!='constant' or nodes[literal]['type']!='int'
            or nodes[literal]['args']!=[str(tag)]):return None
        # Follow the source down to its payload, matching the recorded path in
        # order. A two-check store tests initialization before testing the tag.
        edge=actual[8];outer=row(edge)[8] if state is not None else edge
        if not root_id<=outer<edge+1 or (state is not None and outer==edge):return None
        parent=root;idx=root_id;source=top
        for i,guard in enumerate(guards):
            budget.charge(32)
            current=outer if i==0 else edge
            if not idx<current<count or not boundary<=source<choice:return None
            fact=row(current);load=nodes[source]
            if (fact[:3]!=(stage,source,function) or fact[3:8]!=actual[3:8] or fact[8]!=idx
                or fact[23]!=1 or fact[20]in(NONE,fact[21]) or fact[21]==NONE
                or fact[11]!=parent[11] or not parent[15]<=fact[15]<=fact[18]<fact[17]<parent[17]
                or (i and (parent[20]!=fact[10] or parent[18]>=fact[15]))):return None
            if (load['op']!='checked_load' or load['type']!=field['type']
                or load['args'][:2]!=[guard['predicate'],1] or load['site']is not None
                or load['origin']!=dict(orderedSource=owner,sourceSite=site,failureOpcode=73)
                or guard['sourceSite']!=site or guard['beforeDemand']is not True or guard['failureOpcode']!=73):return None
            source=load['args'][2];parent=fact;idx=current
        if (source!=value or actual[:3]!=(stage,value,function) or actual[23]!=1
            or actual[10]!=parent[20] or actual[11]!=parent[11]
            or not parent[18]<actual[15]<=actual[17]<parent[17]):return None
        return root
    except (KeyError,IndexError,TypeError,ValueError,AttributeError) as error:
        raise Refusal('export-bitfield-check','Invalid checked scalar write binding') from error



def _literal_store_if_arm(node,graph,budget):
    """Recognize only the original BOOL source literal equality, never point facts."""
    budget.charge()
    if node['op']!='store_if'or len(node['args'])!=4 or type(node['args'][1])is not int or node['args'][1]!=1:return None
    source=node['args'][0]
    if type(source)is not int or not 0<=source<len(graph['nodes']):raise Refusal('export-lazy-occurrence-check','Original selector source namespace')
    selector=graph['nodes'][source]
    if selector['op']=='constant'and selector['type']in('bool','_Bool')and type(selector['args'])in(list,tuple)and len(selector['args'])==1:
        if selector['args'][0]=='1':return 2
        if selector['args'][0]=='0':return 3
    return None


def _occurrence_flag_closure(graph,seeds,flags,queue,budget,*,literal_select=False):
    """Visit each source flag once through caller-owned fixed-width scratch."""
    nodes=graph['nodes'];n=len(nodes);head=tail=edges=0
    def enqueue(source):
        nonlocal tail
        budget.charge()
        if type(source)is not int or not 0<=source<n:raise Refusal('export-pure-occurrence-check','Original forward dependency namespace')
        if not flags[source]:
            if tail>=len(queue):raise Refusal('export-pure-occurrence-capacity','Independent forward FIFO capacity')
            flags[source]=1;queue[tail]=source;tail+=1
    try:
        if len(flags)!=n or len(queue)!=n:raise Refusal('export-pure-occurrence-capacity','Exact source-sized forward scratch')
        for source in seeds:enqueue(source)
        while head<tail:
            source=queue[head];head+=1;budget.charge()
            arm=_literal_store_if_arm(nodes[source],graph,budget)if literal_select else None
            children=(nodes[source]['args'][arm],)if arm is not None else _validity_children(nodes[source],graph)
            for child in children:
                edges+=1;enqueue(child)
        return tail,edges
    finally:
        graph=nodes=seeds=flags=queue=enqueue=None



def _lazy_occurrence_phi(program,destination,block,left,right,budget,*,zero_missing=False):
    """Check two original lazy exits without materializing candidate phi edges."""
    budget.charge()
    if left[0]!=destination or right[0]!=destination or left[1]==right[1]or program.phi_blocks[destination]!=block:
        raise Refusal('export-lazy-occurrence-check','Same original arm exits own one simultaneous join destination')
    wanted={left[1]:left,right[1]:right};count=0
    for edge in program.phi(destination):
        budget.charge();count+=1
        if count>2 or edge[1]not in wanted:raise Refusal('export-lazy-occurrence-check','No swapped/invented lazy phi predecessor')
        expected=wanted.pop(edge[1])
        valid=edge==expected
        if zero_missing and expected[2]==NONE:
            valid=edge[0]==destination and edge[3]==0 and program.type(destination)==1 and program.constant(edge[2])==(1,0)
        if not valid:raise Refusal('export-lazy-occurrence-check','Original arm payload/flag/raw column transfer')
    if wanted or count!=2:raise Refusal('export-lazy-occurrence-check','Both original lazy arms transfer simultaneously')
    return count


def _original_phi_transfer(program,destination,block,source_arms,ordinal_lookup,chosen,budget,*,admitted_count=None):
    """Check projected arity while resolving values by their full source ordinals."""
    budget.charge()
    if program.phi_blocks[destination]!=block:raise Refusal('export-phi-occurrence-check','Original source head owns simultaneous destination')
    expected_count=len(source_arms) if admitted_count is None else admitted_count
    if type(expected_count)is not int or not 0<expected_count<=len(source_arms):
        raise Refusal('export-phi-occurrence-check','Positive admitted arity within the original declaration')
    found=0
    for edge in program.phi(destination):
        budget.charge();found+=1
        if found>expected_count:raise Refusal('export-phi-occurrence-check','No additional target phi incoming edge')
        ordinal=ordinal_lookup(edge[1])-1
        if not 0<=ordinal<len(source_arms):raise Refusal('export-phi-occurrence-check','Every target phi predecessor has an original full-args ordinal')
        expected=chosen(ordinal)
        valid=edge[2]==expected if expected!=NONE else program.type(destination)==1 and program.constant(edge[2])==(1,0)
        if edge[0]!=destination or edge[3]!=0 or not valid:raise Refusal('export-phi-occurrence-check','Same original predecessor selects the exact payload/BOOL/raw tangent')
    if found!=expected_count:raise Refusal('export-phi-occurrence-check','Every admitted original predecessor is retained')
    return found


def check_pure_occurrences(program,graph,claim,inputs,occurrences,budget,*,number,source_stage,boundary,maximum_rows,managed_bytes,occupied_bytes,storage=None):
    """Check the frozen pure profile through the shared bounded local engine."""
    return _check_local_occurrences(program,graph,claim,inputs,occurrences,budget,number=number,source_stage=source_stage,boundary=boundary,maximum_rows=maximum_rows,managed_bytes=managed_bytes,occupied_bytes=occupied_bytes,allow_guard=False,storage=storage)


def check_guarded_occurrences(program,graph,claim,inputs,occurrences,budget,*,number,source_stage,boundary,maximum_rows,managed_bytes,occupied_bytes,storage=None):
    """Check the original scalar-init split component, without full source authority."""
    return _check_local_occurrences(program,graph,claim,inputs,occurrences,budget,number=number,source_stage=source_stage,boundary=boundary,maximum_rows=maximum_rows,managed_bytes=managed_bytes,occupied_bytes=occupied_bytes,allow_guard=True,storage=storage)



def check_lazy_occurrences(program,graph,claim,inputs,occurrences,budget,*,number,source_stage,boundary,maximum_rows,managed_bytes,occupied_bytes,storage=None):
    """Check literal/dynamic original BOOL arm demands and simultaneous local joins."""
    return _check_local_occurrences(program,graph,claim,inputs,occurrences,budget,number=number,source_stage=source_stage,boundary=boundary,maximum_rows=maximum_rows,managed_bytes=managed_bytes,occupied_bytes=occupied_bytes,allow_guard=True,allow_lazy=True,storage=storage)



def check_phi_occurrences(program,graph,claim,inputs,occurrences,control,budget,*,number,source_stage,boundary,maximum_rows,maximum_control_pairs,managed_bytes,occupied_bytes,storage=None):
    """Check original head/edge transfers; complete source authority stays separate."""
    return _check_local_occurrences(program,graph,claim,inputs,occurrences,budget,number=number,source_stage=source_stage,boundary=boundary,maximum_rows=maximum_rows,managed_bytes=managed_bytes,occupied_bytes=occupied_bytes,allow_guard=True,allow_lazy=True,control=control,maximum_control_pairs=maximum_control_pairs,storage=storage)


def _check_size_roles(authority,graph,boundary,budget,need):
    """Recover K19 source roles from checked singleton bindings and target edges."""
    nodes=graph['nodes']
    roles=bytearray(len(nodes))
    adapter=authority['adapter']
    before=authority['stage']['graph']['nodes']
    original=authority['original']['nodes']
    try:
        for owner in adapter.rewrites:
            budget.charge()
            plan=adapter.rewrites[owner]
            if plan['kind']!='finite' or nodes[owner]['type']!='unsigned long':continue
            src=original[owner]
            need(0<=owner<boundary and adapter.nodes is nodes and src==before[owner]
                and src['type']=='unsigned long','Exact K19 source owner')
            if src['op']=='selected_load':
                ptr,((cell,base),)=src['args']
                roles[owner]=3
            else:
                need(src['op']=='checked_store','K19 original transfer')
                ptr,cell,base=src['args']
                roles[owner]=2
            need(0<=ptr<boundary and nodes[ptr]['type']=='int' and len(adapter.domains[ptr])==1
                 and cell in adapter.domains[ptr],'Singleton K19 address')
            wrapper=nodes[owner]
            selector,truth,top,other=wrapper['args']
            need(wrapper['op']=='store_if' and truth==1 and top==other==plan['value']
                 and wrapper['origin']==dict(orderedSource=owner,kind='finite')
                 and wrapper['site']==src['site'] and wrapper['targetOpcodes']==[74]
                 and boundary<=top<selector<len(nodes) and _literal_store_if_arm(wrapper,graph,budget)==2,
                 'K19 wrapper retains its guarded payload')
            init=adapter.pointer_states.get(ptr)
            guards=plan['guards']
            need(len(guards)==1+int(init is not None),'K19 exact guard count')
            for i,guard in enumerate(guards):
                budget.charge()
                need(boundary<=top<len(nodes),'K19 checked load extent')
                load=nodes[top]
                test,expected,child=load['args']
                need(load['op']=='checked_load' and load['type']=='unsigned long' and expected==1
                     and load['origin']==dict(orderedSource=owner,sourceSite=src['site'],failureOpcode=73)
                     and guard==dict(predicate=test,sourceSite=src['site'],beforeDemand=True,failureOpcode=73)
                     and 0<=test<top and load['targetOpcodes']==[],'K19 ordered original read guard')
                if i+1<len(guards):
                    need(test==init and nodes[test]['type']=='_Bool','K19 initialized pointer first')
                else:
                    compare=nodes[test]
                    relation,address,tag=compare['args']
                    need(boundary<=tag<test and compare['op']=='binary' and compare['type']=='_Bool'
                         and compare['targetOpcodes']==[57] and relation=='==' and address==ptr
                         and nodes[tag]['op']=='constant' and nodes[tag]['type']=='int'
                         and nodes[tag]['args']==[str(adapter.tags[cell])],'K19 exact address tag')
                roles[top]=1
                top=child
            need(top==base,'K19 read payload')
            while True:
                budget.charge()
                need(0<=base<boundary,'K19 payload extent')
                word=original[base]
                need(word==before[base]==nodes[base] and word['type']=='unsigned long','K19 original payload')
                roles[base]=1
                if word['op']=='constant':
                    magnitude,=word['args']
                    need(type(magnitude)is str and 1<=len(magnitude)<=20 and
                         (len(magnitude)==1 or magnitude[0]!='0'),'K19 canonical size')
                    value=0
                    for char in magnitude:
                        budget.charge()
                        need('0'<=char<='9','K19 decimal digits')
                        value=value*10+ord(char)-48
                    need(value<=18446744073709551615,'K19 complete UInt64 size')
                    break
                cast,source=word['args']
                need(word['op']=='cast' and cast in('NoOp','Assignment') and 0<=source<base,
                     'K19 static same-word chain')
                base=source
    except (KeyError,IndexError,TypeError,ValueError,AttributeError) as error:
        raise Refusal('export-pure-occurrence-check','Malformed K19 evidence') from error
    return roles


def _check_local_occurrences(program,graph,claim,inputs,occurrences,budget,*,number,source_stage,boundary,maximum_rows,managed_bytes,occupied_bytes,allow_guard,allow_lazy=False,control=None,maximum_control_pairs=None,_full=None,storage=None):
    """Check the bounded straight-line occurrence component, not full source export."""
    # FIXME(INCOMPLETE_IMPLEMENTATION): Original export must compose this pure
    # component with fresh seven-owner anchors, guard/lazy/phi CFG, prior clones,
    # complete roots and effects before check_occurrences can qualify a stage.
    owner=availability=None
    try:
        def need(value,detail):
            budget.charge()
            if not value:raise Refusal('export-pure-occurrence-check',detail)
        nodes=graph['nodes'];n=len(nodes);count=len(occurrences);ni=program.count('instructions');nr=program.count('registers');blocks=graph['blocks'];nb=len(blocks);nt=program.count('blocks');allow_phi=control is not None
        phi_upper=phi_edge_upper=0
        if allow_phi:
            for node in nodes:
                budget.charge()
                if node['op']in('phi','cell_phi'):phi_upper+=1;phi_edge_upper+=len(node['args'])
        code_count=sum(len(body['code'])for body in blocks)
        need(type(maximum_rows)is int and maximum_rows>0 and n+count+ni+nr+code_count+len(blocks)+program.count('blocks')+program.count('phi_edges')+phi_edge_upper<=maximum_rows,'Cumulative source/occurrence/target extent')
        need(number in(0,1,2)and(source_stage==number if _full is None else 0<=source_stage<=number)and type(boundary)is int and 0<=boundary<=n and len(claim.nodes)==n and claim.entry==graph['entry'],'Qualified source/AD namespace and explicit persistent boundary')
        context_parent=NONE if _full is None else _full['key'][2]
        reached=tuple(range(nb))if _full is None else _full['stages'][source_stage]['inventory']['reachedBlocks']
        def selected(reverse=False):
            if _full is None:yield from(range(count-1,-1,-1)if reverse else range(count))
            else:
                begin,end=_full['extent'];positions=range(end-1,begin-1,-1)if reverse else range(begin,end)
                for position in positions:yield _full['ordered'][position]
        need(getattr(occurrences,'sealed',False),'Complete immutable occurrence stream')
        offer=FileIndex.MANAGED_BYTES+131072+256*len(blocks)
        if _full is not None:offer+=4096+n
        need(all(type(x)is int for x in(managed_bytes,occupied_bytes))and 0<=occupied_bytes<managed_bytes<=2**63-1 and occupied_bytes+offer<=managed_bytes,'Checker coexists with caller owners')
        _storage_owner(program,storage,budget)
        if allow_phi:
            need(type(maximum_control_pairs)is int and maximum_control_pairs>=0,'Explicit source-control frontier offer')
            from .SourceAvailability import SourceAvailability
            availability=SourceAvailability(graph,budget,maximum_blocks=nb,maximum_pairs=maximum_control_pairs,managed_bytes=managed_bytes,occupied_bytes=occupied_bytes)
            availability.check_source(graph)
            need(occupied_bytes+availability.bytes+offer<=managed_bytes,'Independently retained source dominance coexists with checker scratch window')
        disk=9*n+16*count+4*nr+ni+4*(code_count+3*len(blocks)+1)+128+(program.count('blocks')if allow_guard else 0)
        if allow_phi:disk+=9*n+4*(4*nt+3*nb+3*phi_upper+3*phi_edge_upper+3)
        budget.charge(offer-FileIndex.MANAGED_BYTES);owner=FileIndex(program.path.parent,budget,disk,storage=storage)
        sizes=None if _full is None else _check_size_roles(_full['stages'][source_stage],graph,boundary,budget,need)
        heads=owner.words('I',n,NONE);previous=owner.words('I',count,NONE);first=owner.words('I',count,NONE);sibling=owner.words('I',count,NONE);stop=owner.words('I',count,NONE)
        reg_owner=owner.words('I',nr,NONE);consumed=owner.words('B',ni);flags=owner.words('B',n);flag_queue=owner.words('I',n);coverage=owner.words('I',code_count,NONE);offsets=owner.words('I',len(blocks)+1);block_targets=owner.words('I',len(blocks),NONE);block_ends=owner.words('I',len(blocks))
        position=0
        for block,body in enumerate(blocks):offsets[block]=position;position+=len(body['code'])
        offsets[len(blocks)]=position
        seen_blocks=owner.words('B',program.count('blocks'))if allow_guard else None
        if allow_guard and not allow_phi:need(len(blocks)==1 and graph['entry']==0 and blocks[0]['end'][0]=='return','Bounded guard profile has one original straight-line region')
        phi_nodes=phi_offsets=arm_results=pred_layout=arm_layout=target_source=edge_source=edge_target=edge_cursor=branch_witness=source_needed=pred_offsets=pred_phi=pred_ordinal=source_definition_block=source_definition_ordinal=None
        phi_count=0;initial=False
        if allow_phi:
            need(set(control)=={'sourceBlocks','finalSourceBlocks','edgeBlocks','finalEdgeBlocks','preheader'},'Complete candidate original control view')
            need(len(control['sourceBlocks'])==len(control['finalSourceBlocks'])==nb and len(control['edgeBlocks'])==len(control['finalEdgeBlocks'])==2*nb,'Complete original source/control extent')
            fn=program.row('functions',number)
            source_needed=owner.words('B',n);source_definition_block=owner.words('I',n,NONE);source_definition_ordinal=owner.words('I',n,NONE);phi_nodes=owner.words('I',phi_upper,NONE);phi_offsets=owner.words('I',phi_upper+1);arm_results=owner.words('I',phi_edge_upper,NONE)
            pred_layout=owner.words('I',nb+1);arm_layout=owner.words('I',phi_upper)
            target_source=owner.words('I',nt,NONE);edge_source=owner.words('I',nt,NONE);edge_target=owner.words('I',nt,NONE);edge_cursor=owner.words('I',nt)
            branch_witness=owner.words('I',nb,NONE);pred_offsets=owner.words('I',nb+1);pred_phi=owner.words('I',phi_edge_upper,NONE);pred_ordinal=owner.words('I',phi_edge_upper,NONE)
            head=tail=0
            def source_demand(source):
                nonlocal tail
                need(type(source)is int and 0<=source<n,'Original source demand namespace')
                if not source_needed[source]:source_needed[source]=1;flag_queue[tail]=source;tail+=1
            for block,body in enumerate(blocks):
                for ordinal,source in enumerate(body['code']):
                    formal=_full is not None and(block,ordinal,source)in _full['formal_declarations'][source_stage]
                    nonvalue=_full is not None and _omit_scheduled_nonvalue(_full['stages'][source_stage],_full['nonvalue_declarations'][source_stage],block,ordinal,source,budget)
                    if not(formal or nonvalue)and(_full is None or block in _full['reached_set']):source_demand(source)
                if body['end'][0]=='branch'and(_full is None or block in _full['reached_set']):source_demand(body['end'][1])
            if _full is None:
                for source in graph['roots'].values():source_demand(source)
            elif context_parent==NONE:
                for root in _full['roots'][source_stage]:source_demand(root.node)
            else:source_demand(_full['prior_by_source'][occurrences.row(context_parent)[:2]][6])
            while head<tail:
                source=flag_queue[head];head+=1;budget.charge()
                with _claim_children(claim,source,nodes[source])as children:
                    for child in children:source_demand(child)
            arms=0
            for source,node in enumerate(nodes):
                budget.charge()
                if not source_needed[source]or node['op']not in('phi','cell_phi'):continue
                with _claim_phi_arms(claim,source,node)as arms_cursor:
                    for ordinal,pred,payload in arms_cursor:
                        need(pred is None or type(pred)is int and 0<=pred<nb,'Original predecessor namespace')
                        if pred is not None:pred_offsets[pred+1]+=1
                        else:
                            initial=True;need(node['site'][0]==graph['entry']and nodes[payload]['op']in('entry_cell','constant','uninitialized','source_nan'),'Original initial arm belongs to the entry head and an admitted payload leaf')
                need(type(node['site'])in(list,tuple)and len(node['site'])==2 and type(node['site'][0])is int and 0<=node['site'][0]<nb,'Original phi head ownership')
                phi_nodes[phi_count]=source;phi_offsets[phi_count]=arms;arms+=len(node['args']);phi_count+=1
            phi_offsets[phi_count]=arms
            need(arms<=phi_edge_upper,'Original full-args incidence upper')
            plan_phi_tiles(phi_offsets,arm_layout,phi_count,budget)
            cursor=0
            for source in range(nb):cursor+=pred_offsets[source+1];pred_offsets[source+1]=cursor;block_ends[source]=pred_offsets[source]
            plan_phi_tiles(pred_offsets,pred_layout,nb,budget)
            for declaration in range(phi_count):
                source=phi_nodes[declaration]
                with _claim_phi_arms(claim,source,nodes[source])as arms_cursor:
                    for ordinal,pred,payload in arms_cursor:
                        budget.charge()
                        if pred is None:continue
                        cursor=block_ends[pred]
                        position=phi_word(pred_offsets,pred_layout,pred,cursor-pred_offsets[pred],budget)
                        pred_phi[position]=declaration;pred_ordinal[position]=ordinal;block_ends[pred]=cursor+1
            # FIXME(INCOMPLETE_IMPLEMENTATION): Source None-entry phi authority
            # is not established for the required original path. The actual
            # exporter must join its admitted initial-payload/source-AD contract
            # before this currently unqualified branch can report success.
            if initial:raise Refusal('export-occurrence-incomplete','Original None-entry phi source/AD authority is unqualified')
            preheader=control['preheader']
            entry=preheader if initial else control['sourceBlocks'][graph['entry']]
            entry_matches=fn[1]==entry if context_parent==NONE else program.row('blocks',occurrences.row(context_parent)[10])[5:9]==(1,NONE,entry,NONE)
            need((preheader!=NONE)==initial and entry_matches,'Original primary entry or exact consuming prior prefix enters its independently checked source reconstruction')
            if initial:
                need(type(preheader)is int and fn[2]<=preheader<fn[2]+fn[3]and program.row('blocks',preheader)[0]==number,'Original initial predecessor target owner')
                edge_target[preheader]=graph['entry'];edge_cursor[preheader]=program.row('blocks',preheader)[1];seen_blocks[preheader]=1
            for source,body in enumerate(blocks):
                mapped=control['sourceBlocks'][source]
                if _full is not None and source not in _full['reached_set']:
                    need(mapped==control['finalSourceBlocks'][source]==NONE,'Unreached source block has no target region');continue
                need(type(mapped)is int and fn[2]<=mapped<fn[2]+fn[3]and target_source[mapped]==NONE,'Unique function-owned source entry block')
                if _full is None:need(source==0 or mapped==control['sourceBlocks'][source-1]+1,'Source block entries retain their declared range')
                need(mapped!=preheader,'Source entry block is distinct from its initial predecessor')
                target_source[mapped]=source;block_targets[source]=mapped;block_ends[source]=program.row('blocks',mapped)[1];seen_blocks[mapped]=1
                need(body['end'][0]in('jump','branch','return'),'Original source terminator')
                ending=body['end'];targets=ending[1:]if ending[0]=='jump'else ending[2:]if ending[0]=='branch'else()
                for target in targets:need(type(target)is int and 0<=target<nb,'Original source successor namespace')
            # Each original phi incidence requests its actual source edge once;
            # source predecessor degree and forward payload IDs are unrestricted.
            for declaration in range(phi_count):
                source=phi_nodes[declaration];node=nodes[source];target=node['site'][0]
                with _claim_phi_arms(claim,source,node)as arms_cursor:
                    for ordinal,pred,payload in arms_cursor:
                        budget.charge()
                        if pred is None:continue
                        need(type(pred)is int and 0<=pred<nb,'Original predecessor namespace')
                        ending=blocks[pred]['end'];targets=ending[1:]if ending[0]=='jump'else ending[2:]if ending[0]=='branch'else()
                        matches=tuple(slot for slot,value in enumerate(targets)if value==target)
                        need(len(matches)==1,'Each full-args predecessor denotes one original CFG edge')
                        edge=control['edgeBlocks'][2*pred+matches[0]]
                        need(type(edge)is int and fn[2]<=edge<fn[2]+fn[3]and target_source[edge]==NONE,'Dedicated function-owned predecessor payload region')
                        need(edge_source[edge]in(NONE,pred)and edge_target[edge]in(NONE,target),'One original source edge owns its target region')
                        edge_source[edge]=pred;edge_target[edge]=target;edge_cursor[edge]=program.row('blocks',edge)[1];seen_blocks[edge]=1
            for source,body in enumerate(blocks):
                ending=body['end'];targets=ending[1:]if ending[0]=='jump'else ending[2:]if ending[0]=='branch'else()
                for slot in range(2):
                    edge=control['edgeBlocks'][2*source+slot]
                    if edge!=NONE:
                        need(slot<len(targets)and edge_source[edge]==source and edge_target[edge]==targets[slot],'No invented phi payload region on another/absent source edge')
                        exit=control['finalEdgeBlocks'][2*source+slot];need(type(exit)is int and fn[2]<=exit<fn[2]+fn[3],'Declared completed predecessor edge exit stays in its target function')
                    else:need(control['finalEdgeBlocks'][2*source+slot]==NONE,'No edge exit without its original edge entry')
        guards=lazy_nodes=expected_phi_edges=0;declarations_seen=0
        def row(at):return occurrences.row(at)
        def register(at):
            target=row(at)[12]
            if target==NONE:raise Refusal('export-pure-occurrence-check','A scheduled statement cannot supply an operand register')
            return target
        def tangent(at,column):
            value=row(at);mask=value[9]
            return NONE if not mask&(1<<column)else value[14]+(mask&((1<<column)-1)).bit_count()
        def definition(at):
            found=program.definition(at)
            return None if found is None else found[:5]
        def mark(ordinal):
            need(type(ordinal)is int and 0<=ordinal<ni and not consumed[ordinal],'Each actual instruction is owned exactly once');consumed[ordinal]=1
            if _full is not None:
                need(_full['instruction_owner'][ordinal]==NONE,'Global instruction has one original context owner');_full['instruction_owner'][ordinal]=_full['id']
        def mark_register(at,begin,end,current):
            ordinal=program.definitions[at];need(begin<=ordinal<end and program.instruction_blocks[ordinal]==current,'Occurrence owns its exact typed definition');mark(ordinal);return ordinal
        def freeze(value,depth=0):
            from SourceOwners import Address
            need(depth<=6,'Bounded qualified source record')
            if type(value)is Address:return ('Address',value.owner,freeze(value.path,depth+1))
            if type(value)in(list,tuple):return tuple(freeze(item,depth+1)for item in value)
            need(value is None or type(value)in(int,bool,str),'Immutable qualified source field');return value
        def channel_record(source):
            """Resolve the checked read back to its original ABI object and guard."""
            from SourceOwners import Address
            if _full is None:return None
            n=nodes[source]
            if n['type'] not in ('FILE *','void *') or n['op'] not in ('entry_cell','store_if','checked_load'):
                return None
            budget.charge(192)
            owner=_full['stages'][source_stage];adapter=owner['adapter']
            raw=owner['original']['nodes'];before=owner['stage']['graph']['nodes']
            need(nodes is adapter.nodes,'Checked stage owns the stream records')
            if n['op']=='entry_cell':
                seed=source;statement=None
            else:
                statement=n['origin']['orderedSource']
                need(type(statement)is int and 0<=statement<boundary,'Original opaque read index')
                load=raw[statement]
                need(load==before[statement] and load['op']=='selected_load' and load['type']=='FILE *'
                    and len(load['args'][1])==1,'One original FILE load arm')
                ptr=load['args'][0];cell,seed=load['args'][1][0]
                need(type(seed)is int and 0<=seed<statement and type(ptr)is int and 0<=ptr<statement
                    and raw[seed]['args']==[cell] and adapter.domains[ptr]==frozenset([cell]),'Original ABI cell')
                row_alias=nodes[statement];meta=adapter.rewrites[statement]
                t,expected,success,failure=row_alias['args']
                need(expected==1 and success==failure==meta['value'] and meta['kind']=='channel'
                    and row_alias==dict(op='store_if',args=[t,1,success,success],site=load['site'],
                        origin=dict(orderedSource=statement,kind='channel'),type='FILE *',targetOpcodes=[74])
                    and _literal_store_if_arm(row_alias,graph,budget)==2,'Original checked channel alias')
                guards=meta['guards'];cursor=success
                need(1<=len(guards)<=2,'Exact channel guard count')
                hit=False
                for guard in guards:
                    need(boundary<=cursor<len(nodes),'FILE guard is a checked fragment')
                    hit|=cursor==source
                    g=nodes[cursor]
                    need(g['op']=='checked_load' and g['type']=='FILE *' and g['args'][:2]==[guard['predicate'],1]
                        and g['origin']['orderedSource']==statement,'Checked FILE read chain')
                    cursor=g['args'][2]
                p=nodes[guards[-1]['predicate']]
                tag=adapter.tags[cell]
                need(type(tag)is int and 0<=tag<2**31 and p['op']=='binary' and p['type']=='_Bool'
                    and p['args'][:2]==['==',ptr] and nodes[p['args'][2]]['op']=='constant'
                    and nodes[p['args'][2]]['type']=='int' and nodes[p['args'][2]]['args']==[str(tag)]
                    and cursor==seed and (source==statement or hit),'Original singleton address predicate and payload')
            need(0<=seed<boundary and raw[seed]==before[seed]==nodes[seed],'Stable opaque entry')
            entry=raw[seed];address=entry['args'][0]
            need(type(address)is Address and address.path==() and type(address.owner)is int
                and 0<=address.owner<len(adapter.source_objects),'Registered ABI object')
            origin,ty=adapter.source_objects[address.owner]
            need(origin in ('abi.__stderrp','abi.__stdoutp','abi.stderr','abi.stdout') and ty in ('FILE *','void *')
                and entry==dict(op='entry_cell',type=ty,args=[address],site=None)
                and adapter.rewrites[seed]==dict(kind='channel',value=seed,guards=[]),'Immutable typed stream seed')
            return statement,seed

        def stream_length(source):
            from SourceStageRematerializationChecker import check_literal_stream_source
            from SourceOwners import NULL
            budget.charge(128)
            stage=_full['stages'][source_stage]
            raw=stage['original'];a=stage['adapter']
            handle,fmt,literal=check_literal_stream_source(raw,source,budget)
            call=raw['nodes'][source];target=nodes[source];link=a.rewrites[source]
            need(call==stage['stage']['graph']['nodes'][source] and literal<boundary
                and nodes[literal]==raw['nodes'][literal] and link['kind']=='stream-effect' and link['value']==source,
                'Checked call and immutable literal source')
            label=dict(orderedSource=source,kind='stream-effect',formatSource=fmt)
            text=target['args'][1][1]
            need(target==dict(op='builtin',type='int',args=['fprintf',[handle,text],call['args'][2]],
                site=call['site'],origin=label,targetOpcodes=[]),'Original ordered channel and format')
            if literal==fmt:
                need(text==literal and link['guards']==[],'Direct original literal')
            else:
                need(text>=boundary and a.strings[fmt]==literal and len(link['guards'])==1,
                    'Proved literal contents and non-null guard')
                predicate=link['guards'][0]['predicate'];test=nodes[predicate];zero_tag=a.tags[NULL]
                need(nodes[text]['op']=='checked_load' and nodes[text]['type']=='string'
                    and nodes[text]['args']==[predicate,1,literal] and nodes[text]['origin']['orderedSource']==source
                    and test['op']=='binary' and test['args'][:2]==['!=',fmt] and test['type']=='_Bool'
                    and nodes[test['args'][2]]['op']=='constant' and nodes[test['args'][2]]['args']==[str(zero_tag)],
                    'Exact checked format pointer and source text')
            return len(raw['nodes'][literal]['args'][0])

        def snapshot_binding(source):
            node=nodes[source]
            if node['type'] in ('FILE *','void *') and channel_record(source) is not None:return None
            if _full is None or node['type'] in TYPES or node['op'] not in ('store_if','checked_load','aggregate_copy','effect_pointer','aggregate_initializer'):
                return None
            authority=_full['stages'][source_stage]
            if node['type']in('source_effect','void'):
                if node['op']!='checked_load':return None
                owner=node.get('origin',{}).get('orderedSource')
                if authority['adapter'].rewrites.get(owner,{}).get('kind')not in ('snapshot-store','initializer-store'):return None
            return _snapshot_binding(authority,graph,source,boundary,budget)
        def original_guard(source):
            node=nodes[source];origin=node.get('origin',{})
            if _full is None:return origin.get('guardKind')=='scalar-initialization'and node['args'][1]==1
            authority=_full['stages'][source_stage];field=origin.get('sourceEffectField')
            if 'sourceStringBoundary'in origin:
                return _checked_string_boundary(authority,source,budget)
            if 'sourceScalarBoundary'in origin or'sourceScalarObservation'in origin:
                return _scalar_guard_binding(nodes,source,_full['scalar_guards'][source_stage],budget)
            if type(field)is int:
                need(0<=field<len(authority['stage']['graph']['nodes']),'Original effect-field source namespace');original=authority['stage']['graph']['nodes'][field];rewrite=authority['adapter'].rewrites.get(field)
                need(original['op']=='effect_field'and rewrite is not None and rewrite['value']==source and origin==dict(sourceEffectField=field,failureOpcode=73)and node['args'][1]==1,'Original diagnostic field has its exact readiness checked-load')
                effect,key=original['args'];product=authority['adapter'].effects.get(effect);predicate=nodes[node['args'][0]]
                need(product is not None and product['outputs'].get(key)==node['args'][2]and predicate['op']=='binary'and predicate['type']in('bool','_Bool')and predicate['args']==['==',effect,effect]and predicate.get('origin')==dict(sourceEffectField=field),'Effect-field readiness reads its exact original completed diagnostic before the same scalar payload')
                return True
            original=origin.get('orderedSource');rewrite=authority['adapter'].rewrites.get(original)
            need(type(original)is int and 0<=original<len(authority['stage']['graph']['nodes'])and rewrite is not None,'Guard has its fresh original replacement owner')
            site=authority['stage']['graph']['nodes'][original]['site'];cursor=rewrite['value'];found=False
            if rewrite.get('kind')=='stream-effect':
                cursor=nodes[original]['args'][1][1]
            for guard in rewrite['guards']:
                budget.charge();record=nodes[cursor];expected=dict(orderedSource=original,sourceSite=site,failureOpcode=73)
                if guard.get('kind')=='scalar-initialization':expected['guardKind']='scalar-initialization'
                need(guard['sourceSite']==site and guard['beforeDemand']is True and guard['failureOpcode']==73 and record['op']=='checked_load'and record['args'][:2]==[guard['predicate'],1]and record.get('origin')==expected and record['site']is None,'Complete original checked-load chain retains ordered predicate, expected truth, source site and support obligation')
                if cursor==source:found=True
                cursor=record['args'][2]
            need(found and not(nodes[cursor]['op']=='checked_load'and nodes[cursor].get('origin',{}).get('orderedSource')==original),'Guard is on the entire independently authenticated original replacement chain')
            return True
        def checked_store(at,value,activity):
            """Prove the nonnumeric link from the original schedule and direct parent."""
            source=value[1];node=nodes[source];op=node['op']
            need(_full is not None and allow_phi and allow_lazy and allow_guard and activity is None
                and value[9]==0 and value[12:15]==(NONE,NONE,NONE),'No numeric destination on an ordered write')
            stage=_full['stages'][source_stage];adapter=stage['adapter']
            original=stage['original'];before=stage['stage']['graph']
            alias=op=='store_if'
            owner=source if alias else value[4]
            need(adapter.nodes is nodes and owner<boundary and owner<len(original['nodes'])
                and owner<len(before['nodes']),'Selected store identity is in the checked source')
            origin=original['nodes'][owner];site=origin['site']
            need(origin['op']=='selected_store' and origin['type']==node['type'] and len(site)==2
                and type(site[0])is int and 0<=site[0]<nb and type(site[1])is int and site[1]>=0,
                'Selected store retains its original site and effect role')
            if alias:
                pointer,edges=origin['args']
                schedule=original['blocks'][site[0]]['code']
                budget.charge(3*len(schedule)+2*len(edges)+8)
                need(value[3]==0 and value[4]==site[0] and value[5]!=NONE and value[8]==context_parent
                    and schedule==before['blocks'][site[0]]['code']==blocks[site[0]]['code']
                    and schedule.count(owner)==1 and origin==before['nodes'][owner],
                    'Unique original selected store at the exact schedule position')
                rewrite=adapter.rewrites[owner];payload=rewrite['value']
                need(node.get('origin')==dict(orderedSource=owner,kind='finite') and node.get('targetOpcodes')==[74]
                    and node['site']==site and rewrite['kind']=='finite' and rewrite['guards']
                    and node['args'][1:]==[1,payload,payload] and _literal_store_if_arm(node,graph,budget)==2
                    and nodes[node['args'][0]]['type']=='_Bool','Unconditional selected store with an ordered address guard')
                cursor=payload
                for fact in rewrite['guards']:
                    need(type(cursor)is int and boundary<=cursor<n,'Appended guard site')
                    guard=nodes[cursor]
                    need(guard['op']=='checked_load' and guard['type']==origin['type'] and len(guard['args'])==3
                        and guard['args'][:2]==[fact['predicate'],1] and fact['sourceSite']==site
                        and fact['beforeDemand']is True and fact['failureOpcode']==73
                        and guard.get('origin')==dict(orderedSource=owner,sourceSite=site,failureOpcode=73),
                        'Guard chain belongs to this selected store')
                    cursor=guard['args'][2]
                need(type(cursor)is int and boundary<=cursor<n and nodes[cursor]['op']=='selected_store',
                    'Guard chain terminates at a selected store')
                return
            need(value[3]==4 and value[5]==2 and value[7]<=value[8]<at and boundary<=source
                and row(value[7])[1]==owner and row(value[7])[3]==0 and row(value[7])[8]==context_parent,
                'Selected write executes inside its exact true arm')
            parent=row(value[8]);head=nodes[parent[1]]
            need(head['type']==node['type'] and head['op']in('store_if','checked_load')
                and head['args'][2]==source and (head['op']=='checked_load' or value[8]==value[7]),
                'Direct selected-store payload incidence')
            if op=='checked_load':return
            pointer,edges=origin['args']
            need(op=='selected_store' and node.get('origin')==dict(orderedVoidSource=owner)
                and node.get('targetOpcodes')==[] and len(node['args'])==2 and node['args'][0]==pointer
                and type(pointer)is int and 0<=pointer<boundary and nodes[pointer]['type']=='int'
                and len(node['args'][1])==len(edges)>0,'Complete selected store tail with finite address')
            with _claim_children(claim,source,node)as selected:
                need(next(selected,None)==pointer,'Ordered address demand')
                for i,(address,version) in enumerate(edges):
                    tag,child=node['args'][1][i]
                    need(type(tag)is int and 0<=tag<2**31 and adapter.tags.get(address)==tag
                        and type(child)is int and 0<=child<boundary and child==version and next(selected,None)==child,
                        'All original tagged cell versions in order')
                    cell=original['nodes'][child]
                    need(cell['op']=='store_if' and cell['site']==site and cell['args'][:2]==[pointer,address],
                        'Conditional cell version belongs to this write')
                need(next(selected,None)is None,'No extra store operand')
        # Identity, preorder and target destinations are checked independently of emission caches.
        for at in selected():
            value=row(at);need(type(value)is tuple and len(value)==24 and all(type(x)is int and 0<=x<=NONE for x in value)and value[23]==1,'Complete fixed occurrence record')
            stage,source,function,kind,block,ordinal,edge,anchor_parent,parent,mask=value[:10]
            need(stage==source_stage and function==number and source<n,'Exact original source/function incidence')
            if nodes[source]['type']=='string':
                need(nodes[source]['op']in('constant','entry_cell','phi','cell_phi','aggregate_copy','store_if','checked_store','aggregate_store','move','cast','checked_load','uninitialized'),'STRING source state has an admitted typed operation')
                need(mask==0 and value[13]==value[14]==NONE,'STRING has no numeric raw tangent or finite-validity allocation')
                if nodes[source]['op']in('checked_load','checked_store','aggregate_store','store_if'):need(type(nodes[source]['args'][1])is int and nodes[source]['args'][1]==1,'Original STRING guard/selector has exact expected truth one')
            activity=_claim_activity(claim,source,budget)
            need(mask==(0 if activity is None else activity)and mask<2048,'Projected raw activity or explicit absence of AD allocation')
            if activity is not None:need(claim.nodes[source].source==tuple(freeze(nodes[source][key])for key in('op','type','args','site')),'Projected occurrence retains original operator/type/operands/site')
            # FIXME(INCOMPLETE_IMPLEMENTATION): This component accepts only the
            # scheduled pure anchor; original control/edge/prior anchors need the
            # fresh-stage checker before production source export can succeed.
            declaration=allow_phi and kind==3 and ordinal==NONE
            incoming=allow_phi and kind==3 and ordinal!=NONE and parent==anchor_parent
            branch=allow_phi and kind==1 and parent==context_parent
            root_wrapper=_full is not None and kind==2 and parent==context_parent
            if declaration:
                need(declarations_seen<phi_count and source==phi_nodes[declarations_seen]and block==source and edge==NONE and anchor_parent==parent==context_parent,'Complete source-ID ordered phi declarations in the original global namespace')
                # Phi uses never take the scheduled-scalar reuse path. After
                # checking source code incidence, these two slots index its
                # immutable global declaration ID and full-args CSR position.
                source_definition_block[source]=at;source_definition_ordinal[source]=declarations_seen;declarations_seen+=1
                need(nodes[source]['op']in('phi','cell_phi')and value[10]==value[11]==control['sourceBlocks'][nodes[source]['site'][0]]and value[15]==value[16]==value[17]==program.row('blocks',value[10])[1],'Original head owns an empty simultaneous declaration interval')
            elif allow_phi and kind==3:
                need(anchor_parent<at and row(anchor_parent)[3]==3 and row(anchor_parent)[5]==NONE and block==row(anchor_parent)[1]and ordinal<len(nodes[block]['args']),'Exact original phi full-args ordinal and declaration')
                pred,payload=nodes[block]['args'][ordinal]
                need(edge==(NONE if pred is None else pred),'Original phi predecessor is retained')
                if incoming:
                    need(source==payload,'Exact original incoming payload source')
                    position=phi_word(phi_offsets,arm_layout,source_definition_ordinal[block],ordinal,budget);need(arm_results[position]==NONE,'At most one emitted incoming root per original full-args edge');arm_results[position]=at
                else:need(parent<at and row(parent)[3:8]==value[3:8],'Incoming payload descendants retain their original edge anchor')
            elif allow_phi and kind==1:
                need(block<nb and ordinal==0 and edge==NONE and anchor_parent==context_parent and blocks[block]['end'][0]=='branch','Exact original branch anchor incidence')
                if branch:
                    need(blocks[block]['end'][1]==source and branch_witness[block]==NONE,'One exact original branch predicate actual-read witness');branch_witness[block]=at
                else:need(parent<at and row(parent)[3:8]==value[3:8],'Original branch child retains immediate read witness')
            elif kind==0:
                initial_leaf=ordinal==NONE and(parent!=context_parent or nodes[source]['op']in('entry_cell','constant','uninitialized','source_nan')or _full is not None and source in _full['immutable'][source_stage])
                need(anchor_parent==context_parent and edge==NONE and block<len(blocks)and(ordinal<len(blocks[block]['code'])or initial_leaf),'Exact original scheduled or authenticated initial anchor namespace')
            elif _full is not None and kind==2:
                need(ordinal<len(_full['roots'][source_stage])and block==_full['roots'][source_stage][ordinal].terminal and anchor_parent==context_parent and edge==NONE,'Exact complete source terminal/root anchor')
                if root_wrapper:need(_full['roots'][source_stage][ordinal].node==source,'Root demand is its exact original scalar')
                else:need(parent<at and row(parent)[3:8]==value[3:8],'Root dependency retains its immediate original demander')
            elif allow_lazy and kind==4:
                need(edge==NONE and anchor_parent<at and parent<at and ordinal in(2,3),'Original lazy arm anchor namespace')
                enclosing=row(anchor_parent);selector_source=enclosing[1]
                need(block==selector_source and nodes[selector_source]['op']=='store_if','Lazy anchor belongs to its original source selector')
                if parent==anchor_parent:need(source==nodes[selector_source]['args'][ordinal],'Exact original selected payload source')
                else:need(row(parent)[3:8]==value[3:8],'Lazy descendant retains the enclosing original arm')
            else:raise Refusal('export-occurrence-incomplete','Local component has no original branch/root/phi/prior anchor authority')
            if parent==context_parent and kind==0:
                need(kind==0,'Only original scheduled definitions are local top-level anchors')
                if ordinal!=NONE:
                    need(blocks[block]['code'][ordinal]==source,'Scheduled occurrence is its exact original source incidence')
                    key=offsets[block]+ordinal;need(coverage[key]==NONE,'Unique scheduled demand anchor');coverage[key]=at
                need(block_targets[block]in(NONE,value[10])and block_ends[block]<=value[15],'Original scheduled demands retain target-region succession and instruction order')
                if allow_guard and not allow_phi and block_targets[block]==NONE:need(value[10]==program.row('functions',number)[1],'First original demand starts at the actual function entry')
                block_targets[block]=value[11];block_ends[block]=value[17]
            elif not declaration and not branch and not root_wrapper:
                need(parent<at and(row(parent)[3:8]==value[3:8]or allow_lazy and kind==4 and parent==anchor_parent or incoming),'Immediate child retains its original demander, source edge or selected arm')
                if not incoming:
                    ancestor=at-1
                    while ancestor!=parent and ancestor!=NONE:
                        budget.charge();ancestor=row(ancestor)[8]
                    need(ancestor==parent,'New source children follow preorder without reopening a closed demand')
            need((allow_guard or value[10]==value[11])and all(0<=target<program.count('blocks')and program.row('blocks',target)[0]==number for target in value[10:12]),'Occurrence stays in function-owned target regions')
            transport=snapshot_binding(source)
            guarded=nodes[source]['op']in('checked_load','checked_store','aggregate_store')
            if allow_guard:
                seen_blocks[value[10]]=seen_blocks[value[11]]=1
                if root_wrapper:pass
                elif branch:
                    need(value[18]!=NONE and value[19]!=NONE and value[22]==NONE,'Original branch read-support witness has no invented join')
                elif allow_lazy and nodes[source]['op']=='store_if':
                    if _literal_store_if_arm(nodes[source],graph,budget)is None:
                        need(0<=value[18]<ni and 0<=value[19]<ni and value[20]!=value[21]and value[22]==value[11]and value[22]not in(value[20],value[21])and all(0<=target<program.count('blocks')and program.row('blocks',target)[0]==number for target in value[20:23]),'Original lazy arm entries and explicit simultaneous join')
                        for target in value[20:23]:seen_blocks[target]=1
                    else:need(all(target==NONE for target in value[18:23]),'Literal source selector has no invented dynamic branch or join')
                    lazy_nodes+=1
                elif transport is not None and transport[0]=='address':
                    need(value[18]!=NONE and value[19]!=NONE and value[20]!=value[21]
                        and value[22]==NONE and all(target<nt and program.row('blocks',target)[0]==number for target in value[20:22]),
                        'Snapshot address has exact test and failure blocks')
                    seen_blocks[value[20]]=seen_blocks[value[21]]=1
                    guards+=1
                elif guarded:
                    need(transport is not None or original_guard(source),'Original checked source read support has this failure template');guards+=1
                    need(value[18]!=NONE and value[19]==value[22]==NONE and value[20]!=value[21]and all(0<=target<program.count('blocks')and program.row('blocks',target)[0]==number for target in value[20:22]),'Explicit scalar-init success/failure region without status or join')
                    seen_blocks[value[20]]=seen_blocks[value[21]]=1
                else:need(all(x==NONE for x in value[18:23]),'No invented source guard control on a non-read occurrence')
            else:need(all(x==NONE for x in value[18:23]),'Pure profile has no invented source control')
            need(0<=value[15]<=value[16]<=value[17]<=ni,'Bounded nested source demand interval')
            previous[at]=heads[source];heads[source]=at
            channel=channel_record(source)
            if channel is not None:
                statement,seed=channel
                need(allow_guard and allow_lazy and allow_phi and activity is None and mask==0 and value[12:15]==(NONE,NONE,NONE),
                    'No channel register, tangent or flag')
                if source==statement:
                    need(kind==0 and parent==context_parent and ordinal!=NONE and nodes[source]['site'][0]==block,
                        'Original FILE statement in source schedule')
                else:
                    need(parent!=context_parent and parent<at,'FILE fragment parent required')
                    outer=nodes[row(parent)[1]]
                    need(outer['type']=='FILE *' and outer['op']in('store_if','checked_load') and outer['args'][2]==source
                        and (statement is None or outer['origin']['orderedSource']==statement),'Only opaque payload links')
                continue
            if transport is not None:
                role,statement,operand,tag=transport
                need(activity is None and mask==0 and value[12:15]==(NONE,NONE,NONE),
                    'Aggregate token has no register or derivative')
                if source==statement:
                    need(kind==0 and parent==context_parent and ordinal!=NONE
                        and nodes[source]['site'][0]==block,'Unique scheduled private aggregate statement')
                else:
                    need(parent<at and parent!=context_parent,'Private fragment has a direct parent')
                    enclosing=row(parent)
                    need(enclosing[1]==statement or enclosing[1]>=boundary and
                        nodes[enclosing[1]].get('origin',{}).get('orderedSource')==statement,
                        'Private snapshot fragments are enclosed by the original owner')
                continue
            if nodes[source]['type']in('source_effect','void') and nodes[source]['op']in('store_if','checked_load','selected_store'):
                checked_store(at,value,activity)
                continue
            if nodes[source]['op']=='cast'and nodes[source]['type']=='void':
                need(_full is not None and kind==0 and parent==context_parent and ordinal!=NONE
                    and source<boundary and activity is None and mask==0 and value[12:15]==(NONE,NONE,NONE),
                    'Only an original scheduled discard has no outputs or AD membership')
                owner_stage=_full['stages'][source_stage]
                original=owner_stage['original'];stage_graph=owner_stage['stage']['graph']
                budget.charge(64)
                need(owner_stage['adapter'].nodes is nodes and source<len(original['nodes'])
                    and source<len(stage_graph['nodes'])and block<len(original['blocks'])and block<len(stage_graph['blocks']),
                    'Discard belongs to the checked source and adapter')
                statement=original['nodes'][source];args=statement['args'];site=statement['site']
                need(statement==stage_graph['nodes'][source]==nodes[source]and type(args)is list
                    and len(args)==2 and args[0]=='ToVoid'and type(args[1])is int
                    and 0<=args[1]<min(boundary,len(original['nodes']))and type(site)in(list,tuple)
                    and len(site)==2 and all(type(part)is int and part>=0 for part in site)and site[0]==block,
                    'Original statement identity and exact discarded operand')
                schedule=original['blocks'][block]['code'];ty=original['nodes'][args[1]]['type']
                budget.charge(2*len(schedule)+len(blocks[block]['code'])+len(ty)+1)
                need(schedule==stage_graph['blocks'][block]['code']==blocks[block]['code']
                    and sum(item==source for item in schedule)==1
                    and (ty in('int','unsigned int','double','bool','_Bool')or '*'in ty),
                    'Unique original scheduled scalar or finite pointer discard')
                continue
            if branch or root_wrapper:
                need(0<=value[12]<nr and program.type(value[12])in(1,2,3,4),'Original read/root witness borrows a typed primal')
                continue
            outputs=[value[12]]+([value[13]]if value[13]!=NONE else[])+([]if not mask else list(range(value[14],value[14]+mask.bit_count())))
            need((value[14]==NONE)==(mask==0),'Raw tangent base is a direct target-register extent')
            for target in outputs:
                need(0<=target<nr and program.type(target)!=0,'Defined occurrence primitive register')
                if program.constant(target)is not None or program.input(target)is not None:continue
                need(program.owners[target]==number and reg_owner[target]==NONE,'Distinct occurrence-owned static destination');reg_owner[target]=at
                if _full is not None:need(_full['register_owner'][target]in(NONE,at),'Global destination has one original occurrence owner');_full['register_owner'][target]=at
            for column in range(11):
                target=tangent(at,column)
                if target!=NONE:need(program.type(target)==1,'Increasing raw columns occupy contiguous REAL destinations')
        for at in selected(reverse=True):
            value=row(at);stop[at]=max(at+1,0 if stop[at]==NONE else stop[at]);parent=value[8]
            if parent!=NONE and not(allow_phi and value[3]==3 and value[5]!=NONE and parent==value[7]):
                sibling[at]=first[parent];first[parent]=at
                stop[parent]=max(stop[at],0 if stop[parent]==NONE else stop[parent])
        # Independent single-enqueue closure; candidate flag markers are unused.
        def flag_seeds():
            for at in selected():
                budget.charge();node=nodes[row(at)[1]]
                if node['op']=='builtin'and node['args'][0]in('isfinite','__inline_isfinited','__builtin_isfinite'):yield node['args'][1][0]
            if _full is not None and context_parent!=NONE:yield _full['prior_by_source'][row(context_parent)[:2]][6]
        flag_nodes,flag_edges=_occurrence_flag_closure(graph,flag_seeds(),flags,flag_queue,budget,literal_select=allow_lazy)
        def global_leaf_outputs(actual):
            # SDK input primals exist at function entry; emitted derivatives do
            # not inherit that lifetime from the source leaf or its primal.
            entry=program.row('functions',number)[1];outputs=[]
            if actual[13]!=NONE:outputs.append(actual[13])
            if actual[9]:outputs.extend(range(actual[14],actual[14]+actual[9].bit_count()))
            for target in outputs:
                budget.charge()
                if program.constant(target)is not None or program.input(target)is not None:continue
                definition=program.definitions[target]
                if definition<0 or program.instruction_blocks[definition]!=entry:return False
            return True
        def source_context(value):
            for steps in range(count+1):
                budget.charge()
                if value[3]in(0,1,2):return value[4]
                if value[3]==3:return nodes[value[1]]['site'][0]if value[5]==NONE else value[6]
                if value[3]==4:value=row(value[7]);continue
                break
            raise Refusal('export-phi-occurrence-check','Original source-context anchor is not resolved')
        def phi_available(actual,demand):
            if not allow_phi or actual[3]!=3 or actual[5]!=NONE:return False
            return availability.dominates(nodes[actual[1]]['site'][0],source_context(demand))
        def diagnostic_schedule(actual):
            """Derive the scheduled field from the sealed witness and checked source."""
            if _full is None or actual[3]!=4 or actual[5]!=2 or actual[1]>=boundary:
                return None
            budget.charge(20)
            effect=actual[1]
            field=actual[4]
            if field>=boundary or actual[7]>=actual[8] or actual[8]>=count:
                return None
            original=_full['stages'][source_stage]['stage']['graph']['nodes']
            if original[effect]['op']!='diagnostic' or original[field]['op']!='effect_field' or original[field]['args'][0]!=effect:
                return None
            equality=row(actual[8])
            if not actual[7]<equality[8]<actual[8]:
                return None
            checked=row(equality[8])
            root=row(actual[7])
            if checked[8]!=actual[7] or root[1]!=field or root[3]!=0:
                return None
            expected=(4,field,2,NONE,actual[7])
            if any(r[3:8]!=expected for r in (actual,checked,equality)):
                return None
            if any(r[0]!=source_stage or r[2]!=number or r[23]!=1 for r in (actual,checked,equality,root)):
                return None
            wrapper=nodes[field]
            is_result=original[field]['args']==[effect,'result']
            kind='effect-demand' if is_result else 'effect-field'
            if wrapper.get('origin')!=dict(orderedSource=field,kind=kind) or _literal_store_if_arm(wrapper,graph,budget)!=2:
                return None
            if wrapper['args'][2:]!=[checked[1],checked[1]]:
                return None
            load=nodes[checked[1]]
            if load['op']!='checked_load' or load['args'][0]!=equality[1]:
                return None
            if is_result:
                test=nodes[equality[1]]
                if test['op']!='binary' or test['type']!='_Bool' or test.get('origin')!=dict(sourceEffectDemand=field) or load['args'][1:]!=[1,effect]:
                    return None
                if load.get('origin')!=dict(orderedSource=field,sourceSite=original[field]['site'],failureOpcode=73):
                    return None
            elif load.get('origin',{}).get('sourceEffectField')!=field:
                return None
            if nodes[equality[1]]['args']!=['==',effect,effect] or not original_guard(checked[1]):
                return None
            return root
        def counter_schedule(actual):
            # Derive the payload path from the checked stage, independently
            # of the emitter's choice of registers or its occurrence cache.
            if _full is None or actual[5:7]!=(2,NONE) or actual[4]>=boundary:return None
            budget.charge(16)
            effect=actual[4];root_id=actual[7]
            if not 0<=root_id<count:return None
            root=row(root_id);wrapper=nodes[effect]
            if (root[:3]!=(source_stage,effect,number) or root[23]!=1
                or wrapper.get('origin')!=dict(orderedSource=effect,kind='diagnostic')
                or _literal_store_if_arm(wrapper,graph,budget)!=2 or wrapper['args'][2]!=wrapper['args'][3]):
                return None
            stage=_full['stages'][source_stage];original=stage['stage']['graph']['nodes']
            call=original[effect]
            if call['op']!='diagnostic' or original[call['args'][1]]['op']!='effect_field':return None
            adapter=stage['adapter'];joined=adapter.effects[effect]['outputs'].get('count')
            if joined is None or nodes[joined]['op']!='store_if':return None
            target=actual[1]
            if target!=joined:
                if (nodes[joined]['args'][0]!=target or nodes[target]['op']!='cast'
                    or nodes[target]['args']!=['Truth',call['args'][0]]):return None
            if nodes[target].get('origin',{}).get('sourceOperator')!='diagnostic':return None
            # Descend through the unconditional arm and success edges only.
            parent=root_id;child=wrapper['args'][2]
            for index in range(len(adapter.rewrites[effect]['guards'])+1):
                budget.charge(16)
                candidate=first[parent]
                if candidate==NONE:return None
                if row(candidate)[1]!=child:candidate=sibling[candidate]
                if candidate==NONE or candidate<=parent:return None
                fact=row(candidate)
                if (fact[:3]!=(source_stage,child,number) or fact[3:8]!=actual[3:8]
                    or fact[8]!=parent or fact[23]!=1 or fact[17]>root[17]):return None
                if child==joined:
                    if index!=len(adapter.rewrites[effect]['guards']):return None
                    if target==joined:
                        if fact!=actual:return None
                    elif actual[8]!=candidate or first[candidate]==NONE or row(first[candidate])!=actual:
                        return None
                    return root if root[3]==0 else diagnostic_schedule(root)
                load=nodes[child]
                if (load['op']!='checked_load' or load.get('origin',{}).get('orderedSource')!=effect
                    or load['args'][1]!=1 or not original_guard(child)):return None
                parent=candidate;child=load['args'][2]
            return None

        def persistent_available(actual,demand):
            if allow_phi and actual[3]==4:
                parent=actual[8]
                if (parent!=NONE and actual[5]==2 and actual[7]<parent and actual[4]<boundary
                    and nodes[actual[4]]['type']in('source_effect','void') and nodes[row(parent)[1]]['op']=='selected_store'
                    and row(parent)[3:8]==actual[3:8]):
                    # The entire guarded store dominates a later use on success.
                    root=row(actual[7])
                    if root[1]!=actual[4] or root[12]!=NONE:return False
                    actual=root
                else:
                    if actual[1]>=boundary and nodes[actual[1]]['op'] in ('cast','store_if'):
                        actual=counter_schedule(actual)
                    elif _full is not None and nodes[actual[1]]['op']=='bitfield_store':
                        actual=_bitfield_schedule(_full['stages'][source_stage],graph,actual,row,count,
                            boundary,source_stage,number,context_parent,budget)
                    else:
                        actual=diagnostic_schedule(actual)
                    if actual is None:return False
            if not allow_phi or actual[1]>=boundary or actual[3]!=0 or actual[8]!=context_parent:return False
            source=actual[1];definition=actual[4];position=actual[5]
            if not 0<=definition<len(blocks)or not 0<=position<len(blocks[definition]['code']):return False
            if blocks[definition]['code'][position]!=source:return False
            context=source_context(demand)
            if not availability.dominates(definition,context):return False
            if definition!=context:return True
            anchor=demand
            while anchor[3]==4:budget.charge();anchor=row(anchor[7])
            ordinal=anchor[5]if anchor[3]==0 else len(blocks[context]['code'])
            return position<ordinal
        def child_records(at,borrow=False,read_prefix=False,payload_read=False):
            value=row(at);source=value[1];node=nodes[source];branch=allow_phi and value[3]==1 and value[8]==context_parent;literal_arm=_literal_store_if_arm(node,graph,budget)if allow_lazy and not borrow else None;children=(source,)if branch or borrow else (node['args'][0],node['args'][literal_arm])if literal_arm is not None else (node['args'][0],)if node['op']=='selected_store' else ()if _full is not None and node['op'] in ('effect_pointer','aggregate_initializer') else tuple(_children(node));answer=[];fresh=first[at];limit=at+1;cursor=value[15];current=value[10]
            if _full is not None and not(branch or borrow)and literal_arm is None and node['op']!='selected_store':
                selected_children=[]
                with _claim_children(claim,source,node)as source_children:
                    limit_ports=len(node['args'][0]) if node['op']=='aggregate_initializer' else 3
                    for child in source_children:
                        need(len(selected_children)<limit_ports,'Bounded original operand incidence')
                        selected_children.append(child)
                children=tuple(selected_children)
            guarded=allow_guard and not borrow and node['op']in('checked_load','checked_store','aggregate_store');lazy=allow_lazy and not borrow and node['op']=='store_if'and literal_arm is None;arm_exits=[]
            for port,child in enumerate(children):
                need(type(child)is int and 0<=child<n,'Original source operand namespace')
                expected_anchor=(4,source,literal_arm,NONE,at)if literal_arm is not None and port==1 else value[3:8]
                if lazy:
                    need(node['args'][1]==1 and nodes[children[0]]['type']in('bool','_Bool'),'Original BOOL equality selector; no integer truth relabeling')
                    if port==1:
                        selector=register(answer[0]);support=value[19];prefix=program.row('blocks',current);comparison=program.row('instructions',support)
                        need(support==cursor and comparison==(60,comparison[1],selector,selector,NONE,0)and program.type(comparison[1])==3 and program.instruction_blocks[support]==current,'Exact actual-read BOOL support check of the original selector')
                        ready,failure=prefix[7:9]
                        need(prefix[1]+prefix[2]==support+1 and prefix[5:7]==(2,comparison[1])and ready!=failure and ready!=current and failure!=current,'Source BOOL support branches before original arm choice')
                        need(all(0<=target<program.count('blocks')and program.row('blocks',target)[0]==number for target in(ready,failure)),'Actual-read support regions remain function-owned')
                        failed=program.row('blocks',failure);ordinal=value[18];real=program.row('instructions',ordinal);boolean=program.row('instructions',ordinal+1)
                        need(failed[1:3]==(ordinal,2)and failed[4]==0 and failed[5]==2 and failed[7:9]==(failure,failure),'Unused selector failure cannot be deferred through a pure join')
                        need(real[0]==16 and real[3:]==(NONE,NONE,0)and program.type(real[1])==1 and program.constant(real[2])==(1,0xbff0000000000000)and boolean==(10,failed[6],real[1],NONE,NONE,0)and program.type(boolean[1])==3,'Source-support failure retains the qualified DOMAIN poison template')
                        need(program.instruction_blocks[ordinal]==program.instruction_blocks[ordinal+1]==failure and support<ordinal and ordinal+2<=value[16],'Read-support instructions belong to the exact original selector demand')
                        mark(support);mark(ordinal);mark(ordinal+1);seen_blocks[ready]=seen_blocks[failure]=1
                        current=ready;prefix=program.row('blocks',ready);cursor=ordinal+2
                        need(prefix[1:3]==(cursor,0)and prefix[4]==0 and prefix[5:9]==(2,selector,value[20],value[21]),'Only read-ready control selects the original true/false arms')
                    elif port==2:
                        arm=program.row('blocks',current);need(arm[1]+arm[2]==cursor and arm[5:9]==(1,NONE,value[22],NONE),'True payload exits to its simultaneous original join');arm_exits.append(current)
                    if port in(1,2):
                        current=value[19+port];start=program.row('blocks',current)[1];need(start>=cursor,'Deterministic original lazy arm demand order');cursor=start
                        expected_anchor=(4,source,port+1,NONE,at)
                if guarded and port==1:
                    need(len(children)==2 and nodes[children[0]]['type']in('bool','_Bool'),'Original typed scalar-initialization predicate before payload')
                    predicate=register(answer[0]);prefix=program.row('blocks',current);failure=value[21];failed=program.row('blocks',failure);ordinal=value[18]
                    need(prefix[1]+prefix[2]==cursor and prefix[5:9]==(2,predicate,value[20],failure),'Predicate is read at the exact source split before payload')
                    need(failed[1]==ordinal and failed[2]==2 and failed[4]==0 and failed[5]==2 and failed[7:9]==(failure,failure),'Nondeferrable source failure is the two-instruction poisoned self-branch')
                    real=program.row('instructions',ordinal);boolean=program.row('instructions',ordinal+1)
                    need(real[0]==16 and real[3:]==(NONE,NONE,0)and program.type(real[1])==1 and program.constant(real[2])==(1,0xbff0000000000000),'Failure LN(-1) retains source DOMAIN rather than physical model status')
                    need(boolean==(10,failed[6],real[1],NONE,NONE,0)and program.type(boolean[1])==3,'Failure BOOL poison is the branch actual read')
                    need(program.instruction_blocks[ordinal]==program.instruction_blocks[ordinal+1]==failure and cursor<=ordinal and ordinal+2<=value[16],'Failure instructions belong to the exact demand interval')
                    mark(ordinal);mark(ordinal+1);cursor=ordinal+2;current=value[20]
                    need(program.row('blocks',current)[1]==cursor,'Payload success region begins after the source failure template')
                if fresh!=NONE and row(fresh)[1]==child:
                    found=fresh;actual=row(found);need(actual[8]==at and actual[3:8]==expected_anchor and actual[10]==current and cursor<=actual[15]and actual[17]<=value[16],'Ordered child executes only in its original source arm and target region')
                    cursor=actual[17];current=actual[11];limit=stop[found];fresh=sibling[found]
                else:
                    found=heads[child]
                    while found!=NONE:
                        budget.charge();actual=row(found);leaf=nodes[child]['op']in('entry_cell','constant')
                        same_block=actual[10]==actual[11]==current
                        if port==1 and actual[8]==at and actual[11]==current and diagnostic_schedule(actual) is not None:
                            same_block=True
                        if guarded and port==1 and actual[8]==answer[0] and value[20]==current and actual[3:8]==expected_anchor and diagnostic_schedule(actual) is not None:
                            predicate_row=row(answer[0])
                            if predicate_row[8]==at and predicate_row[11]==actual[11] and nodes[source]['args']==[predicate_row[1],1,child] and nodes[predicate_row[1]].get('origin')==dict(sourceEffectDemand=actual[4]):
                                same_block=True
                        phi_state=allow_phi and actual[3]==3 and actual[5]==NONE
                        direct_edge=allow_phi and edge_source[current]!=NONE and actual[11]==control['finalSourceBlocks'][edge_source[current]]and child<boundary and source_context(actual)==edge_source[current]
                        ready=actual[17]<=cursor and found<limit and found!=at
                        if phi_state:ready=phi_available(actual,value)
                        persistent_source=allow_phi and persistent_available(actual,value)
                        if persistent_source and child<boundary:ready=True
                        elif allow_phi and not leaf and not phi_state and actual[1]<boundary and actual[3]==0 and actual[8]==context_parent:ready=False
                        same=actual[0:3]==(source_stage,child,number)and ready and(same_block or allow_guard and leaf and global_leaf_outputs(actual)or phi_state or direct_edge or persistent_source)
                        persistent=child<boundary
                        if same and(actual[3:8]==expected_anchor or leaf or persistent or phi_state or direct_edge or persistent_source):break
                        found=previous[found]
                    need(found!=NONE,'Reused operand has an earlier completed same-anchor/snapshot/block definition')
                answer.append(found)
            if node['op']=='selected_store':
                need(register(answer[0])!=NONE,'Selected store pointer is evaluated')
                for _,version in node['args'][1]:
                    need(fresh!=NONE,'Each store invalidates and redefines every conditional version')
                    actual=row(fresh)
                    need(actual[1]==version and actual[8]==at and actual[3:8]==value[3:8] and actual[12]!=NONE
                        and actual[10]==current and cursor==actual[15] and actual[17]<=value[16],
                        'Each cell is evaluated once in exact order after the address guard')
                    cursor=actual[17];current=actual[11];fresh=sibling[fresh]
            if lazy:
                arm=program.row('blocks',current);need(arm[1]+arm[2]==cursor and arm[5:9]==(1,NONE,value[22],NONE),'False payload exits to the same original join');arm_exits.append(current)
                current=value[22];start=program.row('blocks',current)[1];need(start>=cursor,'Lazy join follows both static arm demand intervals');cursor=start
            if payload_read:need(cursor<value[16],'Original STRING payload read has a nonempty own span after its children')
            continuation=program.instruction_blocks[value[19]]if branch or read_prefix else program.instruction_blocks[cursor]if payload_read else value[11]
            need(fresh==NONE and current==continuation,'Original child continuation at occurrence '+str(at)+' source '+str(source))
            return children,tuple(answer),cursor,tuple(arm_exits)
        def zero(target):return program.constant(target)==(1,0)
        def tree(target,expression,operands,column,result,begin,end,current,depth=0):
            need(depth<64,'Bounded generic local derivative expression');tag=expression[0]
            if tag=='operand':return target==register(operands[expression[1]])
            if tag=='tangent':
                expected=tangent(operands[expression[1]],column);return zero(target)if expected==NONE else target==expected
            if tag=='result':return target==result
            if tag=='bits':return program.constant(target)==(1,int(expression[1],16))
            opcode={'negative':3,'log':16,'pow':67,'+':44,'-':45,'*':46,'/':47}.get(tag);actual=definition(target)
            if opcode is None or actual is None or actual[0]!=opcode or actual[4]!=NONE:return False
            mark_register(target,begin,end,current)
            return tree(actual[2],expression[1],operands,column,result,begin,end,current,depth+1)and(actual[3]==NONE if len(expression)==2 else tree(actual[3],expression[2],operands,column,result,begin,end,current,depth+1))
        for at in selected():
            value=row(at);source=value[1];node=nodes[source];op,ty,args=node['op'],node['type'],node['args'];dst=value[12];current=value[11];begin,primal_end,end=value[15:18]
            if ty=='string':need(not flags[source]and value[9]==0 and value[13]==value[14]==NONE,'STRING state carries no numeric finite premise or raw tangent')
            if _full is not None and op=='entry_cell'and node.get('origin',{}).get('input')==11 and flags[source]:
                need(_full['register_owner'][dst]in(NONE,at),'Original inherited input has one occurrence recipe owner');_full['register_owner'][dst]=at
                prior=_full['prior_by_source'][(source_stage,source)];getter_at=_full['getter_by_prior'].get(at)
                need(getter_at is not None,'Every source-demanded prior flag has its exact earlier getter child')
                publication=_full['parameter_public'][(prior[2],prior[4])]
                _prior_clone_join(program,_full['stages'],_full['claims'],_full['roots'],prior,occurrences,at,getter_at,_full['controls'][(prior[2],number,at)],_full['controls'][(prior[2],prior[2],NONE)],publication,budget,consume=mark)
                seen_blocks[value[10]]=seen_blocks[value[11]]=1;continue
            if _full is not None and value[3]==2 and value[8]==context_parent:
                root=_full['roots'][source_stage][value[5]];status=root.kind in('RETURN','STATUS');children,operands,own_begin,arm_exits=child_records(at,borrow=True,read_prefix=status)
                need(len(operands)==1 and value[12:15]==row(operands[0])[12:15]and own_begin==primal_end,'Original root transfers its exact computed payload/flag/raw destinations')
                if status:
                    regions=_terminal_status_codec(program,value,budget,consume=mark)
                    for block in regions:seen_blocks[block]=1
                else:need(primal_end==end and all(field==NONE for field in value[18:23]),'A parameter/root transfer adds no forced read or hidden control')
                block=value[4];need(block<nb and block_targets[block]==value[10]and block_ends[block]<=begin,'Original complete-manifest root demand preserves its source continuation')
                block_targets[block]=value[11];block_ends[block]=end;continue
            if allow_phi and value[3]==3 and value[5]==NONE:
                mask=0
                if _claim_activity(claim,source,budget)is not None:
                    with _claim_phi_arms(claim,source,node)as arms:
                        for ordinal,pred,payload in arms:
                            activity=_claim_activity(claim,payload,budget);need(activity is not None,'Projected phi is closed over its admitted payloads');mask|=activity
                need(value[9]==mask,'Original phi activity includes all admitted full-args predecessors')
                need(program.type(dst)==TYPES[ty]and program.phi_blocks[dst]==current,'Original simultaneous phi head primitive')
                if flags[source]:need(program.type(value[13])==3 and program.phi_blocks[value[13]]==current,'Demanded phi validity is simultaneous source state')
                else:need(value[13]==NONE,'No invented phi finite premise')
                continue
            channel=channel_record(source)
            if channel is not None:
                children,operands,own_begin,_=child_records(at)
                need(not flags[source] and own_begin==primal_end==end,'No numeric FILE instruction')
                if op=='entry_cell':
                    need(not children and begin==end,'No invented entry operands')
                else:
                    need(children==(args[0],args[2]) and register(operands[0])!=NONE and row(operands[1])[12]==NONE,
                        'Channel read demands exact checked payload')
                    if args[2]>=boundary:need(row(operands[1])[8]==at,'Ordered FILE guard cannot be shared')
                continue
            if op=='builtin' and args[0]=='fprintf':
                need(_full is not None and value[3]==0 and value[8]==context_parent and source<boundary
                    and value[9]==0 and value[13]==value[14]==NONE and not flags[source]
                    and _claim_activity(claim,source,budget)is None,'Original unprojected scheduled stream call')
                length=stream_length(source)
                children,operands,own_begin,_=child_records(at)
                need(children==tuple(args[1]) and len(children)==2 and channel_record(children[0])[0]==children[0]
                    and row(operands[0])[12]==NONE and row(operands[0])[3]==0 and operands[0]<at
                    and program.type(register(operands[1]))==4 and program.type(dst)==2,
                    'Original ordered read and initialized literal operands')
                need(own_begin+1==primal_end==end and mark_register(dst,own_begin,end,current)==own_begin,
                    'Exactly one successful int definition after both demands')
                copy=program.row('instructions',own_begin)
                need(copy==(12,dst,copy[2],NONE,NONE,0) and program.constant(copy[2])==(2,length),
                    'Exact literal formatted byte count')
                continue
            transport=snapshot_binding(source)
            if transport is not None:
                role,statement,operand,tag=transport
                need(not flags[source],'No snapshot validity flag')
                children,operands,own_begin,_=child_records(at,read_prefix=role=='address')
                if role=='initializer':
                    need(children==tuple(args[0]) and own_begin==primal_end==end,
                        'Exact ordered initializer operands without a numeric root')
                    continue
                if role=='address':
                    need(children==(operand,),'Exact original snapshot pointer')
                    _snapshot_address_check(program,value,register(operands[0]),tag,own_begin,number,budget,mark)
                    continue
                need(own_begin==primal_end==end and children==((operand,) if role=='copy' else (args[0],operand)),
                    'Only the original snapshot payload is transferred')
                child=row(operands[-1])
                need(child[12:15]==(NONE,NONE,NONE),'Aggregate cannot be replaced by a primitive')
                if operand<boundary:
                    binding=snapshot_binding(operand)
                    need(binding is not None and binding[0]in('capture','copy','initializer')
                        and persistent_available(child,value) and operands[-1]<at and child[17]<=begin,
                        'Earlier dominating private snapshot definition')
                    authority=_full['stages'][source_stage]['original']['nodes']
                    need(nodes[operand]['type']==authority[statement]['type'] if role=='copy'
                        else authority[statement]['op']=='aggregate_store' and authority[statement]['args'][2]==operand,
                        'Exact snapshot assignment')
                else:
                    need(child[8]==at and snapshot_binding(operand)[1]==statement,
                        'Exact checked snapshot payload')
                continue
            if ty in('source_effect','void') and op in('store_if','checked_load','selected_store'):
                children,operands,own_begin,arm_exits=child_records(at)
                need(not flags[source] and own_begin==primal_end==end,'No instruction or validity owned by a write link')
                if op!='selected_store':
                    need(children==(args[0],args[2]) and register(operands[0])!=NONE and row(operands[1])[8]==at
                        and row(operands[1])[12]==NONE,'The exact guarded effect payload executes here')
                continue
            children,operands,own_begin,arm_exits=child_records(at,payload_read=ty=='string'and op in('move','cast','checked_load'));regs=tuple(register(item)for item in operands);types=tuple(nodes[child]['type']for child in children)
            if op=='cast'and ty=='void':
                need(not flags[source]and children==(args[1],)and len(regs)==1 and regs[0]!=NONE
                    and own_begin==primal_end==end,'Discard consumes its exact child and owns no instructions')
                if row(operands[0])[8]==at:
                    earlier=previous[operands[0]]
                    while earlier!=NONE:
                        budget.charge()
                        need(not persistent_available(row(earlier),value),
                            'Discard must reuse an available scheduled operand without reevaluation')
                        earlier=previous[earlier]
                continue
            if allow_phi and value[3]==1 and value[8]==context_parent:
                need(len(operands)==1 and value[12:15]==row(operands[0])[12:15]and own_begin==primal_end,'Original branch read borrows one available predicate without redefining it')
                boolean=ty in('bool','_Bool');need(ty in('double','int','unsigned int','bool','_Bool')and value[19]==primal_end and value[18]==primal_end+1 and end==value[18]+(2 if boolean else 3),'Exact original typed branch support-read interval')
                prefix_block=program.instruction_blocks[value[19]];prefix=program.row('blocks',prefix_block);support=program.row('instructions',value[19])
                need(support==((60 if boolean else 58 if ty=='double'else 57),support[1],dst,dst,NONE,0)and program.type(support[1])==3 and prefix[1]+prefix[2]==primal_end+1 and prefix[5:7]==(2,support[1]),'Original typed branch actual-read self-comparison before successor choice')
                ready,failure=prefix[7:9];need(ready==current and ready!=failure and ready!=prefix_block and failure!=prefix_block,'Original branch read-support regions do not alias')
                failed=program.row('blocks',failure);invalid=program.row('instructions',value[18]);truth=program.row('instructions',value[18]+1)
                need(failed[0]==number and failed[1:3]==(value[18],2)and failed[4]==0 and failed[5]==2 and failed[7:9]==(failure,failure),'Original poisoned branch read cannot defer through a pure join')
                need(invalid[0]==16 and invalid[3:]==(NONE,NONE,0)and program.type(invalid[1])==1 and program.constant(invalid[2])==(1,0xbff0000000000000)and truth==(10,failed[6],invalid[1],NONE,NONE,0)and program.type(truth[1])==3,'Qualified source DOMAIN failure template, no fabricated MODEL_STATUS')
                need(program.instruction_blocks[value[18]]==program.instruction_blocks[value[18]+1]==failure and program.row('blocks',ready)[1:3]==(value[18]+2,0 if boolean else 1),'Branch failure/ready instruction geometry')
                if not boolean:
                    bridge=program.row('instructions',end-1);need(bridge==((10 if ty=='double'else 9),bridge[1],dst,NONE,NONE,0)and program.type(bridge[1])==3 and program.instruction_blocks[end-1]==ready,'Original word/REAL truth bridge follows its support read');mark(end-1)
                need(block_targets[value[4]]==prefix_block and block_ends[value[4]]<=begin,'Read witness follows the original scheduled source definitions')
                block_targets[value[4]]=current;block_ends[value[4]]=end;seen_blocks[failure]=seen_blocks[current]=1
                mark(value[19]);mark(value[18]);mark(value[18]+1);continue
            size_word=sizes is not None and sizes[source]!=0
            if size_word:need(value[9]==0 and value[13]==NONE and not flags[source],'K19 has no tangent or finite flag')
            need(ty in TYPES and program.type(dst)==(4 if size_word else TYPES[ty]),'Original primitive occurrence type')
            # FIXME(INCOMPLETE_IMPLEMENTATION): Guard/lazy/phi/effect scheduling
            # and prior snapshots must join the original checker; this component
            # refuses those source constructs rather than pre-evaluating a read.
            if op in('phi','cell_phi')or op=='store_if'and not allow_lazy or op in('checked_load','checked_store','aggregate_store')and not allow_guard or op not in('constant','entry_cell','uninitialized','source_nan','move','aggregate_copy','cast','binary','unary','builtin','bitfield_store','checked_load','checked_store','aggregate_store','store_if'):
                raise Refusal('export-occurrence-incomplete','Pure occurrence component cannot qualify original control/effect '+op)
            string_compare=op=='binary'and types==('string','string')
            if string_compare:need(ty in('bool','_Bool')and args[0]in('==','!=')and not flags[source],'Only defined original STRING equality/inequality comparison without AD allocation is qualified')
            string_cast=op=='cast'and ty=='string'
            if string_cast:need(types==('string',)and args[0]in('NoOp','Assignment','LValueToRValue','BitCast'),'Only original same-STRING casts preserve typed content')
            truth_cast=op=='cast'and args[0]=='Truth'and ty in('bool','_Bool')and types[0]in('double','int','unsigned int','bool','_Bool')
            integer=not(string_compare or truth_cast or string_cast)and(op=='bitfield_store'or op in('binary','unary')and ty!='double'or op=='cast'and not(ty==types[0]=='double'and args[0]in('NoOp','Assignment','LValueToRValue')))
            projected=_claim_activity(claim,source,budget)is not None;raw_mask=0
            if projected and ty!='string':
                # Scalar child cursors end before any decoded AD record query.
                activity_children=[]
                with _claim_children(claim,source,node)as child_cursor:
                    for child in child_cursor:need(len(activity_children)<3,'Bounded typed scalar operand count');activity_children.append(child)
                for child in activity_children:
                    activity=_claim_activity(claim,child,budget);need(activity is not None,'Projected scalar is closed over its qualified operands');raw_mask|=activity
            if op=='entry_cell':
                if _full is not None:
                    inputs[source]=_source_input(program,_full['stages'][source_stage],source,dst,number,_full['parameter_public'],budget)
                    need(_full['register_owner'][dst]in(NONE,at),'Original input has one exact occurrence recipe owner');_full['register_owner'][dst]=at
                need(source in inputs and(_full is not None or inputs[source][0]!=11)and not(inputs[source][0]==1 and inputs[source][2]!=NONE)and program.input(dst)==(number,dst,*inputs[source],0),'Exact qualified source input recipe and original snapshot')
                if projected:raw_mask=1<<inputs[source][1]if inputs[source][0]==10 else 0
            need(value[9]==raw_mask,'Independent projected source/raw algebra; nonprojected rows allocate no tangents')
            if allow_lazy and op=='store_if':
                literal_arm=_literal_store_if_arm(node,graph,budget)
                if literal_arm is None:
                    need(len(operands)==3 and types[1:]==(ty,ty)and own_begin==primal_end==end,'Original lazy join has simultaneous values without an invented eager SELECT')
                    expected_phi_edges+=_lazy_occurrence_phi(program,dst,current,(dst,arm_exits[0],regs[1],0),(dst,arm_exits[1],regs[2],0),budget)
                else:
                    need(len(operands)==2 and types[0]in('bool','_Bool')and types[1]==ty and own_begin+1==primal_end and definition(dst)==(12,dst,regs[1],NONE,NONE),'Exact original literal-selected payload copy without reading its other arm')
                    mark_register(dst,own_begin,primal_end,current)
            elif op=='constant':
                kind=4 if size_word else TYPES[ty]
                if kind==4:
                    literal=program.constant(dst);need(type(args[0])is str and literal is not None and literal[0]==4,'Defined original STRING literal constant')
                    encoded=args[0].encode('utf8');budget.charge(len(encoded));offset,length=literal[1]&NONE,literal[1]>>32
                    need(length==len(encoded)and value[9]==0 and value[13]==NONE,'Exact UTF8 literal length without NUL or numeric/raw conversion')
                    for position,byte in enumerate(encoded):need(program.row('strings',offset+position)[0]==byte,'Original literal byte incidence')
                    bits=literal[1]
                elif ty=='unsigned long':bits=structural_bits(node,budget)
                else:
                    number_value=float(args[0])if kind==1 else int(args[0]);bits=struct.unpack('<Q',struct.pack('<d',number_value))[0]if kind==1 else number_value&((1<<64)-1)
                if ty=='unsigned int':
                    need(0<=number_value<2**32,'Original U32 literal domain');bits=(number_value if number_value<2**31 else number_value-2**32)&((1<<64)-1)
                if kind==1 and node.get('literalBits')is not None:need(int(node['literalBits'],16)==bits,'Original literal bits/args identity')
                need(program.constant(dst)==(kind,bits)and own_begin==primal_end,'Exact source constant has no invented instruction')
            elif op=='entry_cell':need(own_begin==primal_end,'Authenticated input has no invented instruction')
            elif ty=='string'and op=='uninitialized':
                need(own_begin+3==primal_end==end,'UNINIT STRING has exactly its three-instruction deferred state codec')
                invalid=program.row('instructions',own_begin);truth=program.row('instructions',own_begin+1);selected=program.row('instructions',own_begin+2);empty=program.constant(selected[3])
                need(invalid[0]==16 and invalid[3:]==(NONE,NONE,0)and program.type(invalid[1])==1 and program.constant(invalid[2])==(1,0xbff0000000000000),'UNINIT STRING originates in source DOMAIN poison')
                need(truth[0]==10 and truth[2:]==(invalid[1],NONE,NONE,0)and program.type(truth[1])==3,'UNINIT STRING uses that exact poisoned BOOL')
                need(selected==(74,dst,truth[1],selected[3],selected[3],0)and empty is not None and empty[0]==4 and empty[1]>>32==0,'The poisoned STRING SELECT cannot expose its defined empty arms as successful UNINIT')
                for register_ in(invalid[1],truth[1],dst):mark_register(register_,own_begin,primal_end,current)
            elif ty=='string'and op in('move','cast','checked_load'):
                need(allow_guard,'Actual STRING read requires checked nondeferrable control regions')
                payload=regs[1]if op=='checked_load'else regs[0]
                need(types in(('bool','string'),('_Bool','string'))if op=='checked_load'else types==('string',),'Original actual STRING read operand types')
                need(own_begin+4==primal_end==end,'An actual STRING read owns its four-instruction nondeferrable codec')
                support=program.row('instructions',own_begin);prefix_block=program.instruction_blocks[own_begin];prefix=program.row('blocks',prefix_block)
                need(support==(59,support[1],payload,payload,NONE,0)and program.type(support[1])==3 and prefix[0]==number and prefix[1]+prefix[2]==own_begin+1 and prefix[5:7]==(2,support[1]),'Original STRING self-read precedes its ready/failure split')
                ready,failure=prefix[7:9];need(ready==current and ready!=failure and ready!=prefix_block and failure!=prefix_block and all(0<=block<nt and program.row('blocks',block)[0]==number for block in(ready,failure)),'STRING read support has distinct function-owned regions')
                failed=program.row('blocks',failure);invalid=program.row('instructions',own_begin+1);truth=program.row('instructions',own_begin+2);copy=program.row('instructions',own_begin+3);ready_row=program.row('blocks',ready)
                need(failed[1:3]==(own_begin+1,2)and failed[4]==0 and failed[5]==2 and failed[7:9]==(failure,failure),'STRING read failure cannot defer through a common successor')
                need(invalid[0]==16 and invalid[3:]==(NONE,NONE,0)and program.type(invalid[1])==1 and program.constant(invalid[2])==(1,0xbff0000000000000)and truth==(10,failed[6],invalid[1],NONE,NONE,0)and program.type(truth[1])==3,'STRING support failure preserves DOMAIN without physical MODEL_STATUS')
                need(ready_row[1]==own_begin+3 and ready_row[4]==0 and copy==(12,dst,payload,NONE,NONE,0),'Only the read-ready region copies the exact original STRING payload')
                mark_register(support[1],own_begin,own_begin+1,prefix_block);mark_register(invalid[1],own_begin+1,own_begin+3,failure);mark_register(truth[1],own_begin+1,own_begin+3,failure);mark_register(dst,own_begin+3,primal_end,ready)
                seen_blocks[prefix_block]=seen_blocks[failure]=seen_blocks[ready]=1
            elif truth_cast:
                opcode=10 if types[0]=='double'else 12 if types[0]in('bool','_Bool')else 9
                need(own_begin+1==primal_end and definition(dst)==(opcode,dst,regs[0],NONE,NONE),'Exact original typed Truth-to-BOOL support-preserving codec');mark_register(dst,own_begin,primal_end,current)
            elif string_compare:
                need(own_begin+1==primal_end and definition(dst)==(59 if args[0]=='=='else 63,dst,*regs,NONE),'Exact defined STRING self-comparison instruction');mark_register(dst,own_begin,primal_end,current)
            elif size_word and op=='cast':
                need(types==('unsigned long',) and program.type(regs[0])==4 and own_begin+1==primal_end==end
                     and definition(dst)==(12,dst,regs[0],NONE,NONE),'K19 exact assignment bytes')
                mark_register(dst,own_begin,primal_end,current)
            elif op=='binary' and sizes is not None and any(sizes[child] for child in children):
                authority=_full['stages'][source_stage]
                need(ty=='int' and args[0]=='!=' and types==('unsigned long','unsigned long')
                     and all(sizes[child]==3 for child in children)
                     and node==authority['original']['nodes'][source]==authority['stage']['graph']['nodes'][source]
                     and own_begin+2==primal_end,'K19 original inequality of two checked reads')
                probe=program.row('instructions',own_begin)[1]
                need(program.type(probe)==3 and all(program.type(r)==4 for r in regs)
                     and program.row('instructions',own_begin)==(63,probe,*regs,NONE,0)
                     and program.row('instructions',own_begin+1)==(8,dst,probe,NONE,NONE,0),'K19 non-narrowing comparison')
                mark_register(probe,own_begin,own_begin+1,current)
                mark_register(dst,own_begin+1,primal_end,current)
            elif integer:
                types=checked_operand_types(program,node,nodes,children,regs,budget)
                check_integer(program,node,regs,types,dst,own_begin,primal_end,budget,consume=mark)
            elif op in('uninitialized','source_nan'):
                invalid=definition(dst)
                if ty!='double':
                    need(invalid is not None and invalid[0]==(10 if TYPES[ty]==3 else 6)and invalid[3:]==(NONE,NONE),'Typed deferred invalid payload')
                    mark_register(dst,own_begin,primal_end,current);invalid=definition(invalid[2])
                need(invalid is not None and invalid[0]==16 and invalid[3:]==(NONE,NONE)and program.constant(invalid[2])==(1,0xbff0000000000000),'Source invalidity is deferred poison, not numeric zero')
                mark_register(invalid[1],own_begin,primal_end,current)
            else:
                if op in('move','aggregate_copy'):expected=(12,dst,regs[0],NONE,NONE)
                elif op in('checked_load','checked_store','aggregate_store'):expected=(12,dst,regs[1],NONE,NONE)
                elif op=='cast':need(types==(ty,)and ty=='double','Original same-REAL cast');expected=(12,dst,regs[0],NONE,NONE)
                elif op=='binary':need(args[0]in REAL and types==('double','double'),'Original ordered REAL operation');expected=(REAL[args[0]],dst,*regs,NONE)
                elif op=='unary':need(ty=='double'and args[0]in('+','-')and types==('double',),'Original REAL unary sign');expected=(12 if args[0]=='+'else 3,dst,regs[0],NONE,NONE)
                else:
                    if args[0]in('isfinite','__inline_isfinited','__builtin_isfinite'):expected=(8,dst,row(operands[0])[13],NONE,NONE)
                    else:
                        opcode={'sqrt':13,'exp':14,'log':16,'atan':27,'pow':67}.get(args[0]);need(opcode is not None and tuple(args[2])==types and ty=='double','Original elementary REAL signature');expected=(opcode,dst,regs[0],regs[1]if len(regs)>1 else NONE,NONE)
                need(definition(dst)==expected and own_begin+1==primal_end,'Exact original pure primal operation after child demands');mark_register(dst,own_begin,primal_end,current)
            flag_end=primal_end;flag=value[13]
            if not flags[source]:need(flag==NONE,'No invented forward validity premise')
            elif allow_lazy and op=='store_if':
                need(program.type(flag)==3 and all(program.type(row(item)[13])==3 for item in operands[1:]),'Original selected payload flags are defined BOOL values')
                if _literal_store_if_arm(node,graph,budget)is None:expected_phi_edges+=_lazy_occurrence_phi(program,flag,current,(flag,arm_exits[0],row(operands[1])[13],0),(flag,arm_exits[1],row(operands[2])[13],0),budget)
                else:
                    flag_end=primal_end+1;need(definition(flag)==(12,flag,row(operands[1])[13],NONE,NONE),'Exact original literal-selected flag copy');mark_register(flag,primal_end,flag_end,current)
            elif op in('constant','entry_cell','source_nan'):
                if op=='entry_cell':need(inputs[source][0]!=11 and not(inputs[source][0]==1 and inputs[source][2]!=NONE),'Prior/fallback finite premise is unfinished')
                need(program.constant(flag)==(3,0 if op=='source_nan'else 1),'Exact source finite/nonfinite leaf flag')
            else:
                need(program.type(flag)==3 and program.definitions[flag]>=primal_end,'Actual source forward flag definition')
                flag_end=program.definitions[flag]+1;exponent=None
                if op=='builtin'and args[0]=='pow'and nodes[children[1]]['op']=='constant'and nodes[children[1]]['type']=='double':
                    number_value=float(nodes[children[1]]['args'][0])
                    if math.isfinite(number_value)and number_value.is_integer():exponent=struct.pack('>d',number_value).hex()
                check_forward(program,node,regs,types,((NONE,row(operands[1])[13])if op in('checked_load','checked_store','aggregate_store')else tuple(row(item)[13]for item in operands)),dst,flag,primal_end,flag_end,budget,integer_exponent_bits=exponent,consume=mark)
            rule=claim.nodes[source].local_rule if projected else None
            for column in range(11):
                target=tangent(at,column)
                if target==NONE:continue
                if allow_lazy and op=='store_if'and _literal_store_if_arm(node,graph,budget)is None:
                    expected_phi_edges+=_lazy_occurrence_phi(program,target,current,(target,arm_exits[0],tangent(operands[1],column),0),(target,arm_exits[1],tangent(operands[2],column),0),budget,zero_missing=True);continue
                actual=definition(target);need(actual is not None and actual[:2]==(12,target)and actual[3:]==(NONE,NONE),'Original raw tangent barrier')
                mark_register(target,flag_end,end,current)
                if allow_lazy and op=='store_if':
                    expected=tangent(operands[1],column);need(zero(actual[2])if expected==NONE else actual[2]==expected,'Literal-selected raw tangent copy preserves every original raw column')
                elif op=='entry_cell':need(program.constant(actual[2])==(1,0x3ff0000000000000 if inputs[source]==(10,column,NONE)else 0),'Exact raw unit column')
                elif op in('uninitialized','source_nan'):need(actual[2]==dst,'Invalid tangent payload remains invalid')
                elif op in('move','aggregate_copy','checked_load','checked_store','aggregate_store'):
                    expected=tangent(operands[1]if op in('checked_load','checked_store','aggregate_store')else operands[0],column);need(zero(actual[2])if expected==NONE else actual[2]==expected,'Same guarded occurrence payload tangent')
                elif integer or truth_cast or op=='binary'and ty=='_Bool'or op=='builtin'and args[0]in('isfinite','__inline_isfinited','__builtin_isfinite'):
                    if (integer or truth_cast)and rule is not None:
                        need(op=='cast','Qualified discrete local primitive')
                        operation='cast_to_real'if ty=='double'else'cast_to_i32'if ty=='int'else'cast_to_bool'
                        primitive=Primitive('source-node:'+str(source)+':'+repr(tuple(node['site'])if type(node['site'])is list else node['site']),operation,tuple(Operand('source-node:'+str(child),nodes[child]['type'])for child in children),ty)
                        check_primitive(primitive,rule,budget);need(rule.expression==('bits','0000000000000000'),'Original discrete derivative is zero')
                    need(zero(actual[2]),'Qualified discrete guarded-zero tangent')
                else:
                    operation=args[0]if op in('binary','builtin')else('positive'if args[0]=='+'else'negative')if op=='unary'else'cast_real'
                    bits=None
                    if operation=='pow'and nodes[children[1]]['op']=='constant':
                        exponent=float(nodes[children[1]]['args'][0])
                        if math.isfinite(exponent)and exponent.is_integer()and abs(exponent)<=2**53-1:bits=struct.pack('>d',exponent).hex()
                    primitive=Primitive('source-node:'+str(source)+':'+repr(tuple(node['site'])if type(node['site'])is list else node['site']),operation,tuple(Operand('source-node:'+str(child),nodes[child]['type'])for child in children),ty,bits)
                    check_primitive(primitive,rule,budget)
                    need(tree(actual[2],rule.expression,operands,column,dst,flag_end,end,current),'Same occurrence primal/operand/raw derivative expression')
            need(all(consumed[ordinal]for ordinal in range(own_begin,primal_end))and all(consumed[ordinal]for ordinal in range(primal_end,end)),'No unaccounted own primal/flag/tangent instruction')
        if allow_phi:
            if control['preheader']!=NONE:
                initial_block=control['preheader'];cursor=program.row('blocks',initial_block)[1]
                for declaration in range(phi_count):
                    budget.charge()
                    phi=nodes[phi_nodes[declaration]]
                    if phi['site'][0]!=graph['entry']:continue
                    for ordinal,(pred,payload)in enumerate(phi['args']):
                        budget.charge()
                        if pred is not None:continue
                        at=arm_results[phi_word(phi_offsets,arm_layout,declaration,ordinal,budget)]
                        if at==NONE:
                            at=heads[payload]
                            while at!=NONE:
                                child=row(at);budget.charge()
                                if nodes[payload]['op']in('entry_cell','constant')and child[17]<=cursor and global_leaf_outputs(child):break
                                at=previous[at]
                            need(at!=NONE,'Exact initial payload leaf has an available original definition')
                            arm_results[phi_word(phi_offsets,arm_layout,declaration,ordinal,budget)]=at
                        else:
                            child=row(at);need(child[10]==child[11]==initial_block and child[15]==cursor,'Initial source payloads execute once in original head/full-args order');cursor=child[17]
                initial_row=program.row('blocks',initial_block)
                need(initial_row[1]+initial_row[2]==cursor and initial_row[4]==0 and initial_row[5:9]==(1,NONE,control['sourceBlocks'][graph['entry']],NONE),'Explicit original initial predecessor jumps to the simultaneous entry head')
            for source,body in enumerate(blocks):
                if _full is not None and source not in _full['reached_set']:continue
                ending=body['end'];final=block_targets[source];actual=program.row('blocks',final)
                clone_cut=_full is not None and context_parent!=NONE and source==_full['readiness'][8]
                clone_failure=_full is not None and context_parent!=NONE and ending[0]=='return'and not clone_cut
                need(control['finalSourceBlocks'][source]==final and actual[1]+actual[2]==block_ends[source]+(2 if clone_failure else int(clone_cut)),'Source final target is derived from its actual last demand/read and exact prior continuation')
                if clone_failure:
                    cursor=block_ends[source];invalid=program.row('instructions',cursor);truth=program.row('instructions',cursor+1)
                    need(invalid[0]==16 and program.constant(invalid[2])==(1,0xbff0000000000000)and invalid[3:]==(NONE,NONE,0)and truth==(10,actual[6],invalid[1],NONE,NONE,0)and actual[5:9]==(2,truth[1],final,final),'Non-readiness earlier exit preserves support DOMAIN rather than a successful continuation');mark(cursor);mark(cursor+1);continue
                targets=ending[1:]if ending[0]=='jump'else ending[2:]if ending[0]=='branch'else()
                destinations=[]
                for slot,target in enumerate(targets):
                    edge=control['edgeBlocks'][2*source+slot];destinations.append(control['sourceBlocks'][target]if edge==NONE else edge)
                if ending[0]=='return':expected=(0,NONE,NONE,NONE)if _full is None else(1,NONE,row(context_parent)[11]if clone_cut else _full['epilogues'][number],NONE)
                elif ending[0]=='jump':expected=(1,NONE,destinations[0],NONE)
                else:
                    witness=branch_witness[source];need(witness!=NONE,'Every original branch has its own actual-read witness')
                    condition=row(witness);need(condition[20:22]==tuple(destinations),'Original branch witness preserves the original admitted successor positions')
                    live_destinations=[target for target in destinations if target!=NONE]
                    if len(live_destinations)==1:expected=(1,NONE,live_destinations[0],NONE)
                    else:
                        truth=condition[12]if nodes[condition[1]]['type']in('bool','_Bool')else program.row('instructions',condition[17]-1)[1]
                        expected=(2,truth,*destinations)
                need(actual[5:9]==expected,'Every original successor/return is retained independently of candidate block labels')
            # Resolve each actual source edge in head-source/full-args order. A
            # source payload may have a higher ID or be an available persistent
            # definition; neither case changes its original predecessor identity.
            for source,body in enumerate(blocks):
                ending=body['end'];targets=ending[1:]if ending[0]=='jump'else ending[2:]if ending[0]=='branch'else()
                for slot,target in enumerate(targets):
                    edge=control['edgeBlocks'][2*source+slot]
                    if edge==NONE:continue
                    cursor=program.row('blocks',edge)[1];current=edge
                    start=pred_offsets[source]
                    width=pred_offsets[source+1]-start
                    tag=pred_layout[source]
                    for slot_index in range(width):
                        position=phi_address(start,width,tag,slot_index,budget)
                        declaration=pred_phi[position];ordinal=pred_ordinal[position];phi_source=phi_nodes[declaration];phi=nodes[phi_source]
                        budget.charge()
                        if phi['site'][0]!=target:continue
                        pred,payload=phi['args'][ordinal];need(pred==source,'Independent predecessor CSR incidence')
                        at=arm_results[phi_word(phi_offsets,arm_layout,declaration,ordinal,budget)]
                        if at!=NONE:
                            child=row(at);need(child[10]==current and child[15]==cursor,'Incoming payload starts at the completed original predecessor continuation in full-args order');cursor=child[17];current=child[11]
                        else:
                            at=heads[payload]
                            while at!=NONE:
                                budget.charge();child=row(at);leaf=nodes[payload]['op']in('entry_cell','constant');phi_state=child[3]==3 and child[5]==NONE
                                direct=child[11]==control['finalSourceBlocks'][source]and payload<boundary and source_context(child)==source
                                ready=child[17]<=cursor and(child[11]==current or direct or leaf and global_leaf_outputs(child))
                                demand=(source_stage,payload,number,3,phi_source,ordinal,source,declaration,declaration,child[9],current,current)
                                if phi_state:ready=phi_available(child,demand)
                                elif persistent_available(child,demand):ready=True
                                if ready:break
                                at=previous[at]
                            need(at!=NONE,'Original incoming payload is emitted or independently available on that exact source edge')
                            arm_results[phi_word(phi_offsets,arm_layout,declaration,ordinal,budget)]=at
                    edge_row=program.row('blocks',current)
                    need(control['finalEdgeBlocks'][2*source+slot]==current and edge_row[1]+edge_row[2]==cursor and edge_row[5:9]==(1,NONE,control['sourceBlocks'][target],NONE),'All ordered original incoming demands complete at the actual predecessor jumping to their simultaneous head')
                    need(target_source[current]==NONE and edge_source[current]in(NONE,source)and edge_target[current]in(NONE,target),'Completed edge exit belongs to one original predecessor/head incidence')
                    edge_source[current]=source;edge_target[current]=target;edge_cursor[edge]=edge_cursor[current]=0;seen_blocks[current]=1
            # Per-head predecessor lookup is scratch-backed and cleared only for
            # visited incidences; high-degree heads do not trigger B/P full scans.
            for declaration in range(phi_count):
                source=phi_nodes[declaration];node=nodes[source];head=node['site'][0];target_block=control['sourceBlocks'][head];decl=row(source_definition_block[source])
                # Only stage-reachable predecessors own exits. Keep the full argument index.
                admitted=0
                for ordinal,(pred,payload)in enumerate(node['args']):
                    budget.charge()
                    if pred is not None and _full is not None and pred not in _full['reached_set']:continue
                    if pred is None:edge=control['preheader']
                    else:
                        ending=blocks[pred]['end'];targets=ending[1:]if ending[0]=='jump'else ending[2:];slot=next(slot for slot,target in enumerate(targets)if target==head);edge=control['finalEdgeBlocks'][2*pred+slot]
                    need(type(edge)is int and 0<=edge<nt and edge_target[edge]==head and edge_source[edge]==pred,
                         'Every reached phi arm has its own completed source exit')
                    need(edge_cursor[edge]==0 and arm_results[phi_word(phi_offsets,arm_layout,declaration,ordinal,budget)]!=NONE,
                         'Unique admitted predecessor and completed full-ordinal result')
                    edge_cursor[edge]=ordinal+1
                    admitted+=1
                transfers=[(decl[12],None)]
                if flags[source]:transfers.append((decl[13],'flag'))
                for column in range(11):
                    if decl[9]&(1<<column):transfers.append((tangent(source_definition_block[source],column),column))
                for destination,channel in transfers:
                    def ordinal_lookup(edge):
                        need(type(edge)is int and 0<=edge<nt and edge_target[edge]==head,'Original source predecessor edge targets the same source head')
                        return edge_cursor[edge]
                    def chosen(ordinal):
                        at=arm_results[phi_word(phi_offsets,arm_layout,declaration,ordinal,budget)];value=row(at)
                        return value[12]if channel is None else value[13]if channel=='flag'else tangent(at,channel)
                    expected_phi_edges+=_original_phi_transfer(program,destination,target_block,node['args'],ordinal_lookup,chosen,budget,admitted_count=admitted)
                for pred,payload in node['args']:
                    budget.charge()
                    if pred is not None and _full is not None and pred not in _full['reached_set']:continue
                    if pred is None:edge_cursor[control['preheader']]=0
                    else:
                        ending=blocks[pred]['end'];targets=ending[1:]if ending[0]=='jump'else ending[2:];slot=next(slot for slot,target in enumerate(targets)if target==head);edge_cursor[control['finalEdgeBlocks'][2*pred+slot]]=0
        for block,body in enumerate(blocks):
            if _full is not None and block not in _full['reached_set']:continue
            for ordinal,source in enumerate(body['code']):
                budget.charge()
                if _full is not None and context_parent!=NONE and not source_needed[source]:continue
                if _full is not None and(block,ordinal,source)in _full['formal_declarations'][source_stage]:continue
                if _full is not None and _omit_scheduled_nonvalue(_full['stages'][source_stage],_full['nonvalue_declarations'][source_stage],block,ordinal,source,budget):continue
                if allow_phi and nodes[source]['op']in('phi','cell_phi'):
                    need(source_definition_block[source]!=NONE and row(source_definition_block[source])[3]==3 and row(source_definition_block[source])[5]==NONE,'Original source code phi refers to its reserved simultaneous declaration');continue
                if nodes[source]['op']not in('entry_cell','constant'):need(coverage[offsets[block]+ordinal]!=NONE,'No omitted original scheduled pure read: '+str((source_stage,number,context_parent,block,ordinal,source,nodes[source]['op'])))
        if _full is None:
            for ordinal in range(ni):
                if program.row('blocks',program.instruction_blocks[ordinal])[0]==number:need(consumed[ordinal],'No unaccounted target instruction in qualified pure function')
        if allow_lazy and _full is None:
            fn=program.row('functions',number);need(sum(program.row('blocks',block)[4]for block in range(fn[2],fn[2]+fn[3]))==expected_phi_edges,'No unexplained lazy phi transfer or initialization')
        if allow_guard:
            fn=program.row('functions',number)
            if _full is None:need(all(seen_blocks[block]for block in range(fn[2],fn[2]+fn[3])),'No unaccounted bypass/failure target block')
            else:
                for block in range(fn[2],fn[2]+fn[3]):
                    if seen_blocks[block]:_full['seen_blocks'][block]=1
            if not allow_phi:need(count>0 and program.row('blocks',block_targets[0])[5:9]==(0,NONE,NONE,NONE),'Last original source demand returns from its success continuation')
        if availability is not None:availability.check_source(graph)
        return dict(sourceAvailabilityIndependent=availability is not None,sourceAvailabilityRetainedBytes=0 if availability is None else availability.bytes,sourceAvailabilityPeakBytes=0 if availability is None else availability.peak_bytes,status='passed-independent-original-phi-occurrence-component'if allow_phi else'passed-independent-lazy-occurrence-component'if allow_lazy else'passed-independent-guarded-occurrence-component'if allow_guard else'passed-independent-pure-occurrence-component',rawActivityScope='checked-projected-IDs;unprojected-mask-is-allocation-absence'if getattr(claim,'projected',None)is not None else'all-source-IDs',sourceLazyJoinsChecked=lazy_nodes if allow_lazy else 0,sourceScalarInitGuardsChecked=guards if allow_guard else 0,occurrences=count,managedOfferBytes=offer,scratchStorageOfferBytes=disk,indexIO=owner.metrics,forwardFlagNodes=flag_nodes,forwardFlagEdges=flag_edges,sourceInputRecipesAssumed=_full is None,wholeStageQualified=False,actualOccurrenceSchedulingQualified=False,priorValidityRematerializationQualified=False)
    except(KeyError,IndexError,TypeError,ValueError,OverflowError)as error:
        raise Refusal('export-pure-occurrence-check','Malformed bounded pure occurrence mapping')from error
    finally:
        try:_close_owned(sys.exception(),owner,availability)
        finally:
            owner=availability=program=graph=claim=inputs=occurrences=control=nodes=blocks=need=row=register=tangent=definition=mark=mark_register=freeze=child_records=zero=tree=original_guard=None
            heads=previous=first=sibling=stop=reg_owner=consumed=flags=coverage=offsets=block_targets=block_ends=flag_queue=flag_seeds=seen_blocks=global_leaf_outputs=None
            phi_nodes=phi_offsets=arm_results=pred_layout=arm_layout=target_source=edge_source=edge_target=edge_cursor=branch_witness=source_needed=pred_offsets=pred_phi=pred_ordinal=source_definition_block=source_definition_ordinal=None
            source_demand=source_context=phi_available=persistent_available=ordinal_lookup=chosen=None



def _checked_string_boundary(row,source,budget):
    """Join a getter to the original successor and reaching cells, not an export claim."""
    from SourceOwners import NULL
    def require(condition,detail):
        budget.charge()
        if not condition:raise Refusal('export-string-guard-check',detail)
    try:
        budget.charge(96)
        stage=row['stage'];number=stage['stage'];adapter=row['adapter'];nodes=adapter.nodes
        require(adapter.source_stage is stage and adapter.source_original is row['original']
                and type(source)is int and stage['sourceNodeCount']<=source<len(nodes),'Original STRING source owner')
        load=nodes[source];origin=load['origin'];boundary=origin['sourceStringBoundary']
        key=boundary['getterNode'];proof=row['proof']
        require(type(key)is int and 0<=key<len(proof['getterNodes']) and type(number)is int and 0<=number<3
                and type(origin['stage'])is int and origin['stage']==number and len(origin)==2
                and type(boundary['stage'])is int and boundary['stage']==number,'Original STRING getter stage and leaf')
        clause=proof['getterNodes'][key]
        require(clause['op']=='source_cell' and clause['type']=='string'
                and adapter.getter_cache.get((number,key))==source,'Original STRING source expression')
        found=False
        for successor in proof['successors']:
            budget.charge()
            if successor['stage']==number and successor['getterNode']==key:
                require(not found and successor is boundary,'Unique original STRING successor')
                found=True
        require(found and type(boundary['boundaryFrame'])is int and boundary['boundaryFrame']>=0,
                'Original STRING getter frame')
        block=boundary['boundaryBlock'];guard=boundary['guard'];original=row['original']['blocks']
        require(type(block)is int and 0<=block<len(original),'Original STRING caller block')
        end=original[block]['end'];blocks=stage['graph']['blocks'];cut=blocks[block]['end']
        require(len(end)==len(cut)==4 and end[:3]==cut[:3] and end[:2]==['branch',guard['failureCondition']]
                and end[3]==guard['successTarget'] and guard['readyTest']=='nonzero'
                and guard['readyValues'] and boundary['terminalValues'],'Original STRING caller readiness')
        require(cut[3]==end[3] or cut[3]==len(original) and blocks[cut[3]]==dict(code=[],end=['return',None]),
                'Only the successful caller boundary may be cut')
        pointer=ready=None
        for entry in stage['boundaryValues']:
            budget.charge()
            if entry['block']!=block:continue
            if entry['cell']==boundary['cell']:
                require(pointer is None,'Unique STRING pointer cell')
                pointer=entry['value']
            if entry['cell']==guard['readyCell']:
                require(ready is None,'Unique STRING ready cell')
                ready=entry['value']
        count=stage['sourceNodeCount']
        require(all(type(i)is int and 0<=i<count for i in (pointer,ready))
                and nodes[pointer]['type']=='int','Original STRING pointer and ready definitions')
        predicate,expected,content=load['args']
        require(type(predicate)is int and count<=predicate<source and type(content)is int and 0<=content<source
                and type(expected)is int and expected==1 and load['op']=='checked_load' and load['type']=='string'
                and load['site']is None and load['targetOpcodes']==[73,74]
                and adapter.strings.get(pointer)==content and nodes[content]['type']=='string',
                'Original independently qualified STRING content')
        test=nodes[predicate];tag=test['args'][2]
        require(type(tag)is int and count<=tag<predicate and type(test['args'][1])is int
                and test['args']==['!=',pointer,tag] and test['op']=='binary' and test['type']=='_Bool'
                and test['targetOpcodes']==[61] and test['site']is None and test['origin']is origin,
                'Original STRING non-null predicate')
        literal=nodes[tag];null=adapter.tags[NULL]
        require(type(null)is int and 0<=null<2**31 and literal['args']==[str(null)]
                and literal['type']=='int' and literal['op']=='constant' and literal['site']is None
                and literal['targetOpcodes']==[] and literal['literalBits']is None and literal['origin']is origin,
                'Exact original NULL tag, distinct from empty text')
        return True
    except (KeyError,IndexError,TypeError,AttributeError,ValueError) as error:
        raise Refusal('export-string-guard-check','Malformed original STRING source or predicate') from error


def _scalar_guard_registry(row,budget,maximum_guards):
    """Index fresh source boundary facts; callers admit storage and check owners first."""
    from SourceExpression import Expression
    def require(condition,detail):
        budget.charge()
        if not condition:raise Refusal('export-scalar-guard-check',detail)
    require(type(maximum_guards)is int and maximum_guards>=0,'Explicit public scalar guard index capacity')
    stage=row['stage'];number=stage['stage'];graph=stage['graph'];original=row['original'];nodes=row['adapter'].nodes;proof=row['proof']
    boundaries={};successors={};registry={};closed=False
    try:
        for entry in stage['boundaryValues']:
            budget.charge();key=entry['block'],entry['cell'];boundaries[key]=entry if key not in boundaries else None
        for successor in proof['successors']:
            budget.charge();key=successor['stage'],successor['getterNode'];successors[key]=successor if key not in successors else None
    except BaseException:
        boundaries.clear();successors.clear();registry.clear();closed=True
        raise
    def register(value,kind,authority,field=None):
        require(not closed,'Public scalar guard index is closed')
        require(type(value)is int and 0<=value<len(nodes),'Public scalar guard source namespace')
        node=nodes[value];origin=node.get('origin',{})
        marker='sourceScalarObservation'if kind=='observation'else'sourceScalarBoundary'
        if marker not in origin:return
        if kind=='observation':
            memory=authority['value'];require(origin[marker]==authority,'Exact original mandatory scalar observation')
            expected=dict(sourceScalarObservation=authority,scalarMemory=memory,sourceSite=graph['nodes'][memory]['site'],guardKind='scalar-initialization',failureOpcode=73)
        else:
            declared=authority;reference=declared[field]
            if type(reference)is Expression:clause=reference.node
            else:
                require(type(reference)is dict and set(reference)=={'sourceExpression'},'Guarded getter has an original source expression');clause=reference['sourceExpression']
            clauses=proof['getterNodes'];steps=0
            while True:
                require(type(clause)is int and 0<=clause<len(clauses)and steps<=len(clauses),'Bounded original getter clause ancestry');source=clauses[clause];steps+=1
                if source['op']!='cast'or source['args'][0]not in('NoOp','Assignment'):break
                child=source['args'][1];require(type(child)is dict and set(child)=={'sourceExpression'}and 0<=child['sourceExpression']<len(clauses)and clauses[child['sourceExpression']]['type']==source['type'],'Same-type original getter alias');clause=child['sourceExpression']
            boundary=successors.get((number,clause));require(source['op']=='source_cell'and boundary is not None and origin[marker]==boundary,'Getter scalar guard has its unique original successful source boundary')
            block=boundary['boundaryBlock'];guard=boundary['guard'];require(type(block)is int and 0<=block<len(original['blocks'])and block<len(graph['blocks']),'Original scalar boundary block')
            ending=original['blocks'][block]['end'];current=graph['blocks'][block]['end']
            require(boundary['stage']==number and len(ending)==len(current)==4 and ending[:2]==current[:2]==['branch',guard['failureCondition']]and ending[3]==guard['successTarget']and current[2]==ending[2]and guard['readyTest']=='nonzero','Exact original caller readiness/failure condition')
            if current[3]!=guard['successTarget']:require(current[3]==len(original['blocks'])and graph['blocks'][current[3]]==dict(code=[],end=['return',None]),'Only the checked successful stage cut changes the source successor')
            payload=boundaries.get((block,boundary['cell']));ready=boundaries.get((block,guard['readyCell']))
            require(payload is not None and ready is not None,'Unique original payload and readiness reaching definitions');memory=payload['value']
            require(type(ready['value'])is int and 0<=ready['value']<len(nodes)and type(boundary['boundaryFrame'])is int and boundary['boundaryFrame']>=0,'Original readiness value and caller frame')
            expected=dict(sourceScalarBoundary=boundary,stage=number,sourceSite=graph['nodes'][memory]['site'],scalarMemory=memory,guardKind='scalar-initialization',failureOpcode=73)
        require(type(memory)is int and 0<=memory<len(graph['nodes'])and node['type']==graph['nodes'][memory]['type']and node['type']in('double','int','unsigned int','bool','_Bool'),'Original scalar guard typed payload')
        require(type(node['args'])is list and len(node['args'])==3 and type(node['args'][0])is int and 0<=node['args'][0]<len(nodes)and nodes[node['args'][0]]['type']in('bool','_Bool'),'Authenticated source initialization predicate is BOOL')
        predicate=node['args'][0];fact=(predicate,memory,node['type'],expected)
        _scalar_guard_binding(nodes,value,{value:fact},budget)
        require(value in registry or len(registry)<maximum_guards,'Public scalar guard index capacity before insertion')
        require(value not in registry or registry[value]==fact,'Shared source guard has one consistent checked binding');registry[value]=fact
    def close():
        nonlocal closed
        closed=True
        registry.clear();boundaries.clear();successors.clear()
    return registry,register,close


def _scalar_guard_binding(nodes,source,registry,budget):
    """Match an exact source-checker-authenticated public guard, never a tag alone."""
    budget.charge();fact=registry.get(source)
    if fact is None:raise Refusal('export-scalar-guard-check','Public scalar guard has no authenticated root binding')
    predicate,memory,ty,origin=fact;node=nodes[source]
    budget.charge()
    if (node.get('op'),node.get('type'),node.get('args'),node.get('site'),node.get('origin'))!=('checked_load',ty,[predicate,1,memory],None,origin)or set(node)!={'op','type','args','site','origin','targetOpcodes'}or node['targetOpcodes']not in([],[73,74]):
        raise Refusal('export-scalar-guard-check','Exact authenticated scalar predicate/payload/type/site/origin')
    return True


def _occurrence_roots(row,budget,*,register_scalar_guard=None):
    """Derive the complete existing ProjectionRoot order from source declarations."""
    def require(condition,detail):
        budget.charge()
        if not condition:raise Refusal('export-occurrence-check',detail)
    stage,original,adapter,plan,inventory,proof=(row[key]for key in('stage','original','adapter','plan','inventory','proof'))
    number=stage['stage'];nodes=adapter.nodes;observations=inventory['observations']
    projected={};seen=set()
    for product in plan['projection']:
        budget.charge()
        if product['kind']=='PARAMETER':continue
        key=tuple(product[name]for name in('kind','index','aux','terminal','cell'))
        require(key[0]in('F','Q','G','C','COLLAPSE')and key not in projected,'Unique original numeric/topology projection incidence')
        projected[key]=product['value']
    matched=0;terminals=set();returned=set();status=set();collapse={}
    for observation in observations:
        key=tuple(observation[name]for name in('kind','index','aux','terminal','cell'));source=observation['value'];kind,index,aux,terminal,cell=key
        require(key not in seen and type(source)is int and 0<=source<len(nodes),'Unique original observation and source namespace');seen.add(key)
        if kind in('F','Q','G','C','COLLAPSE'):
            require(key in projected,'No missing original numeric/topology projection');value=projected[key];matched+=1
            require(type(value)is int and 0<=value<len(nodes),'Original lowered observation namespace')
            if value!=source:
                node=nodes[value]
                require(node['op']=='checked_load'and node['args'][1:]==[1,source]and node.get('origin',{}).get('sourceScalarObservation')==dict(kind=kind,index=index,aux=aux,terminal=terminal,cell=cell,value=source),'Same original observation actual-read bridge')
                if register_scalar_guard is not None:register_scalar_guard(value,'observation',observation)
            if kind=='COLLAPSE':collapse.setdefault(terminal,set()).add(index)
        else:
            require(kind in('RETURN','STATUS')and original['roots'].get((terminal,cell))==source and(number!=2 or stage['graph']['roots'].get((terminal,cell))==source),'Exact original terminal authority and evaluation memory root')
            value=source
            (returned if kind=='RETURN'else status).add(terminal)
        yield ProjectionRoot(kind,index,aux,terminal,cell,source,value)
    require(matched==len(projected),'No invented numeric/topology projection')
    for block in inventory['reachedBlocks']:
        budget.charge()
        if block<len(original['blocks'])and stage['graph']['blocks'][block]['end'][0]=='return':terminals.add(block)
    require(returned==status==terminals,'Every reached original terminal has return and status incidences')
    if number in(1,2):
        require(set(collapse)==({len(original['blocks'])}if number==1 else terminals)and all(values==set(range(7))for values in collapse.values()),'Complete seven collapse incidences')
    else:require(not collapse,'No model-setup topology incidence')
    products=plan['products'];slots=inventory['getterRows'];require(len(slots)==len(products),'Complete original getter product namespace')
    parameter_roots={};used_parameters=set();used_slots=set()
    for product in plan['projection']:
        if product['kind']=='PARAMETER':
            key=product['index'],product['aux'];require(key not in parameter_roots,'Unique scoped parameter root');parameter_roots[key]=product['value']
    for slot,product in zip(slots,products):
        require(type(slot)is int and slot not in used_slots and 0<=slot<len(proof['getterRoots'])and product.get('rootSlot')==slot and product.get('stage')==number,'Exact getter rootSlot/stage');used_slots.add(slot)
        parameter=product['parameterRow'];parameters=proof['inputs']['parameters']
        require(type(parameter)is int and 0<=parameter<len(parameters),'Getter parameter metadata namespace')
        metadata=parameters[parameter];scope=product['scope'];declared=proof['getterRoots'][slot]
        require(scope in('model','instance')and metadata['scope']==(1 if scope=='model'else 2)and metadata['osdi_index']==product['index']and(declared['stage'],declared['scope'],declared['index'])==(number,scope,product['index']),'Original getter declaration/scope/index')
        key=parameter,metadata['scope'];require(key not in used_parameters and key in parameter_roots and parameter_roots[key]==product['value'],'Getter joins exact public parameter incidence');used_parameters.add(key)
        for field in('value','given'):
            value=product[field];require(type(value)is int and 0<=value<len(nodes),'Getter source scalar namespace')
            if register_scalar_guard is not None:register_scalar_guard(value,'getter',declared,field)
            yield ProjectionRoot('GETTER_'+field.upper(),parameter,slot,len(adapter.source_blocks),None,value,value)
    require(used_parameters==set(parameter_roots),'No missing/invented parameter projection')
    for block in inventory['reachedBlocks']:
        budget.charge();end=stage['graph']['blocks'][block]['end']
        if end[0]=='branch':yield ProjectionRoot('CONTROL',block,0,block,None,end[1],end[1])


def _occurrence_operands(row,at,budget):
    """Borrow source-qualified dependencies, retaining full phi arm ordinals."""
    from bisect import bisect_left
    def require(condition,detail):
        budget.charge()
        if not condition:raise Refusal('export-occurrence-check',detail)
    nodes=row['adapter'].nodes;stage=row['stage']['graph'];selections=row['plan'].get('structuralSelections',());reached=row['inventory']['reachedBlocks']
    require(type(at)is int and 0<=at<len(nodes),'Original occurrence source namespace')
    node=nodes[at];lo,hi=0,len(selections)
    while lo<hi:
        middle=(lo+hi)//2;budget.charge()
        if selections[middle]['node']<at:lo=middle+1
        else:hi=middle
    selected=selections[lo]['operands']if lo<len(selections)and selections[lo]['node']==at else None
    def admitted(pred):
        if pred is None:return True
        require(type(pred)is int and 0<=pred<len(stage['blocks']),'Original phi predecessor namespace')
        budget.charge(max(1,len(reached).bit_length()));position=bisect_left(reached,pred)
        return position<len(reached)and reached[position]==pred
    if node['op']in('phi','cell_phi'):
        arms=[]
        for ordinal,(pred,value)in enumerate(node['args']):
            budget.charge()
            if admitted(pred):arms.append((ordinal,pred,value))
        require(bool(arms),'At least one source-qualified phi predecessor')
        if at<len(stage['nodes'])and selected is not None and stage['nodes'][at]['op']in('phi','cell_phi'):
            require(tuple(value for pred,value in stage['nodes'][at]['args']if admitted(pred))==selected,'Original reached phi operand order')
        children=tuple(value for ordinal,pred,value in arms)
    else:
        arms=()
        if selected is not None and at<len(stage['nodes'])and all(node[key]==stage['nodes'][at][key]for key in('op','type','args','site')):children=selected
        else:children=tuple(_children(node))
    for value in children:require(type(value)is int and 0<=value<len(nodes),'Qualified operand source namespace')
    return children,tuple(arms)


def _source_input(program,source_row,source,destination,function,parameter_public,budget):
    """Match an actual input to its original source recipe and snapshot."""
    from SourceOwners import Address
    def require(condition,detail):
        budget.charge()
        if not condition:raise Refusal('export-source-input-check',detail)
    node=source_row['adapter'].nodes[source];origin=node.get('origin',{});stage=source_row['stage']['stage'];actual=program.input(destination)
    require(actual is not None and actual[:2]==(function,destination)and actual[5]==0 and origin.get('stage')==stage,'Original scalar input belongs to its source snapshot/current target function')
    kind,index,aux=actual[2:5];recipe=origin.get('recipe');ty=node['type'];parameters=source_row['proof']['inputs']['parameters']
    if origin.get('input')==11:
        parameter=origin['parameterRow'];earlier=origin['priorStage'];publication=parameter_public.get((earlier,parameter))
        require(publication is not None and earlier<stage and(kind,index,aux)==(11,publication[4],0)and node['args']==[Address(-2050,(stage,origin['index']))],'Original prior rootSlot translates through its exact earlier parameter publication');return kind,index,aux
    require(type(recipe)is dict,'Original authenticated scalar input recipe')
    category=recipe.get('kind')
    if category=='sdk'and recipe.get('input')in(1,10,15):
        value=recipe['input'];expected=(value,recipe['index'],recipe['aux'])
        if value in(1,15):
            row=recipe['index'];require(type(row)is int and 0<=row<len(parameters),'Original scoped input parameter row');metadata=parameters[row]
            require(metadata['flags']==metadata['primitive_default_bits']==0 and(stage!=0 or metadata['scope']==1),'Exact own-scope raw input/default theorem')
            if value==1 and recipe['type']==4 and ty=='_Bool':
                require(recipe.get('pointerPresence')==dict(input=15,index=row,aux=0,source='SDK-calloc-and-exact-source-SET-raw-string-slot')and node['args'][0].path==(stage,origin['sourceEntry'],'presence'),'Original initialized STRING presence companion');expected=(15,row,0)
            else:require(recipe['type']==(metadata['type']if value==1 else 3)and TYPES[ty]==recipe['type']and recipe['aux']==(NONE if value==1 else 0),'Exact own raw value/Given primitive and aux')
        else:require(ty=='double'and recipe['type']==1,'Original raw voltage scalar type')
        require((kind,index,aux)==expected,'Exact original raw input incidence')
    elif category=='sdk'and recipe==dict(kind='sdk',input=3,type=1):require(ty=='double'and origin.get('sourceArgument')==2 and(kind,index,aux)==(3,0,0),'Same immutable setup temperature')
    elif category in('sdk-simulation','optional-name'):
        expected=13 if category=='sdk-simulation'else 14
        require(kind==recipe['input']==expected and recipe['name']=='tnom'and ty==('double'if expected==13 else'_Bool'),'Exact original nominal-temperature value/presence')
        encoded=recipe['name'].encode('utf8');require(aux==len(encoded),'Original simulation name byte extent')
        for offset,byte in enumerate(encoded):require(program.row('strings',index+offset)[0]==byte,'Original simulation name bytes')
    elif category=='sum-port-connected':
        require(recipe==dict(kind='sum-port-connected',input=7,indices=list(range(11)),type=2)and origin.get('sourceArgument')==3 and ty=='_Bool'and node['args']==[Address(-2049,(stage,3,index))]and 0<=index<11 and(kind,aux)==(7,0),'Same immutable original per-port connected fact')
    else:raise Refusal('export-source-input-incomplete','Original immutable snapshot input is unsupported: '+str(category))
    if stage!=function:require(kind in(1,3,7,10,13,14,15),'Earlier reconstruction never substitutes current mutable/inherited input state')
    return kind,index,aux


def _descriptor_contract(program,contract,budget,*,managed_bytes,occupied_bytes):
    """Read the caller's external descriptor chain independently of root claims."""
    def require(condition,detail):
        budget.charge()
        if not condition:raise Refusal('export-descriptor-check',detail)
    try:
        names=('nativeImage','libraryManifest','sourceManifest','descriptorSource','providerSource','preparationSource');offer=8*1024*1024
        require(type(contract)is dict and set(contract)==set(names)|{'descriptorIndex','profileSHA256'},'Exact external caller-owned descriptor contract')
        require(all(type(value)is int for value in(managed_bytes,occupied_bytes))and 0<=occupied_bytes<managed_bytes<=2**63-1 and occupied_bytes+offer<=managed_bytes,'Descriptor parse and stable hash windows coexist with source/target owners')
        budget.charge(offer)
        for name in names:
            item=contract[name];require(type(item)in(tuple,list)and len(item)==2 and isinstance(item[0],(str,Path))and type(item[1])is str and re.fullmatch('[0-9a-f]{64}',item[1])is not None,'Caller-selected path/hash: '+name)
        require(type(contract['descriptorIndex'])is int and contract['descriptorIndex']==program.descriptor==0,'Existing official single descriptor index')
        require(type(contract['profileSHA256'])is str and re.fullmatch('[0-9a-f]{64}',contract['profileSHA256'])is not None and program.profile.hex()==contract['profileSHA256'],'Program profile is the caller semantic profile, not an image fingerprint')
        facts={};data={}
        for name,limit in(('libraryManifest',8192),('sourceManifest',262144),('descriptorSource',65536),('providerSource',65536),('preparationSource',65536)):
            raw,fact=budget.read(Path(contract[name][0]),expected_digest=contract[name][1],maximum_bytes=limit);facts[name]=fact;budget.charge(3*len(raw));data[name]=json.loads(raw)if name.endswith('Manifest')else raw.decode('utf8')
        library=data['libraryManifest'];source=data['sourceManifest']
        require(type(library['schema'])is int and library['schema']==1 and type(source['schema'])is int and source['schema']==2,'Exact native1/generated-source2 manifest schemas')
        require(library['sourceManifest']==dict(sha256=facts['sourceManifest']['sha256'],byteCount=facts['sourceManifest']['bytes']),'Native build binds this complete generated source manifest')
        require(source['generatedInputs']['Descriptor.inc']==facts['descriptorSource']['sha256']and source['adapter']['src/Provider.c']==facts['providerSource']['sha256']and source['adapter']['prepare.py']==facts['preparationSource']['sha256'],'Same generated descriptor, provider and preparation source association')
        require(library['library']['sha256']==contract['nativeImage'][1]and type(library['library']['byteCount'])is int and 0<library['library']['byteCount']<2**63,'Caller image and native manifest byte extent')
        _,facts['nativeImage']=budget.read(Path(contract['nativeImage'][0]),expected_digest=contract['nativeImage'][1],retain=False,maximum_bytes=library['library']['byteCount'])
        require(facts['nativeImage']['bytes']==library['library']['byteCount'],'Exact stable native image bytes')
        descriptor=re.sub(r'\s+','',data['descriptorSource']);provider=re.sub(r'\s+','',data['providerSource']);preparation=re.sub(r'\s+','',data['preparationSource'])
        match=re.search(r'staticOsdiNodePaircollapse_pairs\[\]=\{(.*?)\};',descriptor)
        require(match is not None,'Declared ordered original collapse-pair initializer');body=match.group(1);pairs=tuple((int(part[0]),int(part[1]))for part in re.findall(r'\{([0-9]+),([0-9]+)\}',body))
        require(body==','.join('{'+str(a)+','+str(b)+'}'for a,b in pairs),'Only exact ordered pair literals belong to the descriptor table')
        external=(0,2,1,1,3,3,3);require(pairs==tuple((index+4,target)for index,target in enumerate(external)),'Original collapsed flag ordinal maps to the native raw pair, never ordinal-to-ground')
        require('.num_nodes=11,'in descriptor and'.num_terminals=4,'in descriptor and'.num_collapsible=7,.collapsible=collapse_pairs,.collapsed_offset=offsetof(ProviderInstance,collapsed)'in descriptor,'Exact original raw-node and collapse-storage descriptor')
        slots=('dNode','gNodeExt','sNode','bNode','dNodePrime','sNodePrime','gNodePrime','gNodeMid','bNodePrime','dbNode','sbNode')
        require('intslots[PROVIDER_NODES]={'+','.join('s->native.BSIM4'+name for name in slots)+'};'in provider and'constintexternal[7]={0,2,1,1,3,3,3};'in provider and'for(inti=0;i<7;++i)s->collapsed[i]=slots[i+4]==slots[external[i]];'in provider,'Every original flag compares the same raw slot order and external endpoint')
        require('EXPORTuint32_tOSDI_NUM_DESCRIPTORS=1,'in provider and'staticOsdiNodePaircollapse_pairs[]={'+body+'};'in preparation,'Single original descriptor and exact preparation pair recipe')
        return dict(pairs=pairs,artifacts=facts,managedOfferBytes=offer,retainedOfferBytes=65536,descriptorIndex=program.descriptor,profileSHA256=program.profile.hex(),runtimeEquivalent=False)
    except(KeyError,IndexError,TypeError,ValueError,UnicodeError,OSError,RecursionError)as error:
        raise Refusal('export-descriptor-check','Malformed external native/source/descriptor association')from error


def _prior_clone_join(program,stages,claims,required_roots,prior,occurrences,prior_id,getter_id,clone_control,primary_control,publication,budget,*,consume=None):
    """Join checked source/clone components; never replace their template checks."""
    def require(condition,detail):
        budget.charge()
        if not condition:raise Refusal('export-prior-target',detail)
    try:
        consumer,source,earlier,slot,parameter,alias,getter=prior;readiness=_prior_readiness(stages,prior,budget)
        parent=occurrences.row(prior_id);child=occurrences.row(getter_id);number=parent[2];metadata=stages[earlier]['proof']['inputs']['parameters'][parameter]
        require(earlier<consumer<=number<3 and parent[:2]==(consumer,source)and parent[23]==1,'Prior uses its exact earlier source and current target function')
        source_node=stages[consumer]['adapter'].nodes[source]
        require(source_node['op']=='entry_cell'and source_node['origin']['input']==11 and source_node['origin']['index']==slot and source_node['origin']['priorStage']==earlier,'Consumer primal remains the original declared prior leaf')
        parent_activity=_claim_activity(claims[consumer],source,budget)
        require(parent[9]==(0 if parent_activity is None else parent_activity)and program.type(parent[12])==TYPES[source_node['type']]and program.type(parent[13])==3,'Projected activity or no AD allocation, exact prior primitive and demanded BOOL flag')
        require(child[:4]==(earlier,getter,number,2)and child[6:9]==(NONE,prior_id,prior_id)and child[23]==1 and prior_id<getter_id,'Exact earlier getter root and enclosing prior identity')
        ordinal=child[5];roots=required_roots[earlier]
        require(type(ordinal)is int and 0<=ordinal<len(roots),'Earlier complete getter manifest ordinal')
        root=roots[ordinal]
        require(isinstance(root,ProjectionRoot)and root==ProjectionRoot('GETTER_VALUE',parameter,slot,len(stages[earlier]['adapter'].source_blocks),None,getter,getter)and child[4]==root.terminal,'Full earlier GETTER_VALUE incidence, not synthetic terminal alone')
        getter_activity=_claim_activity(claims[earlier],getter,budget)
        require(child[9]==(0 if getter_activity is None else getter_activity)and program.type(child[13])==3,'Earlier source flag retains its independent projection scope')
        require(len(clone_control)==len(primary_control)==4 and tuple(clone_control[:3])==(earlier,number,prior_id)and tuple(primary_control[:3])==(earlier,earlier,NONE),'Exact clone and earlier primary original-control namespaces')
        clone=clone_control[3];primary=primary_control[3];graph=stages[earlier]['stage']['graph'];cut=readiness[8]
        for view in(clone,primary):
            require(set(view)=={'sourceBlocks','finalSourceBlocks','edgeBlocks','finalEdgeBlocks','preheader'}and len(view['sourceBlocks'])==len(view['finalSourceBlocks'])==len(graph['blocks'])and len(view['edgeBlocks'])==len(view['finalEdgeBlocks'])==2*len(graph['blocks']),'Complete original source block/edge comparison views')
        clone_entry=clone['preheader']if clone['preheader']!=NONE else clone['sourceBlocks'][graph['entry']]
        entry=program.row('blocks',parent[10]);continuation=program.row('blocks',parent[11]);copy=program.row('instructions',parent[16]);actual_cut=child[11]
        require(entry[0]==number and entry[1]+entry[2]==parent[15]and entry[5:9]==(1,NONE,clone_entry,NONE),'Original consumer prefix jumps into the exact earlier clone entry')
        require(child[10]==clone['sourceBlocks'][cut]and actual_cut==clone['finalSourceBlocks'][cut]and child[17]==parent[16]and parent[15]<=child[15]<=child[17]and parent[17]==parent[16]+1,'Original readiness cut encloses the getter and ends immediately before one flag copy')
        require(copy==(12,parent[13],child[13],NONE,NONE,0)and program.instruction_blocks[parent[16]]==actual_cut and program.definitions[parent[13]]==parent[16],'Only the reconstructed earlier BOOL flag crosses into the consumer prior flag')
        cut_body=program.row('blocks',actual_cut)
        require(cut_body[0]==number and cut_body[1]+cut_body[2]==parent[17]and cut_body[5:9]==(1,NONE,parent[11],NONE)and continuation[0]==number and continuation[1]==parent[17]and parent[11]not in(clone_entry,actual_cut,parent[10]),'Exact completed clone cut jumps to a fresh consumer continuation')
        require(parent[18:23]==(NONE,NONE,NONE,NONE,NONE),'Prior flag rematerialization fabricates no read/status/selector obligation')
        require(len(publication)==8 and tuple(publication[:4])==(earlier,5,parameter,metadata['scope'])and tuple(publication[5:7])==(earlier,ordinal),'Exact scoped earlier PARAMETER publication incidence')
        sdk_root=publication[4];published=occurrences.row(publication[7]);actual=program.row('roots',sdk_root)
        require(published[:4]==(earlier,getter,earlier,2)and published[4:9]==(root.terminal,ordinal,NONE,NONE,NONE)and published[23]==1,'Earlier public getter uses its own original function/cut and complete manifest')
        require(actual[:2]==(earlier,5)and actual[3:]==(parameter,metadata['scope'],0)and program.type(actual[2])==metadata['type'],'Actual serialized prior root retains source scope, parameter and primitive type')
        require(program.input(parent[12])==(number,parent[12],11,sdk_root,0,0),'Source rootSlot is explicitly translated to the actual SDK root ordinal')
        declared=program.row('parameters',parameter)
        require(declared[:3]==(metadata['osdi_index'],metadata['scope'],metadata['type'])and declared[5:]==(metadata['flags'],metadata['primitive_default_bits']),'Earlier publication uses the same original parameter/default metadata')
        if actual[2]!=published[12]:
            incoming=0
            for edge in program.phi(actual[2]):
                budget.charge();incoming+=1
                require(incoming==1 and edge==(actual[2],primary['finalSourceBlocks'][cut],published[12],0),'Exact earlier successful-cut epilogue transfers this getter once')
            require(incoming==1,'A remapped public parameter register has its exact source epilogue phi')
        if consume is not None:consume(parent[16])
        return dict(readiness=readiness,getterRequiredRootOrdinal=ordinal,sdkRootOrdinal=sdk_root,sourceRootSlot=slot,cloneEntry=clone_entry,cloneExit=actual_cut,consumerContinuation=parent[11],numericReadForced=False,wholePriorQualified=False)
    except(KeyError,IndexError,TypeError,ValueError,OverflowError)as error:
        raise Refusal('export-prior-target','Malformed original prior clone/target join')from error


def _terminal_status_codec(program,record,budget,*,consume=None):
    """Check the terminal codec after an independent source vocabulary proof."""
    def require(condition,detail):
        budget.charge()
        if not condition:raise Refusal('export-status-target',detail)
    try:
        require(len(record)==24 and record[3]==2 and record[23]==1,'Complete original terminal-read occurrence')
        number=record[2];word=record[12];selector=record[19];failure_instruction=record[18];end=record[17]
        require(program.type(word)==2 and record[15]<=record[16]==selector<end<=program.count('instructions')and failure_instruction==selector+1 and end==selector+5,'Exact C32 actual-read and five-instruction terminal dispatch extent')
        support=program.row('instructions',selector);prefix_block=program.instruction_blocks[selector];prefix=program.row('blocks',prefix_block)
        require(support==(57,support[1],word,word,NONE,0)and program.type(support[1])==3 and prefix[0]==number and prefix[1]+prefix[2]==selector+1 and prefix[5:7]==(2,support[1]),'Word self-comparison forces original support poison before status dispatch')
        ready_block,failure_block=prefix[7:9];ready=program.row('blocks',ready_block);failed=program.row('blocks',failure_block)
        invalid=program.row('instructions',failure_instruction);truth=program.row('instructions',failure_instruction+1)
        require(failed[0]==number and failed[1:3]==(failure_instruction,2)and failed[4]==0 and failed[5]==2 and failed[7:9]==(failure_block,failure_block),'Status support failure is a nondeferrable poisoned self-branch')
        require(invalid[0]==16 and invalid[3:]==(NONE,NONE,0)and program.type(invalid[1])==1 and program.constant(invalid[2])==(1,0xbff0000000000000)and truth==(10,failed[6],invalid[1],NONE,NONE,0)and program.type(truth[1])==3,'Status support failure retains DOMAIN and model flags zero')
        dispatch=program.row('instructions',selector+3);success,fatal=record[20:22]
        require(ready[0]==number and ready[1:3]==(selector+3,1)and ready[4]==0 and ready[5:9]==(2,dispatch[1],success,fatal),'Original status read-ready branches only after its exact zero comparison')
        require(dispatch==(57,dispatch[1],word,dispatch[3],NONE,0)and program.type(dispatch[1])==3 and program.constant(dispatch[3])==(2,0),'Defined source zero continues; independently proved source two is physical FATAL2')
        terminal=program.row('blocks',fatal);physical=program.row('instructions',selector+4);continued=program.row('blocks',success)
        require(terminal[0]==number and terminal[1:3]==(selector+4,1)and terminal[4]==0 and terminal[5:9]==(0,NONE,NONE,NONE)and physical==(73,NONE,2,NONE,NONE,0),'Only the exact original FATAL2 path emits physical model status and returns')
        require(record[11]==success and record[22]==NONE and continued[0]==number and continued[1]==end and len({prefix_block,ready_block,failure_block,success,fatal})==5,'Original terminal status has one distinct successful continuation and no fabricated join')
        require(program.instruction_blocks[selector+1]==program.instruction_blocks[selector+2]==failure_block and program.instruction_blocks[selector+3]==ready_block and program.instruction_blocks[selector+4]==fatal,'Every terminal codec instruction belongs to its independently derived region')
        if consume is not None:
            for ordinal in range(selector,end):consume(ordinal)
        return prefix_block,ready_block,failure_block,success,fatal
    except(KeyError,IndexError,TypeError,ValueError,OverflowError)as error:
        raise Refusal('export-status-target','Malformed original terminal status target')from error


def _status_vocabulary(row,budget,*,directory,maximum_rows,managed_bytes,occupied_bytes,storage=None):
    """Prove the conditional defined status domain; actual reads remain separate."""
    from bisect import bisect_left
    owner=None
    def require(condition,detail):
        budget.charge()
        if not condition:raise Refusal('export-status-source',detail)
    try:
        nodes=row['adapter'].nodes;n=len(nodes);graph=row['stage']['graph'];reached=row['inventory']['reachedBlocks'];selections=row['plan'].get('structuralSelections',())
        require(type(maximum_rows)is int and 0<=n<NONE and n<=maximum_rows<=NONE,'Explicit original status source extent')
        offer=65536+FileIndex.MANAGED_BYTES;disk=5*n+128
        require(all(type(value)is int for value in(managed_bytes,occupied_bytes))and 0<=occupied_bytes<managed_bytes<=2**63-1 and occupied_bytes+offer<=managed_bytes,'Independent status proof coexists with source/target owners')
        budget.charge(65536);owner=FileIndex(directory,budget,disk,storage=storage);seen=owner.words('B',n);queue=owner.words('I',n);head=tail=edges=seeds=undefined=0
        def push(value):
            nonlocal tail
            require(type(value)is int and 0<=value<n,'Original status operand namespace')
            if not seen[value]:
                require(tail<n,'Each original status value enters the bounded FIFO once');seen[value]=1;queue[tail]=value;tail+=1
        stage=row['stage']
        direct='stage' not in stage and graph is row['original']
        number=stage.get('stage')
        require(direct or type(number)is int and number in (0,1,2),'Qualified status stage or direct original graph')
        for observation in row['inventory']['observations']:
            budget.charge()
            if observation['kind']in('RETURN','STATUS'):
                key=observation['terminal'],observation['cell'];value=observation['value']
                # Setup projects getter parameters. Evaluation preserves terminal memory.
                original=row['original']['roots'].get(key)
                roots=graph['roots']
                projected=roots.get(key)
                require(type(original)is int and original==value and (
                    type(projected)is int and projected==value or
                    number in (0,1) and key not in roots
                ),'Exact original terminal status memory incidence')
                push(value);seeds+=1
        while head<tail:
            source=queue[head];head+=1;node=nodes[source];op,ty,args=node['op'],node['type'],node['args']
            require(ty in('int','unsigned int'),'Original status values are C32 words, not BOOL truth')
            if op=='uninitialized':undefined+=1;continue
            if op=='constant':
                require(len(args)==1 and type(args[0])in(str,int)and int(args[0])in(0,2),'Defined original status constant is exactly zero or FATAL2');continue
            if op in('move','aggregate_copy'):
                require(len(args)==1,'One same-value original status transfer');payloads=iter(args)
            elif op=='cast':
                require(len(args)==2 and args[0]in('NoOp','Assignment','LValueToRValue','IntegralCast'),'Original status cast preserves word0/2');payloads=iter(args[1:])
            elif op in('checked_load','checked_store','aggregate_store'):
                require(len(args)==3 and args[1]==1 and nodes[args[0]]['type']in('bool','_Bool'),'Original status checked-transfer guard remains separate');payloads=iter(args[2:])
            elif op=='store_if':
                require(len(args)==4 and args[1]==1 and nodes[args[0]]['type']in('bool','_Bool'),'Original status selection retains its BOOL selector')
                lo,hi=0,len(selections)
                while lo<hi:
                    middle=(lo+hi)//2;budget.charge()
                    if selections[middle]['node']<source:lo=middle+1
                    else:hi=middle
                selected=selections[lo]['operands']if lo<len(selections)and selections[lo]['node']==source and source<len(graph['nodes'])and all(node[key]==graph['nodes'][source][key]for key in('op','type','args','site'))else None
                if selected is None:payloads=iter(args[2:])
                else:
                    require(len(selected)in(2,3)and selected[0]==args[0]and(tuple(selected[1:])in((args[2],),(args[3],),(args[2],args[3]))),'Exact checked source-selected status arms');payloads=iter(selected[1:])
            elif op in('phi','cell_phi'):
                def admitted_values():
                    count=0
                    for pred,value in args:
                        budget.charge()
                        if pred is not None:
                            require(type(pred)is int and 0<=pred<len(graph['blocks']),'Original status phi predecessor namespace');budget.charge(max(1,len(reached).bit_length()));at=bisect_left(reached,pred)
                            if at==len(reached)or reached[at]!=pred:continue
                        count+=1;yield value
                    require(count>0,'Original status phi has an admitted predecessor')
                payloads=admitted_values()
            else:raise Refusal('export-status-source-incomplete','Original status0/2 is unproved for '+op)
            for child in payloads:
                require(type(child)is int and 0<=child<n and nodes[child]['type']in('int','unsigned int'),'Every status payload retains the original C32 word type');edges+=1;push(child)
        return dict(status='passed-independent-conditional-defined-status-vocabulary',definedValueUpperBound=(0,2),roots=seeds,nodes=tail,edges=edges,undefinedNodes=undefined,managedOfferBytes=offer,scratchStorageOfferBytes=disk,indexIO=owner.metrics,targetActualReadsQualified=False,fullExportQualified=False)
    except(KeyError,IndexError,TypeError,ValueError,OverflowError)as error:
        raise Refusal('export-status-source','Malformed original terminal status source')from error
    finally:
        try:_close_owned(sys.exception(),owner)
        finally:row=nodes=graph=reached=selections=owner=seen=queue=node=args=payloads=selected=None


def _prior_readiness(stages,prior,budget):
    """Derive the original caller cut after the independent prior/source join."""
    from SourceExpression import Expression
    def require(condition,detail):
        budget.charge()
        if not condition:raise Refusal('export-prior-readiness',detail)
    def reference(value):
        if type(value)is Expression:return value.node
        require(type(value)is dict and set(value)=={'sourceExpression'},'A literal getter has no original source-cell readiness')
        return value['sourceExpression']
    try:
        require(type(prior)in(tuple,list)and len(prior)==7,'Complete checked prior source incidence')
        consumer,value,earlier,slot,parameter,alias,getter=prior
        require(all(type(word)is int and 0<=word<NONE for word in prior)and earlier<consumer<len(stages),'Strictly earlier original snapshot')
        previous=stages[earlier];proof=previous['proof'];stage=previous['stage'];original=previous['original'];nodes=previous['adapter'].nodes
        require(stage['stage']==earlier and type(slot)is int and slot<len(proof['getterRoots']),'Earlier getter declaration namespace')
        root=proof['getterRoots'][slot];metadata=proof['inputs']['parameters'][parameter]
        require(root['stage']==earlier and metadata['scope']==(1 if root['scope']=='model'else 2 if root['scope']=='instance'else 0)and metadata['osdi_index']==root['index'],'Exact earlier getter parameter scope')
        ty={1:'double',2:'int',3:'_Bool',4:'string'}[metadata['type']];clauses=proof['getterNodes'];clause=reference(root['value'])
        steps=0
        while True:
            require(type(clause)is int and 0<=clause<len(clauses),'Original getter clause namespace')
            record=clauses[clause];require(record['type']==ty,'Getter readiness retains the exact primitive type')
            if record['op']=='source_cell':break
            steps+=1;require(steps<=len(clauses)and record['op']=='cast'and len(record['args'])==2 and record['args'][0]in('NoOp','Assignment'),'Only original same-type getter aliases precede the source cell')
            clause=reference(record['args'][1])
        selected=None;ordinal=None;matches=0
        for at,row in enumerate(proof['successors']):
            budget.charge()
            if row['stage']==earlier and row['getterNode']==clause:selected=row;ordinal=at;matches+=1
        require(matches==1,'Exactly one original getter successor')
        block=selected['boundaryBlock'];guard=selected['guard'];condition=guard['failureCondition'];success=guard['successTarget'];ready=guard['readyCell']
        require(type(block)is int and 0<=block<len(original['blocks'])and guard['readyTest']=='nonzero','Original getter readiness boundary')
        before=original['blocks'][block]['end'];current=stage['graph']['blocks'][block]['end']
        require(len(before)==4 and before[0]=='branch'and before[1]==condition and before[3]==success,'Exact original failure condition and successful arm')
        require(len(current)==4 and current[:3]==before[:3],'Stage retains the original failure condition and failure successor')
        actual=current[3]
        if actual!=success:
            require(actual==len(original['blocks'])and len(stage['graph']['blocks'])==actual+1 and stage['graph']['blocks'][actual]==dict(code=[],end=['return',None]),'Only the checked empty success cut may replace the original successful arm')
        cell_value=ready_value=None;cell_found=ready_found=False
        for row in stage['boundaryValues']:
            budget.charge()
            if row['block']!=block:continue
            if row['cell']==selected['cell']:
                require(not cell_found or cell_value==row['value'],'Unambiguous actual getter boundary memory');cell_value=row['value'];cell_found=True
            if row['cell']==ready:
                require(not ready_found or ready_value==row['value'],'Unambiguous actual ready memory');ready_value=row['value'];ready_found=True
        require(cell_found and cell_value==alias and ready_found and type(ready_value)is int and 0<=ready_value<len(nodes),'Same original scalar alias and ready-memory definition')
        return earlier,slot,parameter,clause,ordinal,block,condition,success,actual,ready,ready_value
    except(KeyError,IndexError,TypeError,ValueError,OverflowError)as error:
        raise Refusal('export-prior-readiness','Malformed original getter readiness source')from error
    finally:
        stages=prior=previous=proof=stage=original=nodes=root=metadata=clauses=record=selected=row=guard=ready=None


def check_prior_sources(stages,candidate,budget,*,managed_bytes=2147483648,occupied_bytes=0):
    """Independently bind existing prior tuples; never confer a finite premise."""
    return _check_prior_sources(stages,candidate,budget,managed_bytes=managed_bytes,occupied_bytes=occupied_bytes)


def _derive_prior_sources(stages,budget,*,managed_bytes,occupied_bytes):
    return _check_prior_sources(stages,None,budget,managed_bytes=managed_bytes,occupied_bytes=occupied_bytes,return_source=True)


def _check_prior_sources(stages,candidate,budget,*,managed_bytes,occupied_bytes,return_source=False):
    from SourceAD.ProjectionBinding import check_binding
    from SourceOwners import Address
    try:
        def require(condition,detail):
            budget.charge()
            if not condition:raise Refusal('export-prior-check',detail)
        require(type(stages)is tuple and len(stages)==3,'Three ordered fresh source owners')
        total=0
        for number,row in enumerate(stages):
            require(row.get('binding')is not None,'Complete checker-return binding is required')
            check_binding(*(row[key]for key in('original','stage','adapter','plan','inventory','checked','proof')),row['binding'],budget)
            require(row['stage']['stage']==row['inventory']['stage']==number and row['adapter'].source_original is row['original']and row['adapter'].source_stage is row['stage'],'Original source namespace and snapshot owner')
            total+=len(row['plan']['priors']);require(total<NONE,'Bounded prior incidence count')
        offer=65536+512*total
        require(all(type(value)is int for value in(managed_bytes,occupied_bytes))and 0<=occupied_bytes<managed_bytes<=2**63-1 and occupied_bytes+offer<=managed_bytes,'Independent prior scratch coexists with all source owners')
        if not return_source:require(len(candidate)==total,'Candidate cannot reduce complete original prior incidence')
        budget.charge(offer);seen=set();position=0;expected_sources=[]if return_source else None
        for consumer,row in enumerate(stages):
            for declaration in row['plan']['priors']:
                require(type(declaration)in(tuple,list)and len(declaration)==6,'Existing original prior declaration')
                earlier,parameter,products,nodes,alias,value=declaration
                require(type(earlier)is int and 0<=earlier<consumer,'Same earlier source snapshot precedes consumer')
                previous=stages[earlier];original=row['original'];source_count=len(original['nodes'])
                require(previous['original']is original and products is previous['plan']['products']and nodes is previous['adapter'].nodes,'Identical earlier original/product/node owners')
                parameters=row['proof']['inputs']['parameters'];previous_parameters=previous['proof']['inputs']['parameters']
                require(type(parameter)is int and 0<=parameter<len(parameters)and parameter<len(previous_parameters),'Original parameter row namespace')
                metadata=parameters[parameter];require(metadata==previous_parameters[parameter],'Parameter metadata stays on the same setup snapshot')
                product=None;matches=0
                for item in products:
                    budget.charge()
                    if item['stage']==earlier and item['parameterRow']==parameter:product=item;matches+=1
                require(matches==1,'Exactly one earlier resolved original getter')
                root,getter=product['rootSlot'],product['value'];scope=product['scope']
                require(scope in('model','instance')and metadata['scope']==(1 if scope=='model'else 2)and metadata['osdi_index']==product['index'],'Original getter scope/index matches prior parameter')
                roots=previous['proof']['getterRoots']
                require(type(root)is int and 0<=root<len(roots)and(roots[root]['stage'],roots[root]['scope'],roots[root]['index'])==(earlier,scope,product['index']),'Exact earlier rootSlot and source getter declaration')
                ty={1:'double',2:'int',3:'_Bool',4:'string'}[metadata['type']]
                require(type(alias)is int and 0<=alias<source_count and original['nodes'][alias]['type']==ty,'Exact original same-type scalar alias')
                at=getter;steps=0
                while True:
                    require(type(at)is int and 0<=at<len(nodes),'Earlier getter source namespace')
                    if at<source_count:break
                    steps+=1;require(steps<=len(nodes),'Bounded earlier getter alias chain')
                    node=nodes[at]
                    require(node['op']=='cast'and len(node['args'])==2 and node['args'][0]in('NoOp','Assignment'),'Only original same-type getter aliases cross snapshots')
                    child=node['args'][1]
                    require(type(child)is int and 0<=child<len(nodes)and node['type']==nodes[child]['type']==ty,'Prior alias preserves the complete primitive type')
                    at=child
                require(at==alias,'No inversion or unrelated original scalar substitution')
                consumer_nodes=row['adapter'].nodes
                require(type(value)is int and len(row['stage']['graph']['nodes'])<=value<len(consumer_nodes),'Prior leaf belongs to the appended consumer namespace')
                node=consumer_nodes[value];origin=node.get('origin',{})
                require(node['op']=='entry_cell'and node['type']==ty and node['args']==[Address(-2050,(consumer,root))],'Typed consumer leaf retains exact prior rootSlot')
                require(all(origin.get(key)==expected for key,expected in(('stage',consumer),('priorStage',earlier),('parameterRow',parameter),('input',11),('index',root),('aux',0)))and origin.get('rawDefault')is False,'Prior source recipe is not a current-stage or raw-default premise')
                require(origin.get('sourceGetter')==dict(stage=earlier,scope=scope,index=product['index']),'Prior source getter scope identity')
                expected=(consumer,value,earlier,root,parameter,alias,getter)
                if return_source:expected_sources.append(expected)
                else:
                    actual=candidate[position]
                    require(type(actual)in(tuple,list)and len(actual)==7 and all(type(word)is int and 0<=word<NONE for word in actual)and tuple(actual)==expected,'Independent complete earlier-stage/rootSlot/alias incidence')
                key=consumer,value;require(key not in seen,'No duplicate original consumer prior leaf');seen.add(key);position+=1
            found=0
            for at in range(len(row['stage']['graph']['nodes']),len(row['adapter'].nodes)):
                budget.charge();node=row['adapter'].nodes[at]
                if node['op']=='entry_cell'and node.get('origin',{}).get('input')==11:
                    found+=1;require((consumer,at)in seen,'No omitted appended PRIOR_ROOT leaf')
            require(found==len(row['plan']['priors']),'Complete prior source declaration coverage')
        require(position==total,'Exact original prior sequence extent')
        if return_source:return tuple(expected_sources)
        return dict(status='passed-independent-original-prior-incidence',priorCount=total,managedOfferBytes=offer,sameEarlierSourceSnapshot=True,finitePremiseQualified=False,priorValidityRematerializationQualified=False,actualOccurrenceSchedulingQualified=False)
    except(KeyError,IndexError,TypeError,ValueError,OverflowError)as error:
        raise Refusal('export-prior-check','Malformed original prior source/candidate incidence')from error
    finally:
        stages=candidate=row=previous=original=products=nodes=parameters=previous_parameters=metadata=product=roots=consumer_nodes=node=origin=seen=expected_sources=None


def _parameter_table(program,stages,budget):
    """Stream exact global public metadata from the three fresh source proofs."""
    def require(condition,detail):
        budget.charge()
        if not condition:raise Refusal('export-parameter-table-check',detail)
    tables=tuple(row['proof']['inputs']['parameters']for row in stages);count=len(tables[0])
    require(len(tables)==3 and all(len(table)==count for table in tables)and program.count('parameters')==count,'Exactly the same complete source parameter cardinality in all stages and the SDK table')
    fields=('osdi_index','scope','type','flags','primitive_default_bits')
    for index in range(count):
        expected=tables[0][index];name=expected['name'];require(type(name)is str,'Original public parameter name')
        values=tuple(expected[field]for field in fields)
        for table in tables[1:]:
            metadata=table[index];budget.charge(len(name)+len(fields))
            require(tuple(metadata[field]for field in fields)==values and metadata['name']==name,'All source stages agree on the same scoped parameter, type, flags, default and exact name')
        declared=program.row('parameters',index)
        require(declared[:3]+declared[5:]==values,'Every serialized parameter has its exact original scoped metadata')
        position=0
        for character in name:
            budget.charge(4);encoded=character.encode('utf8')
            for byte in encoded:
                require(position<declared[4]and program.row('strings',declared[3]+position)[0]==byte,'Exact original parameter UTF8 name byte incidence');position+=1
        require(position==declared[4],'Exact original parameter name byte extent')
    return count


def _public_occurrence_roots(program,stages,claims,roots,occurrences,controls,publications,descriptor,register_owner,seen_blocks,budget):
    def require(condition,detail):
        budget.charge()
        if not condition:raise Refusal('export-public-root-check',detail)
    expected={};groups={};parameters={};epilogues={};fq_occurrences={}
    for stage,source_roots in enumerate(roots):
        for ordinal,root in enumerate(source_roots):
            budget.charge();kind={'F':1,'Q':2,'GETTER_VALUE':5,'COLLAPSE':6}.get(root.kind)
            if kind is None:continue
            if kind==5:index,aux=root.index,stages[stage]['proof']['inputs']['parameters'][root.index]['scope']
            elif kind==6:
                require(0<=root.index<len(descriptor['pairs']),'Original collapse field ordinal');index,aux=descriptor['pairs'][root.index]
            else:index,aux=root.index,NONE
            expected.setdefault((stage,kind,index,aux),set()).add(ordinal)
            if kind in(1,2):
                require(_claim_activity(claims[stage],root.node,budget)is not None,'Every original F/Q output belongs to its checked AD projection')
                for col in range(11):expected.setdefault((stage,kind+2,index,col),set()).add(ordinal)
    for publication in publications:
        require(type(publication)in(tuple,list)and len(publication)==8 and all(type(word)is int and 0<=word<=NONE for word in publication),'Exact eight-word public-root comparison incidence')
        function,kind,index,aux,sdk,stage,ordinal,at=publication;key=function,kind,index,aux
        require(function==stage and stage<3 and key in expected and ordinal in expected[key]and at<len(occurrences),'Public root has its independently derived source incidence')
        record=occurrences.row(at);root=roots[stage][ordinal]
        require(record[:4]==(stage,root.node,function,2)and record[4:9]==(root.terminal,ordinal,NONE,NONE,NONE),'Public output uses its exact primary source/root demand')
        actual=program.row('roots',sdk);require(actual[:2]==(function,kind)and actual[3:]==(index,aux,0),'Exact serialized SDK root identity')
        group=groups.setdefault(key,dict(sdk=sdk,incoming={}))
        require(group['sdk']==sdk and ordinal not in group['incoming'],'One SDK root receives each original terminal incidence once')
        if kind in(1,2):fq_occurrences[stage,ordinal]=at
        if kind in(3,4):
            require(aux<11,'Original raw derivative column');value=record[14]+(record[9]&((1<<aux)-1)).bit_count()if record[9]&(1<<aux)else NONE
        else:value=record[12]
        if kind==5:
            metadata=stages[stage]['proof']['inputs']['parameters'][index];declared=program.row('parameters',index)
            require(declared[:3]==(metadata['osdi_index'],metadata['scope'],metadata['type'])and declared[5:]==(metadata['flags'],metadata['primitive_default_bits']),'Public parameter retains its original scoped metadata')
            require((stage,index)not in parameters,'One original parameter publication');parameters[stage,index]=tuple(publication)
        block=controls[(stage,stage,NONE)][3]['finalSourceBlocks'][root.terminal];group['incoming'][ordinal]=(block,value,at)
    require(set(groups)==set(expected),'No omitted SDK output or invented hidden root')
    require({group['sdk']for group in groups.values()}==set(range(program.count('roots'))),'Every serialized SDK root is accounted')
    for key,group in groups.items():
        require(set(group['incoming'])==expected[key],'Every original terminal supplies its full public-root group');function,kind,index,aux=key;actual=program.row('roots',group['sdk']);destination=actual[2];incoming=list(group['incoming'].values())
        for pred,value,at in incoming:
            if kind in(3,4):require(fq_occurrences.get((function,occurrences.row(at)[5]))==at,'True G/C uses the same original F/Q occurrence')
            source=program.row('blocks',pred);require(source[0]==function and source[5]==1,'Original successful terminal jumps to its publication epilogue')
            if function in epilogues:require(epilogues[function]==source[7],'One function publication epilogue')
            else:epilogues[function]=source[7]
        budget.charge(len(incoming))
        direct=len(incoming)==1 and(destination==incoming[0][1]if incoming[0][1]!=NONE else program.constant(destination)==(1,0))
        if not direct:
            constant=program.constant(destination)
            direct=constant is not None and all(value==destination or value==NONE and constant==(1,0)for pred,value,at in incoming)
        if not direct:
            require(program.phi_blocks[destination]==epilogues[function],'Public epilogue owns the simultaneous root destination');wanted={pred:value for pred,value,at in incoming};found=0
            require(len(wanted)==len(incoming),'Unique original terminal predecessor per public root')
            for edge in program.phi(destination):
                budget.charge();found+=1;require(edge[1]in wanted and edge[0]==destination and edge[3]==0,'Only exact source terminal predecessors feed the public phi');value=wanted.pop(edge[1])
                require(edge[2]==value if value!=NONE else program.constant(edge[2])==(1,0),'Public phi transfers the same F/Q/raw-column/parameter/topology value')
            require(not wanted and found==len(incoming),'Complete source terminal epilogue transfer');require(register_owner[destination]in(NONE,NONE-1),'Public phi is not a hidden source computation');register_owner[destination]=NONE-1
    for function,block in epilogues.items():
        final=program.row('blocks',block);require(final[0]==function and final[2]==0 and final[5:9]==(0,NONE,NONE,NONE),'Publication epilogue performs only its checked simultaneous transfers and return');seen_blocks[block]=1
    return parameters,epilogues


def check_occurrences(program,stages,claims,required_roots,occurrences,controls,public_roots,budget,*,descriptor_contract,maximum_rows,maximum_control_pairs,managed_bytes,occupied_bytes,storage=None):
    """Compose the original source, global occurrence and public-root namespaces."""
    owner=None;scalar_guard_closers=[];scalar_guards=registry=register=None
    def require(condition,detail):
        budget.charge()
        if not condition:raise Refusal('export-original-occurrence-check',detail)
    try:
        require(type(stages)is tuple and len(stages)==len(claims)==len(required_roots)==3,'Three ordered original source/qualified-claim stages')
        require(getattr(occurrences,'sealed',False)and program.raw_nodes==11,'Sealed original occurrence tape and original raw11 authority')
        count=len(occurrences);nc=len(controls);np=len(public_roots);ni=program.count('instructions');nr=program.count('registers');nb=program.count('blocks');root_upper=0;source_extent=0
        require(type(maximum_rows)is int and maximum_rows>0 and type(maximum_control_pairs)is int and maximum_control_pairs>=0,'Explicit total row and source-control frontier offers')
        for number,row in enumerate(stages):
            require(row['stage']['stage']==number and row['adapter'].source_stage is row['stage']and row['adapter'].source_original is row['original'],'Exact original stage and adapter owners')
            blocks=row['stage']['graph']['blocks'];budget.charge(len(blocks))
            source_extent+=len(row['adapter'].nodes)+sum(len(block['code'])for block in blocks);root_upper+=len(row['inventory']['observations'])+2*len(row['plan']['products'])+len(row['inventory']['reachedBlocks'])
        require(3<=nc<=count+3 and all(type(value)is int and 0<=value<NONE for value in(count,nc,np,ni,nr,nb))and source_extent+count+nc+np+ni+nr+nb+program.count('phi_edges')+program.count('parameters')<=maximum_rows,'Cumulative original/candidate/target extent')
        prior_offer=65536+512*sum(len(row['plan']['priors'])for row in stages)
        scalar_guard_offer=3072+1024*root_upper+512*sum(len(row['stage']['boundaryValues'])+len(row['proof']['successors'])for row in stages)
        offer=FileIndex.MANAGED_BYTES+196608+3072+scalar_guard_offer+2048*(root_upper+nc+np)+prior_offer
        require(all(type(value)is int for value in(managed_bytes,occupied_bytes))and 0<=occupied_bytes<managed_bytes<=2**63-1 and occupied_bytes+offer<=managed_bytes,'All source, claim and candidate owners coexist with independent boundary indexes')
        _storage_owner(program,storage,budget)
        budget.charge(offer-FileIndex.MANAGED_BYTES-prior_offer)
        for number,row in enumerate(stages):
            check_source=getattr(claims[number],'check_source',None)
            require(callable(check_source),'Full mapping requires the public qualified claim/source association check')
            check_source(*(row[key]for key in('original','stage','adapter','plan','inventory','checked','proof')))
            require(claims[number].entry==row['stage']['graph']['entry']and len(claims[number].nodes)==len(row['adapter'].nodes),'Claim/source entry and full original-ID namespace')
        formal_declarations=tuple(_formal_declarations(row,budget)for row in stages)
        nonvalue_declarations=tuple(_scheduled_nonvalue_declarations(row,budget)for row in stages)
        parameter_count=_parameter_table(program,stages,budget)
        priors=_derive_prior_sources(stages,budget,managed_bytes=managed_bytes,occupied_bytes=occupied_bytes+offer-prior_offer)
        scalar_guards=[];roots=[]
        for row in stages:
            registry,register,release=_scalar_guard_registry(row,budget,root_upper);scalar_guard_closers.append(release)
            roots.append(tuple(_occurrence_roots(row,budget,register_scalar_guard=register)));scalar_guards.append(registry)
        roots=tuple(roots)
        for number in range(3):require(tuple(required_roots[number])==roots[number],'Complete independently derived source/root incidence and order')
        prior_by_source={(row[0],row[1]):row for row in priors};control_by_key={};contexts=[];context_by_key={};root_offsets=[0];control_ordinals=[]
        for source_roots in roots:
            root_offsets.append(root_offsets[-1]+len(source_roots));index={}
            for ordinal,root in enumerate(source_roots):
                budget.charge()
                if root.kind=='CONTROL':require(root.index not in index,'Unique source control incidence');index[root.index]=ordinal
            control_ordinals.append(index)
        for entry in controls:
            require(type(entry)in(tuple,list)and len(entry)==4 and all(type(word)is int and 0<=word<=NONE for word in entry[:3]),'Existing four-field original control comparison entry')
            key=tuple(entry[:3]);require(key not in control_by_key and key[0]<3 and key[1]<3,'Unique original control context');control_by_key[key]=entry
        for number in range(3):
            key=number,number,NONE;require(key in control_by_key,'Every original function has its primary control context');context_by_key[key]=len(contexts);contexts.append(key)
        disk=8*count+4*(3*nc+1+ni+nr+nb)+nb+root_offsets[-1]+128;owner=FileIndex(program.path.parent,budget,disk,storage=storage)
        context_of=owner.words('I',count,NONE);counts=owner.words('I',nc);offsets=owner.words('I',nc+1);ordered=owner.words('I',count);cursor=owner.words('I',nc)
        instruction_owner=owner.words('I',ni,NONE);register_owner=owner.words('I',nr,NONE);source_block_owner=owner.words('I',nb,NONE);root_seen=owner.words('B',root_offsets[-1]);seen_blocks=owner.words('B',nb)
        for at in range(count):
            record=occurrences.row(at)
            require(type(record)is tuple and len(record)==24 and record[23]==1 and all(type(word)is int and 0<=word<=NONE for word in record),'Complete immutable original occurrence row')
            stage,source,function,kind,block,ordinal,edge,anchor_parent,parent,mask=record[:10]
            require(stage<3 and stage<=function<3 and source<len(stages[stage]['adapter'].nodes)and kind<5 and mask<2048 and all(value==NONE or value<at for value in(anchor_parent,parent)),'Original source/function namespace and preceding parent incidences')
            if parent==NONE:
                require(stage==function,'An earlier snapshot cannot appear without its consuming prior');key=stage,function,NONE
            else:
                predecessor=occurrences.row(parent);require(predecessor[2]==function,'Parent and demand use the same target function')
                if predecessor[0]==stage:key=contexts[context_of[parent]]
                else:
                    prior=prior_by_source.get((predecessor[0],predecessor[1]));require(prior is not None and prior[2]==stage and predecessor[13]!=NONE,'Only the exact source prior opens a strictly earlier flag reconstruction');key=stage,function,parent
                    if key not in context_by_key:
                        require(key in control_by_key and len(contexts)<nc,'Each reconstructed earlier snapshot has its declared original control view');context_by_key[key]=len(contexts);contexts.append(key)
            context=context_by_key[key];context_of[at]=context;counts[context]+=1
            if kind in(0,1,2)or kind==3 and ordinal==NONE:require(anchor_parent==key[2],'Original anchors retain their independently derived enclosing prior')
            if kind==2:
                require(ordinal<len(roots[stage]),'Complete original root ordinal namespace');root=roots[stage][ordinal]
                require(block==root.terminal,'Original root anchor binds its independently derived terminal')
                if parent==key[2]:require(source==root.node,'Original root demand binds its exact source scalar')
                else:require(parent<at and occurrences.row(parent)[3:8]==record[3:8],'Original root descendant retains its immediate demander')
                if key[2]==NONE and parent==NONE:
                    position=root_offsets[stage]+ordinal;require(not root_seen[position],'One primary demand per original root incidence');root_seen[position]=1
            elif kind==1:
                require(ordinal==0 and block<len(stages[stage]['stage']['graph']['blocks']),'Original branch anchor namespace');ending=stages[stage]['stage']['graph']['blocks'][block]['end']
                require(ending[0]=='branch','Exact original source branch anchor')
                if parent==key[2]:
                    require(source==ending[1],'Original branch read borrows its exact source predicate')
                    if key[2]==NONE:
                        pos=control_ordinals[stage].get(block);require(pos is not None,'Original branch has its complete source control incidence');root=roots[stage][pos]
                        require(root.terminal==block and root.node==source and not root_seen[root_offsets[stage]+pos],'One exact original control read');root_seen[root_offsets[stage]+pos]=1
                else:require(parent<at and occurrences.row(parent)[3:8]==record[3:8],'Branch dependency retains its immediate original demander')
        require(len(contexts)==nc and set(contexts)==set(control_by_key),'No invented control region or omitted source-derived prior context')
        position=0
        for context in range(nc):offsets[context]=position;cursor[context]=position;position+=counts[context]
        offsets[nc]=position;require(position==count,'Every original occurrence belongs to one checked source context')
        for at in range(count):context=context_of[at];position=cursor[context];ordered[position]=at;cursor[context]=position+1
        for context,key in enumerate(contexts):
            stage,function,parent=key;view=control_by_key[key][3];graph=stages[stage]['stage']['graph'];reached=stages[stage]['inventory']['reachedBlocks'];fn=program.row('functions',function)
            require(set(view)=={'sourceBlocks','finalSourceBlocks','edgeBlocks','finalEdgeBlocks','preheader'}and len(view['sourceBlocks'])==len(view['finalSourceBlocks'])==len(graph['blocks'])and len(view['edgeBlocks'])==len(view['finalEdgeBlocks'])==2*len(graph['blocks']),'Complete original source/control extent')
            current=0;previous=-1
            for block,body in enumerate(graph['blocks']):
                budget.charge();live=current<len(reached)and reached[current]==block
                if live:require(block>previous,'Exact ascending source reached sequence');previous=block;current+=1
                entry,final=view['sourceBlocks'][block],view['finalSourceBlocks'][block]
                if not live:require(entry==final==NONE,'Unreached original source block allocates no target entry or exit')
                else:
                    require(fn[2]<=entry<fn[2]+fn[3]and fn[2]<=final<fn[2]+fn[3]and source_block_owner[entry]==NONE,'Unique function-owned reached source entry and final continuation');source_block_owner[entry]=context
                ending=body['end'];targets=ending[1:]if ending[0]=='jump'else ending[2:]if ending[0]=='branch'else()
                for slot in range(2):
                    begin,end=view['edgeBlocks'][2*block+slot],view['finalEdgeBlocks'][2*block+slot]
                    require((begin==NONE)==(end==NONE),'Original edge entry and completed exit have the same presence')
                    if not live or slot>=len(targets)or view['sourceBlocks'][targets[slot]]==NONE:require(begin==NONE,'No target edge for an excluded original successor')
                    elif begin!=NONE:require(fn[2]<=begin<fn[2]+fn[3]and fn[2]<=end<fn[2]+fn[3],'Original predecessor entry/exit remain function owned')
            require(current==len(reached)and view['sourceBlocks'][graph['entry']]!=NONE,'Every source-qualified reached block is represented')
        for stage in range(3):
            for ordinal,root in enumerate(roots[stage]):require(root_seen[root_offsets[stage]+ordinal],'No omitted original primal/control/getter/topology/status incidence')
        descriptor=_descriptor_contract(program,descriptor_contract,budget,managed_bytes=managed_bytes,occupied_bytes=occupied_bytes+offer)
        parameter_public,epilogues=_public_occurrence_roots(program,stages,claims,roots,occurrences,control_by_key,public_roots,descriptor,register_owner,seen_blocks,budget)
        getter_by_prior={};immutable=[]
        for stage,row in enumerate(stages):
            entries=row['proof']['inputs']['entries'];arguments=row['proof']['inputs']['arguments']
            immutable.append(frozenset(entry['node']for entry in entries if entry['binding'].get('kind')=='sdk'and entry['binding'].get('input')in(1,10,15))|frozenset(entry['node']for entry in arguments if entry['binding']==dict(kind='sdk',input=3,type=1)or entry['binding'].get('kind')=='sum-port-connected'))
            _status_vocabulary(row,budget,directory=program.path.parent,maximum_rows=maximum_rows,managed_bytes=managed_bytes,occupied_bytes=occupied_bytes+offer+65536,storage=storage)
        for context,key in enumerate(contexts):
            stage,function,parent=key
            if parent==NONE:continue
            prior=prior_by_source[occurrences.row(parent)[:2]];found=[]
            for position in range(offsets[context],offsets[context+1]):
                at=ordered[position];record=occurrences.row(at);budget.charge()
                if record[3]==2 and record[8]==parent and roots[stage][record[5]].kind=='GETTER_VALUE'and roots[stage][record[5]].index==prior[4]:found.append(at)
            require(len(found)==1,'Each source prior has one exact earlier getter continuation');getter_by_prior[parent]=found[0]
        components=[]
        for context,key in enumerate(contexts):
            stage,function,parent=key;source=stages[stage];graph=dict(source['stage']['graph'],nodes=source['adapter'].nodes)
            workspace=dict(key=key,id=context,extent=(offsets[context],offsets[context+1]),ordered=ordered,stages=stages,claims=claims,roots=roots,scalar_guards=scalar_guards,controls=control_by_key,prior_by_source=prior_by_source,parameter_public=parameter_public,getter_by_prior=getter_by_prior,immutable=immutable,formal_declarations=formal_declarations,nonvalue_declarations=nonvalue_declarations,reached_set=frozenset(source['inventory']['reachedBlocks']),epilogues=epilogues,instruction_owner=instruction_owner,register_owner=register_owner,seen_blocks=seen_blocks)
            if parent!=NONE:workspace['readiness']=_prior_readiness(stages,prior_by_source[occurrences.row(parent)[:2]],budget)
            components.append(_check_local_occurrences(program,graph,claims[stage],{},occurrences,budget,number=function,source_stage=stage,boundary=source['stage']['sourceNodeCount'],maximum_rows=maximum_rows,managed_bytes=managed_bytes,occupied_bytes=occupied_bytes+offer+65536,allow_guard=True,allow_lazy=True,control=control_by_key[key][3],maximum_control_pairs=maximum_control_pairs,_full=workspace,storage=storage))
        for ordinal in range(ni):require(instruction_owner[ordinal]!=NONE,'Every serialized instruction has one independently checked original context')
        for block in range(nb):require(seen_blocks[block],'Every target block belongs to source control, exact prior continuation or public epilogue')
        for register in range(nr):
            budget.charge()
            if program.phi_blocks[register]>=0:require(register_owner[register]!=NONE,'Every serialized simultaneous transfer has a source or public-root owner: '+str(register))
            if program.input(register)is not None:require(register_owner[register]!=NONE,'Every serialized input has an exact original snapshot recipe')
        for number,row in enumerate(stages):claims[number].check_source(*(row[key]for key in('original','stage','adapter','plan','inventory','checked','proof')))
        return dict(status='passed-independent-connected-original-occurrence-mapping',sourceStages=3,contexts=nc,occurrences=count,publicRootIncidences=np,serializedSDKRoots=program.count('roots'),parameterRows=parameter_count,sourceParameterTableChecked=True,descriptor=descriptor,components=components,managedOfferBytes=offer,scratchStorageOfferBytes=disk,indexIO=owner.metrics,wholeOriginalModelQualified=False,runtimeEquivalent=False)
    except(KeyError,IndexError,TypeError,ValueError,OverflowError)as error:
        raise Refusal('export-original-occurrence-check','Malformed original source/global occurrence boundary')from error
    finally:
        try:_close_owned(sys.exception(),owner)
        finally:
            for release in reversed(scalar_guard_closers):release()
            program=stages=claims=required_roots=occurrences=controls=public_roots=owner=priors=roots=contexts=context_by_key=control_by_key=prior_by_source=scalar_guards=registry=register=release=scalar_guard_closers=nonvalue_declarations=None


def check_stage(program,graph,claim,public,inputs,mapping,budget,maximum_rows=100000,*,managed_bytes=2147483648,occupied_bytes=0,required_roots=(),storage=None):
    # FIXME(INCOMPLETE_IMPLEMENTATION): ActualBoundary must join the fresh
    # checked sparse-r4 view before this StageRule mapping contract can qualify
    # original-model export. Local source fixtures do not complete that gate.
    offsets=users=work=activity=queued=node_seen=consumed=seen_blocks=needed=indices=None
    try:
        def require(condition,detail):
            budget.charge()
            if not condition:raise Refusal('export-check',detail)
        require(type(maximum_rows)is int and maximum_rows>0,'Explicit row bound')
        n=len(graph['nodes']);blocks=graph['blocks'];records=mapping['nodes'];function=mapping['stage'];edges=0
        require(function in(0,1,2)and program.raw_nodes==11 and len(records)==len(claim.nodes)==n and 0<n<=maximum_rows,'Complete original source/raw11 mapping extent')
        require(len(mapping.get('requiredRoots',()))==len(required_roots),'Complete authority-supplied required root manifest')
        for expected,candidate in zip(required_roots,mapping.get('requiredRoots',())):
            require(isinstance(expected,ProjectionRoot)and isinstance(candidate,ProjectionRoot)and expected.kind in('GETTER_VALUE','GETTER_GIVEN','F','Q','G','C','COLLAPSE','RETURN','STATUS','CONTROL','EFFECT','PRESERVE')and expected==candidate,'Exact required root incidence from independent source authority')
        total=n+sum(program.count(name)for name in program.sections if name!='strings')+len(blocks)+len(public)+len(required_roots)
        if total>maximum_rows:raise Refusal('export-check-capacity','Cumulative source/target row bound')
        scratch_offer=13*n+4*maximum_rows+program.count('instructions')+program.count('blocks')+128
        offer=131072+FileIndex.MANAGED_BYTES+512*(len(public)+len(blocks))
        if any(type(x)is not int for x in(managed_bytes,occupied_bytes))or not 0<=occupied_bytes<managed_bytes<=2147483648 or occupied_bytes+offer>managed_bytes:
            raise Refusal('export-check-capacity','Independent source/activity/control scratch coexists with caller owners')
        _storage_owner(program,storage,budget)
        budget.charge(offer-FileIndex.MANAGED_BYTES)
        indices=FileIndex(program.path.parent,budget,scratch_offer,storage=storage)
        offsets=indices.words('I',n+1);work=indices.words('I',n);activity=indices.words('H',n)
        queued=indices.words('B',n);node_seen=indices.words('B',n);needed=indices.words('B',n)
        consumed=indices.words('B',program.count('instructions'));seen_blocks=indices.words('B',program.count('blocks'))
        head=tail=0
        def demand(at,preserve=False):
            nonlocal tail
            require(type(at)is int and 0<=at<n,'Required source demand namespace')
            node=graph['nodes'][at]
            if preserve:
                require((node['type']not in TYPES or node['type']=='unsigned long')and node['op']in('entry_cell','constant'),'Explicit preserve root is an opaque/native-word leaf')
                node_seen[at]=3
            elif node_seen[at]==3 or node['type']not in TYPES or node['type']=='unsigned long'and node['op']!='constant':
                raise Refusal('export-check-incomplete','Required numeric/effect read of opaque/native-word source '+str(at))
            if not needed[at]:needed[at]=1;work[tail]=at;tail+=1
        for root in required_roots:demand(root.node,root.kind=='PRESERVE')
        for row in public:demand(row['value'])
        for body in blocks:
            budget.charge();end=body['end']
            if end[0]=='branch':demand(end[1])
            elif end[0]=='return'and len(end)>1 and end[1]is not None:demand(end[1])
            for at in body['code']:
                budget.charge();require(type(at)is int and 0<=at<n,'Original source schedule namespace')
                if graph['nodes'][at]['op']not in ('entry_cell','constant','cell_phi','phi'):demand(at)
        for(terminal,cell),at in graph['roots'].items():
            budget.charge()
            if cell=='return':demand(at)
        while head<tail:
            at=work[head];head+=1;budget.charge();node=graph['nodes'][at]
            for child in _children(node):
                budget.charge();edges+=1
                if total+edges>maximum_rows:raise Refusal('export-check-capacity','Demanded source operand incidence bound')
                demand(child)
        require(len(mapping.get('needed',()))==n,'Complete candidate source demand mask')
        for at in range(n):
            value=mapping['needed'][at];require(type(value)is int and value in(0,1)and value==needed[at],'Independently derived public/control/status/effect demand closure')
        for at,node in enumerate(graph['nodes']):
            budget.charge()
            if not needed[at]:continue
            for child in _children(node):offsets[child+1]+=1;budget.charge()
        cursor=0
        for at in range(n):cursor+=offsets[at+1];offsets[at+1]=cursor;work[at]=offsets[at];budget.charge()
        users=indices.words('I',edges)
        for at,node in enumerate(graph['nodes']):
            budget.charge()
            if not needed[at]:continue
            for child in _children(node):users[work[child]]=at;work[child]+=1;budget.charge()
        coordinates=claim.coordinates
        require(not coordinates or len(coordinates)==11,'Original raw11 authority or a source stage with no raw inputs')
        raw_cells={}
        for col,coordinate in enumerate(coordinates):
            require(coordinate.column==col and 0<=coordinate.node<n,'Ordered original raw coordinate authority')
            node=graph['nodes'][coordinate.node]
            require(node['op']=='entry_cell'and node['type']=='double'and node['args']==[coordinate.cell]and coordinate.cell not in raw_cells,'Exact raw source cell identity')
            raw_cells[coordinate.cell]=col
        head=tail=count=0
        def push(at):
            nonlocal tail,count
            if not queued[at]:
                require(count<n,'Bounded raw activity worklist');work[tail]=at;tail=(tail+1)%n;count+=1;queued[at]=1
        for at,node in enumerate(graph['nodes']):
            budget.charge()
            if needed[at]and node['op']=='entry_cell'and node['type']in TYPES:
                col=raw_cells.get(node['args'][0]);recipe=inputs.get(at)
                if col is not None:
                    require(recipe==(10,col,NONE),'Repeated reads share exact independent raw seed');activity[at]|=1<<col;push(at)
                elif recipe is not None:require(recipe[0]!=10,'No invented raw source entry')
        while count:
            at=work[head];head=(head+1)%n;count-=1;queued[at]=0;budget.charge()
            for pos in range(offsets[at],offsets[at+1]):
                user=users[pos];merged=activity[user]|activity[at];budget.charge()
                if merged!=activity[user]:activity[user]=merged;push(user)
        head=tail=0;validity_count=0
        def forward_demand(at):
            nonlocal tail,validity_count
            require(type(at)is int and 0<=at<n and needed[at]&1 and graph['nodes'][at]['type']in('double','int','unsigned int','bool','_Bool'),'Forward demand retains an admitted numeric source owner')
            if not needed[at]&2:needed[at]|=2;work[tail]=at;tail+=1;validity_count+=1
        for at,node in enumerate(graph['nodes']):
            budget.charge()
            if needed[at]&1 and node['op']=='builtin'and node['args'][0]in('isfinite','__builtin_isfinite','__inline_isfinited'):
                require(node['type']=='int'and len(node['args'][1])==1 and tuple(node['args'][2])==('double',),'Original isfinite flag demand signature')
                forward_demand(node['args'][1][0])
        while head<tail:
            at=work[head];head+=1;budget.charge()
            for child in _validity_children(graph['nodes'][at],graph):budget.charge();forward_demand(child)
        def record(at):return records[at]
        def primal(at):
            target=records[at]['primal']
            require(needed[at]&1 and graph['nodes'][at]['type']in TYPES and target!=NONE,'Demanded numeric use cannot read preserve-only source witness')
            return target
        def derivative(at,col):return records[at]['derivatives'].get(str(col))
        def zero(register):return program.constant(register)==(1,0)
        def definition(register):
            row=program.definition(register)
            if row is None:return None
            return row[:5]
        def mark(register):
            require(0<=register<len(program.definitions)and program.definitions[register]>=0,'Defined target source instruction')
            ordinal=program.definitions[register];consumed[ordinal]=1;return ordinal
        def edge_set(register):return set(program.phi(register))
        def expression(register,tree,children,col,result,current,depth=0):
            require(depth<64 and type(tree)is tuple and 1<=len(tree)<=3,'Bounded qualified derivative expression')
            tag=tree[0]
            if tag=='operand':return register==primal(children[tree[1]])
            if tag=='tangent':
                target=derivative(children[tree[1]],col);return register==target if target is not None else zero(register)
            if tag=='result':return register==result
            if tag=='bits':return program.constant(register)==(1,int(tree[1],16))
            opcode={'negative':3,'log':16,'pow':67,'+':44,'-':45,'*':46,'/':47}.get(tag);row=definition(register)
            if opcode is None or row is None or row[0]!=opcode or row[4]!=NONE:return False
            ordinal=mark(register)
            if program.instruction_blocks[ordinal]!=current:return False
            return expression(row[2],tree[1],children,col,result,current,depth+1)and(row[3]==NONE if len(tree)==2 else expression(row[3],tree[2],children,col,result,current,depth+1))
        def local_rule(at,node,children):
            op,ty,args,site=node['op'],node['type'],node['args'],node['site'];operation=args[0]if op in('binary','builtin')else('positive'if args[0]=='+'else'negative')if op=='unary'else'cast_real'if op=='move'else'cast_real'if graph['nodes'][children[0]]['type']==ty=='double'else'cast_to_real'if ty=='double'else'cast_to_i32'if ty=='int'else'cast_to_bool'
            exponent=None;variant='general'
            if operation=='pow'and len(children)==2 and graph['nodes'][children[1]]['op']=='constant':
                value=float(graph['nodes'][children[1]]['args'][0])
                if math.isfinite(value)and value.is_integer()and abs(value)<=9007199254740991:exponent=struct.pack('>d',value).hex();variant='fixed_integer'
            source=Primitive('source-node:'+str(at)+':'+repr(tuple(site)if type(site)is list else site),operation,tuple(Operand('source-node:'+str(child),graph['nodes'][child]['type'])for child in children),ty,exponent)
            rule=claim.nodes[at].local_rule;check_primitive(source,rule,budget);require(rule.variant==variant,'Original primitive variant and literal exponent');return rule
        def fabs_primal(at,node):
            dst=primal(at);x=primal(node['args'][1][0]);outer=definition(dst)
            require(outer is not None and outer[:2]==(74,dst)and program.constant(outer[3])==(1,0),'fabs canonical positive-zero arm')
            z,zero_reg,signed=outer[2:];sign=definition(signed)
            require(sign is not None and sign[:2]==(74,signed)and sign[4]==x,'fabs original signed source arm')
            negative,neg=sign[2:4]
            require(definition(z)==(58,z,x,zero_reg,NONE)and definition(negative)==(53,negative,x,zero_reg,NONE)and definition(neg)==(3,neg,x,NONE,NONE),'fabs source zero/sign/negation operands')
            begin,end=record(at).get('instructions',(NONE,NONE));require(end-begin==5,'Exact fabs source span')
            for offset,register in enumerate((z,negative,neg,signed,dst)):
                require(mark(register)==begin+offset,'Ordered source fabs helpers')
            return z,negative

        def fabs_rules(at,node):
            child=node['args'][1][0];site=node['site'];source=Primitive('source-node:'+str(at)+':'+repr(tuple(site)if type(site)is list else site),'fabs',(Operand('source-node:'+str(child),'double'),),'double')
            rules=claim.nodes[at].local_rule;require(type(rules)is tuple and len(rules)==2,'Both qualified original fabs rules')
            for sign,rule in zip(('positive','negative'),rules):check_primitive(source,rule,budget);require(rule.variant==sign,'Original fabs rule sign identity')

        def fabs_tangent(at,node,col,target):
            row=definition(target);require(row is not None and row[:2]==(12,target)and row[3:]==(NONE,NONE),'fabs tangent barrier')
            ordinal=mark(target);current=program.instruction_blocks[ordinal];out=row[2];outer=definition(out)
            z,negative=fabs_primal(at,node)
            require(outer is not None and outer[:3]==(74,out,z),'fabs tangent uses same primal zero predicate')
            poison,inner=outer[3:];inside=definition(inner)
            require(inside is not None and inside[:3]==(74,inner,negative),'fabs tangent uses same primal sign predicate')
            negdx,dx=inside[3:];source=derivative(node['args'][1][0],col)
            require(dx==source if source is not None else zero(dx),'fabs tangent uses same original raw source column')
            require(definition(negdx)==(3,negdx,dx,NONE,NONE),'fabs negative sign tangent')
            invalid=definition(poison)
            require(invalid is not None and invalid[:2]==(16,poison)and invalid[3:]==(NONE,NONE)and program.constant(invalid[2])==(1,0xbff0000000000000),'fabs zero seam retains deferred DOMAIN poison')
            start=record(at)['instructions'][1];positions=[]
            for register in(negdx,inner,poison,out):
                position=mark(register);require(start<=position<ordinal and program.instruction_blocks[position]==current,'fabs tangent helpers retain original source path');positions.append(position)
            require(positions[0]<positions[1]<positions[3]and positions[2]<positions[3],'fabs tangent helper demand order')

        preheader=mapping.get('preheader',NONE);initial_count=0
        for at,node in enumerate(graph['nodes']):
            budget.charge()
            if not needed[at]&1 or node['type']not in TYPES or node['op']not in('phi','cell_phi'):continue
            for pred,value in node['args']:
                budget.charge()
                if pred is not None:continue
                require(node['site']is not None and node['site'][0]==graph['entry'],'Initial phi belongs to original entry block')
                require(graph['nodes'][value]['op']in('entry_cell','constant','uninitialized','source_nan'),'Initial phi payload is an original source leaf')
                if not node_seen[value]:node_seen[value]=2;initial_count+=1
        require((preheader!=NONE)==bool(initial_count),'Exactly one explicit preheader for original initial phi arms')
        def phi_predecessor(pred):return preheader if pred is None else mapping['finalSourceBlocks'][pred]
        expected_phi_count=0;numeric_count=0
        def validity(at):
            register=records[at].get('validity',NONE)
            require(needed[at]&2 and program.type(register)==3,'Independently demanded original BOOL flag')
            return register
        def check_flag(at,node,row):
            nonlocal expected_phi_count
            target=row.get('validity',NONE);span=row.get('validityInstructions');op,ty,args=node['op'],node['type'],node['args']
            if not needed[at]&2:
                require(target==NONE and span is None,'No unrequested flag or invented source premise');return
            require(program.type(target)==3,'Source flag has BOOL carrier')
            if op in('constant','entry_cell','source_nan'):
                require(span is None,'Authenticated leaf flag is not a hidden read')
                if op=='source_nan':require(program.constant(target)==(3,0),'Source-defined NaN is FALSE, not UNINIT')
                else:
                    if op=='constant'and ty=='double':require(math.isfinite(float(args[0])),'Finite original REAL literal premise')
                    if op=='entry_cell':
                        recipe=inputs.get(at);require(recipe is not None,'Original input authority supplies a finite leaf premise')
                        if recipe[0]==11 or recipe[0]==1 and recipe[2]!=NONE:raise Refusal('export-check-incomplete','Prior getter/fallback requires original pure validity rematerialization')
                    require(program.constant(target)==(3,1),'Original finite input/literal premise, never current point equality')
                return
            if op in('phi','cell_phi'):
                require(span is None and target!=row['primal'],'Original phi flag is a separate simultaneous transfer')
                expected={(target,phi_predecessor(pred),validity(value),0)for pred,value in args};found=edge_set(target)
                require(found==expected and len(found)==len(args)and program.phi_blocks[target]==mapping['sourceBlocks'][node['site'][0]],'Same original predecessor selects primal and forward flag')
                expected_phi_count+=len(found);return
            require(type(span)in(tuple,list)and len(span)==2 and span[0]==row.get('instructions',(NONE,NONE))[1],'Forward span begins after its original primal')
            children=tuple(_children(node));flag_registers=tuple(records[child].get('validity',NONE)for child in children)
            if op in('checked_load','checked_store','aggregate_store','store_if'):flag_registers=(NONE,*flag_registers[1:])
            exponent_bits=None
            if op=='builtin'and args[0]=='pow':
                exponent=graph['nodes'][args[1][1]]
                if exponent['op']=='constant'and exponent['type']=='double':
                    number=float(exponent['args'][0])
                    if math.isfinite(number)and number.is_integer():
                        exponent_bits=exponent.get('literalBits')or struct.pack('>d',number).hex()
                        require(exponent_bits==struct.pack('>d',number).hex(),'Exact original exponent literal bits/args identity')
            registers=tuple(primal(child)for child in children)
            types=checked_operand_types(program,node,graph['nodes'],children,registers,budget)
            check_forward(program,node,registers,types,flag_registers,row['primal'],target,span[0],span[1],budget,integer_exponent_bits=exponent_bits,consume=lambda ordinal:consumed.__setitem__(ordinal,1))
        for at,node in enumerate(graph['nodes']):
            row=record(at);op,ty,args=node['op'],node['type'],node['args'];dst=row['primal']
            require(row['source']==at and row['sourceSHA256']==source_digest(node,budget),'Exact source node/operator/type/site')
            require(type(row['activity'])is int and 0<=row['activity']<2048 and row['activity']==claim.nodes[at].activity,'All-source original activity provenance retained')
            require(type(row.get('needed'))is bool and row['needed']==bool(needed[at]&1),'Source row retains independent demand incidence')
            if not needed[at]&1 or ty not in TYPES or node_seen[at]==3:
                if needed[at]&1:require(node_seen[at]==3 and op in('entry_cell','constant'),'Only explicit opaque leaf preservation has no numeric register')
                require(dst==NONE and row['derivatives']=={}and'instructions'not in row and'readFailureInstruction'not in row,'Unallocated source witness has no target reads or fake tangent')
                require(row.get('validity',NONE)==NONE and'validityInstructions'not in row,'Preserve-only witness has no numeric validity authority')
                node_seen[at]=1;continue
            numeric_count+=1
            require(program.type(dst)==TYPES[ty],'Source primitive type matches target')
            require(row['activity']==activity[at],'Independently reconstructed demanded-numeric raw activity')
            integer_types=('double','int','unsigned int','bool','_Bool')
            integer_route=(op=='bitfield_store'or op in('binary','unary')and ty!='double'or op=='cast'and ty in integer_types and graph['nodes'][args[1]]['type']in integer_types and not(ty==graph['nodes'][args[1]]['type']=='double'and args[0]in('NoOp','Assignment','LValueToRValue')))
            require(set(row['derivatives'])=={str(col)for col in range(11)if activity[at]&(1<<col)},'Exact sparse derivative columns')
            for target in row['derivatives'].values():require(program.type(target)==1 and program.owners[target]==function,'Typed owned raw tangent')
            if op=='constant':
                kind=TYPES[ty]
                if kind==4:raise Refusal('export-check-incomplete','Source STRING bits require exact source-pool mapping')
                if ty=='unsigned long':bits=structural_bits(node,budget)
                elif ty=='unsigned int':
                    value=int(args[0]);require(0<=value<2**32,'Original U32 literal retains exact source domain')
                    bits=(value if value<2**31 else value-2**32)&((1<<64)-1)
                else:bits=int(node['literalBits'],16)if kind==1 and node.get('literalBits')is not None else struct.unpack('<Q',struct.pack('<d',float(args[0])))[0]if kind==1 else int(args[0])&((1<<64)-1)
                if kind==1 and node.get('literalBits')is not None:
                    require(bits==struct.unpack('<Q',struct.pack('<d',float(args[0])))[0],'Original primitive text/bits authority must agree')
                require(program.constant(dst)==(kind,bits),'Exact source primitive bits')
            elif op=='entry_cell':
                require(at in inputs and program.input(dst)==(function,dst,*inputs[at],0),'Exact source raw/scoped input binding')
            elif integer_route:
                children=tuple(_children(node));begin,end=row.get('instructions',(NONE,NONE))
                registers=tuple(primal(child)for child in children)
                types=checked_operand_types(program,node,graph['nodes'],children,registers,budget)
                check_integer(program,node,registers,types,dst,begin,end,budget,consume=lambda ordinal:consumed.__setitem__(ordinal,1))
            elif op=='binary':
                opcode=REAL.get(args[0])if graph['nodes'][args[1]]['type']=='double'else None
                require(opcode is not None and definition(dst)==(opcode,dst,primal(args[1]),primal(args[2]),NONE),'Original ordered arithmetic/predicate operands')
            elif op in('move','aggregate_copy'):require(definition(dst)==(12,dst,primal(args[0]),NONE,NONE),'Original payload hold/transfer')
            elif op=='store_if':require(args[1]==1 and definition(dst)==(74,dst,primal(args[0]),primal(args[2]),primal(args[3])),'Original expected selector and both arms')
            elif op in('phi','cell_phi'):
                expected={(dst,phi_predecessor(pred),primal(value),0)for pred,value in args};found=edge_set(dst)
                require(len(expected)==len(args)and found==expected and program.phi_blocks[dst]==mapping['sourceBlocks'][node['site'][0]],'Exact original phi payload/predecessor/join')
                expected_phi_count+=len(found)
            elif op in('checked_load','checked_store','aggregate_store'):require(args[1]==1 and definition(dst)==(12,dst,primal(args[2]),NONE,NONE),'Ordered checked source guard and payload')
            elif op in('uninitialized','source_nan'):
                poison=definition(dst)
                if ty!='double':
                    require(poison is not None and poison[0]==(10 if TYPES[ty]==3 else 6)and poison[3:]==(NONE,NONE),'Typed invalid payload conversion chain')
                    poison=definition(poison[2])
                require(poison is not None and poison[0]==16 and program.constant(poison[2])==(1,0xbff0000000000000)and poison[3:]==(NONE,NONE),'Nonnumeric DOMAIN poison never numeric zero')
            elif op=='builtin':
                values=args[1];require(tuple(args[2])==tuple(graph['nodes'][value]['type']for value in values),'Original source builtin signature')
                if args[0]=='fabs':
                    require(ty=='double'and len(values)==1 and tuple(args[2])==('double',),'Original fabs REAL signature');fabs_rules(at,node);fabs_primal(at,node)
                elif args[0]in('isfinite','__builtin_isfinite','__inline_isfinited'):
                    require(ty=='int'and len(values)==1 and tuple(args[2])==('double',)and claim.nodes[at].local_rule is None,'Original isfinite I32 signature')
                    require(definition(dst)==(8,dst,validity(values[0]),NONE,NONE),'Original isfinite consumes the source forward flag at its demand')
                    begin,end=row.get('instructions',(NONE,NONE));require(end-begin==1 and mark(dst)==begin,'Exact original one-instruction isfinite flag read')
                else:
                    opcode={'sqrt':13,'exp':14,'log':16,'atan':27,'pow':67}.get(args[0])
                    require(opcode is not None and definition(dst)==(opcode,dst,primal(values[0]),primal(values[1])if len(values)>1 else NONE,NONE),'Original elementary operator/signature')
            elif op=='unary':require(ty=='double'and args[0]in('+','-')and definition(dst)==(12 if args[0]=='+'else 3,dst,primal(args[1]),NONE,NONE),'Original REAL unary operator')
            elif op=='cast':
                source_ty=graph['nodes'][args[1]]['type'];opcode=12 if source_ty==ty else{('int','double'):7,('_Bool','double'):11,('bool','double'):11,('_Bool','int'):8,('bool','int'):8,('double','int'):6,('double','_Bool'):10,('int','_Bool'):9}.get((source_ty,ty))
                require(args[0]in('NoOp','Assignment','LValueToRValue','IntegralToFloating','IntegralCast','IntegralToBoolean','FloatingToIntegral','FloatingToBoolean')and opcode is not None and definition(dst)==(opcode,dst,primal(args[1]),NONE,NONE),'Original source conversion kind/type/domain')
            else:raise Refusal('export-check-incomplete','Unsupported original mapping '+repr((at,op,ty,node['site'])))
            check_flag(at,node,row)
            for col in range(11):
                target=derivative(at,col)
                if target is None:continue
                if op in('phi','cell_phi'):
                    expected={(target,phi_predecessor(pred),derivative(value,col)if derivative(value,col)is not None else None,0)for pred,value in args};found=edge_set(target)
                    require(len(found)==len(expected)and program.phi_blocks[target]==program.phi_blocks[dst],'Simultaneous primal/tangent phi owner')
                    for edge in found:require(any(edge[1]==pred and(edge[2]==value if value is not None else zero(edge[2]))for _,pred,value,_ in expected),'Original tangent phi predecessor/source')
                    expected_phi_count+=len(found);continue
                if op=='builtin'and args[0]=='fabs':fabs_tangent(at,node,col,target);continue
                actual=definition(target);require(actual is not None,'Raw tangent definition')
                if op=='store_if':require(actual==(74,target,primal(args[0]),derivative(args[2],col)if derivative(args[2],col)is not None else actual[3],derivative(args[3],col)if derivative(args[3],col)is not None else actual[4])and(derivative(args[2],col)is not None or zero(actual[3]))and(derivative(args[3],col)is not None or zero(actual[4])),'Same original selector controls tangent arms');mark(target);continue
                require(actual[0]==12 and actual[3:]==(NONE,NONE),'Tangent result transfers a checked REAL expression');ordinal=mark(target);current=program.instruction_blocks[ordinal]
                if integer_route:
                    if claim.nodes[at].local_rule is not None:
                        rule=local_rule(at,node,tuple(_children(node)))
                        require(rule.expression==('bits','0000000000000000'),'Original locally discrete conversion rule')
                    require(zero(actual[2]),'Original C scalar guarded-zero raw tangent')
                elif op=='binary'and args[0]in('<','>','<=','>=','==','!=')and ty=='_Bool':
                    require(all(graph['nodes'][child]['type']=='double'for child in args[1:])and claim.nodes[at].local_rule is None and zero(actual[2]),'Original REAL comparison guarded-zero tangent')
                elif op=='builtin'and args[0]in('isfinite','__builtin_isfinite','__inline_isfinited'):require(zero(actual[2]),'Finite classification tangent is original guarded zero')
                elif op=='entry_cell':require(program.constant(actual[2])==(1,0x3ff0000000000000 if inputs[at]==(10,col,NONE)else 0),'Independent raw unit tangent')
                elif op in('move','aggregate_copy','checked_load','checked_store','aggregate_store'):
                    child=args[0]if op in('move','aggregate_copy')else args[2];expected=derivative(child,col);require(actual[2]==expected if expected is not None else zero(actual[2]),'Same source payload tangent transfer')
                elif op in('uninitialized','source_nan'):require(actual[2]==dst,'Invalid tangent payload retained')
                else:
                    children=tuple(_children(node));rule=local_rule(at,node,children)
                    require(expression(actual[2],rule.expression,children,col,dst,current),'Same-primal source-bound checked local calculus')
        # Check source schedule and every split/failure edge without trusting block labels.
        fn=program.row('functions',function);first,count=fn[2:4];epilogue=mapping['epilogue']
        require(set(mapping['sourceBlocks'])==set(range(len(blocks)))and set(mapping['finalSourceBlocks'])==set(range(len(blocks)))and fn[1]==(preheader if initial_count else mapping['sourceBlocks'][graph['entry']]),'Complete original entry/block mapping')
        require(len(mapping.get('branchTruth',()))==len(blocks),'Complete source control truth bridge map')
        def block(at):
            require(type(at)is int and first<=at<first+count,'Same-stage source target block');return program.row('blocks',at)
        def own(at):require(not seen_blocks[at],'Unique source/split/epilogue block role');seen_blocks[at]=1;return block(at)
        if initial_count:
            prelude=own(preheader);position=prelude[1]
            require(prelude[4]==0 and prelude[5:9]==(1,NONE,mapping['sourceBlocks'][graph['entry']],NONE),'Explicit initial-entry jump without phi or invented source control')
            for at in range(n):
                budget.charge()
                if node_seen[at]!=2:continue
                node_seen[at]=1;node=graph['nodes'][at];op=node['op'];row=record(at)
                if op=='constant':continue
                begin,end=row.get('instructions',(NONE,NONE));require(begin==position and begin<=end<=program.count('instructions'),'Source-ID ordered initial leaf prelude')
                if op in('uninitialized','source_nan'):
                    ordinal=mark(row['primal']);require(program.instruction_blocks[ordinal]==preheader and ordinal==end-1,'Initial invalid payload is deferred in preheader')
                    if node['type']!='double':
                        inner=program.definition(row['primal'])[2];innerordinal=mark(inner);require(innerordinal==begin and program.instruction_blocks[innerordinal]==preheader,'Typed initial invalid payload encoding')
                else:require(op=='entry_cell'and begin==end,'Initial input fact has no invented source instruction')
                position=end
                if 'validityInstructions'in row:
                    flag_begin,flag_end=row['validityInstructions'];require(flag_begin==position,'Forward flag follows the same source primal')
                    for ordinal in range(flag_begin,flag_end):require(program.instruction_blocks[ordinal]==preheader,'Forward flag retains original execution path')
                    position=flag_end
                for col in range(11):
                    target=row['derivatives'].get(str(col))
                    if target is None:continue
                    ordinal=program.definitions[target]
                    require(ordinal>=position and program.instruction_blocks[ordinal]==preheader,'Initial raw tangent executes once before entry phi');position=ordinal+1
            require(position==prelude[1]+prelude[2],'No unaccounted initial-entry instruction')
        returns=[]
        for source,body in enumerate(blocks):
            current=mapping['sourceBlocks'][source];bodyrow=own(current);position=bodyrow[1]
            for at in body['code']:
                require(type(at)is int and 0<=at<n,'Original scheduled node ID')
                if node_seen[at]:continue
                node_seen[at]=1;node=graph['nodes'][at];op=node['op'];row=record(at)
                if op=='constant':continue
                begin,end=row.get('instructions',(NONE,NONE));require(begin==position and begin<=end<=program.count('instructions'),'Original source demand order')
                if op in('checked_load','checked_store','aggregate_store'):
                    failure=row.get('readFailureInstruction');require(type(failure)is int and failure==begin,'Original guard failure before read')
                    require(bodyrow[5:9]==(2,primal(node['args'][0]),bodyrow[7],bodyrow[8])and position==bodyrow[1]+bodyrow[2],'Guard terminates source prefix at exact demand')
                    failed=own(bodyrow[8]);continued=own(bodyrow[7]);require(failed[1:3]==(failure,1)and failed[5:9]==(0,NONE,NONE,NONE)and program.row('instructions',failure)==(73,NONE,2,NONE,NONE,0),'Exact terminal original model-status failure')
                    consumed[failure]=1;current=bodyrow[7];bodyrow=continued;require(continued[1]==failure+1 and end==continued[1]+1,'Source payload read only in guard continuation')
                if op not in('entry_cell','phi','cell_phi'):
                    ordinal=mark(row['primal']);require(program.instruction_blocks[ordinal]==current and ordinal==end-1,'Original primal instruction location')
                    if op in('uninitialized','source_nan')and node['type']!='double':
                        inner=program.definition(row['primal'])[2];innerordinal=mark(inner);require(innerordinal==begin and program.instruction_blocks[innerordinal]==current,'Typed poison generated at original demand')
                position=end
                if 'validityInstructions'in row:
                    flag_begin,flag_end=row['validityInstructions'];require(flag_begin==position,'Forward flag follows the same source primal')
                    for ordinal in range(flag_begin,flag_end):require(program.instruction_blocks[ordinal]==current,'Forward flag retains original execution path')
                    position=flag_end
                for col in range(11):
                    target=row['derivatives'].get(str(col))
                    if target is None:continue
                    ordinal=program.definitions[target]
                    if ordinal>=0:require(program.instruction_blocks[ordinal]==current and ordinal>=position,'Tangent is placed after same primal on same path');position=max(position,ordinal+1)
            end=body['end'];bridge=mapping['branchTruth'][source]
            require(type(bridge)is int and 0<=bridge<=NONE,'Bounded source control bridge register')
            if end[0]=='branch':
                condition_type=graph['nodes'][end[1]]['type']
                if condition_type in('bool','_Bool'):require(bridge==NONE,'Original BOOL condition has no invented conversion')
                else:
                    require(condition_type in('int','unsigned int','double')and bridge!=NONE and program.type(bridge)==3,'Original scalar C truth has an explicit BOOL bridge')
                    require(definition(bridge)==(10 if condition_type=='double'else 9,bridge,primal(end[1]),NONE,NONE),'Exact original C zero/nonzero condition conversion')
                    ordinal=mark(bridge);require(ordinal==position and program.instruction_blocks[ordinal]==current,'Control conversion is last after original source demand/tangent');position+=1
            else:require(bridge==NONE,'No control conversion on an original nonbranch block')
            require(position==bodyrow[1]+bodyrow[2]and mapping['finalSourceBlocks'][source]==current,'Exact source block suffix and final predecessor')
            if end[0]=='return':returns.append(source);expected=(1,NONE,epilogue,NONE)
            elif end[0]=='jump':expected=(1,NONE,mapping['sourceBlocks'][end[1]],NONE)
            elif end[0]=='branch':expected=(2,primal(end[1])if bridge==NONE else bridge,mapping['sourceBlocks'][end[2]],mapping['sourceBlocks'][end[3]])
            else:raise Refusal('export-check-incomplete','Original status/unreachable source control not mapped')
            require(bodyrow[5:9]==expected,'Exact original terminator/condition/successors')
        require(all(node_seen),'No omitted original scheduled source node')
        epilogue_row=own(epilogue);require(epilogue_row[2]==0 and epilogue_row[5:9]==(0,NONE,NONE,NONE),'Unique empty success return epilogue')
        for ordinal in range(program.count('instructions')):
            owner=program.row('blocks',program.instruction_blocks[ordinal])[0]
            if owner==function:require(consumed[ordinal],'No unaccounted effect/failure/instruction')
        require(all(seen_blocks[at]for at in range(first,first+count)),'No unaccounted target control path')
        actual={}
        for ordinal in range(program.count('roots')):
            fn_,kind,value,index,aux,reserved=program.row('roots',ordinal)
            if fn_==function:require((kind,index,aux)not in actual,'Unique exact public root key');actual[kind,index,aux]=value
        grouped={}
        for root in public:
            key=root['kind'],root['index'],root['aux'];terminal=root['terminal'];require(terminal in returns,'Original successful terminal observation')
            group=grouped.setdefault(key,{});require(terminal not in group,'No duplicate original terminal/root observation');group[terminal]=root['value']
        keys=set()
        for(kind,index,aux),terminals in grouped.items():
            require(kind in('F','Q','PARAMETER','COLLAPSE')and set(terminals)==set(returns),'Every original successful return supplies each source root')
            code={'F':1,'Q':2,'PARAMETER':5,'COLLAPSE':6}[kind]
            for target_kind,col in [(code,None)]+([(3 if kind=='F'else 4,c)for c in range(11)]if kind in('F','Q')else[]):
                key=(target_kind,index,aux if col is None else col);keys.add(key);require(key in actual,'No missing original F/Q/true derivative root')
                target=actual[key];found=edge_set(target);require(program.phi_blocks[target]==epilogue and len(found)==len(terminals),'Public root is simultaneous success epilogue phi')
                expected_phi_count+=len(found)
                for terminal,value in terminals.items():
                    candidates=[edge[2]for edge in found if edge[1]==mapping['finalSourceBlocks'][terminal]]
                    expected=primal(value)if col is None else derivative(value,col)
                    require(len(candidates)==1 and(candidates[0]==expected if expected is not None else zero(candidates[0])),'Root retains exact original terminal and same F/Q-derived raw tangent')
        require(set(actual)==keys and mapping['rootCount']==len(actual),'No invented public/analytic derivative root')
        actual_edges=sum(program.row('blocks',at)[4]for at in range(first,first+count));require(actual_edges==expected_phi_count,'No unaccounted phi transfer or initialization')
        return dict(status='passed-independent-source-target-mapping',nodes=n,edges=edges,rootKeys=len(actual),stage=function,managedOfferBytes=offer,scratchStorageOfferBytes=scratch_offer,indexIO=indices.metrics,rawActivityIndependent=True,rawActivityScope='demanded-numeric-closure;all-source-activity-retained-as-provenance',requiredRoots=len(required_roots),neededNumericNodes=numeric_count,forwardFlagNodes=validity_count,forwardValidityScope='local-static-source-rows;actual-occurrence-and-prior-joins-unqualified',actualOccurrenceSchedulingQualified=False,sourceControlChecked=True,domainQualified=False,historyQualified=False)
    except(KeyError,IndexError,TypeError,ValueError,OverflowError)as error:
        raise Refusal('export-check','Malformed bounded source/target mapping record')from error
    finally:
        try:_close_owned(sys.exception(),indices)
        finally:
            offsets=users=work=activity=queued=node_seen=consumed=seen_blocks=needed=graph=claim=public=inputs=mapping=required_roots=indices=None
            records=blocks=node=row=coordinates=raw_cells=program=record=primal=derivative=zero=definition=mark=edge_set=expression=local_rule=push=block=own=phi_predecessor=forward_demand=validity=check_flag=fabs_primal=fabs_rules=fabs_tangent=demand=None
