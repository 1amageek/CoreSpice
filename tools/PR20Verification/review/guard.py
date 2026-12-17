import hashlib,json,sys,os,shutil
from pathlib import Path
here=Path(__file__).resolve().parent
v=Path(os.environ['z'])
sys.path.insert(0,str(v))
import prepare_export as prepare
from Budget import Refusal
from unittest.mock import patch
original=v/'prepared-r1/admission.json'
for scenario in ('short','changed'):
    target=here/scenario
    target.mkdir()
    a=target/'admission.json'
    data=original.read_bytes()
    if scenario=='changed':
        modified=json.loads(data)
        modified['work']['carriedCursor']-=1
        data=json.dumps(modified).encode()
    a.write_bytes(data)
    usage=shutil.disk_usage(v)._replace(free=11878268927)
    with patch('os.execv',side_effect=AssertionError('unexpected launch')),patch('shutil.disk_usage',return_value=usage):
        try:prepare.launch(a,hashlib.sha256(data).hexdigest())
        except Refusal as error:
            print(scenario, error)
            assert ('reservation' if scenario=='changed' else 'startup memory/disk floors')in str(error)
        else:raise AssertionError()
    record=json.loads((target/'startup-guard.json').read_bytes())
    assert record['status']=='failed' and record['workerStarted'] is False and record['work']<=record['prepaid']
    if scenario=='short':
        assert record['inventoryProcessCount']==record['inventoryProcessesReaped']>0
        print('inventory',record['inventoryProcessCount'], record['inventoryIOBytes'])
assert not (v/'prepared-r1/startup-guard.json').exists()
