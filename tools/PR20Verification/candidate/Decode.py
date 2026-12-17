"""Independent bounded OSDIPR1 decoder and typed table/control validation."""
import codecs
import math
import os
import struct
import sys
from Budget import Refusal
from .FileIndex import FileIndex

NONE=0xffffffff
NAMES=('registers','constants','inputs','functions','blocks','instructions','phi_edges','roots','parameters','nodes','strings')
FORMATS=('II','IIQ','IIIIII','IIIIII','IIIIIIIIII','IIIIII','IIII','IIIIII','IIIIIIQ','IIII','B')


def _close_owned(primary,*owners):
    """Keep every cleanup owner reachable without replacing the primary error."""
    cleanup=None
    for owner in owners:
        if owner is None:continue
        try:owner.close()
        except BaseException as error:
            if not hasattr(error,'cleanup_owner'):error.cleanup_owner=owner
            if cleanup is None:cleanup=error
            elif cleanup is not error:
                tail=cleanup
                while tail.__cause__ is not None:tail=tail.__cause__
                tail.__cause__=error
    if cleanup is not None:
        if primary is None:raise cleanup
        if primary is cleanup:raise primary
        tail=cleanup
        while tail.__cause__ is not None:tail=tail.__cause__
        tail.__cause__=primary.__cause__
        raise primary from cleanup


class Program:
    def __init__(self,path,budget,maximum_bytes,*,managed_bytes=2147483648,occupied_bytes=0,storage=None):
        self.file=None;self.indices=None;self.closed=True;self.path=path;self.budget=budget;self.storage=storage;self.sections={}
        self.definitions=self.owners=self.phi_blocks=self.instruction_blocks=self.phi_edge_blocks=self.phi_next=None
        if any(type(x)is not int for x in(maximum_bytes,managed_bytes,occupied_bytes))or maximum_bytes<248 or not 0<=occupied_bytes<managed_bytes<=2**63-1:
            raise Refusal('export-decode-capacity','Explicit byte/absolute managed coexistence bounds')
        if storage is not None and getattr(storage,'budget',None)is not budget:raise Refusal('export-storage-owner','Decoder and aggregate storage use the same cumulative work owner')
        try:
            self.file=path.open('rb',buffering=0);self.closed=False;self.initial=os.fstat(self.file.fileno());budget.charge(248)
            raw=self.file.read(248)
            if len(raw)!=248:raise Refusal('export-decode','Complete header')
            magic,version,size,length,flags,descriptor,nodes,states,profile=struct.unpack_from('<8sIIQIIII32s',raw)
            if magic!=b'OSDIPR1\0'or(version,size,flags,states)!=(1,248,1,0)or length!=self.initial.st_size or length>maximum_bytes or not nodes:
                raise Refusal('export-decode','Exact existing header/length')
            previous=248
            for i,(name,fmt)in enumerate(zip(NAMES,FORMATS)):
                offset,count,stride=struct.unpack_from('<QII',raw,72+16*i)
                if stride!=struct.calcsize('<'+fmt)or offset%8 or offset<previous or offset+count*stride>length:
                    raise Refusal('export-decode','Disjoint bounded section geometry')
                self.sections[name]=(offset,count,stride,fmt);previous=offset+count*stride
            if previous!=length:raise Refusal('export-decode','No unowned trailing bytes')
            self.raw_nodes=nodes;self.profile=profile;self.descriptor=descriptor
            if self.count('functions')!=3 or self.count('nodes')!=nodes or not self.count('registers'):raise Refusal('export-decode','Three stages and complete node metadata')
            n=self.count('registers');ni=self.count('instructions');np=self.count('phi_edges')
            self.scratch_storage_offer=12*n+4*ni+8*np+128
            self.managed_offer=131072+FileIndex.MANAGED_BYTES+256*(self.count('roots')+self.count('parameters'))
            if occupied_bytes+self.managed_offer>managed_bytes:raise Refusal('export-decode-capacity','Independent packed indices coexist with caller owners')
            budget.charge(self.managed_offer-FileIndex.MANAGED_BYTES)
            if max(n,ni,np,self.count('blocks'))>=2**31:raise Refusal('export-decode-capacity','Signed packed index extent')
            self.indices=FileIndex(path.parent,budget,self.scratch_storage_offer,storage=storage)
            self.definitions=self.indices.words('i',n,-1);self.owners=self.indices.words('i',n,-1);self.phi_blocks=self.indices.words('i',n,-1)
            self.instruction_blocks=self.indices.words('i',ni,-1);self.phi_edge_blocks=self.indices.words('i',np,-1);self.phi_next=self.indices.words('i',np,-1)
            self._validate()
        except BaseException as error:
            try:_close_owned(error,self.indices,self.file)
            finally:
                self.closed=self.file is None or self.file.closed
                self.definitions=self.owners=self.phi_blocks=self.instruction_blocks=self.phi_edge_blocks=self.phi_next=None
            raise

    def count(self,name):return self.sections[name][1]

    def row(self,name,index):
        if self.closed:raise Refusal('export-decode-closed','Decoder owner closed')
        if name not in self.sections:raise Refusal('export-decode','Existing section name')
        at,count,stride,fmt=self.sections[name]
        if type(index)is not int or not 0<=index<count:raise Refusal('export-decode','Record range')
        self.budget.charge(stride+1);self.file.seek(at+index*stride);raw=self.file.read(stride)
        if len(raw)!=stride:raise Refusal('export-decode','Stable complete record')
        return struct.unpack('<'+fmt,raw)

    def _need(self,condition,detail):
        self.budget.charge()
        if not condition:raise Refusal('export-decode',detail)

    def type(self,register):
        return self.row('registers',register)[0]if type(register)is int and 0<=register<self.count('registers')else 0

    def _claim(self,register,owner,definition=-1):
        self._need(self.type(register)!=0 and self.owners[register]==-1,'Unique typed target definition')
        self.owners[register]=owner;self.definitions[register]=definition

    def _owned(self,register,owner):return self.type(register)!=0 and self.owners[register]in(-2,owner)

    def _text(self,offset,count):
        self._need(offset<=self.count('strings')and count<=self.count('strings')-offset,'Bounded source UTF8 reference')

    def _bits(self,kind,bits,constant=True):
        if kind==1:self._need(not math.isnan(struct.unpack('<d',struct.pack('<Q',bits))[0])if constant else math.isfinite(struct.unpack('<d',struct.pack('<Q',bits))[0]),'Defined primitive REAL bits')
        elif kind==2:self._need(bits==struct.unpack('<Q',struct.pack('<q',struct.unpack('<i',struct.pack('<I',bits&NONE))[0]))[0],'Sign-extended I32 primitive bits')
        elif kind==3:self._need(bits<=1,'BOOL primitive bits')
        elif kind==4:self._text(bits&NONE,bits>>32)
        else:self._need(False,'Existing primitive type')

    def _instruction(self,row):
        op,dst,a,b,aux,reserved=row;dt,at,bt=self.type(dst),self.type(a),self.type(b)
        self._need(not reserved and(op==74 or aux==NONE),'Instruction reserved/unused operands')
        if op==73:self._need(dst==b==aux==NONE,'Terminal model-status encoding');return
        if op==74:self._need(at==3 and dt!=0 and bt==self.type(aux)==dt,'Typed select operands');return
        unary={1:(2,2),2:(3,3),3:(1,1),4:(2,2),5:(1,2),6:(1,2),7:(2,1),8:(3,2),9:(2,3),10:(1,3),11:(3,1),19:(2,2)}
        if op==12:self._need(at==dt!=0 and b==NONE,'Typed payload transfer')
        elif op in unary:self._need((at,dt)==unary[op]and b==NONE,'Typed unary/conversion operands')
        elif 13<=op<=33:self._need(at==dt==1 and b==NONE,'Typed elementary operands')
        elif 34<=op<=43:self._need(at==bt==dt==2,'Typed integer arithmetic')
        elif 44<=op<=48 or 65<=op<=67:self._need(at==bt==dt==1,'Typed real arithmetic')
        elif 49<=op<=64:
            ty=2 if op<=52 or op in(57,61)else 1 if op<=56 or op in(58,62)else 4 if op in(59,63)else 3
            self._need(at==bt==ty and dt==3,'Typed comparison operands')
        else:self._need(False,'Unsupported closed SDK opcode')

    def _check_phi_predecessors(self):
        """Check each chain once per window using the paid edge-owner words."""
        width = self.count('phi_edges')
        if width == 0:
            return
        marks = self.phi_edge_blocks
        # Every owner is nonnegative at this barrier. The existing block pass
        # restores each owner before the decoder becomes available to callers.
        for start in range(0, self.count('blocks'), width):
            if start:
                for slot in range(width):
                    marks[slot] = 0
            for ordinal in range(width):
                # Only the oldest row of a destination has no previous row.
                if self.phi_next[ordinal] >= 0:
                    continue
                destination = self.row('phi_edges', ordinal)[0]
                marker = ~destination
                for _, predecessor, _, _ in self.phi(destination):
                    slot = predecessor - start
                    if 0 <= slot < width:
                        self._need(marks[slot] != marker, 'Unique simultaneous phi predecessor')
                        marks[slot] = marker

    def _validate(self):
        need=self._need;n=self.count('registers');ni=self.count('instructions');np=self.count('phi_edges')
        for at in range(n):
            kind,reserved=self.row('registers',at);need(1<=kind<=4 and not reserved,'Existing register type/reserved')
        decoder=codecs.getincrementaldecoder('utf8')();offset,total,_,_=self.sections['strings'];self.file.seek(offset);remaining=total
        while remaining:
            chunk=self.file.read(min(65536,remaining));self.budget.charge(2*len(chunk)+1)
            need(bool(chunk),'Complete string pool')
            try:decoder.decode(chunk,final=len(chunk)==remaining)
            except UnicodeDecodeError:raise Refusal('export-decode','Valid UTF8 pool')
            remaining-=len(chunk)
        for at in range(self.raw_nodes):
            index,offset,count,flow=self.row('nodes',at);need(index==at and flow<=1,'Exact raw node metadata');self._text(offset,count)
        parameters={}
        for at in range(self.count('parameters')):
            index,scope,kind,offset,count,flags,bits=self.row('parameters',at)
            need(scope in(1,2)and 1<=kind<=4 and flags in(0,1)and(index,scope)not in parameters,'Unique typed scoped parameter metadata')
            if(index,3-scope)in parameters:need(parameters[index,3-scope]==kind,'Model/instance parameter type agreement')
            parameters[index,scope]=kind;self._text(offset,count)
            if flags:self._bits(kind,bits,False)
            else:need(bits==0,'No invented primitive default')
        for at in range(self.count('constants')):
            dst,kind,bits=self.row('constants',at);need(self.type(dst)==kind,'Typed constant destination');self._bits(kind,bits);self._claim(dst,-2,-2-at)
        functions=[self.row('functions',at)for at in range(3)];next_block=0
        for fn,(stage,entry,first,count,r0,r1)in enumerate(functions):
            need(stage==fn+1 and not r0 and not r1 and count>0 and first==next_block and first<=entry<first+count<=self.count('blocks'),'Exact three contiguous stage block regions');next_block=first+count
            for block in range(first,first+count):
                owner,start,length,phi,edges,end,condition,then,other,reserved=self.row('blocks',block)
                need(owner==fn and not reserved and start<=ni and length<=ni-start and phi<=np and edges<=np-phi and end<=2,'Typed bounded block geometry')
                if end:need(first<=then<first+count,'Stage-local successor')
                if end==2:need(self.type(condition)==3 and first<=other<first+count,'BOOL branch and stage-local successor')
                for ordinal in range(start,start+length):
                    need(self.instruction_blocks[ordinal]==-1,'No overlapping instruction ownership');self.instruction_blocks[ordinal]=block
                    instruction=self.row('instructions',ordinal);self._instruction(instruction)
                    if instruction[0]!=73:self._claim(instruction[1],fn,ordinal)
                    else:need(ordinal==start+length-1 and end==0,'Status is terminal before return')
                for ordinal in range(phi,phi+edges):
                    need(self.phi_edge_blocks[ordinal]==-1,'No overlapping phi-edge ownership');self.phi_edge_blocks[ordinal]=block
                    dst,pred,source,reserved=self.row('phi_edges',ordinal)
                    need(not reserved and first<=pred<first+count and self.type(dst)==self.type(source)!=0,'Typed same-stage phi edge')
                    if self.owners[dst]==-1:self._claim(dst,fn);self.phi_blocks[dst]=block
                    else:need(self.owners[dst]==fn and self.phi_blocks[dst]==block,'Single simultaneous phi owner')
                    prior=self.definitions[dst]
                    self.phi_next[ordinal]=-2-self.count('constants')-self.count('inputs')-prior if prior<=-2 else -1
                    self.definitions[dst]=-2-self.count('constants')-self.count('inputs')-ordinal
        need(next_block==self.count('blocks')and all(value>=0 for value in self.instruction_blocks)and all(value>=0 for value in self.phi_edge_blocks),'Every control/operation row owned')
        self._check_phi_predecessors()
        for at in range(self.count('inputs')):
            fn,dst,kind,index,aux,reserved=self.row('inputs',at);ty=self.type(dst)
            need(fn<3 and not reserved and 1<=kind<=15,'Existing source input kind/stage');self._claim(dst,fn,-2-self.count('constants')-at)
            if kind in(1,2,15):
                need(index<self.count('parameters'),'Scoped parameter input index');parameter=self.row('parameters',index)
                need(ty==(parameter[2]if kind==1 else 3)and(fn!=0 or parameter[1]==1),'Scoped input type and model stage')
                if kind==15:need(aux==0,'Own Given aux')
                elif kind==1 and aux!=NONE:self._prior(fn,aux,ty)
            elif kind in(3,4):need(ty==1 and index==aux==0,'REAL context input')
            elif kind in(5,6):need(ty==3 and index==aux==0,'BOOL context input')
            elif kind==7:need(ty==3 and aux==0,'Port-connected BOOL input')
            elif kind in(8,9,12,13,14):
                self._text(index,aux);need(kind==8 or ty==(1 if kind==13 else 3),'Named simulation input type')
            elif kind==10:need(ty==1 and(index==NONE or index<self.raw_nodes)and(aux==NONE or aux<self.raw_nodes),'Independent raw endpoints')
            elif kind==11:self._prior(fn,index,ty)
        for block in range(self.count('blocks')):
            fn,start,length,phi,edges,end,condition,then,other,reserved=self.row('blocks',block)
            if end==2:need(self._owned(condition,fn),'Branch condition stage ownership')
            for ordinal in range(start,start+length):
                op,dst,a,b,aux,_=self.row('instructions',ordinal)
                if op!=73:need(self._owned(a,fn),'Instruction operand stage ownership')
                if b!=NONE:need(self._owned(b,fn),'Second operand stage ownership')
                if op==74:need(self._owned(aux,fn),'False select arm stage ownership')
            for ordinal in range(phi,phi+edges):
                dst,pred,source,_=self.row('phi_edges',ordinal);need(self._owned(source,fn),'Owned simultaneous phi source')
                self.phi_edge_blocks[ordinal]=block
                edge=self.row('blocks',pred);need(edge[5]in(1,2)and(block==edge[7]or edge[5]==2 and block==edge[8]),'Phi predecessor is an actual CFG edge')
        keys=set()
        for at in range(self.count('roots')):
            fn,kind,value,index,aux,reserved=self.row('roots',at);key=(fn,kind,index,aux)
            need(fn<3 and 1<=kind<=7 and not reserved and self._owned(value,fn)and key not in keys,'Unique owned public root');keys.add(key);ty=self.type(value)
            if kind<=4:need(fn==2 and ty==1 and index<self.raw_nodes and(aux==NONE if kind<=2 else aux<self.raw_nodes),'Typed raw F/Q/G/C root')
            elif kind==5:
                need(index<self.count('parameters'),'Parameter root metadata');parameter=self.row('parameters',index);need(aux==parameter[1]and ty==parameter[2],'Scoped parameter root type')
            elif kind==6:need(ty==3 and index<self.raw_nodes and(aux==NONE or aux<self.raw_nodes),'Typed topology root pair')
            else:need(ty==1 and index==aux==NONE,'Maximum-step root')

    def definition(self,register):
        if not 0<=register<len(self.definitions):return None
        index=self.definitions[register]
        return self.row('instructions',index)if index>=0 else None

    def constant(self,register):
        if not 0<=register<len(self.definitions):return None
        index=-2-self.definitions[register]
        return self.row('constants',index)[1:]if self.owners[register]==-2 and 0<=index<self.count('constants')else None

    def input(self,register):
        if not 0<=register<len(self.definitions)or self.phi_blocks[register]>=0:return None
        index=-2-self.count('constants')-self.definitions[register]
        return self.row('inputs',index)if self.owners[register]>=0 and 0<=index<self.count('inputs')else None

    def phi(self,register):
        if not 0<=register<len(self.definitions)or self.phi_blocks[register]<0:return
        index=-2-self.count('constants')-self.count('inputs')-self.definitions[register]
        while index>=0:
            yield self.row('phi_edges',index)
            index=self.phi_next[index]

    def _prior(self,fn,index,ty):
        self._need(index<self.count('roots'),'Prior completed root index');root=self.row('roots',index)
        self._need(root[0]<fn and self.type(root[2])==ty,'Earlier completed typed stage root')

    def close(self):
        if self.closed:return
        try:
            current=os.fstat(self.file.fileno())
            key=lambda s:(s.st_dev,s.st_ino,s.st_size,s.st_mtime_ns,s.st_ctime_ns)
            if key(current)!=key(self.initial)or key(self.path.stat())!=key(self.initial):raise Refusal('export-decode','Program changed during checking')
        finally:
            try:_close_owned(sys.exception(),self.file,self.indices)
            finally:
                self.closed=self.file.closed
                self.definitions=self.owners=self.phi_blocks=self.instruction_blocks=self.phi_edge_blocks=self.phi_next=None
