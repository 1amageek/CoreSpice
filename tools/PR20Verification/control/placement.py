"""Keep historical names in the producer and current locations in physical guards."""
import os
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[6]
SOURCE = ROOT / 'tools/OfficialBSIM4Provider/SourcePrecision'
sys.path.insert(0, str(SOURCE))
from Budget import Budget, Refusal
import ProgramExport
PROJECTED = Path(__file__).resolve().parent / 'projected'
PROJECTED_PINS = {'CInteger.py': 'b4f4e0086a6d4e2e2d9644a305b8c9aab1c434f71553f66ff6be2f86cd50f352', 'CheckMapping.py': '1d8dfc5d2b5a479e8f0f1dfc166782b0e2ecbf451e5857e916eb202adf5efa72', 'DESIGN.md': 'b8fd9247588071ef359633f8f32a1b82732480d0e200103dfdcaac94a2dda6d9', 'Decode.py': 'a11133b045af07f0bc60adb8484ad493585196a93fc52726dc14e6d3bca961b9', 'SPEC.md': 'a81fa918de6bc57adc8952de4ad8eaddce7c3931b95933d83830b0edcfad0c2c', 'SourceLowering.py': '1698719ed7304c0198c81fbe717074556b6bfad885ec688485170b1205ae4914', 'Tables.py': '7ba297c6398162bfdb559eceda3c7b89223555ea61cb181c4fb7144a491281f2', 'TestCInteger.py': '115314a97ccc639c98f3bfcb19be647f1589424b1ba4cbd020910ccd5e09183c', 'TestOriginalPriorFixture.py': '2cb78a10dd9e6a67f42f5658c2ef35c2c89f3eaf05ce6633ccaef179fd5d6a41', 'TestProgramExport.py': 'f5b786d299ad6e022c3000f2c7e197a131ed491ad00158c74fa5762773b27afe'}
if PROJECTED.resolve() != PROJECTED or {item.name for item in PROJECTED.iterdir()} != set(PROJECTED_PINS):
    raise Refusal('original-export-binding', 'Unexpected projection inputs')
ProgramExport.__path__ = [str(PROJECTED), str(SOURCE / 'ProgramExport')]
from ProgramExport.SourcePhaseBudget import SourcePhaseBudget


def check_projection():
    from ProgramExport import CheckMapping, Decode, SourceLowering, Tables, CInteger
    for module in (CheckMapping, Decode, SourceLowering, Tables, CInteger):
        if Path(module.__file__) != PROJECTED / (module.__name__.split('.')[-1]+'.py'):
            raise Refusal('original-export-binding', 'Incorrect export checker selected')

def require_environment():
    if (Path.cwd() != ROOT or os.environ.get('PYTHONHASHSEED') != '0'
            or sys.flags.hash_randomization != 0 or not sys.dont_write_bytecode):
        raise Refusal('original-export-environment', 'Require workspace root, Python -B and hash seed 0')

def physical(path):
    absolute = ROOT / path
    if '..' in absolute.parts or not absolute.is_relative_to(ROOT):
        raise Refusal('original-export-location', 'Invalid historical root')
    if absolute.is_relative_to(ROOT / 'CoreSpice'):
        if not absolute.is_relative_to(ROOT / 'CoreSpice/.verification'):
            raise Refusal('original-export-location', 'Unexpected CoreSpice path')
        absolute = ROOT / 'Products' / absolute.relative_to(ROOT)
    if absolute.resolve(strict=True) != absolute:
        raise Refusal('original-export-location', 'Aliased verification file')
    return absolute

def guard_fact(fact):
    return dict(fact, path=str(physical(Path(fact['path']))))

class HistoricalRead:
    def read(self, path, expected_digest=None, retain=True, maximum_bytes=None):
        self.charge()
        actual = physical(path)
        data, observed = super().read(actual, expected_digest, retain, maximum_bytes)
        if physical(path) != actual:
            raise Refusal('original-export-location', 'Verification location changed')
        return data, dict(observed, path=str(path))

class PreparationBudget(HistoricalRead, Budget):
    pass

class WorkerBudget(HistoricalRead, SourcePhaseBudget):
    pass
