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
PROJECTED_PINS = {'CInteger.py': 'b4f4e0086a6d4e2e2d9644a305b8c9aab1c434f71553f66ff6be2f86cd50f352', 'CheckMapping.py': '7305efd36c81a19f3eeaab92f092e84e2eae4c70aca360d5013535fc0be2a7d9', 'DESIGN.md': '62f4c63a8fe9e83ccc965f28ded2ef90f9c7c1a2bc116eecee0ae72921c98934', 'Decode.py': 'a11133b045af07f0bc60adb8484ad493585196a93fc52726dc14e6d3bca961b9', 'SPEC.md': '92685a81c0959b9e32eb416c949f8ceae0a316bc56f434b73fc41137ab7dd88b', 'SourceLowering.py': '335e14697d0e78f937a25244ff9ff2a9b4236df5e2b91345f39f06c9f9df76a7', 'SourceMap.py': 'a0d593f6b29b9e959f806d41455b834e15b91cbf65b0f3150f82210c6af99de5', 'Tables.py': '3ea7a33c029cceaf2d5aebdb5b4e1d5ab09ecd12f50ebe65cda835180d5ea92e', 'TestCInteger.py': '115314a97ccc639c98f3bfcb19be647f1589424b1ba4cbd020910ccd5e09183c', 'TestOriginalPriorFixture.py': '2cb78a10dd9e6a67f42f5658c2ef35c2c89f3eaf05ce6633ccaef179fd5d6a41', 'TestProgramExport.py': 'f5b786d299ad6e022c3000f2c7e197a131ed491ad00158c74fa5762773b27afe'}
if PROJECTED.resolve() != PROJECTED or {item.name for item in PROJECTED.iterdir()} != set(PROJECTED_PINS):
    raise Refusal('original-export-binding', 'Unexpected projection inputs')
ProgramExport.__path__ = [str(PROJECTED), str(SOURCE / 'ProgramExport')]
from ProgramExport.SourcePhaseBudget import SourcePhaseBudget


def check_projection():
    from ProgramExport import CheckMapping, Decode, SourceLowering, Tables, CInteger, SourceMap
    for module in (CheckMapping, Decode, SourceLowering, Tables, CInteger, SourceMap):
        if Path(module.__file__) != PROJECTED / (module.__name__.split('.')[-1]+'.py'):
            raise Refusal('original-export-binding', 'Incorrect export checker selected')

    if (SourceLowering.SourceMap is not SourceMap.SourceMap
            or SourceLowering.IndexMapping is not SourceMap.IndexMapping):
        raise Refusal('original-export-binding', 'Stale source map binding')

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
