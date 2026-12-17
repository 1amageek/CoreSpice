import struct,collections,json
def rows():
 with open('edges.bin','rb') as f:
  while b:=f.read(12):
   index,head,width=struct.unpack('<III',b)
   yield index,head,struct.unpack('<%di'%width,f.read(4*width))
if __name__=='__main__':
 widths={};bad=set();first,last=None,None;indices=[]
 for i,h,p in rows():
  if h in widths and widths[h]!=p:bad.add(h)
  if h not in widths:widths[h]=p
  if h==7:indices.append(i)
 print(len(widths),len(bad),sorted(bad)[:10],indices[:5],indices[-4:])
 print(widths[7][:5],widths[7][-5:],len(set(widths[7])),len([i for i,j in zip(indices,indices[1:])if i+1==j]))
