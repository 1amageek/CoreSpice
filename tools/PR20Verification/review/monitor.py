import json,sys,time,os
from pathlib import Path
r=Path(sys.argv[1])
p=r/'prepared-r1/root-control-work.json'
assert r.name=='original-export-r46' and p.resolve()==p and p.stat().st_size<=4096
ledger=json.loads(p.read_bytes())
now=time.monotonic()
assert ledger['status']=='passed' and not ledger['closed'] and ledger['originalCursor']==20459871722754 and ledger['abandonedUpperIncrement']==0 and ledger['rootControlAllowance']==int(os.environ['monitor46'])
assert now-ledger['lastMonitorMonotonic']>=140 and ledger['monitorCalls']<318
ledger.update(work=ledger['work']+20484,monitorCalls=ledger['monitorCalls']+1,lastMonitorMonotonic=now)
assert ledger['work']<=ledger['rootControlAllowance']
data=json.dumps(ledger).encode()
assert len(data)<=4096
tmp=p.with_suffix('.tmp')
with tmp.open('xb') as f:
 f.write(data)
os.replace(tmp,p)
print('observation',ledger['monitorCalls'])
for name in ['actual-original-export.samples.jsonl','actual-original-export.stdout','actual-original-export.stderr','worker-output/failure.json']:
 path=r/'attempt-r1'/name
 if not path.exists():continue
 with path.open('rb') as f:
  f.seek(max(0,f.seek(0,2)-1024))
  b=f.read(1024)
 if b:print(name,b.decode('utf8','replace').strip().splitlines()[-1][-380:])
