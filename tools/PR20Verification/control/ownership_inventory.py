"""Task-local bounded full-comm and streamed selected-invocation ownership."""
import codecs
import os
from pathlib import Path
import selectors
import subprocess
import sys
import time

SOURCE=Path('@WORKSPACE@/tools/OfficialBSIM4Provider/SourcePrecision')
sys.path.insert(0,str(SOURCE))
from Budget import Refusal

SELECTION=dict(storageBytes=131072,totalReadBytes=524288,candidates=64,
    candidateStorageBytes=32768,lineBytes=4096,chunkBytes=16384,argumentBytes=4096)
LEGACY=('full_binding_supervisor','-worker.py','actual_complete_projection','selector_cost_r1_worker')
SPACE=b' \t\r\n\v\f'


def _need(value,detail,code='resource'):
    if not value:raise Refusal(code,detail)


def _patterns(admission):
    _need(admission.get('inventorySelection')==SELECTION,'Exact inventory storage/window and shared I/O selection','identity')
    command=admission.get('command');profile=admission.get('invocationProfile');prefix=admission.get('prefix')
    _need(type(command)is list and len(command)>=3 and type(command[2])is str
        and type(profile)is dict and type(profile.get('path'))is str and type(prefix)is str,
        'Explicit selected worker/profile/prefix identity','identity')
    worker=Path(command[2]);profile=Path(profile['path']);prefix=Path(prefix)
    _need(worker.is_absolute()and profile.is_absolute()and prefix.is_absolute()
        and worker.name=='run_export.py'and worker.parent==prefix.parent.parent and profile.parent==prefix.parent,
        'Selected worker/profile belong to this exact attempt','identity')
    texts=(str(prefix.parent),*LEGACY,str(worker),str(profile),str(worker.parent/'supervisor-r4.py'),str(worker.parent/'prepared-r1/admission.json'))
    _need(sum(len(value)for value in texts)<=16384,'Bounded selected ownership literal storage')
    patterns=tuple(value.encode('utf8')for value in texts)
    _need(all(patterns)and max(map(len,patterns))+2<4096,'Ownership literal and overlap fit the stored argument window')
    _need(all(not any(value in SPACE for value in pattern)for pattern in patterns[5:]),
        'Selected task control paths have unambiguous exact argument boundaries','identity')
    return patterns


def inventory_work_bound(admission):
    patterns=_patterns(admission);total=SELECTION['totalReadBytes'];window=SELECTION['argumentBytes'];overlap=max(map(len,patterns))+1
    windows=(total+window-overlap-1)//(window-overlap)+SELECTION['candidates']
    return (SELECTION['storageBytes']+5*total+2*(total+windows*overlap)
        +4*len(patterns)*window*windows+64*SELECTION['candidates']+65536)


class _ArgumentMatcher:
    __slots__=('patterns','found','tail','overlap','step','decoder','position','retained_bytes')
    def __init__(self,patterns):
        self.patterns=patterns;self.found=bytearray(len(patterns));self.tail=b''
        self.overlap=max(map(len,patterns))+1;self.step=4096-self.overlap
        self.decoder=codecs.getincrementaldecoder('utf8')('strict');self.position=0
        self.retained_bytes=(sys.getsizeof(self)+sys.getsizeof(patterns)+sum(sys.getsizeof(value)for value in patterns)
            +sys.getsizeof(self.found)+sys.getsizeof(self.decoder)+512+self.overlap)
        _need(self.retained_bytes<=4096,'Measured retained ownership matcher state fits 4096 bytes')

    def feed(self,block,budget,final=False):
        for offset in range(0,len(block),self.step):
            part=block[offset:offset+self.step];budget.charge(len(part))
            try:self.decoder.decode(part,final=False)
            except UnicodeError:raise Refusal('resource','Ownership argument output is not complete UTF-8')from None
            window=self.tail+part;budget.charge(2*len(window));origin=self.position-len(self.tail)
            _need(len(window)<=4096,'Bounded ownership match window')
            for number,pattern in enumerate(self.patterns):
                if self.found[number]:continue
                start=0
                while start<=len(window):
                    at=window.find(pattern,start)
                    budget.charge(2*((len(window)-start)if at<0 else at-start+len(pattern)))
                    if at<0:break
                    end=at+len(pattern)
                    if number<5 or((at>0 and window[at-1]in SPACE or at==0 and origin==0)
                        and end<len(window)and window[end]in SPACE):
                        self.found[number]=1;break
                    # Selected paths contain no whitespace, so a match starting
                    # inside this occurrence cannot have a valid left boundary.
                    start=end
            self.tail=window[-self.overlap:];self.position+=len(part)
        if final:
            try:self.decoder.decode(b'',final=True)
            except UnicodeError:raise Refusal('resource','Ownership argument output ends in incomplete UTF-8')from None
            for number,pattern in enumerate(self.patterns[5:],5):
                budget.charge(2*len(self.tail))
                if not self.found[number]and self.tail.endswith(pattern):
                    at=len(self.tail)-len(pattern)
                    if at>0 and self.tail[at-1]in SPACE or at==0 and self.position==len(pattern):self.found[number]=1

    @property
    def owned(self):
        return bool(self.found[0]and any(self.found[1:5])or self.found[5]and self.found[6]or self.found[7]and self.found[8])


def inventory(admission,budget,record):
    patterns=_patterns(admission);selected=SELECTION;work_bound=inventory_work_bound(admission)
    budget.charge(selected['storageBytes']);total_read=0;candidates=[];candidate_bytes=568;owned=[];pending=bytearray()
    record.update(inventoryIOBytes=0,inventoryProcessesReaped=0,inventoryProcessCount=0,
        inventoryStorageSelection=131072,inventoryIOSelection=262144,inventoryWorkBound=work_bound,
        inventoryArgumentWindowBytes=4096,inventoryArgumentReadBudget=262144)
    def run(command,consume):
        nonlocal total_read
        budget.charge();process=subprocess.Popen(command,stdout=subprocess.PIPE,stderr=subprocess.PIPE,bufsize=0)
        record['inventoryProcessCount']+=1;started=time.monotonic();size=0;errors=bytearray();watching=None;primary=None
        try:
            watching=selectors.DefaultSelector();watching.register(process.stdout,selectors.EVENT_READ,'stdout');watching.register(process.stderr,selectors.EVENT_READ,'stderr')
            while watching.get_map():
                budget.charge(0);remaining=started+3-time.monotonic();_need(remaining>0,'Bounded ownership observer wall')
                for key,unused in watching.select(min(.1,remaining)):
                    _need(total_read<selected['totalReadBytes'],'Selected streaming inventory read boundary')
                    block=os.read(key.fd,min(selected['chunkBytes'],selected['totalReadBytes']-total_read))
                    if not block:watching.unregister(key.fileobj);continue
                    size+=len(block);total_read+=len(block);record.update(inventoryIOBytes=total_read,inventoryCurrentCommandBytes=size);budget.charge(3*len(block))
                    if key.data=='stdout':consume(block)
                    else:
                        _need(len(errors)+len(block)<=4096,'Bounded ownership observer stderr');errors.extend(block)
                    block=None
            code=process.wait(timeout=max(.001,started+3-time.monotonic()))
            record.update(inventoryLastReturncode=code,inventoryLastStderr=errors[:512].decode('utf8','replace'))
            _need(code in(0,1),'Ownership observer exit status');return code
        except BaseException as error:primary=error;raise
        finally:
            failures=[]
            for close in (()if watching is None else(watching.close,))+(process.stdout.close,process.stderr.close):
                try:close()
                except BaseException as error:failures.append(error)
            try:
                if process.poll()is None:process.kill()
                process.wait(timeout=1);record['inventoryProcessesReaped']+=1
            except BaseException as error:failures.append(error)
            record['inventoryAllChildrenReaped']=record['inventoryProcessesReaped']==record['inventoryProcessCount']
            if failures:
                record['inventoryCleanupUncertain']=True
                cleanup=BaseExceptionGroup('Owned inventory observer cleanup',failures)
                if primary is not None:raise primary from cleanup
                raise cleanup
            errors=consume=primary=watching=process=block=None
    def line(value):
        nonlocal candidate_bytes
        _need(len(value)<=4096,'Bounded full-comm ownership row');budget.charge(2*len(value))
        parts=value.decode('utf8').split(None,2)
        if len(parts)!=3:return
        pid,rss,comm=parts;pid=int(pid)
        if pid==os.getpid()or 'python'not in comm.lower():return
        candidate=(pid,int(rss)*1024,comm[:256]);offered=sys.getsizeof(candidate)+sum(sys.getsizeof(item)for item in candidate)
        _need(len(candidates)<64 and candidate_bytes+offered<=32768,'Bounded retained full-comm ownership candidates')
        budget.charge(64);candidate_bytes+=offered;candidates.append(candidate)
    def rows(block):
        pending.extend(block)
        while True:
            at=pending.find(b'\n')
            if at<0:break
            _need(at<=4096,'Bounded streaming ownership row');value=bytes(pending[:at]);del pending[:at+1];line(value)
        _need(len(pending)<=4096,'Bounded incomplete ownership row')
    matcher=None
    try:
        _need(run(['/bin/ps','-axo','pid=,rss=,comm='],rows)==0,'Complete compact process inventory exit status')
        if pending:line(pending)
        pending=None
        for pid,rss,comm in candidates:
            matcher=_ArgumentMatcher(patterns);record['inventoryMatcherRetainedBytes']=matcher.retained_bytes
            run(['/bin/ps','-p',str(pid),'-o','args='],lambda block:matcher.feed(block,budget));matcher.feed(b'',budget,final=True)
            if matcher.owned:owned.append(dict(pid=pid,rssBytes=rss,command=comm))
            matcher=None
        record.update(ownershipInventoryBytes=total_read,pythonCandidateCount=len(candidates),retainedCandidateBytes=candidate_bytes,
            inventoryFixedStorageBound=131072,inventoryAllChildrenReaped=record['inventoryProcessesReaped']==record['inventoryProcessCount'])
        return owned
    finally:matcher=patterns=candidates=pending=None
