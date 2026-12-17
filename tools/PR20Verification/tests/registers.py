"""Measure the real register allocator against two explicit access orders."""
from bench import Budget, SourceLowering, NONE, SimpleNamespace, tempfile, time, json
from ProgramExport.SourceMap import SourceMap
from pathlib import Path
import sys

n=65536
class Registers:
    def __init__(self):
        self.value=0
    def register(self,kind):
        self.value+=1
        return self.value

def run(step):
    graph={'nodes':[dict(op='move',type='int')]*n}
    budget=Budget(20_000_000_000)
    with tempfile.TemporaryDirectory(dir='.') as tmp:
        sm=SourceMap(graph,SimpleNamespace(activity=lambda at:0),budget,2**22,0,directory=Path(tmp))
        try:
            x=object.__new__(SourceLowering.StageLowering)
            x.mapping=sm
            x.budget=budget
            x.graph=graph
            x.primal=sm.primal_view
            x.t=Registers()
            before=sm.indices.metrics.copy()
            prior=budget.used
            start=time.monotonic()
            for i in range(8192):
                at=(i*step)%n
                assert x._occurrence_registers(at)==NONE
                assert sm.end[at]==NONE
                sm.instructions(at,i,i+1)
                sm.read_failure(at,i+2)
                sm.validity_end[at]=i+3
            elapsed=time.monotonic()-start
            print(json.dumps(dict(stride=step,seconds=elapsed,work=budget.used-prior,
                length=sm.indices.length,**{k:sm.indices.metrics[k]-before[k] for k in ('readBytes','writeBytes','evictions','flushes')})),flush=True)
            for i in range(8192):
                at=(i*step)%n
                assert sm.primal[at]==i+1
                assert (sm.begin[at],sm.end[at],sm.failure[at],sm.validity_end[at])==(i,i+1,i+2,i+3)
            assert sm.validity[0]==NONE
            x._occurrence_registers(0)
            assert all(col[0]==NONE for col in (sm.begin,sm.end,sm.failure,sm.validity_end))
        finally:sm.close()
for step in (1,4099):
    run(step)
