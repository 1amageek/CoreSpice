from setup_path import *
from Budget import Budget,Refusal
from ProgramExport import TestTerminalStatusMapping as tests
from itertools import product
assert tests._status_vocabulary is CheckMapping._status_vocabulary
def check(stage,original,projected,kind):
    row=tests.source_fixture()
    source=row['original']['roots']
    cell=next((ob['terminal'],ob['cell'])for ob in row['inventory']['observations'] if ob['kind']==kind)
    view=source.copy()
    for roots,value in [(source,original),(view,projected)]:
        if value is None:del roots[cell]
        else:roots[cell]=value
    if type(stage)is int and stage in (0,1):
        other=next(k for k in view if k!=cell)
        del view[other]
        view[4,('parameter',0,1)]=1
    row['stage']=dict(stage=stage,graph=dict(row['original'],roots=view))
    return tests._status_vocabulary(row,Budget(10**7),directory=directory,maximum_rows=10000,managed_bytes=2**24,occupied_bytes=0)
accepted=rejected=0
for stage,original,copy,kind in product((0,1,2,-1,3,True,None),(None,8,9),(None,8,9),('RETURN','STATUS')):
    expected=type(stage)is int and stage in (0,1,2) and original==9 and (copy==9 or stage!=2 and copy is None)
    try:result=check(stage,original,copy,kind)
    except Refusal as e:
        assert not expected and e.code=='export-status-source',(stage,original,copy,kind,e)
        rejected+=1
    else:
        assert expected and result['roots']==2 and result['indexIO']['fdCloses']==1
        accepted+=1
print('accepted',accepted,'rejected',rejected)
mutations=[]
proof=tests.source_gate(directory,Budget(10**9),mutations)
print('source mutations',len(mutations),'chain costs',proof['chainCosts'])
assert (accepted,rejected,len(mutations))==(10,116,14)
