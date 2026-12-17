"""Check the actual stream authority independently against the retained receipt."""
import copy,hashlib,json
from pathlib import Path
import prepare_export as launch
from ProgramExport import ActualBoundary
from Budget import Refusal

here=Path(__file__).resolve().parent
prior=here.parent/'original-ad-r22'
raw=(prior/'outcome-metadata-r1.json').read_bytes()
assert hashlib.sha256(raw).hexdigest()=='8163dddb2de6642308aa2c85c78703a5abf51267dd9d9899031f90d8fdcc1636'
receipt=json.loads(raw)
expected=[dict(path=s['output'],bytes=s['stream']['bytes'],sha256=s['stream']['sha256']) for s in receipt['ADStages']]
assert getattr(ActualBoundary,'R22_STREAMS',None)==tuple(s['sha256'] for s in expected),'Original wrapper must bind the R22 bytes'
assert launch.checked_streams(receipt)==expected
cases=[]
def reject(label,mutate):
    value=copy.deepcopy(receipt)
    mutate(value)
    try:launch.checked_streams(value)
    except Refusal:cases.append(label);return
    raise AssertionError(label)
reject('order',lambda d:d['ADStages'].reverse())
reject('missing',lambda d:d['ADStages'].pop())
reject('cursor',lambda d:d.update(continuationCursor=7849798709808))
reject('cleanup',lambda d:d['runtime'].update(cleanupConfirmed=False))
reject('scope',lambda d:d.update(programExported=True))
reject('checks',lambda d:d.update(freshSparseChecksPassed=False))
for i,old in enumerate(('5f1b5d2b629c94cdc3d2265515e4666bcad803adb1e7734a573a220f2b91e92c','511d2d326f65de7a14918d7210708c07d1f6e59f295b453a62af81b5e87129b7','5fb56eff419b2154cce6331cc991d39b19439effd84992436b051d2d01fc1394')):
    reject('R4-'+str(i),lambda d:[d['ADStages'][i][k].update(sha256=old) for k in ('writer','stream')])
    reject('size-'+str(i),lambda d:[d['ADStages'][i][k].update(bytes=1) for k in ('writer','stream')])
    reject('writer-'+str(i),lambda d:d['ADStages'][i]['writer'].update(sha256=old))
    reject('path-'+str(i),lambda d:d['ADStages'][i].update(output=expected[(i+1)%3]['path']))
print(json.dumps(dict(status='passed-r22-stream-selection',cases=cases,streams=expected)))
