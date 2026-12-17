"""Provider SourceCellSSA-to-existing-SDK lowering with explicit mapping failures."""
import struct
import json
from bisect import bisect_left
from array import array
from Budget import Refusal
from SourceAD.SourceRecordCodec import source_digest
from .Tables import NONE, plan_phi_tiles, phi_address
from .SourceMap import SourceMap,IndexMapping
from SourceAD.Contract import ProjectionRoot
from .CInteger import lower as lower_integer
from .FileIndex import FileIndex

TYPES={'double':1,'int':2,'unsigned int':2,'unsigned long':2,'bool':3,'_Bool':3,'string':4}
REAL={'+':44,'-':45,'*':46,'/':47,'<':53,'>':54,'>=':55,'<=':56,'==':58,'!=':62}
ELEMENTARY={'sqrt':13,'exp':14,'log':16,'atan':27,'pow':67}
FINITE={'isfinite','__inline_isfinited','__builtin_isfinite'}
EFFECTS={'checked_load','checked_store','aggregate_store','selected_store','effect_pointer','diagnostic'}
SHARED_BITS={(1,bits)for bits in(0,0x8000000000000000,0x3ff0000000000000,0xbff0000000000000,0x4000000000000000,0xc000000000000000,0x3fe0000000000000,0xbfe0000000000000)}|{(2,value&((1<<64)-1))for value in(0,1,-1,2,-2)}|{(3,0),(3,1)}


def source_children(node):
    """Provider scalar dependencies, never reinterpret a preserved word."""
    op,a=node['op'],node['args']
    if op in('constant','entry_cell','uninitialized','source_nan'):return
    if op in('move','aggregate_copy','bitfield_store'):yield a[0]
    elif op in('phi','cell_phi'):
        for predecessor,value in a:yield value
    elif op in('checked_load','checked_store','aggregate_store','store_if'):
        yield a[0];yield a[2]
        if op=='store_if':yield a[3]
    elif op=='binary':yield a[1];yield a[2]
    elif op in('unary','cast'):yield a[1]
    elif op=='builtin':yield from a[1]
    else:raise Refusal('export-incomplete','Demanded original effect/operand mapping is unfinished: '+op)


class StageLowering:
    """One borrowed provider graph. No source mutation or copied graph owner."""
    CONTROL_HEADER_BYTES=65536
    BLOCK_ROLES=('other','source','edge','selector','repeatedSelector','guard','branch','status','prior','string')
    BLOCK_DIAGNOSTIC_BYTES=32768
    OTHER,HEAD,EDGE,SELECTOR,REPEATED_SELECTOR,GUARD,BRANCH,STATUS,PRIOR,STRING_READ=range(len(BLOCK_ROLES))
    # FIXME(INCOMPLETE_IMPLEMENTATION): This direct source/target implementation
    # is exercised by local provider-shaped fixtures. Sparse r4 integration,
    # original integer/effect/entry-phi/getter mappings must qualify before the
    # original three-stage model export can be reported complete.
    def __init__(self,tables,number,graph,claim,public,inputs,budget,maximum_nodes,*,required_roots=(),flag_roots=(),additional_occupied_bytes=0,reached_blocks=None,active_root_ordinals=None,immutable_sources=(),declaration_seeds=(),source_adapter=None,formal_declarations=(),source_demands=(),scheduled_nonvalue_declarations=()):
        self.t=tables;self.number=number;self.graph=graph;self.claim=claim
        self.public=public;self.inputs=inputs;self.budget=budget
        self.source_adapter=source_adapter;self.source_rewrites=None if source_adapter is None else source_adapter.rewrites
        self.reached_blocks=range(len(graph['blocks']))if reached_blocks is None else reached_blocks
        if type(immutable_sources)is not tuple:raise Refusal('export-source-authority','Immutable original source ID tuple')
        self.immutable_sources=immutable_sources;previous=-1
        for value in immutable_sources:
            budget.charge()
            if type(value)is not int or not previous<value<len(graph['nodes']):raise Refusal('export-source-authority','Exact immutable original source namespace')
            previous=value
        previous=-1
        for block in self.reached_blocks:
            budget.charge()
            if type(block)is not int or not previous<block<len(graph['blocks']):raise Refusal('export-source-authority','Exact sorted unique original reached-block sequence')
            previous=block
        if not self.source_reached(graph['entry']):raise Refusal('export-source-authority','Original source entry is admitted')
        if type(additional_occupied_bytes)is not int or additional_occupied_bytes<0:raise Refusal('export-capacity','Explicit additional coexisting source/target owners')
        self.additional_occupied_bytes=additional_occupied_bytes
        self.required_roots=tuple(required_roots);self.flag_roots=tuple(flag_roots);self.constant_cache={}
        for value in self.flag_roots:
            budget.charge()
            if type(value)is not int or not 0<=value<len(graph['nodes']):raise Refusal('export-source-authority','Earlier getter validity uses its exact source namespace')
        for root in self.required_roots:
            budget.charge()
            if not isinstance(root,ProjectionRoot)or root.kind not in('GETTER_VALUE','GETTER_GIVEN','F','Q','G','C','COLLAPSE','RETURN','STATUS','CONTROL','EFFECT','PRESERVE'):
                raise Refusal('export-source-authority','Exact checked original required root incidence')
        self.active_root_ordinals=range(len(self.required_roots))if active_root_ordinals is None else active_root_ordinals
        previous=-1
        for ordinal in self.active_root_ordinals:
            budget.charge()
            if type(ordinal)is not int or not previous<ordinal<len(self.required_roots):raise Refusal('export-source-authority','Exact original active-root ordinal subset')
            previous=ordinal
        if type(declaration_seeds)is not tuple:raise Refusal('export-source-authority','Qualified declaration source ID tuple')
        self.declaration_seeds=declaration_seeds;previous=-1
        for value in declaration_seeds:
            budget.charge()
            if type(value)is not int or not previous<value<len(graph['nodes'])or not self.source_immutable(value):raise Refusal('export-source-authority','Qualified immutable declaration namespace')
            previous=value
        if type(formal_declarations)not in(list,tuple)or len(formal_declarations)>2 or type(source_demands)not in(list,tuple):
            raise Refusal('export-source-authority','Bounded borrowed original formal declarations and fresh source demands')
        self.formal_declarations=formal_declarations;self.source_demands=source_demands
        self.formal_source=None if not formal_declarations else getattr(source_adapter,'source_original',None)
        if formal_declarations:
            original=self.formal_source
            if type(original)is not dict or getattr(source_adapter,'nodes',None)is not graph['nodes']or len(source_demands)>len(graph['nodes']):
                raise Refusal('export-source-authority','Same checked source owners for original formal declarations')
            previous=1
            for row in formal_declarations:
                budget.charge()
                if type(row)not in(list,tuple)or len(row)!=4 or any(type(value)is not int for value in row):raise Refusal('export-source-authority','Exact original formal declaration incidence')
                block,position,at,argument=row
                if argument not in(2,3)or argument<=previous or position!=argument or block!=graph['entry']or not 0<=at<len(original['nodes']):raise Refusal('export-source-authority','Original numeric root formal role and ordering')
                if position>=len(original['blocks'][block]['code'])or original['blocks'][block]['code'][position]!=at or position>=len(graph['blocks'][block]['code'])or graph['blocks'][block]['code'][position]!=at:raise Refusal('export-source-authority','Original formal schedule incidence remains exact')
                if original['nodes'][at]!=dict(op='argument',type='double'if argument==2 else'unsigned int',args=[argument,dict(sourceArgument=argument)],site=[block,0]):raise Refusal('export-source-authority','Original formal declaration has its checked placeholder and type')
                previous=argument
        if type(scheduled_nonvalue_declarations)is not tuple:
            raise Refusal('export-source-authority','Borrowed checked NONVALUE schedule tuple')
        self.scheduled_nonvalue_declarations=scheduled_nonvalue_declarations
        self.nonvalue_source=None if not scheduled_nonvalue_declarations else getattr(source_adapter,'source_original',None)
        previous=(-1,-1,-1)
        for row in scheduled_nonvalue_declarations:
            budget.charge()
            original=self.nonvalue_source
            if type(row)is not tuple or len(row)!=3 or any(type(value)is not int or not 0<=value<NONE for value in row)or row<=previous:
                raise Refusal('export-source-authority','Exact ordered checked NONVALUE schedule incidence')
            block,position,at=row
            if type(original)is not dict or getattr(source_adapter,'nodes',None)is not graph['nodes']or not 0<=block<len(original['blocks'])or block>=len(graph['blocks'])or not 0<=at<len(original['nodes'])or at>=len(graph['nodes']):
                raise Refusal('export-source-authority','Same original owners for checked NONVALUE declarations')
            original_code=original['blocks'][block]['code'];code=graph['blocks'][block]['code']
            if position>=len(original_code)or original_code[position]!=at or position>=len(code)or code[position]!=at or original['nodes'][at]['op']!='uninitialized':
                raise Refusal('export-source-authority','Original UNINIT at the checked scheduled incidence '+repr(row))
            previous=row
        self.prior_reconstruction=None
        self.block_map=();self.last_block=None
        self.pending_blocks=None;self.emitted=None;self.current=None
        if len(graph['nodes'])>maximum_nodes:raise Refusal('export-capacity','Borrowed source namespace bound')
        guards=phis=0
        for node in graph['nodes']:
            budget.charge();guards+=node['op']in('checked_load','checked_store','aggregate_store','effect_pointer');phis+=node['op']in('phi','cell_phi')
        self.maximum_blocks=len(graph['blocks'])+2*guards+2
        if self.maximum_blocks>=NONE:raise Refusal('export-capacity','Split block word count')
        self.offer=self.BLOCK_DIAGNOSTIC_BYTES+139264+64*(len(self.immutable_sources)+len(self.declaration_seeds))+256*len(self.formal_declarations)+len(graph['nodes'])+28*self.maximum_blocks+16*len(graph['blocks'])+4*phis+1024*(len(public)+len(self.required_roots))
        if source_adapter is not None:self.offer+=4096+len(graph['nodes'])
        if tables.limits.occupied_bytes+self.additional_occupied_bytes+tables.BUFFER_BYTES+self.offer>tables.limits.managed_bytes:
            raise Refusal('export-capacity','Source register maps coexist with original owners')
        budget.charge(self.offer)
        if len(claim.nodes)!=len(graph['nodes'])or claim.entry!=graph['entry']:
            raise Refusal('export-source','Same qualified source/AD extent')
        self.mapping=SourceMap(graph,claim,budget,tables.limits.managed_bytes,
            tables.limits.occupied_bytes+self.additional_occupied_bytes+tables.BUFFER_BYTES+self.offer,directory=tables.directory,seeds=self.demand_seeds(),children=source_children,
            validity_roots=self.validity_roots,validity_children=self.validity_children,indexed_children=self.children_for,indexed_validity_children=self.validity_children_for,storage=tables.storage)
        try:
            self.record_sizes=self._record_size_words(source_adapter) if source_adapter is not None else None
            self.primal=self.mapping.primal_view;self.tangent=self.mapping.tangent_view
            self.pending_blocks=array('I',[NONE])*(7*self.maximum_blocks)
            self.emitted=bytearray(len(graph['nodes']))
            self.last_block=array('I',[NONE])*len(graph['blocks'])
            self.branch_truth=array('I',[NONE])*len(graph['blocks'])
        except BaseException as primary:
            try:self.mapping.close()
            except BaseException as cleanup:raise primary from cleanup
            raise

    def source_reached(self,block):
        self.budget.charge(len(self.reached_blocks).bit_length()+1)
        position=bisect_left(self.reached_blocks,block)
        return position<len(self.reached_blocks)and self.reached_blocks[position]==block

    def source_immutable(self,at):
        self.budget.charge(len(self.immutable_sources).bit_length()+1)
        position=bisect_left(self.immutable_sources,at)
        return position<len(self.immutable_sources)and self.immutable_sources[position]==at

    def _original_input_snapshot(self,at):
        """A checked input rewrite retains the original entry snapshot meaning."""
        self.budget.charge()
        adapter=self.source_adapter
        if adapter is None or getattr(adapter,'nodes',None)is not self.graph['nodes']:return False
        original=getattr(adapter,'source_original',None);stage=getattr(adapter,'source_stage',None)
        if type(original)is not dict or type(stage)is not dict:return False
        nodes=original['nodes'];before=stage['graph']['nodes']
        if not 0<=at<len(nodes)or at>=len(before):return False
        rewrite=self.source_rewrites.get(at)
        return nodes[at]['op']=='entry_cell'and before[at]==nodes[at]and type(rewrite)is dict and rewrite.get('kind')=='input'

    def _original_null_literal(self,at):
        """Admit a fresh checked literal copy, never a sibling-arm register."""
        from SourceOwners import NULL
        self.budget.charge(64)
        adapter=self.source_adapter
        nodes=self.graph['nodes']
        if adapter is None or getattr(adapter,'nodes',None)is not nodes:return False
        if type(getattr(adapter,'source_original',None))is not dict or type(getattr(adapter,'source_stage',None))is not dict:return False
        if type(getattr(adapter,'tags',None))is not dict or type(getattr(adapter,'domains',None))is not dict:return False
        original=adapter.source_original['nodes']
        stage=adapter.source_stage['graph']['nodes']
        if not 0<=at<min(len(original),len(stage)):return False
        source=original[at]
        if source['op']!='constant' or source['args']!=['0']:return False
        self.budget.charge(len(source['type']))
        if '*'not in source['type']:return False
        if stage[at]!=source or self.source_rewrites is not adapter.rewrites:return False
        rewrite=self.source_rewrites.get(at)
        if type(rewrite)is not dict or rewrite.get('kind')!='finite' or rewrite.get('guards')!=[]:return False
        alias=nodes[at]
        args=alias['args']
        value=rewrite.get('value')
        if (alias['op']!='store_if' or alias['type']!='int' or alias['site']!=source['site']
            or alias.get('origin')!=dict(orderedSource=at,kind='finite') or alias.get('targetOpcodes')!=[74]
            or len(args)!=4 or any(type(v)is not int for v in args) or type(value)is not int
            or args[1:]!=[1,value,value] or not len(stage)<=value<len(nodes)
            or not len(stage)<=args[0]<len(nodes)):return False
        condition=nodes[args[0]]
        tag=adapter.tags.get(NULL)
        literal=nodes[value]
        return (type(tag)is int and 0<=tag<2**31
            and condition['op']=='constant' and condition['type']=='_Bool' and condition['args']==['1']
            and literal['op']=='constant' and literal['type']=='int' and literal['args']==[str(tag)]
            and all(type(adapter.domains.get(i))is frozenset and len(adapter.domains[i])==1
                    and NULL in adapter.domains[i] for i in (at,value)))

    def claim_node(self,at):
        projected=getattr(self.claim,'projected',None)
        return self.claim.nodes[at]if projected is None or projected(at)else None

    def children_for(self,at,node):
        query=getattr(self.claim,'qualified_children',None)
        return query(at)if query is not None else source_children(node)

    def operand_tuple(self,at,node):
        iterator=self.children_for(at,node)
        try:return tuple(iterator)
        finally:
            if hasattr(iterator,'close'):iterator.close()

    def validity_children_for(self,at,node):
        if node['op']in('constant','entry_cell','uninitialized','source_nan')or self.integer_node(node):return
        children=self.children_for(at,node)
        try:
            if node['op']in('checked_load','checked_store','aggregate_store','store_if'):
                for position,child in enumerate(children):
                    if position:yield child
            else:yield from children
        finally:
            if hasattr(children,'close'):children.close()

    def active_roots(self):
        for ordinal in self.active_root_ordinals:self.budget.charge();yield ordinal,self.required_roots[ordinal]

    def omit_scheduled_formal(self,block,ordinal,at):
        """An authenticated declaration is not itself a source value read."""
        for row in self.formal_declarations:
            self.budget.charge()
            if(row[0],row[1],row[2])!=(block,ordinal,at):continue
            self.budget.charge(len(self.source_demands).bit_length()+1)
            position=bisect_left(self.source_demands,at)
            return(position==len(self.source_demands)or self.source_demands[position]!=at)and self.graph['nodes'][at]==self.formal_source['nodes'][at]
        return False

    def omit_scheduled_nonvalue(self,block,ordinal,at):
        """Borrow an exact checked declaration incidence, never a value exemption."""
        rows=self.scheduled_nonvalue_declarations
        self.budget.charge(len(rows).bit_length()+1)
        key=(block,ordinal,at);position=bisect_left(rows,key)
        return position<len(rows)and rows[position]==key and self.graph['nodes'][at]==self.nonvalue_source['nodes'][at]

    def demand_seeds(self):
        for value in self.declaration_seeds:self.budget.charge();yield value
        for value in self.flag_roots:self.budget.charge();yield value
        for row in self.public:self.budget.charge();yield row['value']
        for ordinal,root in self.active_roots():yield root.node
        for source in self.reached_blocks:
            body=self.graph['blocks'][source];self.budget.charge();end=body['end']
            if end[0]=='branch':yield end[1]
            elif end[0]=='return'and len(end)>1 and end[1]is not None:yield end[1]
            for ordinal,at in enumerate(body['code']):
                self.budget.charge()
                if not self.omit_scheduled_formal(source,ordinal,at)and not self.omit_scheduled_nonvalue(source,ordinal,at)and self.graph['nodes'][at]['op']not in('constant','entry_cell','phi','cell_phi'):yield at
        for(terminal,cell),at in self.graph['roots'].items():
            self.budget.charge()
            if cell=='return'and self.source_reached(terminal):yield at

    def validity_roots(self,needed):
        for value in self.flag_roots:self.budget.charge();yield value
        for at,node in enumerate(self.graph['nodes']):
            self.budget.charge()
            if needed[at]&1 and node['op']=='builtin'and node['args'][0]in FINITE:
                if node['type']!='int'or len(node['args'][1])!=1 or tuple(node['args'][2])!=('double',):self.fail(at,'Original REAL finite predicate signature required')
                yield node['args'][1][0]

    def validity_children(self,node):
        op,args=node['op'],node['args']
        if op in('constant','entry_cell','uninitialized','source_nan')or self.integer_node(node):return
        if op in('checked_load','checked_store','aggregate_store'):yield args[2]
        elif op=='store_if':yield args[2];yield args[3]
        elif op in('phi','cell_phi'):
            for predecessor,value in args:yield value
        else:yield from source_children(node)

    def fail(self,at,reason):
        node=self.graph['nodes'][at]
        raise Refusal('export-incomplete',reason+' '+repr((at,node['op'],node['type'],node['site'])))

    def instruction(self,opcode,destination,a=NONE,b=NONE,aux=NONE):
        return self.t.row('instructions',opcode,destination,a,b,aux,0)

    def register(self,kind):return self.t.register(kind)

    @property
    def current_instruction_count(self):return self.t.counts['instructions']

    def _record_size_words(self,adapter):
        """Follow only source-qualified K19 finite payloads, never a phi or entry."""
        nodes=self.graph['nodes']
        roles=bytearray(len(nodes))
        try:
            for owner,rewrite in adapter.rewrites.items():
                self.budget.charge()
                if nodes[owner]['type']!='unsigned long' or rewrite['kind']!='finite':continue
                stage=adapter.source_stage
                before=stage['graph']['nodes']
                boundary=stage['sourceNodeCount']
                original=adapter.source_original['nodes']
                source=before[owner]
                args=source['args']
                if (adapter.nodes is not nodes or not 0<=owner<boundary or source!=original[owner]
                    or source['type']!='unsigned long'):self.fail(owner,'Bound original K19 transfer')
                if source['op']=='checked_store':
                    pointer,cell,payload=args
                    roles[owner]=2
                elif source['op']=='selected_load':
                    pointer,choices=args
                    ((cell,payload),)=choices
                    roles[owner]=3
                else:self.fail(owner,'Singleton K19 load or store required')
                head=rewrite['value']
                wrapper=nodes[owner]
                guard_count=1+int(pointer in adapter.pointer_states)
                if (not 0<=pointer<boundary or nodes[pointer]['type']!='int'
                    or adapter.domains[pointer]!=frozenset((cell,)) or cell not in adapter.tags
                    or len(rewrite['guards'])!=guard_count or wrapper['op']!='store_if'
                    or wrapper['args'][1:]!=[1,head,head] or wrapper['site']!=source['site']
                    or wrapper['origin']!=dict(orderedSource=owner,kind='finite')
                    or wrapper['targetOpcodes']!=[74]):self.fail(owner,'Exact K19 address and wrapper')
                for guard in rewrite['guards']:
                    self.budget.charge()
                    if not boundary<=head<len(nodes):self.fail(owner,'K19 guard extent')
                    test=nodes[head]
                    self.checked_source_guard(head,test)
                    if (test['type']!='unsigned long' or test['args'][0]!=guard['predicate']
                        or test['origin']['orderedSource']!=owner):self.fail(owner,'K19 guard order')
                    roles[head]=1
                    head=test['args'][2]
                if head!=payload:self.fail(owner,'K19 original payload required')
                while True:
                    self.budget.charge()
                    if not 0<=head<boundary:self.fail(owner,'K19 source namespace')
                    word=nodes[head]
                    if word!=before[head] or word!=original[head] or word['type']!='unsigned long':
                        self.fail(owner,'Unchanged K19 source payload')
                    roles[head]=1
                    if word['op']=='constant':
                        text,=word['args']
                        if (type(text)is not str or not 1<=len(text)<=20 or not text.isascii()
                            or not text.isdecimal() or str(int(text))!=text or int(text)>=1<<64):
                            self.fail(head,'Canonical K19 UInt64 magnitude')
                        self.budget.charge(len(text))
                        break
                    operation,child=word['args']
                    if word['op']!='cast' or operation not in('Assignment','NoOp') or not 0<=child<head:
                        self.fail(head,'K19 same-word transfer')
                    head=child
        except (IndexError,KeyError,TypeError,ValueError,AttributeError) as error:
            raise Refusal('export-source','Malformed K19 source transfer') from error
        return roles

    def structural_literal(self,at):
        node=self.graph['nodes'][at];args=node['args']
        if node['op']!='constant'or node['type']!='unsigned long'or len(args)!=1:
            self.fail(at,'Direct structural literal required')
        text=args[0]
        if type(text)is not str or not 1<=len(text)<=10:
            self.fail(at,'Bounded structural literal text required')
        self.budget.charge(len(text))
        if not text.isascii()or not text.isdecimal()or len(text)>1 and text[0]=='0':
            self.fail(at,'Canonical unsigned decimal literal required')
        value=int(text)
        if value>=2**32:self.fail(at,'Structural literal exceeds U32 transport')
        return value

    def integer_types(self,node,children):
        types=tuple(self.graph['nodes'][child]['type']for child in children)
        if types==('unsigned long','unsigned long')and node['op']=='binary'and node['type']=='int'and node['args'][0]=='==':
            for child in children:self.structural_literal(child)
            return ('unsigned int','unsigned int')
        return types

    def integer_node(self,node):
        op,ty,args=node['op'],node['type'],node['args']
        if op=='binary'and self.graph['nodes'][args[1]]['type']=='string':return False
        if op in('binary','unary'):return ty!='double'
        if op=='bitfield_store':return True
        if op!='cast':return False
        source_ty=self.graph['nodes'][args[1]]['type']
        if args[0]=='Truth'and ty in('bool','_Bool')and source_ty in('double','int','unsigned int','bool','_Bool'):return False
        return ty in TYPES and source_ty in TYPES and not(ty==source_ty=='double'and args[0]in('NoOp','Assignment','LValueToRValue'))

    def _getter_string_read(self,at,node):
        """Recognize the checked success-boundary read of this getter only."""
        from SourceOwners import NULL
        self.budget.charge(96)
        adapter=self.source_adapter
        nodes=self.graph['nodes']
        if adapter is None or adapter.nodes is not nodes or node is not nodes[at]:return False
        try:
            stage=adapter.source_stage
            number=stage['stage']
            origin=node['origin']
            row=origin['sourceStringBoundary']
            clause=row['getterNode'];block=row['boundaryBlock'];guard=row['guard']
            if (type(clause)is not int or clause<0 or type(block)is not int or block<0
                or type(number)is not int or not 0<=number<3 or number!=self.occurrence_source_stage
                or type(row['stage'])is not int or row['stage']!=number
                or type(origin['stage'])is not int or origin['stage']!=number or len(origin)!=2
                or adapter.successor_index.get((number,clause))is not row
                or adapter.getter_cache.get((number,clause))!=at
                or type(row['boundaryFrame'])is not int or row['boundaryFrame']<0):return False
            ending=adapter.source_original['blocks'][block]['end']
            actual=stage['graph']['blocks'][block]['end']
            if (len(ending)!=4 or ending[0]!='branch' or ending[1]!=guard['failureCondition']
                or ending[3]!=guard['successTarget'] or len(actual)!=4 or actual[:3]!=ending[:3]
                or guard['readyTest']!='nonzero' or not guard['readyValues'] or not row['terminalValues']
                or (block,guard['readyCell'])not in adapter.boundaries):return False
            if actual[3]!=ending[3] and (actual[3]!=len(adapter.source_original['blocks'])
                or stage['graph']['blocks'][actual[3]]!=dict(code=[],end=['return',None])):return False
            pointer=adapter.boundaries[block,row['cell']]
            predicate,expected,payload=node['args']
            if (any(type(i)is not int or not 0<=i<at for i in (pointer,predicate,payload))
                or type(expected)is not int or expected!=1 or node['op']!='checked_load'
                or node['type']!='string' or node['site']is not None or node['targetOpcodes']!=[73,74]
                or not pointer<stage['sourceNodeCount']<=predicate
                or nodes[pointer]['type']!='int' or adapter.strings.get(pointer)!=payload
                or nodes[payload]['type']!='string'):return False
            test=nodes[predicate];op,left,tag=test['args']
            if (test['op']!='binary' or test['type']!='_Bool' or test['site']is not None
                or test['targetOpcodes']!=[61] or test['origin']is not origin
                or op!='!=' or type(left)is not int or left!=pointer
                or type(tag)is not int or not stage['sourceNodeCount']<=tag<predicate):return False
            literal=nodes[tag];null=adapter.tags[NULL]
            return (type(null)is int and 0<=null<2**31 and literal['op']=='constant'
                and literal['type']=='int' and literal['args']==[str(null)]
                and literal['origin']is origin and literal['site']is None
                and literal['targetOpcodes']==[] and literal['literalBits']is None)
        except (KeyError,IndexError,TypeError,ValueError,AttributeError) as error:
            raise Refusal('export-incomplete','Malformed original STRING getter boundary') from error

    def checked_source_guard(self,at,node):
        if 'sourceStringBoundary'in node.get('origin',{}):
            if not self._getter_string_read(at,node):self.fail(at,'Exact checked STRING getter boundary required')
            return
        if node.get('origin',{}).get('guardKind')=='scalar-initialization':return
        field=node.get('origin',{}).get('sourceEffectField')
        if type(field)is int and self.source_adapter is not None:
            self.budget.charge();original=self.source_adapter.source_nodes[field];rewrite=self.source_rewrites.get(field)
            if original['op']!='effect_field'or rewrite is None or rewrite['value']!=at or node.get('origin')!=dict(sourceEffectField=field,failureOpcode=73)or node['args'][1]!=1:self.fail(at,'Exact original diagnostic field readiness required')
            effect,key=original['args'];product=self.source_adapter.effects.get(effect);predicate=self.graph['nodes'][node['args'][0]]
            if product is None or product['outputs'].get(key)!=node['args'][2]or predicate['op']!='binary'or predicate['type']not in('bool','_Bool')or predicate['args']!=['==',effect,effect]or predicate.get('origin')!=dict(sourceEffectField=field):self.fail(at,'Original diagnostic field payload and successful effect demand required')
            return
        owner=node.get('origin',{}).get('orderedSource');rewrite=None if self.source_rewrites is None else self.source_rewrites.get(owner)
        if rewrite is None:self.fail(at,'Original read-support provenance join is unfinished')
        site=self.source_adapter.source_stage['graph']['nodes'][owner]['site'];cursor=rewrite['value'];found=False
        if rewrite.get('kind')=='stream-effect':
            cursor=self.graph['nodes'][owner]['args'][1][1]
        for guard in rewrite['guards']:
            self.budget.charge();record=self.graph['nodes'][cursor];expected=dict(orderedSource=owner,sourceSite=site,failureOpcode=73)
            if guard.get('kind')=='scalar-initialization':expected['guardKind']='scalar-initialization'
            if record['op']!='checked_load'or record['args'][:2]!=[guard['predicate'],1]or record.get('origin')!=expected or guard['sourceSite']!=site or guard['beforeDemand']is not True or guard['failureOpcode']!=73:self.fail(at,'Exact ordered original source rewrite guard chain required')
            found|=cursor==at;cursor=record['args'][2]
        if not found:self.fail(at,'Guard is not on its checked original rewrite chain')

    def constant(self,value,kind=1):
        bits=struct.unpack('<Q',struct.pack('<d',float(value)))[0]if kind==1 else int(value)&((1<<64)-1)
        return self.bits_constant(kind,bits)

    def bits_constant(self,kind,bits):
        key=kind,bits
        if key not in SHARED_BITS:return self.t.constant(kind,bits)
        if key not in self.constant_cache:self.constant_cache[key]=self.t.constant(kind,bits)
        return self.constant_cache[key]

    def emit_expression(self,expression,operands,column,result):
        tag=expression[0]
        if tag=='operand':return self.primal[operands[expression[1]]]
        if tag=='tangent':return self.tangent.get((operands[expression[1]],column),self.zero)
        if tag=='result':return result
        if tag=='bits':return self.bits_constant(1,int(expression[1],16))
        args=[self.emit_expression(x,operands,column,result)for x in expression[1:]]
        opcode={'negative':3,'log':16,'pow':67,'+':44,'-':45,'*':46,'/':47}.get(tag)
        if opcode is None:raise Refusal('export-AD','Existing qualified primitive expression required')
        at=self.t.register(1);self.instruction(opcode,at,args[0],args[1]if len(args)>1 else NONE);return at

    def prepare(self):
        from SourceAD.Contract import StageNode
        self.zero=self.constant(0.);self.one=self.constant(1.);self.true=self.constant(1,3);self.false=self.constant(0,3)
        for at,node in enumerate(self.graph['nodes']):
            self.budget.charge();claim=self.claim_node(at)
            if claim is not None and not isinstance(claim,StageNode):self.fail(at,'Qualified source AD record required')
            if not self.mapping.needed[at]:continue
            if node['type']not in TYPES:
                if node['op']not in('entry_cell','constant'):self.fail(at,'Demanded opaque/native-word effect/read mapping is unfinished')
                continue
            if node['type']=='unsigned long':
                self.budget.charge(len(self.active_root_ordinals))
                if any(root.node==at and root.kind=='PRESERVE'for _,root in self.active_roots()):
                    if node['op']not in('constant','entry_cell')or self.mapping.needed[at]&2 or self.mapping.activity[at]:
                        self.fail(at,'Native preservation requires an inactive leaf')
                    self.emitted[at]=1
                    continue
                if node['op']!='constant':self.fail(at,'Native numeric input requires an independent source proof')
            kind=TYPES[node['type']]
            if self.mapping.needed[at]&2:
                if node['op']in('constant','source_nan'):self.mapping.validity[at]=self.false if node['op']=='source_nan'else self.true
                elif node['op']=='entry_cell':
                    if at not in self.inputs:self.fail(at,'Forward-validity source input recipe is missing')
                    input_kind,index,aux=self.inputs[at]
                    if input_kind==11 or input_kind==1 and aux!=NONE:self.fail(at,'Prior/fallback forward validity requires original-stage pure rematerialization')
                    self.mapping.validity[at]=self.true
                else:self.mapping.validity[at]=self.t.register(3)
            if node['op']=='constant':
                if kind==4:self.fail(at,'Original string pooling mapping is unfinished')
                if node['type']in('unsigned int','unsigned long'):
                    value=self.structural_literal(at)if node['type']=='unsigned long'else int(node['args'][0])
                    if not 0<=value<2**32:self.fail(at,'Original U32 literal range')
                    self.primal[at]=self.constant(value if value<2**31 else value-2**32,2)
                    continue
                bits=node.get('literalBits')
                if kind==1 and bits is not None:
                    decoded=struct.unpack('<Q',struct.pack('<d',float(node['args'][0])))[0]
                    if int(bits,16)!=decoded:self.fail(at,'Primitive args/literalBits authority mismatch')
                    self.primal[at]=self.bits_constant(1,int(bits,16))
                else:self.primal[at]=self.constant(node['args'][0],kind)
            else:self.primal[at]=self.t.register(kind)
            for col in range(11):
                if self.mapping.activity[at]&(1<<col):self.tangent[at,col]=self.t.register(1)

    def checked_read(self,at,node):
        condition,expected,payload=node['args']
        if expected!=1:self.fail(at,'Non-BOOL checked source guard requires explicit comparison')
        check=self.primal[condition];failure=self.new_block();continuation=self.new_block()
        self.end(2,check,continuation,failure)
        self.start(failure);ordinal=self.instruction(73,NONE,2);self.end(0)
        self.start(continuation)
        self.mapping.read_failure(at,ordinal)
        self.instruction(12,self.primal[at],self.primal[payload])

    def forward_validity(self,at,node):
        if not(self.mapping.needed[at]&2)or node['op']in('constant','source_nan','entry_cell','phi','cell_phi'):return
        from .ForwardValidity import lower
        operands=self.operand_tuple(at,node);flags=tuple(self.mapping.validity[value]for value in operands)
        if node['op']in('checked_load','checked_store','aggregate_store','store_if'):flags=(NONE,*flags[1:])
        begin=self.current_instruction_count
        integer_bits=None
        if node['op']=='builtin'and node['args'][0]=='pow':
            exponent=self.graph['nodes'][node['args'][1][1]]
            if exponent['op']=='constant'and exponent['type']=='double':
                value=float(exponent['args'][0])
                if value.is_integer():integer_bits=exponent.get('literalBits')or struct.pack('>d',value).hex()
        span=lower(node,tuple(self.primal[value]for value in operands),self.integer_types(node,operands),
                   flags,self.primal[at],self.mapping.validity[at],self,integer_exponent_bits=integer_bits)
        if span!=(begin,self.current_instruction_count):self.fail(at,'Forward-validity helper owns the exact post-primal span')
        self.mapping.validity_end[at]=span[1]

    def prepare_occurrences(self,directory,maximum_depth,maximum_blocks=1,*,source_blocks=0,source_phis=0,source_phi_edges=0,status_nodes=0,block_owner=None):
        """Own only a fixed-window source cache and explicit demand stack."""
        n=len(self.graph['nodes'])
        if type(maximum_depth)is not int or not 0<maximum_depth<=n or type(maximum_blocks)is not int or not 0<maximum_blocks<NONE or n+14*maximum_depth+9*maximum_blocks>=NONE:
            raise Refusal('export-capacity','Explicit original demand-stack word extent')
        offer=FileIndex.MANAGED_BYTES+8192
        if block_owner is not None:
            if block_owner is self or block_owner.t is not self.t or block_owner.number!=self.number or getattr(block_owner,'occurrence_indices',None)is None or getattr(block_owner,'occurrence_block_owner',None)is not None:
                raise Refusal('export-occurrence-state','Prior clone borrows the live consumer block owner and target function')
            if maximum_blocks!=block_owner.occurrence_block_limit:raise Refusal('export-capacity','Clone uses the exact consumer block census')
            if self.additional_occupied_bytes<block_owner.offer+block_owner.mapping.bytes+FileIndex.MANAGED_BYTES+8192:raise Refusal('export-capacity','Clone admission retains the consumer source map and block owner')
        block_words=(maximum_blocks+3)//4 if block_owner is None else 0
        if type(self.number)is not int or not 0<=self.number<3:
            raise Refusal('export-occurrence-state','A control owner requires a valid target function')
        self.occurrence_block_owner=block_owner
        self.block_stage=self.number
        self.context_blocks=int(block_owner is None)
        if block_owner is None:
            self.block_totals=array('I',[0])*(3*len(self.BLOCK_ROLES))
            self.block_totals[self.block_stage*len(self.BLOCK_ROLES)]=1
            self.block_contexts=array('I',[0,0,0])
        if any(type(value)is not int or not 0<=value<NONE for value in(source_blocks,source_phis,source_phi_edges)):
            raise Refusal('export-capacity','Explicit original CFG and phi index census')
        if type(status_nodes)is not int or status_nodes not in(0,n):raise Refusal('export-capacity','Original status source namespace census')
        source_words=12*source_blocks+2*source_phis+2*source_phi_edges+3 if source_blocks else 0
        if n+14*maximum_depth+9*maximum_blocks+source_words>=NONE:raise Refusal('export-capacity','Original occurrence source index word extent')
        if self.t.limits.occupied_bytes+self.additional_occupied_bytes+self.t.BUFFER_BYTES+self.offer+self.mapping.bytes+offer>self.t.limits.managed_bytes:
            raise Refusal('export-capacity','Occurrence demand window coexists with source owners')
        if getattr(self,'occurrence_indices',None)is not None:raise Refusal('export-occurrence-state','One demand-stack owner per stage emitter')
        self.budget.charge(8192);self.occurrence_indices=FileIndex(directory,self.budget,4*(n+14*maximum_depth+block_words+source_words)+5*status_nodes+128,storage=self.t.storage)
        try:
            self.occurrence_cache=self.occurrence_indices.words('I',n,NONE)
            self.occurrence_stack=self.occurrence_indices.words('I',14*maximum_depth,NONE)
            self.occurrence_blocks=self.occurrence_indices.words('B',maximum_blocks)if block_owner is None else block_owner.occurrence_blocks
            self.occurrence_depth=maximum_depth;self.occurrence_failed=False
            self.deferred_cut_phi=None
            self.occurrence_block_limit=maximum_blocks;self.occurrence_first_block=self.t.counts['blocks']if block_owner is None else block_owner.occurrence_first_block;self.occurrence_next_block=self.occurrence_first_block+1 if block_owner is None else NONE
            self.source_census=(source_blocks,source_phis,source_phi_edges)
            self.status_nodes=status_nodes;self.status_proved=False
            self.zero=self.constant(0.);self.one=self.constant(1.);self.true=self.constant(1,3);self.false=self.constant(0,3)
        except BaseException as primary:
            try:self.close_occurrences()
            except BaseException as cleanup:raise primary from cleanup
            raise

    def close_occurrences(self):
        owner=getattr(self,'occurrence_indices',None)
        if owner is None:return
        try:owner.close()
        finally:
            self.occurrence_io=owner.metrics;self.occurrence_indices=None
            for name in('occurrence_cache','occurrence_stack','occurrence_blocks','source_occurrence_final','source_occurrence_block_index','source_occurrence_edges','source_occurrence_edge_finals','source_phi_offsets','source_phi_cursor','source_phi_nodes','source_phi_arms','source_phi_values','source_edge_offsets','source_edge_cursor','source_edge_arms','status_seen','status_queue'):
                view=getattr(self,name,None)
                if view is not None and not(name=='occurrence_blocks'and getattr(self,'occurrence_block_owner',None)is not None):view.close()
                setattr(self,name,None)
            self.occurrence_block_owner=None
            self.block_totals=self.block_contexts=None

    def release_numeric_state(self):
        """Retain control witnesses while releasing producer-only numeric state."""
        if getattr(self,'numeric_released',False):return
        self.numeric_released=True
        try:self.mapping.close()
        finally:
            for name in('primal','tangent','pending_blocks','emitted','last_block','branch_truth','inputs','prior_reconstruction','source_adapter','source_rewrites','record_sizes'):setattr(self,name,None)
            self.constant_cache.clear();self.immutable_sources=();self.declaration_seeds=();self.formal_declarations=();self.source_demands=();self.formal_source=None;self.scheduled_nonvalue_declarations=();self.nonvalue_source=None;self.required_roots=();self.flag_roots=();self.public=();self.block_map=()

    def prove_status_sources(self,qualified_operands=None):
        """Check conditional defined-word vocabulary before terminal emission."""
        n=len(self.graph['nodes']);roots=tuple(root for ordinal,root in self.active_roots()if root.kind in('RETURN','STATUS'))
        if not roots:self.status_proved=True;return
        if self.status_nodes!=n:raise Refusal('export-capacity','Status closure was not included in the original owner census')
        self.status_seen=self.occurrence_indices.words('B',n);self.status_queue=self.occurrence_indices.words('I',n,NONE)
        head=tail=0
        def push(at):
            nonlocal tail
            self.budget.charge()
            if type(at)is not int or not 0<=at<n:raise Refusal('export-source-authority','Original status dependency namespace')
            if not self.status_seen[at]:self.status_seen[at]=1;self.status_queue[tail]=at;tail+=1
        for root in roots:push(root.node)
        while head<tail:
            at=self.status_queue[head];head+=1;self.budget.charge();node=self.graph['nodes'][at];op,ty,args=node['op'],node['type'],node['args']
            if ty not in('int','unsigned int'):self.fail(at,'Original status vocabulary requires a word source')
            if op=='constant':
                try:value=int(args[0])
                except(ValueError,TypeError):self.fail(at,'Original status word literal required')
                if value not in(0,2):self.fail(at,'Defined original status is outside zero/FATAL2')
                continue
            if op=='uninitialized':continue
            if op in('move','aggregate_copy'):children=(args[0],)
            elif op=='cast'and args[0]in('NoOp','Assignment','LValueToRValue','IntegralCast')and self.graph['nodes'][args[1]]['type']in('int','unsigned int'):children=(args[1],)
            elif op in('checked_load','checked_store','aggregate_store'):children=(args[2],)
            elif op=='store_if':
                if args[1]!=1 or self.graph['nodes'][args[0]]['type']not in('bool','_Bool'):self.fail(at,'Original status selector requires its typed BOOL source')
                children=tuple(qualified_operands(at,node))if qualified_operands is not None else(args[0],args[2],args[3]);children=tuple(value for value in children if value!=args[0])
            elif op in('phi','cell_phi'):children=tuple(qualified_operands(at,node))if qualified_operands is not None else tuple(value for pred,value in args)
            else:self.fail(at,'Original status vocabulary source mapping is unfinished')
            for child in children:push(child)
        self.status_proved=True;self.status_proof_counts=dict(nodes=tail,roots=len(roots))

    # FIXME(INCOMPLETE_IMPLEMENTATION): This reuses the source scheduler for an
    # earlier snapshot. Actual publication still requires the independent full
    # primary/clone readiness, status, root and input correspondence check.
    def emit_prior_clone(self,at,prior,clone,occurrences,*,getter_ordinal,readiness,boundary):
        """Return an earlier getter flag through the consumer-owned block pool."""
        owner=getattr(self,'occurrence_block_owner',None)or self
        if clone.t is not self.t or clone.number!=self.number or getattr(clone,'occurrence_block_owner',None)is not owner:raise Refusal('export-prior-source','Earlier snapshot uses this consumer block owner')
        if type(getter_ordinal)is not int or not 0<=getter_ordinal<len(clone.required_roots):raise Refusal('export-prior-source','Exact earlier getter ordinal namespace')
        record=occurrences.row(prior);root=clone.required_roots[getter_ordinal]
        if len(readiness)!=11 or record[0]<=readiness[0]or clone.occurrence_source_stage!=readiness[0]or root.kind!='GETTER_VALUE'or(root.index,root.aux)!=(readiness[2],readiness[1]):raise Refusal('export-prior-source','Exact earlier original getter/rootSlot/parameter readiness')
        cut=readiness[8]
        if root.terminal!=cut or clone.graph['blocks'][cut]!=dict(code=[],end=['return',None])or not clone.mapping.needed[root.node]&2:raise Refusal('export-prior-source','Exact successful source cut and getter flag demand')
        if clone.source_anchor_parent!=prior or self.inputs[at][0]!=11 or self.mapping.validity[at]==NONE:raise Refusal('export-prior-source','Prior snapshot child belongs to this demanded source flag')
        availability=getattr(clone,'source_availability',None)
        if availability is None:raise Refusal('export-prior-source','Earlier snapshot retains checked source availability')
        order=[];self.budget.charge(128*len(clone.reached_blocks))
        for source in clone.reached_blocks:
            rank=availability.preorder(source)
            if rank is None:raise Refusal('export-prior-source','Fresh admitted earlier block is structurally reachable')
            if source!=cut:order.append((rank,source))
        self.budget.charge(len(order)*(len(order).bit_length()+1));order.sort()
        self._occurrence_end(1,then=clone.occurrence_entry_block)
        clone.prior_reconstruction=self.prior_reconstruction;clone.prove_status_sources(lambda value,node:clone.children_for(value,node))
        for rank,source in order:
            body=clone.graph['blocks'][source];clone.start_source_occurrence_block(source,occurrences)
            for ordinal,value in enumerate(body['code']):
                if clone.mapping.needed[value]&1 and not clone.omit_scheduled_formal(source,ordinal,value)and not clone.omit_scheduled_nonvalue(source,ordinal,value):clone.emit_occurrence(value,(0,source,ordinal,NONE,prior),occurrences,source_stage=clone.occurrence_source_stage,boundary=boundary,parent=prior)
            if body['end'][0]=='branch':clone.finish_source_occurrence_branch(source,occurrences,boundary)
            elif body['end'][0]=='jump':clone.finish_source_occurrence_block(source)
            elif body['end'][0]=='return':
                clone.emit_terminal_statuses(source,occurrences,boundary)
                clone.source_occurrence_final[source]=clone.current
                poison=clone.t.register(1);clone.instruction(16,poison,clone.constant(-1.));invalid=clone.t.register(3);clone.instruction(10,invalid,poison)
                clone._occurrence_end(2,invalid,clone.current,clone.current)
            else:raise Refusal('export-prior-source','Unmapped earlier source exit')
        clone.emit_source_phi_edges(occurrences,boundary,deferred_head=cut)
        clone.start_source_occurrence_block(cut,occurrences)
        child=clone.emit_root_occurrence(getter_ordinal,occurrences,boundary);row=occurrences.row(child)
        if row[13]==NONE:raise Refusal('export-prior-source','Earlier source getter validity is retained')
        primal_end=self.current_instruction_count;clone.instruction(12,self.mapping.validity[at],row[13]);end=self.current_instruction_count
        continuation=self._occurrence_new_block(self.PRIOR,at);clone.source_occurrence_final[cut]=clone.current;clone._occurrence_end(1,then=continuation);self.start(continuation)
        self.mapping.end[at]=primal_end;self.mapping.validity_end[at]=end;availability.check_source(clone.graph)
        return child

    def emit_root_occurrence(self,ordinal,occurrences,boundary):
        """Witness one exact original cut incidence without forcing a getter read."""
        if type(ordinal)is not int or not 0<=ordinal<len(self.required_roots):raise Refusal('export-source-authority','Exact complete original root ordinal')
        root=self.required_roots[ordinal]
        if root.kind in('RETURN','STATUS','CONTROL'):raise Refusal('export-source-authority','Original status/control has its actual-read codec')
        parent=getattr(self,'source_anchor_parent',NONE);entry=self.current;begin=self.current_instruction_count
        anchor=(2,root.terminal,ordinal,NONE,parent)
        record=occurrences.reserve((self.occurrence_source_stage,root.node,self.number,*anchor,parent,self.mapping.activity[root.node]))
        operand=self.emit_occurrence(root.node,anchor,occurrences,source_stage=self.occurrence_source_stage,boundary=boundary,parent=record)
        row=occurrences.row(operand);end=self.current_instruction_count
        occurrences.complete(record,(entry,self.current,row[12],row[13],row[14],begin,end,end,NONE,NONE,NONE,NONE,NONE))
        return record

    def emit_terminal_statuses(self,source,occurrences,boundary):
        if not self.status_proved:raise Refusal('export-source-authority','Original conditional status vocabulary must be checked first')
        for ordinal,root in self.active_roots():
            if root.kind not in('RETURN','STATUS')or root.terminal!=source:continue
            at=root.node;entry=self.current;begin=self.current_instruction_count;anchor=(2,source,ordinal,NONE,getattr(self,'source_anchor_parent',NONE))
            record=occurrences.reserve((self.occurrence_source_stage,at,self.number,*anchor,getattr(self,'source_anchor_parent',NONE),self.mapping.activity[at]))
            operand=self.emit_occurrence(at,anchor,occurrences,source_stage=self.occurrence_source_stage,boundary=boundary,parent=record)
            row=occurrences.row(operand);primal_end=self.current_instruction_count;valid=self.t.register(3);selector=self.instruction(57,valid,row[12],row[12])
            failure=self._occurrence_new_block(self.STATUS,at);ready=self._occurrence_new_block(self.STATUS,at);success=self._occurrence_new_block(self.STATUS,at);fatal=self._occurrence_new_block(self.STATUS,at)
            self._occurrence_end(2,valid,ready,failure);self.start(failure);poison=self.t.register(1);read_failure=self.instruction(16,poison,self.constant(-1.))
            invalid=self.t.register(3);self.instruction(10,invalid,poison);self._occurrence_end(2,invalid,failure,failure);self.start(ready)
            zero=self.t.register(3);self.instruction(57,zero,row[12],self.constant(0,2));self._occurrence_end(2,zero,success,fatal)
            self.start(fatal);self.instruction(73,NONE,2);self._occurrence_end(0);self.start(success)
            occurrences.complete(record,(entry,self.current,row[12],row[13],row[14],begin,primal_end,self.current_instruction_count,read_failure,selector,success,fatal,NONE))

    def _block_refusal(self,owner,role,node):
        roles=self.BLOCK_ROLES
        rows=[dict(zip(roles,owner.block_totals[i*len(roles):(i+1)*len(roles)])) for i in range(3)]
        details=dict(function=self.number,sourceStage=self.block_stage,
            parent=getattr(self,'source_anchor_parent',NONE),node=node,requested=roles[role],
            limit=owner.occurrence_block_limit,contextBlocks=self.context_blocks,
            contexts=list(owner.block_contexts),blocks=rows)
        return Refusal('export-capacity','Admitted occurrence block census '+json.dumps(details,separators=(',',':')))

    def _occurrence_new_block(self,role=0,node=NONE):
        owner=self.occurrence_block_owner
        if owner is None:owner=self
        elif getattr(owner,'occurrence_indices',None)is None or owner.occurrence_failed:
            raise Refusal('export-occurrence-state','Consumer block owner remains live throughout prior reconstruction')
        at=owner.occurrence_next_block
        if at-owner.occurrence_first_block==owner.occurrence_block_limit:
            raise self._block_refusal(owner,role,node)
        self.budget.charge(4)
        owner.block_totals[self.block_stage*len(self.BLOCK_ROLES)+role]+=1
        self.context_blocks+=1
        owner.occurrence_next_block=at+1
        return at

    def _occurrence_end(self,kind,condition=NONE,then=NONE,otherwise=NONE):
        at=self.current-self.occurrence_first_block
        if not 0<=at<self.occurrence_block_limit:raise Refusal('export-capacity','Original occurrence target block extent')
        owner=self.occurrence_block_owner or self
        first=self.occurrence_phi_begin
        count=self.t.counts['phi_edges']-first
        if self.deferred_cut_phi is not None:
            target,offset,length=self.deferred_cut_phi
            if self.current!=target or count:
                raise Refusal('export-occurrence-control','Earlier cut must own its original incoming transfers alone')
            first,count=offset,length
            self.deferred_cut_phi=None
        self.t.put_block(self.occurrence_blocks,self.occurrence_first_block,owner.occurrence_next_block,self.current,
                         self.number,self.first,self.current_instruction_count-self.first,first,
                         count,kind,condition,then,otherwise,0)

    def finish_occurrence_function(self):
        self._occurrence_end(0)
        self._write_occurrence_function()

    def _write_occurrence_function(self):
        if getattr(self,'occurrence_block_owner',None)is not None:raise Refusal('export-occurrence-state','Only the consumer block owner publishes the complete target function')
        if sum(self.block_totals)!=self.occurrence_next_block-self.occurrence_first_block:
            raise Refusal('export-occurrence-state','Control attribution must cover the whole function')
        self.t.end_blocks(self.occurrence_blocks,self.occurrence_first_block,self.occurrence_next_block)
        self.t.row('functions',self.number+1,getattr(self,'occurrence_entry_block',self.occurrence_first_block),self.occurrence_first_block,self.occurrence_next_block-self.occurrence_first_block,0,0)

    # FIXME(INCOMPLETE_IMPLEMENTATION): This head/edge mechanism is exercised by
    # local source CFG fixtures. Actual export remains closed until fresh reached
    # selection, None-entry edges, persistent availability and source status join
    # the same census and independent mapping boundary.
    def configure_source_occurrences(self,occurrences,source_stage,*,anchor_parent=NONE):
        """Reserve original CFG heads and simultaneous phi destinations."""
        blocks=len(self.graph['blocks']);initial=False
        if type(source_stage)is not int or not 0<=source_stage<3:
            raise Refusal('export-occurrence-state','A control context requires a valid source stage')
        self.source_anchor_parent=anchor_parent
        if anchor_parent!=NONE:
            parent_row=occurrences.row(anchor_parent)
            if parent_row[2]!=self.number or parent_row[0]<=source_stage:raise Refusal('export-prior-source','Clone belongs to an existing strictly later source prior occurrence')
        for at,node in enumerate(self.graph['nodes']):
            self.budget.charge()
            if self.mapping.needed[at]&1 and node['op']in('phi','cell_phi')and any(pred is None for pred,value in node['args']):
                # FIXME(INCOMPLETE_IMPLEMENTATION): Actual original intake has
                # not established an applicable None-predecessor requirement or
                # its qualified sparse-AD join. Do not accept an invented local
                # source transform as original initial-edge export authority.
                self.fail(at,'Original None predecessor applicability and qualified AD join are unfinished')
        owner=getattr(self,'occurrence_block_owner',None)
        self.source_occurrence_block_index=self.occurrence_indices.words('I',blocks,NONE)
        self.source_occurrence_blocks=self.source_occurrence_block_index
        if self.source_census[0]!=blocks:raise Refusal('export-capacity','Same original source-block census')
        if len(self.reached_blocks)+int(initial)>self.occurrence_block_limit:raise Refusal('export-capacity','Original target source-block extent')
        if owner is None:
            self.occurrence_next_block=self.occurrence_first_block
            self.block_totals[self.block_stage*len(self.BLOCK_ROLES)]=0
            self.context_blocks=0
        self.block_stage=source_stage
        (owner or self).block_contexts[source_stage]+=1
        for source in self.reached_blocks:self.source_occurrence_blocks[source]=self._occurrence_new_block(self.HEAD)
        self.source_preheader=self.occurrence_first_block if initial else NONE
        self.occurrence_entry_block=self.source_preheader if initial else self.source_occurrence_blocks[self.graph['entry']]
        self.source_occurrence_final=self.occurrence_indices.words('I',blocks,NONE)
        self.source_occurrence_edges=self.occurrence_indices.words('I',2*blocks,NONE)
        self.source_occurrence_edge_finals=self.occurrence_indices.words('I',2*blocks,NONE)
        self.source_phi_offsets=self.occurrence_indices.words('I',blocks+1)
        self.source_phi_cursor=self.occurrence_indices.words('I',blocks)
        self.source_phi_nodes=self.occurrence_indices.words('I',self.source_census[1],NONE)
        self.source_phi_arms=self.occurrence_indices.words('I',self.source_census[1]+1)
        self.source_phi_values=self.occurrence_indices.words('I',self.source_census[2],NONE)
        self.source_edge_offsets=self.occurrence_indices.words('I',2*blocks+1)
        self.source_edge_cursor=self.occurrence_indices.words('I',2*blocks)
        self.source_edge_arms=self.occurrence_indices.words('I',self.source_census[2])
        self.occurrence_source_stage=source_stage;self.occurrence_declarations=0;self.occurrence_edge_from=NONE
        self.occurrence_phi_first=len(occurrences);arm_count=0
        for at,node in enumerate(self.graph['nodes']):
            self.budget.charge()
            if not(self.mapping.needed[at]&1)or node['op']not in('phi','cell_phi'):continue
            if self.occurrence_declarations==self.source_census[1]:raise Refusal('export-capacity','Original phi declaration census')
            head=node['site'][0]
            if not self.source_reached(head):self.fail(at,'Unadmitted source phi cannot acquire a target declaration')
            self.source_phi_offsets[head+1]+=1
            self.source_phi_arms[self.occurrence_declarations]=arm_count;arm_count+=len(node['args'])
            for pred,payload in node['args']:
                self.budget.charge()
                if pred is not None and self.source_reached(pred):
                    position=self._source_edge_position(pred,head);self.source_edge_offsets[position+1]+=1
            if arm_count>self.source_census[2]:raise Refusal('export-capacity','Original incoming-phi census')
            base=self._occurrence_registers(at)
            index=occurrences.reserve((source_stage,at,self.number,3,at,NONE,NONE,anchor_parent,anchor_parent,self.mapping.activity[at]))
            self.occurrence_cache[at]=index;self.occurrence_declarations+=1
        if(self.occurrence_declarations,arm_count)!=self.source_census[1:]:raise Refusal('export-capacity','Exact original phi and incoming census')
        self.source_phi_arms[self.occurrence_declarations]=arm_count
        for head in range(blocks):self.source_phi_offsets[head+1]+=self.source_phi_offsets[head];self.source_phi_cursor[head]=self.source_phi_offsets[head]
        for edge in range(2*blocks):self.source_edge_offsets[edge+1]+=self.source_edge_offsets[edge];self.source_edge_cursor[edge]=self.source_edge_offsets[edge]
        for at,node in enumerate(self.graph['nodes']):
            self.budget.charge()
            if self.mapping.needed[at]&1 and node['op']in('phi','cell_phi'):
                head=node['site'][0];cursor=self.source_phi_cursor[head];self.source_phi_nodes[cursor]=at;self.source_phi_cursor[head]=cursor+1
        plan_phi_tiles(self.source_phi_arms,self.source_edge_arms,self.occurrence_declarations,self.budget)
        for head in range(blocks):
            self.budget.charge()
            count=self.source_phi_offsets[head+1]-self.source_phi_offsets[head]
            if count==0:continue
            if count>1 and self._shared_phi_order(head,count):
                # The declaration list is now complete. Its insertion cursor
                # can distinguish a common order from the flat edge index.
                self.source_phi_cursor[head]=NONE
                continue
            for at,node in self._source_head_phis(head):
                local=self.occurrence_cache[at]-self.occurrence_phi_first
                if not 0<=local<self.occurrence_declarations:
                    raise Refusal('export-occurrence-source','Original incoming declaration')
                if local>=len(self.source_edge_arms):continue
                # The previously scattered edge positions now store one
                # ordering flag per declaration within the same reservation.
                previous=-1;ordered=1
                for pred,_ in node['args']:
                    self.budget.charge(2)
                    if type(pred)is not int or pred<previous:
                        ordered=0;break
                    previous=pred
                self.source_edge_arms[local]|=ordered
        return dict(sourceBlocks=IndexMapping(self.source_occurrence_blocks),finalSourceBlocks=IndexMapping(self.source_occurrence_final),edgeBlocks=IndexMapping(self.source_occurrence_edges),finalEdgeBlocks=IndexMapping(self.source_occurrence_edge_finals),preheader=self.source_preheader)

    def _phi_layout(self, declaration, width):
        local = declaration - self.occurrence_phi_first
        if not 0 <= local < self.occurrence_declarations:
            raise Refusal('export-occurrence-source', 'Original phi result declaration')
        if width < 32 or local >= len(self.source_edge_arms):
            return 0
        return self.source_edge_arms[local]

    def emit_initial_phi_occurrences(self,occurrences,boundary):
        if self.source_preheader==NONE:return
        self.current_source_block=self.graph['entry'];self.start(self.source_preheader)
        for at,node in self._source_head_phis(self.graph['entry']):
            declaration=self.occurrence_cache[at]
            for ordinal,(pred,payload)in enumerate(node['args']):
                self.budget.charge()
                if pred is not None:continue
                if self.graph['nodes'][payload]['op']not in('entry_cell','constant','uninitialized','source_nan'):self.fail(at,'Original initial phi requires its admitted initial payload leaf')
                result=self.emit_occurrence(payload,(3,at,ordinal,NONE,declaration),occurrences,source_stage=self.occurrence_source_stage,boundary=boundary,parent=declaration)
                width=len(node['args'])
                begin=self.source_phi_arms[declaration-self.occurrence_phi_first]
                self.source_phi_values[phi_address(begin,width,self._phi_layout(declaration,width),ordinal,self.budget)]=result
        self._occurrence_end(1,then=self.source_occurrence_blocks[self.graph['entry']])

    def attach_source_availability(self,availability):
        if availability.blocks is not self.graph['blocks']or availability.entry!=self.graph['entry']:
            raise Refusal('export-source-authority','Availability borrows identical original control owner')
        availability.check_source(availability.source);self.source_availability=availability

    def _shared_phi_order(self,head,count):
        """Share ordinals only after checking all reached declarations."""
        first=None
        for at,node in self._source_head_phis(head):
            args=node['args']
            if first is None:first=args
            elif len(first)!=len(args):return False
            previous=-1
            for ordinal,(pred,_) in enumerate(args):
                self.budget.charge(4)
                if type(pred)is not int or pred<=previous or first[ordinal][0]!=pred:return False
                previous=pred
        if not first:return False
        for ordinal,(pred,_) in enumerate(first):
            self.budget.charge()
            if not self.source_reached(pred):continue
            edge=self._source_edge_position(pred,head)
            if self.source_edge_offsets[edge+1]-self.source_edge_offsets[edge]!=count:
                raise Refusal('export-occurrence-source','Exact shared predecessor count')
            self.source_edge_cursor[edge]=ordinal
        return True

    def _incoming_phis(self,position,target,occurrences):
        begin=self.source_edge_offsets[position];end=self.source_edge_offsets[position+1]
        if begin==end:return
        if self.source_phi_cursor[target]==NONE:
            ordinal=self.source_edge_cursor[position]
            if end-begin!=self.source_phi_offsets[target+1]-self.source_phi_offsets[target]:
                raise Refusal('export-occurrence-source','Shared predecessor covers every declaration')
            for at,node in self._source_head_phis(target):
                declaration=self.occurrence_cache[at];local=declaration-self.occurrence_phi_first
                if not 0<=local<self.occurrence_declarations or ordinal>=len(node['args']):
                    raise Refusal('export-occurrence-source','Shared phi declaration and ordinal')
                flat=self.source_phi_arms[local]+ordinal
                yield at,node,declaration,ordinal,flat
            return
        source=position//2;matched=0
        for at,node in self._source_head_phis(target):
            declaration=self.occurrence_cache[at];local=declaration-self.occurrence_phi_first
            if not 0<=local<self.occurrence_declarations:
                raise Refusal('export-occurrence-source','Individual incoming declaration')
            args=node['args'];lo=0;hi=len(args)
            ordered=local<len(self.source_edge_arms) and (self.source_edge_arms[local]&1)==1
            if ordered:
                while lo<hi:
                    self.budget.charge(3);mid=(lo+hi)//2
                    if args[mid][0]<source:lo=mid+1
                    else:hi=mid
            for ordinal in range(lo,len(args)):
                self.budget.charge(2)
                if args[ordinal][0]!=source:
                    if ordered:break
                    continue
                matched+=1
                if matched>end-begin:raise Refusal('export-occurrence-source','Excess predecessor incidence')
                yield at,node,declaration,ordinal,self.source_phi_arms[local]+ordinal
        if matched!=end-begin:
            raise Refusal('export-occurrence-source','Missing predecessor incidence')

    def _source_head_phis(self,head):
        for position in range(self.source_phi_offsets[head],self.source_phi_offsets[head+1]):
            self.budget.charge();at=self.source_phi_nodes[position];yield at,self.graph['nodes'][at]

    def _source_edge_position(self,pred,head):
        if type(pred)is not int or not 0<=pred<len(self.graph['blocks']):raise Refusal('export-occurrence-source','Original predecessor source namespace')
        end=self.graph['blocks'][pred]['end'];targets=end[1:]if end[0]=='jump'else end[2:]if end[0]=='branch'else()
        matched=NONE
        for slot,target in enumerate(targets):
            self.budget.charge()
            if target==head:
                if matched!=NONE:raise Refusal('export-incomplete','Duplicate source successor needs its original single-predecessor join')
                matched=2*pred+slot
        if matched==NONE:raise Refusal('export-occurrence-source','Phi predecessor is an actual original CFG edge')
        return matched

    def start_source_occurrence_block(self,source,occurrences):
        self.current_source_block=source;self.start(self.source_occurrence_blocks[source])
        for at,node in self._source_head_phis(source):
            index=self.occurrence_cache[at];base=NONE
            for column in range(11):
                if(at,column)in self.tangent:base=self.tangent[at,column];break
            begin=self.current_instruction_count
            occurrences.complete(index,(self.current,self.current,self.primal[at],self.mapping.validity[at],base,begin,begin,begin,NONE,NONE,NONE,NONE,NONE))
            self.emitted[at]=1

    def source_occurrence_successor(self,source,slot,target):
        if not self.source_reached(target):return NONE
        position=2*source+slot;needs=self.source_edge_offsets[position+1]>self.source_edge_offsets[position]
        if not needs:return self.source_occurrence_blocks[target]
        if self.source_occurrence_edges[position]==NONE:self.source_occurrence_edges[position]=self._occurrence_new_block(self.EDGE)
        return self.source_occurrence_edges[position]

    def finish_source_occurrence_block(self,source,occurrences=None,boundary=None):
        end=self.graph['blocks'][source]['end'];self.source_occurrence_final[source]=self.current
        if end[0]=='jump':self._occurrence_end(1,then=self.source_occurrence_successor(source,0,end[1]))
        elif end[0]=='return':
            if any(root.kind in('RETURN','STATUS')and root.terminal==source for ordinal,root in self.active_roots()):
                if occurrences is None or boundary is None:raise Refusal('export-incomplete','Original terminal status target join is required')
                self.emit_terminal_statuses(source,occurrences,boundary);self.source_occurrence_final[source]=self.current
            self._occurrence_end(0)
        else:raise Refusal('export-incomplete','Original occurrence branch actual-read codec must be attached explicitly')

    def finish_source_occurrence_branch(self,source,occurrences,boundary):
        end=self.graph['blocks'][source]['end']
        if end[0]!='branch':raise Refusal('export-occurrence-source','Original branch terminator required')
        condition=end[1];node=self.graph['nodes'][condition]
        if node['type']not in('bool','_Bool','int','unsigned int','double'):self.fail(condition,'Original native/opaque branch codec is unfinished')
        entry=self.current;begin=self.current_instruction_count;anchor=(1,source,0,NONE,getattr(self,'source_anchor_parent',NONE))
        record=occurrences.reserve((self.occurrence_source_stage,condition,self.number,*anchor,getattr(self,'source_anchor_parent',NONE),self.mapping.activity[condition]))
        operand=self.emit_occurrence(condition,anchor,occurrences,source_stage=self.occurrence_source_stage,boundary=boundary,parent=record)
        row=occurrences.row(operand);primal_end=self.current_instruction_count
        valid=self.t.register(3);selector=self.instruction(60 if node['type']in('bool','_Bool')else 58 if node['type']=='double'else 57,valid,row[12],row[12]);failure=self._occurrence_new_block(self.BRANCH,condition);ready=self._occurrence_new_block(self.BRANCH,condition)
        self._occurrence_end(2,valid,ready,failure);self.start(failure);poison=self.t.register(1);read_failure=self.instruction(16,poison,self.constant(-1.))
        invalid=self.t.register(3);self.instruction(10,invalid,poison);self._occurrence_end(2,invalid,failure,failure);self.start(ready)
        predicate=row[12]
        if node['type']not in('bool','_Bool'):
            predicate=self.t.register(3);self.instruction(10 if node['type']=='double'else 9,predicate,row[12])
        then=self.source_occurrence_successor(source,0,end[2]);otherwise=self.source_occurrence_successor(source,1,end[3])
        self.source_occurrence_final[source]=self.current
        if then==otherwise==NONE:raise Refusal('export-source-authority','Reached branch has an admitted original successor')
        if then==NONE or otherwise==NONE:self._occurrence_end(1,then=otherwise if then==NONE else then)
        else:self._occurrence_end(2,predicate,then,otherwise)
        occurrences.complete(record,(entry,self.current,row[12],row[13],row[14],begin,primal_end,self.current_instruction_count,read_failure,selector,then,otherwise,NONE))

    def emit_source_phi_edges(self,occurrences,boundary,*,deferred_head=NONE):
        """Demand each incoming payload on its actual original predecessor edge."""
        for source,body in enumerate(self.graph['blocks']):
            end=body['end'];targets=end[1:]if end[0]=='jump'else end[2:]if end[0]=='branch'else()
            for slot,target in enumerate(targets):
                edge=self.source_occurrence_edges[2*source+slot]
                if edge==NONE:continue
                self.current_source_block=source;self.start(edge);self.occurrence_edge_from=self.source_occurrence_final[source]
                position=2*source+slot
                for at,node,declaration,ordinal,flat in self._incoming_phis(position,target,occurrences):
                    pred,payload=node['args'][ordinal]
                    if pred!=source or node['site'][0]!=target:raise Refusal('export-occurrence-source','Exact predecessor-index incidence')
                    result=self.emit_occurrence(payload,(3,at,ordinal,source,declaration),occurrences,source_stage=self.occurrence_source_stage,boundary=boundary,parent=declaration)
                    width=len(node['args'])
                    word=phi_address(flat-ordinal,width,self._phi_layout(declaration,width),ordinal,self.budget)
                    self.source_phi_values[word]=result
                self.source_occurrence_edge_finals[position]=self.current
                self._occurrence_end(1,then=self.source_occurrence_blocks[target]);self.occurrence_edge_from=NONE
        for target in range(len(self.graph['blocks'])):
            first=self.t.counts['phi_edges']
            for at,node in self._source_head_phis(target):
                declaration=self.occurrence_cache[at]
                width=len(node['args'])
                tag=self._phi_layout(declaration,width)
                begin=self.source_phi_arms[declaration-self.occurrence_phi_first]
                for ordinal,(pred,payload)in enumerate(node['args']):
                    if pred is not None and not self.source_reached(pred):continue
                    edge=self.source_preheader if pred is None else self.source_occurrence_edge_finals[self._source_edge_position(pred,target)]
                    if edge==NONE:self.fail(at,'Original phi incoming edge block is missing')
                    row=occurrences.row(self.source_phi_values[phi_address(begin,width,tag,ordinal,self.budget)])
                    self.t.row('phi_edges',self.primal[at],edge,row[12],0)
                    if self.mapping.needed[at]&2:self.t.row('phi_edges',self.mapping.validity[at],edge,row[13],0)
                    for column in range(11):
                        if(at,column)in self.tangent:
                            tangent=row[14]+(row[9]&((1<<column)-1)).bit_count()if row[9]&(1<<column)else self.zero
                            self.t.row('phi_edges',self.tangent[at,column],edge,tangent,0)
            if not self.source_reached(target):continue
            if target==deferred_head:
                count=self.t.counts['phi_edges']-first
                if count:
                    self.deferred_cut_phi=(self.source_occurrence_blocks[target],first,count)
                continue
            self.t.set_block_phi(self.occurrence_blocks,self.occurrence_first_block,self.source_occurrence_blocks[target],
                                 first,self.t.counts['phi_edges']-first)

    def finish_source_occurrence_function(self):self._write_occurrence_function()

    def _snapshot_statement(self, owner, anchor, boundary):
        """Validate a private capture, original assignment or destination check."""
        from SourceOwners import Address
        a=self.source_adapter
        def require(ok):
            if not ok:self.fail(owner,'Exact private snapshot statement required')
        self.budget.charge(64)
        try:
            original=a.source_original;stage=a.source_stage['graph'];nodes=self.graph['nodes']
            require(nodes is a.nodes and 0<=owner<boundary and anchor[0]==0)
            source=original['nodes'][owner];site=source['site'];op=source['op']
            require(source==stage['nodes'][owner] and site[0]==anchor[1])
            code=original['blocks'][site[0]]['code']
            self.budget.charge(3*len(code)+1)
            require(code==stage['blocks'][site[0]]['code']==self.graph['blocks'][site[0]]['code']
                and code.count(owner)==1 and code[anchor[2]]==owner)
            store=op=='aggregate_store'
            if store:
                pointer,address,payload=source['args']
                require(source['type']=='void' and type(payload)is int and 0<=payload<boundary)
            else:payload=owner
            ty=original['nodes'][payload]['type']
            require(ty not in TYPES and ty not in ('void','source_effect'))
            cursor=payload
            for _ in range(boundary):
                self.budget.charge(12)
                require(type(cursor)is int and 0<=cursor<boundary)
                item=original['nodes'][cursor]
                require(item==stage['nodes'][cursor] and item['type']==ty)
                if item['op']=='aggregate_snapshot':break
                if item['op']=='aggregate_initializer':
                    self.budget.charge(16+len(ty))
                    scalar,separator,width=ty.partition('[')
                    require(separator and scalar.strip() in ('int','unsigned int','double','bool','_Bool')
                        and width.endswith(']') and width[:-1].isascii() and width[:-1].isdecimal())
                    count=int(width[:-1])
                    require(count>0 and len(item['args'])==1 and type(item['args'][0])is list)
                    supplied=item['args'][0]
                    self.budget.charge(8*len(supplied)+1)
                    require(len(supplied)<=count and nodes[cursor]==item)
                    for child in supplied:
                        require(type(child)is int and 0<=child<boundary and original['nodes'][child]['type']==scalar.strip()
                            and stage['nodes'][child]==original['nodes'][child] and nodes[child]['type']==scalar.strip())
                    break
                require(item['op']=='aggregate_copy' and nodes[cursor]==item and len(item['args'])==1)
                cursor=item['args'][0]
            else:require(False)
            initializer=item['op']=='aggregate_initializer'
            if op=='aggregate_initializer':return ('initializer',owner,NONE,NONE)
            if op=='aggregate_copy':return ('copy',source['args'][0],NONE,NONE)
            require(store or op=='aggregate_snapshot')
            if not store:
                address,block,before,pointer=source['args']
                require([block,before]==list(site))
            require(type(address)is Address and type(pointer)is int and 0<=pointer<boundary
                and nodes[pointer]['type']=='int' and address in a.domains[pointer])
            self.budget.charge(16+len(address.path))
            tag=a.tags[address]
            require(type(tag)is int and 0<=tag<2**31)
            state=a.pointer_states.get(pointer)
            require(not initializer or state is None)
            if state is not None:require(nodes[state]['type']=='_Bool')
            record=a.rewrites[owner];guards=record['guards']
            require(len(guards)==int(store)+int(state is not None))
            if state is not None:require(guards[0]['predicate']==state)
            if store:
                store_kind='initializer-store' if initializer else 'snapshot-store'
                require(record['kind']==store_kind and record['value']==payload)
                test=nodes[guards[-1]['predicate']];symbol,left,right=test['args']
                origin=dict(sourceInitializerStore=owner) if initializer else dict(sourceAggregateSnapshotStore=owner)
                require(test['op']=='binary' and test['type']=='_Bool' and symbol=='==' and left==pointer
                    and test['targetOpcodes']==[57] and test['origin']==origin and boundary<=right<guards[-1]['predicate'])
                literal=nodes[right]
                require(literal['op']=='constant' and literal['type']=='int' and literal['args']==[str(tag)]
                    and literal['origin']==origin)
                head=owner
            else:
                wrapper=nodes[owner];selector,expected,head,alternate=wrapper['args']
                origin=dict(orderedSource=owner,kind='aggregate-snapshot')
                require(record['kind']=='aggregate-snapshot' and wrapper['op']=='store_if'
                    and wrapper['origin']==origin and wrapper['type']==ty and wrapper['site']==site
                    and wrapper['targetOpcodes']==[74] and type(expected)is int and expected==1
                    and boundary<=head<selector<len(nodes) and head==alternate==record['value'])
                literal=nodes[selector]
                require(literal['op']=='constant' and literal['type']=='_Bool' and literal['args']==['1']
                    and literal['origin']==origin)
            for guard in guards:
                self.budget.charge(12)
                require(head==owner or boundary<=head<len(nodes))
                read=nodes[head]
                expected_origin=(dict(orderedSource=owner,kind=store_kind) if head==owner else
                    dict(orderedSource=owner,sourceSite=site,failureOpcode=73))
                require(guard['sourceSite']==site and guard['beforeDemand']is True and guard['failureOpcode']==73
                    and read['op']=='checked_load' and read['type']==source['type'] and read['origin']==expected_origin
                    and read['site']==(site if head==owner else None) and read['targetOpcodes']==[]
                    and read['args'][:2]==[guard['predicate'],1] and len(read['args'])==3)
                head=read['args'][2]
            if store:
                require(head==payload)
                return ('store',payload,NONE,NONE)
            require(boundary<=head<len(nodes))
            effect=nodes[head]
            require(effect['op']=='effect_pointer' and effect['type']==ty and effect['site']is None
                and effect['origin']==dict(sourceAggregateSnapshot=owner) and effect['targetOpcodes']==[]
                and effect['args']==[[[pointer,tag]],(address,block,before)])
            return ('capture',head,pointer,tag)
        except (KeyError,IndexError,AttributeError,TypeError,ValueError) as error:
            raise Refusal('export-incomplete','Invalid source snapshot provenance') from error

    def _snapshot_compare(self, value, word, tag):
        """Read the address immediately and retain only its successful continuation."""
        test=self.t.register(3)
        selector=self.instruction(57,test,word,self.constant(tag,2))
        failure=self._occurrence_new_block(self.GUARD,value)
        success=self._occurrence_new_block(self.GUARD,value)
        self._occurrence_end(2,test,success,failure)
        self.start(failure)
        poison=self.t.register(1)
        read=self.instruction(16,poison,self.constant(-1.))
        condition=self.t.register(3)
        self.instruction(10,condition,poison)
        self._occurrence_end(2,condition,failure,failure)
        self.start(success)
        return read,selector,success,failure


    def _store_tail(self,owner,anchor,boundary):
        """Resolve a checked, scheduled finite store before emitting its guard chain."""
        self.budget.charge(64)
        adapter=self.source_adapter
        nodes=self.graph['nodes']
        if adapter is None or adapter.nodes is not nodes or owner>=boundary:
            self.fail(owner,'Selected store requires the original adapter')
        source=adapter.source_original
        original=source['nodes'][owner]
        block,ordinal=anchor[1:3]
        schedule=source['blocks'][block]['code']
        self.budget.charge(2*len(schedule)+1)
        alias=nodes[owner];args=alias['args'];rewrite=adapter.rewrites.get(owner)
        if (original['op']!='selected_store' or original['type']!=alias['type']
            or original!=adapter.source_stage['graph']['nodes'][owner]
            or original['site'][0]!=block or original['site']!=alias['site']
            or schedule!=self.graph['blocks'][block]['code'] or schedule.count(owner)!=1
            or schedule[ordinal]!=owner or alias.get('origin')!=dict(orderedSource=owner,kind='finite')
            or alias.get('targetOpcodes')!=[74] or len(args)!=4 or args[1]!=1 or args[2]!=args[3]
            or not rewrite or rewrite['kind']!='finite' or not rewrite['guards'] or args[2]!=rewrite['value']):
            self.fail(owner,'Exact finite selected store alias and schedule required')
        truth=nodes[args[0]]
        if truth['op']!='constant' or truth['type']!='_Bool' or truth['args']!=['1']:
            self.fail(owner,'Selected store alias must be unconditional')
        cursor=args[2]
        for guard in rewrite['guards']:
            self.budget.charge(8)
            if type(cursor)is not int or not boundary<=cursor<len(nodes):
                self.fail(owner,'Selected store guard outside its adapter')
            read=nodes[cursor]
            if (read['op']!='checked_load' or read['type']!=original['type']
                or read['args'][:2]!=[guard['predicate'],1] or len(read['args'])!=3
                or read.get('origin')!=dict(orderedSource=owner,sourceSite=original['site'],failureOpcode=73)
                or guard['sourceSite']!=original['site'] or guard['failureOpcode']!=73 or guard['beforeDemand']is not True):
                self.fail(owner,'Selected store guard must precede its payload')
            cursor=read['args'][2]
        if type(cursor)is not int or not boundary<=cursor<len(nodes):
            self.fail(owner,'Selected store tail outside its adapter')
        tail=nodes[cursor];pointer,choices=original['args']
        if (tail['op']!='selected_store' or tail['type']!=original['type']
            or tail.get('origin')!=dict(orderedVoidSource=owner) or tail.get('targetOpcodes')!=[]
            or len(tail['args'])!=2 or tail['args'][0]!=pointer or not choices or len(tail['args'][1])!=len(choices)):
            self.fail(owner,'Ordered selected store requires its original pointer and versions')
        for (address,child),(tag,version) in zip(choices,tail['args'][1]):
            self.budget.charge(8)
            if (type(tag)is not int or not 0<=tag<2**31 or adapter.tags.get(address)!=tag
                or type(version)is not int or version!=child or not 0<=child<boundary):
                self.fail(owner,'Selected store version and address tag must retain original order')
            cell=source['nodes'][child]
            if cell['op']!='store_if' or cell['args'][:2]!=[pointer,address] or cell['site']!=original['site']:
                self.fail(owner,'Each selected store version belongs to this pointer and site')
        return cursor

    def _check_statement_discard(self,at,node,anchor,boundary,children,child):
        """Only a checked original statement may finish without a destination."""
        self.budget.charge(64)
        adapter=self.source_adapter
        original=getattr(adapter,'source_original',None)
        stage=getattr(adapter,'source_stage',None)
        projected=getattr(self.claim,'projected',None)
        block,ordinal=anchor[1:3]
        if (type(original)is not dict or type(stage)is not dict or adapter.nodes is not self.graph['nodes']
            or at>=boundary or at>=len(original['nodes'])or at>=len(stage['graph']['nodes'])
            or block>=len(original['blocks'])or block>=len(stage['graph']['blocks'])
            or self.mapping.activity[at]or self.mapping.needed[at]&2 or projected is None or projected(at)is not False):
            self.fail(at,'Original unprojected statement authority required')
        args=node['args'];site=node['site']
        if (type(args)is not list or len(args)!=2 or args[0]!='ToVoid'or type(args[1])is not int
            or not 0<=args[1]<min(len(original['nodes']),boundary)
            or type(site)not in(list,tuple)or len(site)!=2 or site[0]!=block
            or any(type(part)is not int or part<0 for part in site)
            or original['nodes'][at]!=node or stage['graph']['nodes'][at]!=node
            or children!=(args[1],)or child[1]!=args[1]or child[12]==NONE or child[23]!=1):
            self.fail(at,'Discard retains its exact original site and one evaluated operand')
        before=original['blocks'][block]['code'];after=stage['graph']['blocks'][block]['code']
        ty=original['nodes'][args[1]]['type']
        self.budget.charge(2*len(before)+len(after)+len(ty)+1)
        if (ordinal>=len(before)or before[ordinal]!=at or before.count(at)!=1 or before!=after
            or after!=self.graph['blocks'][block]['code']
            or ty not in('int','unsigned int','double','bool','_Bool')and '*'not in ty):
            self.fail(at,'Unique original scalar or finite pointer discard schedule required')

    def _channel_view(self,owner,boundary):
        """Resolve a checked singleton FILE view, never a numerical channel."""
        from SourceOwners import Address
        self.budget.charge(128)
        a=self.source_adapter
        try:
            nodes=self.graph['nodes'];raw=a.source_original['nodes'];stage=a.source_stage['graph']['nodes']
            if a.nodes is not nodes or type(owner)is not int or not 0<=owner<boundary:
                self.fail(owner,'Original FILE view owner required')
            view=raw[owner];base,arms=view['args']
            if (view['op']!='selected_load' or view['type']!='FILE *' or len(arms)!=1
                or stage[owner]!=view or type(base)is not int or not 0<=base<owner):
                self.fail(owner,'Single original FILE cell required')
            cell,seed=arms[0]
            if (type(cell)is not Address or cell.path or type(cell.owner)is not int
                or not 0<=cell.owner<len(a.source_objects) or type(seed)is not int or not 0<=seed<owner):
                self.fail(owner,'Exact empty-path channel entry required')
            name,ty=a.source_objects[cell.owner]
            if (name not in ('abi.stdout','abi.stderr','abi.__stdoutp','abi.__stderrp') or ty not in ('void *','FILE *')
                or raw[seed]!=dict(op='entry_cell',type=ty,args=[cell],site=None)
                or not raw[seed]==stage[seed]==nodes[seed]
                or a.rewrites[seed]!=dict(value=seed,kind='channel',guards=[])
                or a.domains[base]!=frozenset((cell,))):
                self.fail(owner,'Original opaque ABI input required')
            alias=nodes[owner];rewrite=a.rewrites[owner];guards=rewrite['guards']
            if (rewrite['kind']!='channel' or not 1<=len(guards)<=2 or alias['op']!='store_if'
                or alias['site']!=view['site'] or alias['type']!='FILE *'
                or alias['origin']!=dict(orderedSource=owner,kind='channel')
                or alias['args'][1:]!=[1,rewrite['value'],rewrite['value']]):
                self.fail(owner,'Checked channel alias required')
            test=nodes[alias['args'][0]]
            if test['op']!='constant' or test['type']!='_Bool' or test['args']!=['1']:
                self.fail(owner,'Only an unconditional checked FILE alias is admitted')
            cursor=rewrite['value']
            for guard in guards:
                read=nodes[cursor]
                if (cursor<boundary or read['op']!='checked_load' or read['type']!='FILE *'
                    or read['args'][:2]!=[guard['predicate'],1] or read['origin']['orderedSource']!=owner):
                    self.fail(owner,'Ordered FILE guard chain required')
                cursor=read['args'][2]
            predicate=nodes[guards[-1]['predicate']]
            if (cursor!=seed or predicate['op']!='binary' or predicate['args'][:2]!=['==',base]
                or nodes[predicate['args'][2]]['args']!=[str(a.tags[cell])]):
                self.fail(owner,'Original FILE cell address must be tested')
            return seed
        except (KeyError,IndexError,TypeError,ValueError,AttributeError) as error:
            raise Refusal('export-incomplete','Malformed original FILE view') from error

    def _stream_count(self,at,boundary):
        from SourceStageRematerialization import literal_stream_source
        self.budget.charge(96)
        a=self.source_adapter
        try:
            raw=a.source_original['nodes'];nodes=self.graph['nodes'];call=nodes[at]
            channel,fmt,literal=literal_stream_source(raw,at,self.budget)
            self._channel_view(channel,boundary)
            if (a.source_stage['graph']['nodes'][at]!=raw[at] or nodes[literal]!=raw[literal]
                or call['origin']!=dict(orderedSource=at,kind='stream-effect',formatSource=fmt)
                or call['args'][1][0]!=channel or call['args'][2]!=raw[at]['args'][2]
                or call['site']!=raw[at]['site'] or call['type']!='int' or a.rewrites[at]['value']!=at
                or a.rewrites[at]['kind']!='stream-effect'):
                self.fail(at,'Exact original scheduled stream identity required')
            payload=call['args'][1][1]
            if fmt==literal:
                if payload!=literal or a.rewrites[at]['guards']:self.fail(at,'Original direct stream literal required')
            elif (payload<boundary or a.strings[fmt]!=literal or len(a.rewrites[at]['guards'])!=1
                or nodes[payload]['op']!='checked_load' or nodes[payload]['type']!='string'
                or nodes[payload]['args']!=[a.rewrites[at]['guards'][0]['predicate'],1,literal]
                or nodes[payload]['origin']['orderedSource']!=at):
                self.fail(at,'Checked immutable stream literal required')
            return len(raw[literal]['args'][0])
        except (KeyError,IndexError,TypeError,ValueError,AttributeError) as error:
            raise Refusal('export-incomplete','Malformed original literal output') from error

    def _occurrence_registers(self,at):
        node=self.graph['nodes'][at];op,ty=node['op'],node['type'];kind=TYPES.get(ty)
        if kind is None:self.fail(at,'Original opaque/effect occurrence conversion is unfinished')
        if getattr(self,'record_sizes',None) is not None and self.record_sizes[at]:
            if self.mapping.activity[at] or self.mapping.needed[at]&2:self.fail(at,'K19 cannot carry AD or validity')
            kind=4
        elif kind==4:
            if self.mapping.activity[at]or self.mapping.needed[at]&2:self.fail(at,'STRING transport has no numeric activity or finite-validity authority')
            if op not in('constant','entry_cell','uninitialized','phi','cell_phi','move','aggregate_copy','checked_load','checked_store','aggregate_store','store_if','cast'):self.fail(at,'Original STRING operation is not a qualified transport or read')
            if op=='cast'and(node['args'][0]not in('NoOp','Assignment','LValueToRValue','BitCast')or self.graph['nodes'][node['args'][1]]['type']!='string'):self.fail(at,'Original same-STRING transport cast required')
        mask=self.mapping.activity[at]
        if mask:
            from SourceAD.Contract import StageNode
            if not isinstance(self.claim_node(at),StageNode):self.fail(at,'Qualified original source/AD node view required')
        if self.mapping.needed[at]&2:
            if op in('constant','source_nan'):flag=self.false if op=='source_nan'else self.true
            elif op=='entry_cell':
                if at not in self.inputs:self.fail(at,'Original finite input recipe missing')
                recipe=self.inputs[at]
                if recipe[0]==11:
                    if self.prior_reconstruction is None:self.fail(at,'Original prior flag rematerialization is unfinished')
                    flag=self.t.register(3)
                elif recipe[0]==1 and recipe[2]!=NONE:self.fail(at,'Original fallback flag rematerialization is unfinished')
                else:flag=self.true
            else:flag=self.t.register(3)
            self.mapping.validity[at]=flag
        if op=='constant':
            if kind==4:
                offset,size=self.t.text(node['args'][0]);register=self.t.constant(4,offset|(size<<32))
            elif ty in('unsigned int','unsigned long'):
                value=self.structural_literal(at)if ty=='unsigned long'else int(node['args'][0])
                if not 0<=value<2**32:self.fail(at,'Original U32 constant range')
                register=self.constant(value if value<2**31 else value-2**32,2)
            elif kind==1 and node.get('literalBits')is not None:
                bits=int(node['literalBits'],16)
                if bits!=struct.unpack('<Q',struct.pack('<d',float(node['args'][0])))[0]:self.fail(at,'Original literal bits/args identity')
                register=self.bits_constant(kind,bits)
            else:register=self.constant(node['args'][0],kind)
        else:register=self.t.register(kind)
        self.primal[at]=register;base=NONE
        for column in range(11):
            if mask&(1<<column):
                target=self.t.register(1)
                if base==NONE:base=target
                self.tangent[at,column]=target
        self.mapping.begin[at]=self.mapping.end[at]=self.mapping.failure[at]=self.mapping.validity_end[at]=NONE
        return base

    def _diagnostic_payload(self, value, row, parent, stack, offset, occurrences, boundary):
        """Reuse the first equality operand only inside this read's success block."""
        self.budget.charge(12)
        field=row[4]
        if self.source_adapter is None or field>=boundary or row[8]==NONE or parent==NONE:
            return False
        if stack[offset+1]!=parent or stack[offset+5]!=self.current:
            return False
        nodes=self.graph['nodes']
        read=nodes[stack[offset]]
        if read['op']!='checked_load' or read.get('origin',{}).get('orderedSource')!=field:
            return False
        test=occurrences.row(row[8])
        if test[8]!=parent or test[23]!=1 or test[3:8]!=row[3:8] or row[11]!=test[11]:
            return False
        if read['args']!=[test[1],1,value]:
            return False
        predicate=nodes[test[1]]
        if predicate['op']!='binary' or predicate['type']!='_Bool' or predicate['args']!=['==',value,value]:
            return False
        original=self.source_adapter.source_nodes
        if original[value]['op']!='diagnostic' or original[field]['op']!='effect_field':
            return False
        if predicate.get('origin')!=dict(sourceEffectDemand=field) or original[field]['args']!=[value,'result']:
            return False
        self.checked_source_guard(stack[offset],read)
        return True

    def _scheduled_bitfield_write(self, value, prior, occurrence, occurrences, boundary):
        """Climb successful address checks to the scheduled original bitfield write."""
        if self.graph['nodes'][value]['op']!='bitfield_store' or occurrence[5:7]!=(2,NONE):
            return None
        adapter=self.source_adapter
        if adapter is None:return None
        self.budget.charge(64)
        try:
            nodes=self.graph['nodes']
            owner=occurrence[4];anchor=occurrence[7]
            if not (nodes is adapter.nodes and owner<boundary and anchor<occurrence[8]<prior):return None
            original=adapter.source_original
            stage=adapter.source_stage['graph']
            write=original['nodes'][owner];payload=original['nodes'][value]
            if write['op']!='checked_store' or payload['op']!='bitfield_store':return None
            pointer,cell,stored=write['args'];site=write['site']
            if (stored!=value or site!=payload['site'] or write['type']!=payload['type']
                or stage['nodes'][owner]!=write or stage['nodes'][value]!=payload
                or nodes[value]!=payload or not 0<=pointer<boundary):return None
            root=occurrences.row(anchor)
            if (root[0:4]!=(occurrence[0],owner,occurrence[2],0) or root[23]!=1
                or root[4]!=site[0] or root[6]!=NONE or root[7]!=root[8]
                or root[8]!=self.source_anchor_parent or root[12]==NONE):return None
            schedule=original['blocks'][root[4]]['code']
            self.budget.charge(3*len(schedule)+len(cell.path)+1)
            if (schedule!=stage['blocks'][root[4]]['code'] or schedule!=self.graph['blocks'][root[4]]['code']
                or schedule.count(owner)!=1 or schedule[root[5]]!=owner):return None
            wrapper=nodes[owner];choice,expected,left,right=wrapper['args']
            origin=dict(orderedSource=owner,kind='finite')
            if (wrapper['op']!='store_if' or wrapper['origin']!=origin or wrapper['site']!=site
                or wrapper['type']!=write['type'] or wrapper['targetOpcodes']!=[74]
                or type(expected)is not int or expected!=1 or left!=right or not boundary<=left<choice<len(nodes)):return None
            selector=nodes[choice]
            if (selector['op']!='constant' or selector['type']!='_Bool' or selector['args']!=['1']
                or selector['origin']!=origin or selector['site']is not None):return None
            rewrite=adapter.rewrites[owner];guards=rewrite['guards']
            initialized=adapter.pointer_states.get(pointer)
            if (rewrite['kind']!='finite' or rewrite['value']!=left or len(guards)!=1+int(initialized is not None)):return None
            tag=adapter.tags[cell]
            if type(tag)is not int or not 0<=tag<2**31:return None
            child=occurrence;index=prior
            for depth,guard in enumerate(reversed(guards)):
                self.budget.charge(32)
                parent=child[8]
                if not anchor<parent<index:return None
                check=occurrences.row(parent)
                if (check[0]!=root[0] or check[2]!=root[2] or check[23]!=1
                    or check[3:8]!=occurrence[3:8] or not boundary<=check[1]<choice
                    or check[20]!=child[10] or check[20]in(NONE,check[21]) or check[21]==NONE
                    or check[11]!=child[11] or not check[15]<=check[18]<child[15]<=child[17]<check[17]):return None
                load=nodes[check[1]]
                if (load['op']!='checked_load' or load['type']!=payload['type']
                    or load['args']!=[guard['predicate'],1,child[1]]
                    or load['origin']!=dict(orderedSource=owner,sourceSite=site,failureOpcode=73)
                    or load['site']is not None or guard['beforeDemand']is not True
                    or guard['sourceSite']!=site or guard['failureOpcode']!=73):return None
                predicate=guard['predicate']
                if depth:
                    if predicate!=initialized:return None
                else:
                    if not boundary<=predicate<check[1]:return None
                    test=nodes[predicate];op,base,literal=test['args']
                    if (test['op']!='binary' or test['type']!='_Bool' or test['targetOpcodes']!=[57]
                        or op!='==' or base!=pointer or not boundary<=literal<predicate):return None
                    constant=nodes[literal]
                    if constant['op']!='constant' or constant['type']!='int' or constant['args']!=[str(tag)]:return None
                child=check;index=parent
            if (child[8]!=anchor or child[1]!=left or child[11]!=root[11]
                or not root[15]<=child[15]<=child[17]<root[17]):return None
            return root
        except (KeyError,IndexError,AttributeError,TypeError,ValueError) as error:
            raise Refusal('export-incomplete','Malformed scheduled bitfield write evidence') from error


    def _diagnostic_counter_definition(self, value, prior, row, occurrences, boundary):
        # Only a completed counter join and its unconditional selector can
        # escape a diagnostic. Neither lazy arm is an unconditional result.
        self.budget.charge(12)
        nodes=self.graph['nodes'];a=self.source_adapter
        owner=row[4]
        if (a is None or owner>=boundary or row[5:7]!=(2,NONE) or not row[7]<row[8]<prior
            or nodes[value].get('origin',{}).get('sourceOperator')!='diagnostic'):
            return None
        source=a.source_nodes[owner]
        if source['op']!='diagnostic' or a.source_nodes[source['args'][1]]['op']!='effect_field':
            return None
        product=a.effects.get(owner)
        if product is None:return None
        counter=product['outputs'].get('count')
        if counter is None or nodes[counter]['op']!='store_if':return None
        index=prior;child=row
        if value!=counter:
            if (nodes[counter]['args'][0]!=value or nodes[value]['op']!='cast'
                or nodes[value]['args']!=['Truth',source['args'][0]]):
                return None
            index=row[8];child=occurrences.row(index)
            if child[1]!=counter:return None
        for guard in a.rewrites[owner]['guards']:
            self.budget.charge(10)
            if not row[7]<child[8]<index or child[3:8]!=row[3:8] or child[23]!=1:return None
            index=child[8];parent=occurrences.row(index);load=nodes[parent[1]]
            if (parent[0]!=row[0] or parent[2]!=row[2] or load['op']!='checked_load'
                or load['args'][1:]!=[1,child[1]] or load.get('origin',{}).get('orderedSource')!=owner):
                return None
            child=parent
        self.budget.charge(12)
        if child[8]!=row[7] or child[3:8]!=row[3:8] or child[23]!=1:return None
        root=occurrences.row(row[7]);wrapper=nodes[owner]
        if (root[0:3]!=(row[0],owner,row[2]) or root[23]!=1 or wrapper['op']!='store_if'
            or wrapper.get('origin')!=dict(orderedSource=owner,kind='diagnostic')
            or wrapper['args'][1:]!=[1,child[1],child[1]]):
            return None
        test=nodes[wrapper['args'][0]]
        if test['op']!='constant' or test['type'] not in ('_Bool','bool') or test['args']!=['1']:return None
        if root[3]==0:return root
        return self._scheduled_diagnostic_field(owner,row[7],root,occurrences,boundary)

    def _initializer_read(self, value):
        # Only the source-checked pure transfer is repeatable. The payload
        # still goes through the normal path and availability checks.
        node=self.graph['nodes'][value];a=self.source_adapter
        self.budget.charge(12)
        origin=dict(orderedSource=value,kind='initializer-leaf')
        if node.get('origin')!=origin or a is None or node['op']!='store_if':return False
        raw=a.source_nodes[value];selector,test,left,right=node['args']
        witness=a.rewrites[value];literal=a.nodes[selector]
        return (raw['op']=='initializer_leaf' and raw==a.source_original['nodes'][value]
            and node['site']==raw['site'] and node['type']==raw['type'] and left==right
            and literal['op']=='constant' and literal['type']=='_Bool' and literal['args']==['1']
            and literal['origin']==origin and type(test)is int and test==1
            and witness==dict(kind='initializer-leaf',guards=[],value=left))

    def _checked_state_read(self, value):
        # Rebuild only the read. Its predicate still requires the exact prior
        # diagnostic, which must have a successful dominating occurrence.
        self.budget.charge(12)
        node=self.graph['nodes'][value]
        if node.get('origin')!=dict(orderedSource=value,kind='effect-field'):
            return False
        a=self.source_adapter
        if a is None or node['op']!='store_if' or a.nodes is not self.graph['nodes']:
            return False
        source=a.source_nodes[value]
        if source['op']!='effect_field' or source['args'][1] not in ('count','fatal'):
            return False
        effect=source['args'][0]
        if a.source_nodes[effect]['op']!='diagnostic' or self.occurrence_cache[effect]==NONE:
            return False
        test,expected,left,right=node['args']
        selector=a.nodes[test];read=a.nodes[left]
        if (expected!=1 or left!=right or selector['op']!='constant' or selector['args']!=['1']
            or selector['type'] not in ('_Bool','bool') or read['op']!='checked_load'
            or read.get('origin')!=dict(sourceEffectField=value,failureOpcode=73)):
            return False
        self.checked_source_guard(left,read)
        return True

    def _scheduled_diagnostic_field(self, value, prior, occurrence, occurrences, boundary):
        """Return the unconditional original field whose predicate consumed this diagnostic."""
        self.budget.charge(16)
        if occurrence[3]!=4 or occurrence[5:7]!=(2,NONE) or self.source_adapter is None:
            return None
        field=occurrence[4]
        if not 0<=field<boundary or not occurrence[7]<occurrence[8]<prior:
            return None
        original=self.source_adapter.source_nodes
        if original[value]['op']!='diagnostic' or original[field]['op']!='effect_field' or original[field]['args'][0]!=value:
            return None
        field_row=occurrences.row(occurrence[7])
        predicate_row=occurrences.row(occurrence[8])
        if not occurrence[7]<predicate_row[8]<occurrence[8]:
            return None
        read_row=occurrences.row(predicate_row[8])
        if read_row[8]!=occurrence[7] or field_row[1]!=field or field_row[3]!=0:
            return None
        for fact in (field_row,read_row,predicate_row):
            if fact[0]!=occurrence[0] or fact[2]!=occurrence[2] or fact[23]!=1:
                return None
        if predicate_row[3:8]!=occurrence[3:8] or read_row[3:8]!=occurrence[3:8]:
            return None
        nodes=self.graph['nodes']
        wrapper=nodes[field]
        token=original[field]['args'][1]=='result'
        expected_kind='effect-demand' if token else 'effect-field'
        if wrapper['op']!='store_if' or wrapper.get('origin')!=dict(orderedSource=field,kind=expected_kind):
            return None
        selector,expected,left,right=wrapper['args']
        literal=nodes[selector]
        if expected!=1 or left!=right or left!=read_row[1] or literal['op']!='constant' or literal['type'] not in ('_Bool','bool') or literal['args']!=['1']:
            return None
        read=nodes[left]
        if read['op']!='checked_load' or read['args'][0]!=predicate_row[1]:
            return None
        if token:
            predicate=nodes[predicate_row[1]]
            if read['args'][2]!=value or predicate['op']!='binary' or predicate['type']!='_Bool' or predicate['args']!=['==',value,value] or predicate.get('origin')!=dict(sourceEffectDemand=field):
                return None
            if read.get('origin')!=dict(orderedSource=field,sourceSite=original[field]['site'],failureOpcode=73):
                return None
        elif read.get('origin',{}).get('sourceEffectField')!=field:
            return None
        self.checked_source_guard(left,read)
        return field_row

    # FIXME(INCOMPLETE_IMPLEMENTATION): The original-model exporter must not use
    # this bounded straight-line path as complete scheduling. Guard/lazy-arm/phi,
    # original effects/status and earlier-snapshot prior reconstruction must join
    # this same witness encoding before export_actual may publish a program.
    def emit_occurrence(self,at,anchor,occurrences,*,source_stage,boundary,parent=NONE):
        """Emit actual source fragment demands with separate static anchor values."""
        if getattr(self,'numeric_released',False):raise Refusal('export-occurrence-state','Producer numeric state was released before independent checking')
        if getattr(self,'occurrence_indices',None)is None or self.occurrence_failed:
            raise Refusal('export-occurrence-state','Live original demand-stack owner required')
        if type(anchor)is not tuple or len(anchor)!=5 or type(boundary)is not int or not 0<=boundary<=len(self.graph['nodes']):
            raise Refusal('export-occurrence-source','Exact original anchor and fragment boundary')
        stack=self.occurrence_stack;cache=self.occurrence_cache;depth=0;result=NONE
        self.budget.charge()
        context=getattr(self,'source_anchor_parent',NONE);source_block=getattr(self,'current_source_block',NONE)
        scheduled_evaluation=False
        if anchor[0]==0 and parent==anchor[4]==context and anchor[3]==NONE and anchor[1]==source_block and type(source_block)is int and 0<=source_block<len(self.graph['blocks']):
            code=self.graph['blocks'][source_block]['code'];ordinal=anchor[2]
            scheduled_evaluation=type(ordinal)is int and 0<=ordinal<len(code)and code[ordinal]==at and type(at)is int and 0<=at<len(self.graph['nodes'])and self.graph['nodes'][at]['op']not in('entry_cell','constant','phi','cell_phi')
        store_tail=NONE
        def enter(value,parent_occurrence,child_anchor=None,*,reevaluate=False):
            nonlocal depth,result
            self.budget.charge()
            if type(value)is not int or not 0<=value<len(self.graph['nodes'])or not(self.mapping.needed[value]&1):
                raise Refusal('export-occurrence-source','Occurrence stays in admitted source demand')
            current_anchor=anchor if child_anchor is None else child_anchor;prior=cache[value]
            if prior!=NONE and not reevaluate:
                row=occurrences.row(prior)
                same=(row[0],row[1],row[2])==(source_stage,value,self.number)and row[23]==1
                leaf=self.graph['nodes'][value]['op']in('entry_cell','constant')
                global_leaf=leaf and(row[14]==NONE and row[13]in(NONE,self.true,self.false)or row[11]==getattr(getattr(self,'occurrence_block_owner',None)or self,'occurrence_entry_block',self.occurrence_first_block))
                local=row[11]==self.current and(leaf or row[3:8]==current_anchor or value<boundary)
                phi=self.graph['nodes'][value]['op']in('phi','cell_phi')
                direct_edge=row[11]==getattr(self,'occurrence_edge_from',NONE)and value<boundary
                availability=getattr(self,'source_availability',None);source_block=getattr(self,'current_source_block',NONE)
                if phi:
                    if availability is None:self.fail(value,'Original phi reuse requires its same-source checked control fact')
                    if not availability.dominates(self.graph['nodes'][value]['site'][0],source_block):self.fail(value,'Original phi head does not dominate its source use')
                if same and not local and value<boundary and row[3]==4 and row[3:8]==current_anchor and depth:
                    local=self._diagnostic_payload(value,row,parent_occurrence,stack,14*(depth-1),occurrences,boundary)
                scheduled=False
                definition=row
                if same and value<boundary and row[3]==4 and not (local or direct_edge or global_leaf or phi):
                    # A version is unconditional only through the store tail, never
                    # through a selector arm computing that version's payload.
                    if (row[8]!=NONE and row[5]==2 and row[4]<boundary
                        and self.graph['nodes'][row[4]]['type']in('source_effect','void')):
                        self.budget.charge()
                        direct=occurrences.row(row[8])
                        if (self.graph['nodes'][direct[1]]['op']=='selected_store' and direct[3:8]==row[3:8]
                            and direct[23]==1 and row[7]<row[8] and row[4]<boundary):
                            store=occurrences.row(row[7])
                            if store[1]==row[4] and store[23]==1 and store[12]==NONE:
                                definition=store
                    write=self._scheduled_bitfield_write(value,prior,row,occurrences,boundary)
                    if write is not None:
                        definition=write
                    field=self._scheduled_diagnostic_field(value,prior,row,occurrences,boundary)
                    if field is not None:
                        definition=field
                if same and value>=boundary and row[3]==4 and not local and self.graph['nodes'][value]['op'] in ('cast','store_if'):
                    completed=self._diagnostic_counter_definition(value,prior,row,occurrences,boundary)
                    if completed is not None:definition=completed
                if same and definition[1]<boundary and definition[3]==0 and definition[8]==getattr(self,'source_anchor_parent',NONE)and availability is not None and definition[4]<len(self.graph['blocks']):
                    code=self.graph['blocks'][definition[4]]['code']
                    if definition[5]<len(code)and code[definition[5]]==definition[1] and availability.dominates(definition[4],source_block):
                        scheduled=definition[4]!=source_block or anchor[0]in(1,2,3)or anchor[0]==0 and definition[5]<anchor[2]
                if same and(global_leaf or local or phi or direct_edge or scheduled):result=prior;return False
            node=self.graph['nodes'][value]
            if node['op']in('phi','cell_phi'):
                self.fail(value,'Original guarded/lazy/phi occurrence scheduling is unfinished')
            if (not reevaluate and value<boundary and self.emitted[value] and node['op']!='entry_cell'
                and not self.source_immutable(value) and not self._original_input_snapshot(value)
                and not self._original_null_literal(value) and not self._checked_state_read(value)
                and not self._initializer_read(value)):
                self.fail(value,'Original cross-block definition requires mapped dominance')
            if depth==self.occurrence_depth:raise Refusal('export-capacity','Original iterative demand-stack depth')
            occurrence=occurrences.reserve((source_stage,value,self.number,*current_anchor,parent_occurrence,self.mapping.activity[value]))
            for column,word in enumerate((value,occurrence,0,self.current_instruction_count,self.current,*((NONE,)*9))):stack[14*depth+column]=word
            depth+=1;return True
        try:
            root=self.graph['nodes'][at] if type(at)is int and 0<=at<len(self.graph['nodes']) else None
            if scheduled_evaluation and root['op']=='store_if' and root['type']in('source_effect','void'):
                store_tail=self._store_tail(at,anchor,boundary)
            snapshot=None
            if scheduled_evaluation and root['type']not in TYPES and (root['op']in('aggregate_copy','aggregate_initializer')
                or root.get('origin',{}).get('kind')in('aggregate-snapshot','snapshot-store','initializer-store')):
                snapshot=self._snapshot_statement(at,anchor,boundary)
            enter(at,parent,reevaluate=scheduled_evaluation)
            while depth:
                self.budget.charge();offset=14*(depth-1);value,occurrence,position,begin,entry=(stack[offset+i]for i in range(5))
                node=self.graph['nodes'][value]
                effect=store_tail!=NONE and node['type']in('source_effect','void')
                if effect:
                    projected=getattr(self.claim,'projected',None)
                    if (self.mapping.activity[value] or self.mapping.needed[value]&2
                        or projected is None or projected(value)is not False):
                        self.fail(value,'Selected store effects cannot produce numeric or AD values')
                    if value==store_tail:
                        pointer,versions=node['args']
                        if position==0:
                            selected=iter(self.children_for(value,node))
                            try:
                                self.budget.charge(len(versions)+1)
                                if next(selected,NONE)!=pointer:
                                    self.fail(value,'Selected store must demand the pointer first')
                                for _,version in versions:
                                    if next(selected,NONE)!=version:
                                        self.fail(value,'Selected operands must cover all store versions')
                                if next(selected,None)is not None:
                                    self.fail(value,'No extra selected store operands')
                            finally:
                                if hasattr(selected,'close'):selected.close()
                            stack[offset+2]=1
                            enter(pointer,occurrence,occurrences.row(occurrence)[3:8]);continue
                        if position==1:
                            for _,version in versions:
                                self.budget.charge()
                                cache[version]=NONE
                        if position<=len(versions):
                            stack[offset+2]=position+1
                            enter(versions[position-1][1],occurrence,occurrences.row(occurrence)[3:8],reevaluate=True);continue
                        end=self.current_instruction_count
                        occurrences.complete(occurrence,(entry,self.current,NONE,NONE,NONE,begin,end,end,NONE,NONE,NONE,NONE,NONE))
                        result=occurrence;depth-=1;continue
                children=self.operand_tuple(value,node)
                current_anchor=occurrences.row(occurrence)[3:8]
                transport=snapshot is not None and node['type']not in TYPES
                if transport:
                    mode,tail,pointer,tag=snapshot
                    if (self.mapping.activity[value] or self.mapping.needed[value]&2
                        or self.claim.projected(value)is not False):
                        self.fail(value,'Private snapshot cannot produce a numerical value')
                    if mode=='initializer':
                        self.budget.charge(1+len(children))
                        if value!=at or children!=tuple(node['args'][0]):
                            self.fail(value,'Exact ordered initializer inputs required')
                        if position<len(children):
                            stack[offset+2]=position+1
                            enter(children[position],occurrence,current_anchor)
                            continue
                        end=self.current_instruction_count
                        occurrences.complete(occurrence,(entry,self.current,NONE,NONE,NONE,begin,end,end,NONE,NONE,NONE,NONE,NONE))
                        cache[value]=occurrence;self.emitted[value]=1
                        result=occurrence;depth-=1;continue
                    if value==tail and mode=='capture':
                        if children!=(pointer,):self.fail(value,'Snapshot address operand required')
                        if not position:
                            stack[offset+2]=1
                            enter(pointer,occurrence,current_anchor)
                            continue
                        operand=occurrences.row(result)
                        if operand[1]!=pointer or operand[12]==NONE:self.fail(value,'Snapshot address must be a word')
                        fields=self._snapshot_compare(value,operand[12],tag)
                        end=self.current_instruction_count
                        occurrences.complete(occurrence,(entry,self.current,NONE,NONE,NONE,begin,end,end,*fields,NONE))
                        result=occurrence;depth-=1;continue
                    if value!=at and (value<boundary or node['op']!='checked_load'):
                        self.fail(value,'Snapshot assignment requires an available scheduled definition')
                    if value==at and mode=='capture' and children!=(node['args'][0],node['args'][2],node['args'][3]):
                        self.fail(value,'Complete snapshot wrapper operands required')
                    if node['op']=='checked_load' and children!=(node['args'][0],node['args'][2]):
                        self.fail(value,'Complete snapshot guard operands required')
                    if mode=='copy' and children!=(tail,):self.fail(value,'Snapshot copy payload required')
                channel=node['type']in('FILE *','void *') and node['op']in('entry_cell','checked_load','store_if')
                if channel:
                    if (self.mapping.activity[value] or self.mapping.needed[value]&2 or self.claim.projected(value)is not False
                        or not scheduled_evaluation or root['op']!='store_if' or root.get('origin',{}).get('kind')!='channel'):
                        self.fail(value,'Only original scheduled nonnumeric FILE reads are admitted')
                    if not position:
                        seed=self._channel_view(at,boundary)
                        if node['op']=='entry_cell':
                            if value!=seed or children or depth<3:self.fail(value,'FILE seed requires its checked parent')
                            end=self.current_instruction_count
                            occurrences.complete(occurrence,(entry,self.current,NONE,NONE,NONE,begin,end,end,NONE,NONE,NONE,NONE,NONE))
                            cache[value]=occurrence;result=occurrence;depth-=1;continue
                        if value!=at and (value<boundary or node['op']!='checked_load' or node['origin']['orderedSource']!=at):
                            self.fail(value,'Only checked FILE payload fragments may be nested')
                if node['op']=='store_if':
                    condition,expected,left,right=node['args']
                    if expected!=1 or self.graph['nodes'][condition]['type']not in('bool','_Bool'):self.fail(value,'Original typed BOOL lazy selector required')
                    if position==0:
                        stack[offset+2]=1;enter(condition,occurrence,current_anchor);continue
                    if position==1:
                        selector=self.graph['nodes'][condition]
                        if selector['op']=='constant'and selector['type']in('bool','_Bool')and selector['args'][0]in('0','1'):
                            arm=2 if selector['args'][0]=='1'else 3;stack[offset+2]=4
                            enter(node['args'][arm],occurrence,(4,value,arm,NONE,occurrence));continue
                        valid=self.t.register(3);stack[offset+8]=self.instruction(60,valid,self.primal[condition],self.primal[condition])
                        selector_role=self.REPEATED_SELECTOR if self.emitted[value] else self.SELECTOR
                        failure=self._occurrence_new_block(selector_role,value);ready=self._occurrence_new_block(selector_role,value);self._occurrence_end(2,valid,ready,failure);self.start(failure)
                        poison=self.t.register(1);stack[offset+7]=self.instruction(16,poison,self.constant(-1.));invalid=self.t.register(3);self.instruction(10,invalid,poison)
                        self._occurrence_end(2,invalid,failure,failure);self.start(ready)
                        then=self._occurrence_new_block(selector_role,value);otherwise=self._occurrence_new_block(selector_role,value);join=self._occurrence_new_block(selector_role,value)
                        stack[offset+5]=then;stack[offset+6]=otherwise;stack[offset+9]=join
                        self._occurrence_end(2,self.primal[condition],then,otherwise);self.start(then);stack[offset+2]=2
                        enter(left,occurrence,(4,value,2,NONE,occurrence));continue
                    if position==2:
                        stack[offset+10]=result;stack[offset+11]=self.current;self._occurrence_end(1,then=stack[offset+9])
                        self.start(stack[offset+6]);stack[offset+2]=3;enter(right,occurrence,(4,value,3,NONE,occurrence));continue
                    if position==4:
                        if channel:
                            child=occurrences.row(result)
                            if value!=at or child[1]!=left or child[8]!=occurrence or child[12]!=NONE:
                                self.fail(value,'Scheduled FILE read must retain its guard')
                            end=self.current_instruction_count
                            occurrences.complete(occurrence,(entry,self.current,NONE,NONE,NONE,begin,end,end,NONE,NONE,NONE,NONE,NONE))
                            cache[value]=occurrence;self.emitted[value]=1
                            result=occurrence;depth-=1;continue
                        if transport:
                            child=occurrences.row(result)
                            if value!=at or mode!='capture' or child[1]!=left or child[8]!=occurrence or child[12]!=NONE:
                                self.fail(value,'Snapshot capture stays at its original demand')
                            end=self.current_instruction_count
                            occurrences.complete(occurrence,(entry,self.current,NONE,NONE,NONE,begin,end,end,NONE,NONE,NONE,NONE,NONE))
                            cache[value]=occurrence;self.emitted[value]=1
                            result=occurrence;depth-=1;continue
                        if effect:
                            if value!=at or depth!=1 or occurrences.row(result)[12]!=NONE:
                                self.fail(value,'Only the original store completes its effect chain')
                            end=self.current_instruction_count
                            occurrences.complete(occurrence,(entry,self.current,NONE,NONE,NONE,begin,end,end,NONE,NONE,NONE,NONE,NONE))
                            result=occurrence;depth-=1;continue
                        chosen=occurrences.row(result);base=self._occurrence_registers(value);own_begin=self.current_instruction_count
                        self.instruction(12,self.primal[value],chosen[12]);self.mapping.instructions(value,own_begin,self.current_instruction_count)
                        if self.mapping.needed[value]&2:
                            if chosen[13]==NONE:self.fail(value,'Chosen original arm has no qualified validity value')
                            self.instruction(12,self.mapping.validity[value],chosen[13]);self.mapping.validity_end[value]=self.current_instruction_count
                        for column in range(11):
                            if(value,column)in self.tangent:
                                tangent=chosen[14]+(chosen[9]&((1<<column)-1)).bit_count()if chosen[9]&(1<<column)else self.zero
                                self.instruction(12,self.tangent[value,column],tangent)
                        end=self.current_instruction_count;self.emitted[value]=1
                        occurrences.complete(occurrence,(entry,self.current,self.primal[value],self.mapping.validity[value],base,begin,self.mapping.end[value],end,NONE,NONE,NONE,NONE,NONE))
                        cache[value]=occurrence;result=occurrence;depth-=1;continue
                    stack[offset+12]=result;stack[offset+13]=self.current;self._occurrence_end(1,then=stack[offset+9]);self.start(stack[offset+9])
                    left_row=occurrences.row(stack[offset+10]);right_row=occurrences.row(stack[offset+12]);base=self._occurrence_registers(value)
                    for chosen,pred in((left_row,stack[offset+11]),(right_row,stack[offset+13])):
                        self.t.row('phi_edges',self.primal[value],pred,chosen[12],0)
                        if self.mapping.needed[value]&2:self.t.row('phi_edges',self.mapping.validity[value],pred,chosen[13],0)
                        for column in range(11):
                            if(value,column)in self.tangent:
                                tangent=chosen[14]+(chosen[9]&((1<<column)-1)).bit_count()if chosen[9]&(1<<column)else self.zero
                                self.t.row('phi_edges',self.tangent[value,column],pred,tangent,0)
                    end=self.current_instruction_count;self.mapping.instructions(value,end,end);self.emitted[value]=1
                    occurrences.complete(occurrence,(entry,self.current,self.primal[value],self.mapping.validity[value],base,begin,end,end,stack[offset+7],stack[offset+8],stack[offset+5],stack[offset+6],stack[offset+9]))
                    cache[value]=occurrence;result=occurrence;depth-=1;continue
                guarded=node['op']in('checked_load','checked_store','aggregate_store')
                if guarded and position==1 and stack[offset+5]==NONE:
                    if not transport:self.checked_source_guard(value,node)
                    condition,expected,payload=node['args']
                    if expected!=1 or self.graph['nodes'][condition]['type']not in('bool','_Bool'):self.fail(value,'Original typed BOOL read-support guard required')
                    failure=self._occurrence_new_block(self.GUARD,value);success=self._occurrence_new_block(self.GUARD,value)
                    self._occurrence_end(2,self.primal[condition],success,failure);self.start(failure)
                    poison=self.t.register(1);ordinal=self.instruction(16,poison,self.constant(-1.));predicate=self.t.register(3);self.instruction(10,predicate,poison)
                    self._occurrence_end(2,predicate,failure,failure);self.start(success)
                    stack[offset+5]=success;stack[offset+6]=failure;stack[offset+7]=ordinal
                if position<len(children):
                    stack[offset+2]=position+1
                    if enter(children[position],occurrence,current_anchor):continue
                    continue
                if channel:
                    child=occurrences.row(result)
                    if not guarded or children!=(node['args'][0],node['args'][2]) or child[1]!=children[1] or child[12]!=NONE:
                        self.fail(value,'Exact nonnumeric FILE read payload required')
                    end=self.current_instruction_count
                    occurrences.complete(occurrence,(entry,self.current,NONE,NONE,NONE,begin,end,end,stack[offset+7],NONE,stack[offset+5],stack[offset+6],NONE))
                    result=occurrence;depth-=1;continue
                if node['op']=='builtin' and node['args'][0]=='fprintf':
                    if (not scheduled_evaluation or depth!=1 or value!=at or value>=boundary
                        or self.mapping.activity[value] or self.mapping.needed[value]&2
                        or self.claim.projected(value)is not False or tuple(node['args'][1])!=children):
                        self.fail(value,'Original literal stream occurrence required')
                    count=self._stream_count(value,boundary)
                    base=self._occurrence_registers(value)
                    own_begin=self.current_instruction_count
                    self.instruction(12,self.primal[value],self.constant(count,2))
                    end=self.current_instruction_count
                    self.mapping.instructions(value,own_begin,end)
                    occurrences.complete(occurrence,(entry,self.current,self.primal[value],NONE,base,begin,end,end,NONE,NONE,NONE,NONE,NONE))
                    cache[value]=occurrence;self.emitted[value]=1
                    result=occurrence;depth-=1;continue
                if transport:
                    child=occurrences.row(result)
                    if child[1]!=children[-1] or child[12]!=NONE:
                        self.fail(value,'Snapshot links cannot carry a primitive')
                    if child[1]<boundary:
                        if child[1]!=tail or child[3]!=0 or child[8]!=context:
                            self.fail(value,'Snapshot use must follow the scheduled definition')
                    elif child[8]!=occurrence:self.fail(value,'Snapshot guard must retain its own payload')
                    end=self.current_instruction_count
                    occurrences.complete(occurrence,(entry,self.current,NONE,NONE,NONE,begin,end,end,stack[offset+7],NONE,stack[offset+5],stack[offset+6],NONE))
                    if mode=='copy':
                        cache[value]=occurrence;self.emitted[value]=1
                    result=occurrence;depth-=1;continue
                if effect:
                    if not guarded or node['op']!='checked_load' or children!=(node['args'][0],node['args'][2]) or occurrences.row(result)[12]!=NONE:
                        self.fail(value,'Guarded selected store requires the exact nonnumeric payload')
                    end=self.current_instruction_count
                    occurrences.complete(occurrence,(entry,self.current,NONE,NONE,NONE,begin,end,end,stack[offset+7],NONE,stack[offset+5],stack[offset+6],NONE))
                    result=occurrence;depth-=1;continue
                if node['op']=='cast'and node['type']=='void':
                    if not scheduled_evaluation or depth!=1 or value!=at or len(children)!=1:
                        self.fail(value,'ToVoid is only an original scheduled statement')
                    self._check_statement_discard(value,node,anchor,boundary,children,occurrences.row(result))
                    end=self.current_instruction_count
                    occurrences.complete(occurrence,(entry,self.current,NONE,NONE,NONE,begin,end,end,NONE,NONE,NONE,NONE,NONE))
                    result=occurrence;depth-=1;continue
                base=self._occurrence_registers(value);self.emitted[value]=0
                if guarded:
                    own_begin=self.current_instruction_count;payload=node['args'][2]
                    if node['type']=='string'and node['op']=='checked_load':self.string_read(value,self.primal[payload])
                    else:self.instruction(12,self.primal[value],self.primal[payload])
                    self.mapping.instructions(value,own_begin,self.current_instruction_count);self.forward_validity(value,node)
                    for column in range(11):
                        if(value,column)in self.tangent:self.instruction(12,self.tangent[value,column],self.tangent.get((payload,column),self.zero))
                    self.emitted[value]=1
                else:self.lower_node(value)
                if node['op']=='entry_cell'and self.inputs.get(value,(NONE,))[0]==11 and self.mapping.needed[value]&2:
                    self.prior_reconstruction(self,value,occurrence,occurrences)
                end=self.current_instruction_count;primal_end=self.mapping.end[value]
                if primal_end==NONE:primal_end=end
                occurrences.complete(occurrence,(entry,self.current,self.primal[value],self.mapping.validity[value],base,begin,primal_end,end,stack[offset+7],NONE,stack[offset+5],stack[offset+6],NONE))
                cache[value]=occurrence;result=occurrence;depth-=1
            return result
        except BaseException:
            self.occurrence_failed=True;raise

    def string_read(self,at,payload):
        """Force an actual source read while retaining the typed payload."""
        if getattr(self,'occurrence_indices',None)is None or self.occurrence_failed:
            self.fail(at,'STRING read support requires a live occurrence owner')
        probe=self.t.register(3);self.instruction(59,probe,payload,payload)
        failure=self._occurrence_new_block(self.STRING_READ,at);ready=self._occurrence_new_block(self.STRING_READ,at)
        self._occurrence_end(2,probe,ready,failure);self.start(failure)
        poison=self.t.register(1);self.instruction(16,poison,self.constant(-1.))
        invalid=self.t.register(3);self.instruction(10,invalid,poison)
        self._occurrence_end(2,invalid,failure,failure);self.start(ready)
        self.instruction(12,self.primal[at],payload)

    def lower_node(self,at):
        if self.emitted[at]or not self.mapping.needed[at]:return
        node=self.graph['nodes'][at];op,ty,args=node['op'],node['type'],node['args']
        if ty not in TYPES:
            self.emitted[at]=1;return
        dst=self.primal[at]
        if op=='constant':self.emitted[at]=1;return
        begin=self.t.counts['instructions']
        fabs_zero=fabs_negative=fabs_poison=None
        integer=self.integer_node(node)
        if op=='entry_cell':
            if at not in self.inputs:self.fail(at,'Source input recipe/root-index mapping is missing')
            kind,index,aux=self.inputs[at]
            if kind not in(1,2,3,4,5,6,7,8,9,10,11,12,13,14,15):self.fail(at,'Unsupported SDK input kind')
            self.t.row('inputs',self.number,dst,kind,index,aux,0)
        elif op=='uninitialized'and ty=='string':
            poison=self.t.register(1);self.instruction(16,poison,self.constant(-1.))
            invalid=self.t.register(3);self.instruction(10,invalid,poison)
            empty=self.t.constant(4,0);self.instruction(74,dst,invalid,empty,empty)
        elif op in('uninitialized','source_nan'):
            if ty=='string':self.fail(at,'STRING source_nan is not an original source operation')
            poison=dst if ty=='double'else self.t.register(1)
            self.instruction(16,poison,self.constant(-1.))
            if ty!='double':self.instruction(10 if TYPES[ty]==3 else 6,dst,poison)
        elif op in('phi','cell_phi'):
            pass
        elif ty=='string'and op in('move','cast'):
            payload=args[0]if op=='move'else args[1]
            if self.graph['nodes'][payload]['type']!='string'or op=='cast'and args[0]not in('NoOp','Assignment','LValueToRValue','BitCast'):self.fail(at,'Original same-STRING read signature required')
            self.string_read(at,self.primal[payload])
        elif op in('move','aggregate_copy'):
            self.instruction(12,dst,self.primal[args[0]])
        elif op=='checked_load':self.checked_read(at,node)
        elif op in('checked_store','aggregate_store'):
            self.checked_read(at,node)
        elif op=='store_if':
            if args[1]!=1:self.fail(at,'Source selector expected-value mapping is unfinished')
            self.instruction(74,dst,self.primal[args[0]],self.primal[args[2]],self.primal[args[3]])
        elif op=='cast' and getattr(self,'record_sizes',None) is not None and self.record_sizes[at]:
            self.instruction(12,dst,self.primal[args[1]])
        elif op=='binary' and getattr(self,'record_sizes',None) is not None and (self.record_sizes[args[1]] or self.record_sizes[args[2]]):
            if (ty!='int' or args[0]!='!=' or self.record_sizes[args[1]]!=3 or self.record_sizes[args[2]]!=3
                or self.source_adapter.source_original['nodes'][at]!=node
                or self.source_adapter.source_stage['graph']['nodes'][at]!=node):
                self.fail(at,'Original K19 inequality of checked reads required')
            predicate=self.t.register(3)
            self.instruction(63,predicate,self.primal[args[1]],self.primal[args[2]])
            self.instruction(8,dst,predicate)
        elif integer:
            children=tuple(source_children(node));span=lower_integer(node,tuple(self.primal[child]for child in children),self.integer_types(node,children),dst,self)
            if span[:2]!=(begin,self.current_instruction_count):self.fail(at,'C integer helper owns one exact source span')
        elif op=='binary':
            if self.graph['nodes'][args[1]]['type']=='string':
                if ty not in('bool','_Bool')or args[0]not in('==','!=')or self.graph['nodes'][args[2]]['type']!='string'or self.mapping.activity[at]or self.mapping.needed[at]&2:self.fail(at,'Only defined source STRING equality/inequality comparison without AD/finite allocation is qualified')
                self.instruction(59 if args[0]=='=='else 63,dst,self.primal[args[1]],self.primal[args[2]])
                self.mapping.instructions(at,begin,self.t.counts['instructions']);self.emitted[at]=1;return
            opcode=REAL.get(args[0])if self.graph['nodes'][args[1]]['type']=='double'else None
            if opcode is None:self.fail(at,'Original C integer-domain proof is not yet lowered')
            self.instruction(opcode,dst,self.primal[args[1]],self.primal[args[2]])
        elif op=='unary'and ty=='double'and args[0]in('+','-'):
            self.instruction(12 if args[0]=='+'else 3,dst,self.primal[args[1]])
        elif op=='builtin'and args[0]in ELEMENTARY:
            values=args[1];self.instruction(ELEMENTARY[args[0]],dst,self.primal[values[0]],self.primal[values[1]]if len(values)>1 else NONE)
        elif op=='builtin'and args[0]=='fabs':
            if ty!='double'or len(args[1])!=1:self.fail(at,'Original REAL fabs signature required')
            value=self.primal[args[1][0]]
            fabs_zero=self.t.register(3);self.instruction(58,fabs_zero,value,self.zero)
            fabs_negative=self.t.register(3);self.instruction(53,fabs_negative,value,self.zero)
            negative=self.t.register(1);self.instruction(3,negative,value)
            signed=self.t.register(1);self.instruction(74,signed,fabs_negative,negative,value)
            self.instruction(74,dst,fabs_zero,self.zero,signed)
        elif op=='builtin'and args[0]in FINITE:
            if ty!='int'or len(args[1])!=1 or tuple(args[2])!=('double',):self.fail(at,'Original REAL finite predicate signature required')
            self.instruction(8,dst,self.mapping.validity[args[1][0]])
        elif op=='cast':
            source_ty=self.graph['nodes'][args[1]]['type']
            if source_ty=='unsigned int'and ty=='double':self.fail(at,'Unsigned-to-REAL requires the original proved signed-range subdomain')
            if args[0]=='Truth'and ty in('bool','_Bool'):
                opcode=12 if source_ty in('bool','_Bool')else 10 if source_ty=='double'else 9 if source_ty in('int','unsigned int')else None
            else:opcode=12 if source_ty==ty else{('int','double'):7,('unsigned int','double'):7,('_Bool','double'):11,('bool','double'):11,('_Bool','int'):8,('bool','int'):8,('double','int'):6,('double','_Bool'):10,('int','_Bool'):9}.get((source_ty,ty))
            if opcode is None:self.fail(at,'Source cast domain/signedness mapping is unfinished')
            self.instruction(opcode,dst,self.primal[args[1]])
        else:self.fail(at,'Original source operation mapping is unfinished')
        self.mapping.instructions(at,begin,self.t.counts['instructions'])
        self.forward_validity(at,node)
        self.emitted[at]=1
        claim=self.claim_node(at)if self.mapping.activity[at]else None
        for column in range(11):
            if(at,column)not in self.tangent:continue
            target=self.tangent[at,column]
            if op=='entry_cell':
                source=self.one if self.inputs[at][0]==10 and self.inputs[at][1]==column else self.zero
            elif op in('uninitialized','source_nan'):source=self.primal[at]
            elif op in('phi','cell_phi'):continue
            elif op in('move','aggregate_copy'):source=self.tangent.get((args[0],column),self.zero)
            elif op in('checked_load','checked_store','aggregate_store'):source=self.tangent.get((args[2],column),self.zero)
            elif op=='store_if':
                self.instruction(74,target,self.primal[args[0]],self.tangent.get((args[2],column),self.zero),self.tangent.get((args[3],column),self.zero));continue
            elif op=='builtin'and args[0]=='fabs':
                child=self.tangent.get((args[1][0],column),self.zero)
                negative=self.t.register(1);self.instruction(3,negative,child)
                signed=self.t.register(1);self.instruction(74,signed,fabs_negative,negative,child)
                if fabs_poison is None:
                    fabs_poison=self.t.register(1);self.instruction(16,fabs_poison,self.constant(-1.))
                source=self.t.register(1);self.instruction(74,source,fabs_zero,fabs_poison,signed)
            elif op=='builtin'and args[0]in FINITE:source=self.zero
            elif integer:source=self.zero
            elif op=='binary'and ty=='_Bool'and args[0]in('<','>','>=','<=','==','!=')and self.graph['nodes'][args[1]]['type']=='double':source=self.zero
            elif claim.local_rule is not None and not isinstance(claim.local_rule,tuple):
                children=args[1:]if op=='binary'else args[1]if op=='builtin'else(args[1],)
                source=self.emit_expression(claim.local_rule.expression,children,column,dst)
            else:self.fail(at,'Active discrete/fabs tangent placement is unfinished')
            self.instruction(12,target,source)

    def new_block(self):
        at=self.next_block;self.next_block+=1;return at

    def start(self,at):
        self.current=at;self.first=self.t.counts['instructions']
        if getattr(self,'occurrence_indices',None)is not None:self.occurrence_phi_begin=self.t.counts['phi_edges']

    def end(self,kind,condition=NONE,then=NONE,otherwise=NONE):
        index=self.current-self.first_block
        if not 0<=index<self.maximum_blocks:raise Refusal('export-capacity','Admitted split-block backing')
        self.pending_blocks[7*index:7*index+7]=array('I',(self.current,self.first,self.t.counts['instructions']-self.first,kind,condition,then,otherwise))

    def lower(self):
        try:return self._lower()
        except BaseException as primary:
            try:self.mapping.close()
            except BaseException as cleanup:raise primary from cleanup
            finally:self.graph=self.claim=self.public=self.inputs=None
            raise

    def _lower(self):
        self.prepare();first=self.t.counts['blocks'];self.first_block=first;count=len(self.graph['blocks'])
        self.block_map=range(first,first+count);self.next_block=first+count
        preheader=NONE
        for at,node in enumerate(self.graph['nodes']):
            self.budget.charge()
            if not self.mapping.needed[at]or node['op']not in('phi','cell_phi'):continue
            for pred,value in node['args']:
                if pred is not None:continue
                if node['site'][0]!=self.graph['entry']:self.fail(at,'Initial phi predecessor belongs to original entry only')
                initial=self.graph['nodes'][value]
                if initial['op']not in('entry_cell','constant','uninitialized','source_nan'):self.fail(at,'Original initial phi payload must be an initial leaf')
                if preheader==NONE:
                    preheader=self.new_block();self.start(preheader)
                self.emitted[value]=2
        for value in range(len(self.graph['nodes'])):
            self.budget.charge()
            if self.emitted[value]==2:
                self.emitted[value]=0;self.lower_node(value)
        if preheader!=NONE:self.end(1,then=self.block_map[self.graph['entry']])
        returns=[]
        for source,body in enumerate(self.graph['blocks']):
            self.start(self.block_map[source])
            for at in body['code']:self.lower_node(at)
            end=body['end'];self.last_block[source]=self.current
            if end[0]=='return':
                returns.append(source);self.end(1,then=NONE)
            elif end[0]=='jump':self.end(1,then=self.block_map[end[1]])
            elif end[0]=='branch':
                condition=self.primal[end[1]];ty=self.graph['nodes'][end[1]]['type']
                if ty not in('bool','_Bool'):
                    if ty not in('int','unsigned int','double'):self.fail(end[1],'Original native-word/opaque control requires its checked bridge')
                    converted=self.t.register(3);self.instruction(10 if ty=='double'else 9,converted,condition);condition=converted;self.branch_truth[source]=condition
                self.end(2,condition,self.block_map[end[2]],self.block_map[end[3]])
            else:raise Refusal('export-incomplete','Original unreachable/status terminator needs source proof')
        epilogue=self.new_block();epilogue_phi=[]
        offsets=array('I',[0])*(count+1)
        for at,node in enumerate(self.graph['nodes']):
            self.budget.charge()
            if self.mapping.needed[at]and node['op']in('phi','cell_phi'):offsets[node['site'][0]+1]+=1
        for index in range(count):offsets[index+1]+=offsets[index]
        cursor=array('I',offsets);source_phis=array('I',[0])*offsets[-1]
        for at,node in enumerate(self.graph['nodes']):
            self.budget.charge()
            if self.mapping.needed[at]and node['op']in('phi','cell_phi'):
                join=node['site'][0];source_phis[cursor[join]]=at;cursor[join]+=1
        cursor=None
        unique={}
        for row in self.public:
            key=row['kind'],row['index'],row['aux'];terminal=row['terminal'];source=row['value']
            if terminal not in returns:raise Refusal('export-root','Public observation must name an original return')
            group=unique.setdefault(key,{})
            if terminal in group:raise Refusal('export-root','Duplicate original terminal observation')
            group[terminal]=source
        output=[]
        for(kind,index,aux),terminals in sorted(unique.items()):
            if set(terminals)!=set(returns):raise Refusal('export-root','Every original return must supply each public root')
            if kind not in('F','Q','PARAMETER','COLLAPSE'):raise Refusal('export-root','Original analytic G/C cannot become true derivative roots')
            values=[(self.last_block[terminal],self.primal[value])for terminal,value in terminals.items()]
            register=self.t.register(3 if kind=='COLLAPSE'else TYPES[self.graph['nodes'][next(iter(terminals.values()))]['type']])
            epilogue_phi.extend((register,pred,value,0)for pred,value in values)
            output.append(({'F':1,'Q':2,'PARAMETER':5,'COLLAPSE':6}[kind],register,index,aux))
            if kind in('F','Q'):
                for col in range(11):
                    derivative=self.t.register(1)
                    epilogue_phi.extend((derivative,self.last_block[terminal],self.tangent.get((value,col),self.zero),0)for terminal,value in terminals.items())
                    output.append((3 if kind=='F'else 4,derivative,index,col))
        for index in range(epilogue-first):
            at,begin,length,end,condition,then,other=self.pending_blocks[7*index:7*index+7]
            if end==1 and then==NONE:then=epilogue
            offset=self.t.counts['phi_edges']
            if index<count:
                for position in range(offsets[index],offsets[index+1]):
                    source=source_phis[position];node=self.graph['nodes'][source]
                    for pred,value in node['args']:
                        predecessor=preheader if pred is None else self.last_block[pred]
                        self.t.row('phi_edges',self.primal[source],predecessor,self.primal[value],0)
                        if self.mapping.needed[source]&2:self.t.row('phi_edges',self.mapping.validity[source],predecessor,self.mapping.validity[value],0)
                        for col in range(11):
                            if(source,col)in self.tangent:self.t.row('phi_edges',self.tangent[source,col],predecessor,self.tangent.get((value,col),self.zero),0)
            if at!=self.t.counts['blocks']:raise Refusal('export-control','Contiguous split block namespace')
            self.t.row('blocks',self.number,begin,length,offset,self.t.counts['phi_edges']-offset,end,condition,then,other,0)
        offset=self.t.counts['phi_edges']
        for row in epilogue_phi:self.t.row('phi_edges',*row)
        self.t.row('blocks',self.number,self.t.counts['instructions'],0,offset,len(epilogue_phi),0,NONE,NONE,NONE,0)
        self.t.row('functions',self.number+1,self.block_map[self.graph['entry']]if preheader==NONE else preheader,first,self.next_block-first,0,0)
        for kind,value,index,aux in output:self.t.row('roots',self.number,kind,value,index,aux,0)
        return dict(stage=self.number,sourceBlocks=IndexMapping(self.block_map),finalSourceBlocks=IndexMapping(self.last_block),
                    epilogue=epilogue,preheader=preheader,nodes=self.mapping,needed=self.mapping.needed_view,requiredRoots=self.required_roots,branchTruth=IndexMapping(self.branch_truth),rootCount=len(output))
