from bench import *
def compare(groups,reached=None,check=False):
 b=Budget(200000000000)
 with tempfile.TemporaryDirectory(dir='.')as td:
  index=FileIndex(P(td),b,128*2**20)
  try:
   x=Incidence(groups,index);slots=Slots()
   if reached is not None:x.reached_blocks=tuple(sorted({7}|set(reached)))
   x.configure_source_occurrences(slots,0)
   shared=x.source_phi_cursor[7]==NONE
   assert shared==check
   visited=0
   for pred in x.reached_blocks:
    position=2*pred
    actual=x._incoming_phis(position,7,slots)
    base=0
    for at,ps in enumerate(groups):
     for ordinal,src in enumerate(ps):
      if src!=pred:continue
      node=x.graph['nodes'][at]
      assert next(actual)==(at,node,at,ordinal,base+ordinal)
      assert node['args'][ordinal][0]==pred
      visited+=1
     base+=len(ps)
    assert next(actual,None)is None
   if shared:
    edge=2*groups[0][0]
    x.source_edge_cursor[edge]=NONE
    try:next(x._incoming_phis(edge,7,slots))
    except Refusal as exc:assert exc.code=='export-occurrence-source'
    else:raise AssertionError('Missing ordinal refusal')
   print(shared,visited,b.used)
  finally:index.close()
compare([(1,2,3)]*4,check=True)
compare([(1,2,3)]*4,(1,3),True)
compare([(1,2,3),(2,3,1),(1,2,3)])
compare([(1,2,3),(1,2),(3,)])
compare([(3,2,1)]*2)
compare([(1,2,3)])
compare([(1,2,3),(1,1,2)])
compare([(),(),(1,)])
compare([(1,1,2),(2,3),(1,3,3)])
compare([(1,3),(2,1,3),(3,2)],(1,3))
compare([(1,2,3),(1,2,3),(1,2)])
for budget,cancel,code in [(1000,lambda:False,'resource'),(100000000,lambda:True,'cancelled')]:
 try:run([(1,2,3)]*4,budget,cancel)
 except Refusal as exc:assert exc.code==code
 else:raise AssertionError('Expected refusal')
print('passed')
