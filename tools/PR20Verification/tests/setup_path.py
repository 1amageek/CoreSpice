import sys,os
from pathlib import Path as P
root=P(os.environ['root'])
directory=P.cwd()
candidate=P(__file__).resolve().parents[1]/'candidate'
worker=P(os.environ['native'])/'osdi-precision-worker'
transport=root/'Foundation/swift-osdi/Tools/OSDIPrecisionVerification'
sys.path[:0]=[os.environ['pr'],str(transport)]
import ProgramExport
ProgramExport.__path__=[str(candidate),*ProgramExport.__path__]
from ProgramExport import CInteger,CheckMapping,TestCInteger,Decode,SourceLowering,Tables
for module in (CInteger,CheckMapping,TestCInteger,Decode,SourceLowering,Tables):
    assert P(module.__file__).parent==candidate
