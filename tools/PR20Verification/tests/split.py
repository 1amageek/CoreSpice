import os,sys,runpy
from pathlib import Path
sys.path.insert(0,os.environ['pr'])
import ProgramExport
p=Path('candidate').resolve()
ProgramExport.__path__=[str(p),*ProgramExport.__path__]
from ProgramExport import TestProgramExport as suite, CheckMapping,TestOriginalPriorFixture
assert all(Path(m.__file__).parent==p for m in (suite,CheckMapping,TestOriginalPriorFixture))
from ProgramExport import Decode, SourceLowering, SourceMap, Tables
assert all(Path(m.__file__).parent==p for m in (SourceMap,Tables))
assert Path(SourceLowering.__file__).parent==p
assert Path(Decode.__file__).parent==p and hasattr(Decode.Program,'_check_phi_predecessors')
suite.ROOT=Path(os.environ['root'])
from Budget import Refusal
name=sys.argv[1]
if name=='connected':suite.connected_main(Path(name))
elif name=='phi':suite.phi_occurrence_main(Path(name))
else:
    group,mode=name.split('/')
    output=Path('regress')/name
    schedule=('cut-' if group=='cut' else '')+mode
    try:suite.connected_main(output,diagnostic_schedule=schedule,positive_only=True)
    except Refusal as error:
        assert mode=='bypass' and error.code=='export-incomplete' and 'requires mapped dominance' in str(error)
        assert not (output/'fixture.program').exists()
        print(error)
    else:assert mode!='bypass'
