#!/bin/bash
# Compare the same file-backed operations with the retained R46 implementation.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
export root=$(cd "$here/../../../.." && pwd)
export pr="$root/tools/OfficialBSIM4Provider/SourcePrecision"
export native="$root" PYTHONHASHSEED=0
unset PYTHONOPTIMIZE
py=$(command -v python3.12)
cd "$here"
shasum -a 256 -c candidate.sha256
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
mkdir "$work/candidate" "$work/tests"
cp "$root/Products/CoreSpice/.verification/guarantee-completion-20261025/program-export/original-export-r46/projected/"* "$work/candidate/"
cp "$pr/ProgramExport/SourceMap.py" "$work/candidate/"
cp tests/{setup_path,bench,layout,measure,registers}.py "$work/tests/"
cd "$work"
timeout 10 "$py" -B - "$here" <<'PY'
import sys,json,hashlib
from pathlib import Path
pins=json.loads((Path(sys.argv[1])/'r46.json').read_bytes())
expected={k:v for k,v in pins['files'].items() if k.startswith('candidate/')}
expected['candidate/SourceMap.py']=pins['guards']['tools/OfficialBSIM4Provider/SourcePrecision/ProgramExport/SourceMap.py']
assert expected=={str(p):hashlib.sha256(p.read_bytes()).hexdigest() for p in Path('candidate').iterdir()}
PY
for impl in "$work" "$here"; do
    echo "$impl"
    timeout 30 "$py" -B "$impl/tests/registers.py"
    timeout 40 "$py" -B "$impl/tests/measure.py" 96 2294
    timeout 40 "$py" -B "$impl/tests/measure.py" 96 2294 irregular
done
timeout 40 "$py" -B "$here/tests/replay.py"
