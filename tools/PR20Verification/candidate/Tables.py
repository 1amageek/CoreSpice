"""Bounded packing of the eleven existing SDK tables; no source decisions."""
from dataclasses import dataclass
import hashlib
import os
import struct
from Budget import Refusal

NONE=0xffffffff
SECTIONS=(('registers','II'),('constants','IIQ'),('inputs','IIIIII'),
          ('functions','IIIIII'),('blocks','IIIIIIIIII'),('instructions','IIIIII'),
          ('phi_edges','IIII'),('roots','IIIIII'),('parameters','IIIIIIQ'),
          ('nodes','IIII'),('strings','B'))
FORMATS=dict(SECTIONS)


@dataclass(frozen=True)
class ExportLimits:
    bytes: int
    rows: int
    managed_bytes: int
    occupied_bytes: int


class Tables:
    """Own section files and fixed buffers until explicit close, including failure."""
    BUFFER_BYTES=11*65536+131072

    def __init__(self,directory,budget,limits,*,count_only=False,storage=None):
        self.files={};self.counts={};self.closed=True;self.sealed=False;self.failed=False
        self.storage=storage;self.storage_lease=None;self.directory_created=False
        if type(count_only)is not bool:raise Refusal('export-count-mode','Explicit packing count mode')
        self.count_only=count_only
        self.block_marks=None
        self.block_base=0
        self.block_closed=0
        if not isinstance(limits,ExportLimits)or any(type(x)is not int for x in limits.__dict__.values())or min(limits.bytes,limits.rows,limits.managed_bytes)<=0 or limits.occupied_bytes<0 or limits.managed_bytes>2**63-1 or limits.occupied_bytes+self.BUFFER_BYTES>limits.managed_bytes:
            raise Refusal('export-capacity','Explicit section/file buffer coexistence within host managed bound')
        budget.charge(self.BUFFER_BYTES);self.budget=budget;self.limits=limits
        self.directory=directory;self.total=248;self.rows=0;self.maximum_phi_edges=0;self.phi_edge_sum=0;self.phi_edge_squares=0
        if storage is not None:
            if storage.budget is not budget:raise Refusal('export-storage-owner','Packing uses its attempt work/storage owner')
            if not count_only:self.storage_lease=storage.reserve(2*limits.bytes,kind='output')
        try:
            directory.mkdir(exist_ok=False);self.directory_created=True
            for name,fmt in SECTIONS:
                self.counts[name]=0
                if not count_only:self.files[name]=(directory/(name+'.section')).open('xb',buffering=65536)
            self.closed=False
        except BaseException as primary:
            cleanup=None
            try:self.close()
            except BaseException as error:cleanup=error
            if not self.directory_created and self.storage_lease is not None:self.storage_lease.close()
            if cleanup is not None:raise primary from cleanup
            raise

    def _open(self):
        if self.closed or self.sealed or self.failed:raise Refusal('export-closed','Section owner closed, failed or already finalized')
        self.budget.charge(0)

    def _complete_range(self):
        if self.block_marks is not None:
            raise Refusal('export-occurrence-control','Indexed block range is still open')

    def _phi_extent(self,count):
        if count*count>2**64-1-self.phi_edge_squares:
            raise Refusal('export-capacity','Fixed SDK startup phi-square count exceeds U64')
        self.maximum_phi_edges=max(self.maximum_phi_edges,count)
        self.phi_edge_sum+=count
        self.phi_edge_squares+=count*count

    def _positioned(self,index,offset,data):
        if self.count_only:return
        self.budget.charge(len(data)+1)
        stream=self.files['blocks']
        if os.pwrite(stream.fileno(),data,40*index+offset)!=len(data):
            raise Refusal('export-block-io','Short positional block section write')

    def put_block(self,marks,base,stop,index,*values):
        """Close one issued slot, accounting for the entire live prefix first."""
        self._open()
        try:
            if (any(type(x)is not int for x in (base,stop,index))
                or not 0<=base<=index<stop<=NONE or stop-base>len(marks)):
                raise Refusal('export-occurrence-control','Block is inside its issued function range')
            if self.block_marks is None:
                if base!=self.counts['blocks']:
                    raise Refusal('export-occurrence-control','New block range must append')
                self.block_marks=marks
                self.block_base=base
                self.block_closed=0
                if not self.count_only:
                    self.budget.charge()
                    self.files['blocks'].flush()
            added=stop-self.counts['blocks']
            if self.block_marks is not marks or self.block_base!=base or added<0 or marks[index-base]!=0:
                raise Refusal('export-occurrence-control','Target block closes exactly once in its owner')
            if self.total+40*added>self.limits.bytes or self.rows+added>self.limits.rows:
                raise Refusal('export-capacity','Indexed block extent before positional write')
            if len(values)!=10 or any(type(x)is not int or not 0<=x<=NONE for x in values):
                raise Refusal('export-word','Exact SDK block words')
            self.budget.charge(41)
            raw=struct.pack('<'+FORMATS['blocks'],*values)
            self._phi_extent(values[4])
            self.counts['blocks']=stop
            self.rows+=added
            self.total+=40*added
            self._positioned(index,0,raw)
            marks[index-base]=2 if values[4] else 1
            self.block_closed+=1
        except BaseException:
            self.failed=True
            raise

    def set_block_phi(self,marks,base,index,first,count):
        """Install a source head's edge range after predecessor emission."""
        self._open()
        try:
            if (self.block_marks is None or marks is not self.block_marks
                or any(type(v)is not int for v in (base,index,first,count))
                or base!=self.block_base or not base<=index<self.counts['blocks']
                or marks[index-base]!=1 or first<0 or count<0
                or first+count!=self.counts['phi_edges']):
                raise Refusal('export-occurrence-control','One final source phi range on an empty closed head')
            self.budget.charge(9)
            self._phi_extent(count)
            self._positioned(index,12,struct.pack('<II',first,count))
            marks[index-base]=2
        except BaseException:
            self.failed=True
            raise

    def end_blocks(self,marks,base,stop):
        self._open()
        try:
            self.budget.charge()
            if (self.block_marks is None or marks is not self.block_marks
                or type(base)is not int or type(stop)is not int
                or base!=self.block_base or stop!=self.counts['blocks']
                or self.block_closed!=stop-base):
                raise Refusal('export-occurrence-control','Complete contiguous original occurrence blocks')
            if not self.count_only:
                stream=self.files['blocks']
                if stream.seek(0,os.SEEK_END)!=40*stop:
                    raise Refusal('export-block-io','Exact indexed block section extent')
            self.block_marks=None
        except BaseException:
            self.failed=True
            raise

    def row(self,section,*values):
        self._open()
        if section not in FORMATS:raise Refusal('export-section','Existing SDK section required')
        fmt=FORMATS[section];size=struct.calcsize('<'+fmt)
        if self.total+size>self.limits.bytes or self.rows>=self.limits.rows or self.counts[section]>=NONE:
            raise Refusal('export-capacity','Cumulative section rows/bytes before publication')
        if any(type(x)is not int for x in values):raise Refusal('export-word','Exact integer words required')
        self.budget.charge(size+1)
        try:raw=struct.pack('<'+fmt,*values)
        except(struct.error,OverflowError):raise Refusal('export-word','Existing SDK fixed-width record')
        if section=='blocks':
            self._complete_range()
            self._phi_extent(values[4])
        index=self.counts[section]
        if not self.count_only:self.files[section].write(raw)
        self.counts[section]+=1;self.total+=size;self.rows+=1
        return index

    def text(self,value):
        self._open()
        if type(value)is not str:raise Refusal('export-string','Original text required')
        # Two bounded passes avoid an unadmitted whole-string UTF8 allocation.
        available=min(self.limits.bytes-self.total,NONE-self.counts['strings']);size=0
        if len(value)>available:raise Refusal('export-capacity','Original UTF8 byte offer')
        for offset in range(0,len(value),4096):
            self.budget.charge(min(4096,len(value)-offset)*4+1)
            try:chunk=value[offset:offset+4096].encode('utf8')
            except UnicodeEncodeError:raise Refusal('export-string','Valid original UTF8 text')
            if b'\0'in chunk:raise Refusal('export-string','Embedded NUL in source text')
            size+=len(chunk)
            if size>available:raise Refusal('export-capacity','Bounded original UTF8')
        start=self.counts['strings']
        if not self.count_only:
            for offset in range(0,len(value),4096):
                chunk=value[offset:offset+4096].encode('utf8');self.budget.charge(len(chunk)*2+1);self.files['strings'].write(chunk)
        self.counts['strings']+=size;self.total+=size
        return start,size

    def register(self,kind):
        if type(kind)is not int or kind not in(1,2,3,4):raise Refusal('export-type','No native-word or opaque numeric register')
        return self.row('registers',kind,0)

    def constant(self,kind,bits):
        at=self.register(kind);self.row('constants',at,kind,bits);return at

    def _geometry(self):
        offsets=[];cursor=248
        for name,fmt in SECTIONS:
            self.budget.charge();cursor=(cursor+7)&~7;stride=struct.calcsize('<'+fmt)
            offsets.append((cursor,self.counts[name],stride));cursor+=self.counts[name]*stride
        if cursor>self.limits.bytes:raise Refusal('export-capacity','Aligned blob byte ceiling')
        return offsets,cursor

    def count_fact(self):
        self._open();self._complete_range();offsets,cursor=self._geometry()
        return dict(bytes=cursor,sections=dict(self.counts),cumulativeRows=self.rows,maximumPhiEdgesPerBlock=self.maximum_phi_edges,phiEdges=self.phi_edge_sum,sumSquaredPhiEdges=self.phi_edge_squares)

    def finish(self,path,profile,raw_nodes=11,descriptor=0):
        self._open()
        self._complete_range()
        if self.count_only:raise Refusal('export-count-mode','Count pass cannot publish a program')
        if type(profile)is not bytes or len(profile)!=32 or type(raw_nodes)is not int or not 0<raw_nodes<NONE or type(descriptor)is not int or not 0<=descriptor<NONE or self.counts['functions']!=3 or self.counts['nodes']!=raw_nodes:
            raise Refusal('export-shape','Complete existing three-stage geometry required')
        self.sealed=True
        for stream in self.files.values():stream.flush()
        offsets,cursor=self._geometry()
        header=struct.pack('<8sIIQIIII32s',b'OSDIPR1\0',1,248,cursor,1,descriptor,raw_nodes,0,profile)
        header+=b''.join(struct.pack('<QII',*row)for row in offsets)
        digest=hashlib.sha256();written=0
        with path.open('xb',buffering=65536)as output:
            def write(data):
                nonlocal written
                self.budget.charge(len(data)*2+1);output.write(data);digest.update(data);written+=len(data)
            write(header)
            for (name,fmt),(offset,count,stride)in zip(SECTIONS,offsets):
                write(bytes(offset-written));remaining=count*stride
                with (self.directory/(name+'.section')).open('rb',buffering=0)as source:
                    initial=os.fstat(source.fileno())
                    if initial.st_size!=remaining:raise Refusal('export-identity','Section length changed before packing')
                    while remaining:
                        self.budget.charge(0);chunk=source.read(min(65536,remaining))
                        if not chunk:raise Refusal('export-identity','Section truncated during packing')
                        write(chunk);remaining-=len(chunk)
                    final=os.fstat(source.fileno())
                    if(initial.st_dev,initial.st_ino,initial.st_size,initial.st_mtime_ns,initial.st_ctime_ns)!=(final.st_dev,final.st_ino,final.st_size,final.st_mtime_ns,final.st_ctime_ns):raise Refusal('export-identity','Section changed during packing')
            if written!=cursor:raise Refusal('export-shape','Exact packed byte count')
        return dict(path=str(path),bytes=written,sha256=digest.hexdigest(),sections=dict(self.counts),managedOfferBytes=self.BUFFER_BYTES,storageOfferBytes=2*self.limits.bytes,cumulativeRows=self.rows)

    def close(self):
        self.block_marks=None
        errors=[];remaining={}
        for name,stream in self.files.items():
            try:stream.close()
            except BaseException as error:
                errors.append(error)
                if not stream.closed:remaining[name]=stream
        self.files=remaining;self.closed=not remaining
        if errors:
            self.failed=True;error=errors[0]if len(errors)==1 else BaseExceptionGroup('Packing cleanup failures',errors)
            error.cleanup_owner=self;raise error


# One complete 32 by 32 word tile occupies one 4 KiB page. The low bit
# belongs to the caller's ordering flag. Descriptor storage starts at zero.
def plan_phi_tiles(offsets, descriptors, rows, budget):
    """Group consecutive nonempty rows without padding or a row buffer."""
    stop = min(rows, len(descriptors))
    first = height = width = 0

    def finish(end):
        if height < 2:
            return
        lane = 0
        for row in range(first, end):
            budget.charge(4)
            if offsets[row] == offsets[row + 1]:
                continue
            descriptors[row] = (height << 6) | (lane << 1)
            lane += 1

    for row in range(stop):
        budget.charge(4)
        size = offsets[row + 1] - offsets[row]
        if size == 0:
            continue
        if height == 32 or width != size:
            finish(row)
            first, height, width = row, 0, size
        if size >= 32:
            height += 1
    finish(stop)


def phi_word(offsets, descriptors, row, ordinal, budget):
    """Translate an original ordinal into its private fixed-word address."""
    begin = offsets[row]
    return phi_address(begin, offsets[row + 1] - begin, descriptors[row], ordinal, budget)


def phi_address(begin, width, tag, ordinal, budget):
    """Address an admitted row without re-reading its header per operand."""
    budget.charge(4)
    if not 0 <= ordinal < width:
        raise Refusal('export-index-range', 'Phi ordinal outside the original row')
    if tag <= 1:
        return begin + ordinal
    budget.charge(12)
    height, lane = tag >> 6, (tag >> 1) & 31
    if not 0 <= lane < height <= 32 or height < 2 or width < 32:
        raise Refusal('export-index-range', 'Invalid phi tile descriptor')
    strip = ordinal - ordinal % 32
    base = begin - lane * width
    return base + height * strip + lane * min(32, width - strip) + (ordinal - strip)
