from setup_path import *
from ProgramExport.FileIndex import FileIndex
from ProgramExport.Tables import NONE
from Budget import Budget,Refusal
from types import SimpleNamespace
import layout,time,json,tempfile,hashlib,struct
class Slots:
 def __init__(self):self.slots=[]
 def __len__(self):return len(self.slots)
 def reserve(self,row):
  self.slots.append(row)
  return len(self.slots)-1
 def row(self,index):return self.slots[index]
class Incidence(SourceLowering.StageLowering):
 def __init__(self,groups,index):
  self.budget=index.budget;self.occurrence_indices=index
  self.occurrence_first_block=0;self.occurrence_block_limit=10000;self.block_stage=0
  self.block_totals=[0]*30;self.block_contexts=[0]*3;self.number=0
  self.reached_blocks=tuple(sorted({7}|{p for ps in groups for p in ps}))
  blocks=[dict(end=['jump',7])]*(1+max(self.reached_blocks));n=len(groups)
  self.source_census=(len(blocks),n,sum(map(len,groups)))
  self.occurrence_cache=index.words('I',n,NONE)
  self.mapping=SimpleNamespace(needed=[1]*n,activity=[0]*n)
  shared={}
  def args(ps):
   if ps not in shared:shared[ps]=[(p,k) for k,p in enumerate(ps)]
   return shared[ps]
  self.graph=dict(blocks=blocks,entry=7,nodes=[dict(op='cell_phi',site=[7,'entry'],args=args(ps)) for ps in groups])
 def _occurrence_registers(self,at):return 0
 def _occurrence_new_block(self,kind):
  self.occurrence_next_block+=1
  return self.occurrence_next_block
def run(groups,work=200000000000,cancel=lambda:False):
 b=Budget(work,cancel)
 with tempfile.TemporaryDirectory(dir='.')as td:
  index=FileIndex(P(td),b,128*2**20)
  try:
   x=Incidence(groups,index);slots=Slots()
   start=time.monotonic()
   x.configure_source_occurrences(slots,0)
   print(json.dumps(dict(rows=len(groups),time=time.monotonic()-start,work=b.used,**index.metrics)),flush=True)
   return b.used
  finally:index.close()
if __name__=='__main__':
 groups=[p for i,h,p in layout.rows() if h==7]
 assert len(groups)==2676 and all(g==groups[0] for g in groups)
 run(groups[:int(sys.argv[1])])
