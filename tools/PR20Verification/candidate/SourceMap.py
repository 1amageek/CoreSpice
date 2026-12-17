"""Packed provider source-to-target ownership; rows borrow original records."""
from Budget import Refusal
from SourceAD.SourceRecordCodec import source_digest
from .FileIndex import FileIndex

NONE=0xffffffff
NUMERIC={'double','int','unsigned int','unsigned long','bool','_Bool','string'}


class IndexMapping:
    """Dictionary-compatible source keys over a borrowed packed target vector."""
    def __init__(self,values):self.values_=values
    def __len__(self):return len(self.values_)
    def __iter__(self):return iter(range(len(self.values_)))
    def __getitem__(self,key):return self.values_[key]
    def keys(self):return range(len(self.values_))
    def items(self):return((key,self.values_[key])for key in self)
    def get(self,key,default=None):return self.values_[key]if type(key)is int and 0<=key<len(self)else default


class PrimalRegisters:
    def __init__(self,owner):self.owner=owner
    def __getitem__(self,at):
        value=self.owner.primal[at]
        if value==NONE:raise Refusal('export-numeric-read','Source value has no admitted numeric target register: '+str(at))
        return value
    def __setitem__(self,at,value):self.owner.primal[at]=value


class TangentRegisters:
    def __init__(self,owner):self.owner=owner
    def position(self,key):
        at,col=key;mask=self.owner.activity[at]
        if not self.owner.needed[at]or self.owner.graph['nodes'][at]['type']not in NUMERIC:return None
        if not mask&(1<<col):return None
        return self.owner.base[at]+(mask&((1<<col)-1)).bit_count()
    def __contains__(self,key):return self.position(key)is not None
    def __getitem__(self,key):
        position=self.position(key)
        if position is None:raise KeyError(key)
        return self.owner.tangents[position]
    def __setitem__(self,key,value):
        position=self.position(key)
        if position is None:raise KeyError(key)
        self.owner.tangents[position]=value
    def get(self,key,default=None):
        position=self.position(key)
        return default if position is None else self.owner.tangents[position]


class NeededNodes:
    """Borrow the source allocation mask without extending its backing lifetime."""
    def __init__(self,owner):self.owner=owner
    def __len__(self):return len(self.owner.needed)
    def __getitem__(self,at):return self.owner.needed[at]&1
    def __iter__(self):return(value&1 for value in self.owner.needed)


class _InstructionField:
    """Borrow one uint32 column of the node-local instruction record."""
    __slots__ = ('records', 'column')

    def __init__(self, records, column):
        self.records = records
        self.column = column

    def __len__(self):
        return len(self.records) // 4

    def _word(self, node):
        if type(node) is not int or not 0 <= node < len(self):
            raise Refusal('export-index-range', 'Instruction coordinate node range')
        return 4 * node + self.column

    def __getitem__(self, node):
        return self.records[self._word(node)]

    def __setitem__(self, node, value):
        self.records[self._word(node)] = value

    def __iter__(self):
        for node in range(len(self)):
            yield self[node]


class SourceMap:
    """Own one bounded file window and all-source provenance indices on disk."""
    def __init__(self,graph,claim,budget,managed_bytes,occupied_bytes,*,directory,seeds=None,children=None,validity_roots=None,validity_children=None,indexed_children=None,indexed_validity_children=None,storage=None):
        self.graph=self.claim=self.budget=self.indices=None;self.closed=True
        self.primal_view=self.tangent_view=self.needed_view=None
        self.primal=self.activity=self.base=self.begin=self.end=self.failure=self.tangents=self.needed=None
        self.validity=self.validity_end=None
        n=len(graph['nodes']);pairs=0
        for at in range(n):
            budget.charge();mask=self.claim_activity(claim,at)
            if type(mask)is not int or not 0<=mask<2048:raise Refusal('export-source','Exact raw11 activity mask')
            pairs+=mask.bit_count()
        self.bytes=8192+FileIndex.MANAGED_BYTES;self.storage_offer=31*n+4*pairs+128
        if pairs>=NONE or occupied_bytes+self.bytes>managed_bytes:raise Refusal('export-capacity','Source map file window and demand queue coexist with original owners')
        budget.charge(8192)
        try:
            self.indices=FileIndex(directory,budget,self.storage_offer,storage=storage);self.closed=False
            self._populate(graph,claim,budget,seeds,children,validity_roots,validity_children,indexed_children,indexed_validity_children)
        except BaseException as primary:
            try:self.close()
            except BaseException as cleanup:raise primary from cleanup
            raise

    @staticmethod
    def claim_activity(claim,at):
        projected=getattr(claim,'projected',None)
        if projected is not None and not projected(at):return 0
        query=getattr(claim,'activity',None)
        return query(at)if query is not None else claim.nodes[at].activity

    def _populate(self,graph,claim,budget,seeds,children,validity_roots,validity_children,indexed_children,indexed_validity_children):
        n=len(graph['nodes']);words=self.indices.words
        # Keep each reset on one page, including the final record on a page.
        # The original separate views also admit counts above UINT32_MAX / 4.
        if n < 1 << 30:
            records = words('I', 4 * n, NONE)
            fields = (_InstructionField(records, column) for column in range(4))
        else:
            fields = (words('I', n, NONE) for _ in range(4))
        self.begin, self.end, self.failure, self.validity_end = fields
        self.primal=words('I',n,NONE);self.activity=words('H',n)
        self.needed=words('B',n);self.base=words('I',n)
        self.validity=words('I',n,NONE)
        self.graph=graph;self.claim=claim;self.budget=budget
        if seeds is not None:
            if children is None and indexed_children is None:raise Refusal('export-source','Original source operand semantics required')
            head=tail=0
            def push(at):
                nonlocal tail
                budget.charge()
                if type(at)is not int or not 0<=at<n:raise Refusal('export-source','Required source demand namespace')
                if not self.needed[at]:self.needed[at]=1;self.primal[tail]=at;tail+=1
            for at in seeds:push(at)
            while head<tail:
                at=self.primal[head];head+=1;budget.charge()
                iterator=indexed_children(at,graph['nodes'][at])if indexed_children is not None else children(graph['nodes'][at])
                try:
                    for child in iterator:push(child)
                finally:
                    if hasattr(iterator,'close'):iterator.close()
        else:
            for at in range(n):budget.charge();self.needed[at]=1
        if validity_roots is not None:
            if validity_children is None and indexed_validity_children is None:raise Refusal('export-source','Original forward-validity operand semantics required')
            head=tail=0
            def push_validity(at):
                nonlocal tail
                budget.charge()
                if type(at)is not int or not 0<=at<n or not(self.needed[at]&1):raise Refusal('export-source','Validity is a subset of original required source demand')
                if not(self.needed[at]&2):self.needed[at]|=2;self.primal[tail]=at;tail+=1
            for at in validity_roots(self.needed):push_validity(at)
            while head<tail:
                at=self.primal[head];head+=1;budget.charge()
                iterator=indexed_validity_children(at,graph['nodes'][at])if indexed_validity_children is not None else validity_children(graph['nodes'][at])
                try:
                    for child in iterator:push_validity(child)
                finally:
                    if hasattr(iterator,'close'):iterator.close()
        cursor=0
        for at in range(n):
            budget.charge();mask=self.claim_activity(claim,at);self.primal[at]=NONE;self.activity[at]=mask;self.base[at]=cursor
            if self.needed[at]&1 and graph['nodes'][at]['type']in NUMERIC:cursor+=mask.bit_count()
        self.tangents=words('I',cursor,NONE)
        self.primal_view=PrimalRegisters(self);self.tangent_view=TangentRegisters(self)
        self.needed_view=NeededNodes(self)

    def __len__(self):return len(self.primal)
    def __iter__(self):
        for at in range(len(self)):yield self[at]
    def __getitem__(self,at):
        if self.closed:raise Refusal('export-closed','Source mapping owner closed')
        self.budget.charge();mask=self.activity[at]
        row=dict(source=at,sourceSHA256=source_digest(self.graph['nodes'][at],self.budget),
                 primal=self.primal[at],activity=mask,needed=bool(self.needed[at]&1),
                 derivatives={str(col):self.tangent_view[at,col]for col in range(11)if(at,col)in self.tangent_view})
        if self.begin[at]!=NONE:row['instructions']=(self.begin[at],self.end[at])
        if self.failure[at]!=NONE:row['readFailureInstruction']=self.failure[at]
        if self.validity[at]!=NONE:row['validity']=self.validity[at]
        if self.validity_end[at]!=NONE:row['validityInstructions']=(self.end[at],self.validity_end[at])
        return row
    def instructions(self,at,begin,end):self.begin[at]=begin;self.end[at]=end
    def read_failure(self,at,ordinal):self.failure[at]=ordinal
    def close(self):
        if self.closed:return
        try:
            if self.indices is not None:self.indices.close()
        finally:
            self.index_io=None if self.indices is None else self.indices.metrics
            self.indices=None;self.graph=self.claim=self.budget=None
            for view in(self.primal_view,self.tangent_view,self.needed_view):
                if view is not None:view.owner=None
            self.primal=self.activity=self.base=self.begin=self.end=self.failure=self.tangents=self.needed=None;self.closed=True
            self.validity=self.validity_end=None
