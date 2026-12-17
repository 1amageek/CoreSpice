from setup_path import *
from ProgramExport import TestTerminalStatusMapping as tests
from Budget import Budget
import json,hashlib
src=P(os.environ['p'])/'status-source-target-attempt-r1/qualification.json'
fact=json.loads(src.read_bytes())
for case in fact['cases']:
    ref=case['counts']['fact'];path=root/'Products'/ref['path']
    assert path.is_relative_to(src.parent) and path.resolve()==path and hashlib.sha256(path.read_bytes()).hexdigest()==ref['sha256']
    ref['path']=str(path)
saved=P('relocated.json')
saved.write_text(json.dumps(fact))
mutations=[]
proof=tests.target_gate(saved,directory,Budget(250000000),mutations)
print(len(proof['cases']),'saved terminal cases,',len(mutations),'rejected mutations')
assert len(proof['cases'])==3 and len(mutations)==60
