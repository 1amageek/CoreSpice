"""Bounded original C32/BOOL templates over the fixed SDK scalar opcodes."""
from Budget import Refusal
from .Tables import NONE

KINDS={'double':1,'int':2,'unsigned int':2,'bool':3,'_Bool':3}
INTEGER=('int','unsigned int','bool','_Bool')
BOOLEAN=('bool','_Bool')
COMPARE={'<':49,'>':50,'>=':51,'<=':52,'==':57,'!=':61}
REAL_COMPARE={'<':53,'>':54,'>=':55,'<=':56,'==':58,'!=':62}
# I/R/C include constant registers, excluding operands and caller destination.
TEMPLATE_LIMITS={
    'signed-arithmetic':(10,13,4),'word-arithmetic':(4,5,2),
    'signed-division':(10,15,6),'unsigned-division':(18,25,8),
    'unsigned-remainder':(20,27,8),'signed-left-shift':(14,22,9),
    'signed-right-shift':(9,14,6),'unsigned-shift':(7,10,4),
    'unary-plus':(3,4,2),'signed-negation':(5,6,2),
    'word-unary':(4,5,2),'boolean-bit-not':(5,6,2),
    'logical-not':(6,7,2),'logical':(7,9,3),
    'comparison':(5,6,2),'unsigned-comparison':(13,18,6),
    'unsigned-equality':(5,6,2),'boolean-comparison':(7,8,2),
    'word-cast':(3,4,2),'unsigned-signed-cast':(4,5,2),
    'boolean-word-cast':(4,5,2),'truth-cast':(5,6,2),'unsigned-real-cast':(6,9,4),
    'word-real-cast':(3,4,2),'real-signed-cast':(7,10,4),
    'real-unsigned-cast':(14,20,7),'unsigned-bitfield':(5,7,3)}


def _signature(node,types):
    if type(node)is not dict or any(key not in node for key in('op','type','args','site')):
        raise Refusal('export-incomplete','Original C integer node shape')
    op,ty,a=node['op'],node['type'],node['args']
    supported=False
    if ty in KINDS and all(t in KINDS for t in types) and type(a)in(list,tuple):
        if op=='binary'and len(a)==3 and len(types)==2:
            operator=a[0]
            if operator in('&&','||'):supported=ty in('int',*BOOLEAN)
            elif operator in COMPARE:
                supported=ty in('int',*BOOLEAN)and(
                    types[0]==types[1]or all(t in BOOLEAN for t in types)
                    or set(types)=={'int','unsigned int'})
            elif operator in('<<','>>'):
                supported=ty in('int','unsigned int')and types[0]==ty and types[1]in('int','unsigned int')
            elif operator in('+','-','*','/','%','&','|','^'):
                supported=ty in('int','unsigned int')and types==(ty,ty)
                if operator=='+'and ty=='unsigned int'and set(types)=={'int','unsigned int'}:
                    supported=True
        elif op=='unary'and len(a)==2 and len(types)==1:
            supported=(a[0]=='!'and ty in('int',*BOOLEAN)or
                a[0]in('+','-','~')and ty in('int','unsigned int')and types[0]==ty or
                a[0]=='~'and ty=='int'and types[0]in BOOLEAN)
        elif op=='cast'and len(a)==2 and len(types)==1:
            source=types[0];kind=a[0]
            supported=(kind in('Assignment','NoOp')and ty==source or
                kind=='NoOp'and source in BOOLEAN and ty in BOOLEAN or
                kind=='LValueToRValue'and ty==source=='double'or
                kind=='IntegralCast'and source in INTEGER and ty in('int','unsigned int')or
                kind=='IntegralToFloating'and source in INTEGER and ty=='double'or
                kind=='FloatingToIntegral'and source=='double'and ty in('int','unsigned int')or
                kind=='IntegralToBoolean'and source in('int','unsigned int')and ty in BOOLEAN or
                kind=='FloatingToBoolean'and source=='double'and ty in BOOLEAN or
                kind=='Truth'and ty=='int')
        elif op=='bitfield_store'and len(a)==2 and len(types)==1:
            supported=ty=='unsigned int'and types[0]in INTEGER and type(a[1])is int and 1<=a[1]<=32
    if not supported:
        raise Refusal('export-incomplete','Original C integer signature '+repr((op,ty,a[:1]if type(a)in(list,tuple)else a,types,node['site'])))
    return op,ty,a


def lower(node,operand_registers,operand_types,destination,emitter):
    """Return source span/support guard; child payload validity stays caller-owned.

    The guard preserves the existing checked source support. It does not label
    unqualified implementation-defined narrowing/negative shifts as C UB, nor
    turn them into original physical fatal/status conditions.
    """
    types=tuple(operand_types);operands=tuple(operand_registers)
    op,ty,args=_signature(node,types)
    if len(operands)!=len(types)or any(type(r)is not int or not 0<=r<NONE for r in(*operands,destination))or destination in operands:
        raise Refusal('export-incomplete','Caller-owned C integer register tuple')
    begin=emitter.current_instruction_count
    def c(value,kind=2):
        if kind==2:
            if type(value)is not int or not -(1<<31)<=value<(1<<31):
                raise Refusal('export-incomplete','Exact signed storage word constant')
        return emitter.constant(value,kind)
    def emit(opcode,kind,a,b=NONE,aux=NONE):
        result=emitter.register(kind);emitter.instruction(opcode,result,a,b,aux);return result
    def conjunction(a,b):return emit(74,3,a,b,c(0,3))
    def truth(value,source):return value if source in BOOLEAN else emit(10 if source=='double'else 9,3,value)
    def integer(value,source):return emit(8,2,value)if source in BOOLEAN else value
    def real(value,source):
        if source=='double':return value
        converted=emit(11 if source in BOOLEAN else 7,1,value)
        if source!='unsigned int':return converted
        negative=emit(49,3,value,c(0))
        corrected=emit(44,1,converted,c(4294967296.,1))
        return emit(74,1,negative,corrected,converted)
    def unsigned_word(value):
        high=emit(55,3,value,c(2147483648.,1))
        corrected=emit(45,1,value,c(4294967296.,1))
        selected=emit(74,1,high,corrected,value)
        return emit(6,2,selected)
    def bounds(value,low,high,strict=False):
        lower=emit(54 if strict else 55,3,value,c(float(low),1))
        upper=emit(53 if strict else 56,3,value,c(float(high),1))
        return conjunction(lower,upper)
    def count_guard(count):
        lower=emit(51,3,count,c(0));upper=emit(52,3,count,c(31))
        return conjunction(lower,upper)
    def boolean_result(value):return emit(8,2,value)if ty=='int'else value
    guard=None
    if op=='binary':
        operator=args[0];a,b=operands
        if operator in('&&','||'):
            left=truth(a,types[0]);right=truth(b,types[1])
            value=conjunction(left,right)if operator=='&&'else emit(74,3,left,c(1,3),right)
            value=boolean_result(value)
        elif operator in COMPARE:
            # Equal-rank C32 conversions preserve the low word for equality.
            # Order must interpret both words in the common unsigned domain.
            if 'unsigned int'in types and operator not in('==','!='):
                value=emit(REAL_COMPARE[operator],3,real(a,'unsigned int'),real(b,'unsigned int'))
            elif types[0]=='double':value=emit(REAL_COMPARE[operator],3,a,b)
            else:value=emit(COMPARE[operator],3,integer(a,types[0]),integer(b,types[1]))
            value=boolean_result(value)
        elif operator in('<<','>>'):
            guard=count_guard(b);value=emit(39 if operator=='<<'else 40,2,a,b)
            if ty=='int':
                nonnegative=emit(51,3,a,c(0))
                if operator=='<<':
                    restored=emit(40,2,value,b);same=emit(57,3,restored,a)
                    result_nonnegative=emit(51,3,value,c(0))
                    supported=conjunction(conjunction(nonnegative,same),result_nonnegative)
                else:supported=nonnegative
                guard=conjunction(guard,supported)
        elif operator in('/','%'):
            if ty=='unsigned int':
                left=real(a,ty);right=real(b,ty)
                quotient=emit(20,1,emit(47,1,left,right))
                mathematical=quotient if operator=='/'else emit(45,1,left,emit(46,1,quotient,right))
                value=unsigned_word(mathematical);guard=emit(61,3,b,c(0))
            else:
                minimum=emit(57,3,a,c(-(1<<31)));negative_one=emit(57,3,b,c(-1))
                not_overflow=emit(2,3,conjunction(minimum,negative_one))
                nonzero=emit(61,3,b,c(0));guard=conjunction(nonzero,not_overflow)
                value=emit(37 if operator=='/'else 38,2,a,b)
        else:
            opcode={'+':34,'-':35,'*':36,'&':42,'|':43,'^':41}[operator]
            if ty=='int'and operator in('+','-','*'):
                mathematical=emit({'+':44,'-':45,'*':46}[operator],1,real(a,ty),real(b,ty))
                guard=bounds(mathematical,-(1<<31),(1<<31)-1)
            value=emit(opcode,2,a,b)
    elif op=='unary':
        operator=args[0];a=operands[0]
        if operator=='!':value=boolean_result(emit(2,3,truth(a,types[0])))
        elif operator=='+':value=a
        elif operator=='~':value=emit(1,2,integer(a,types[0]))
        else:
            if ty=='int':guard=emit(61,3,a,c(-(1<<31)))
            value=emit(4,2,a)
    elif op=='bitfield_store':
        mask=(1<<args[1])-1;mask=mask if mask<(1<<31)else mask-(1<<32)
        value=emit(42,2,integer(operands[0],types[0]),c(mask))
    else:
        a=operands[0];source=types[0];kind=args[0]
        if kind=='Truth':value=boolean_result(truth(a,source))
        elif source==ty or kind=='NoOp'and source in BOOLEAN and ty in BOOLEAN:value=a
        elif ty in BOOLEAN:value=truth(a,source)
        elif source in BOOLEAN and ty in('int','unsigned int'):value=integer(a,source)
        elif ty=='double':value=real(a,source)
        elif source=='double':
            if ty=='int':
                guard=bounds(a,-2147483649.,2147483648.,strict=True);value=emit(6,2,a)
            else:
                # Truncate in REAL before choosing the exact signed storage word.
                negative=emit(53,3,a,c(0.,1));down=emit(20,1,a);up=emit(21,1,a)
                truncated=emit(74,1,negative,up,down)
                value=unsigned_word(truncated);guard=bounds(a,-1.,4294967296.,strict=True)
        else:
            value=a
            if source=='unsigned int'and ty=='int':guard=emit(51,3,a,c(0))
    if guard is None:guard=c(1,3)
    poison_real=emit(16,1,c(-1.,1))
    poison=poison_real if KINDS[ty]==1 else emit(10 if KINDS[ty]==3 else 6,KINDS[ty],poison_real)
    emitter.instruction(74,destination,guard,value,poison)
    return begin,emitter.current_instruction_count,guard
