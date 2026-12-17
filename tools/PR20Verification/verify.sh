#!/bin/bash
set -eu
here=$(cd "$(dirname "$0")" && pwd)
export root=$(cd "$here/../../../.." && pwd)
export pr="$root/tools/OfficialBSIM4Provider/SourcePrecision"
export p="$root/Products/CoreSpice/.verification/guarantee-completion-20261025/program-export"
export native="$(dirname "$p")/native-family"
export py=$(command -v python3.12)
export PYTHONHASHSEED=0
export r="$root/.verification/runs/20261214-review/pr20-r46"
unset PYTHONOPTIMIZE
cd "$here"
shasum -a 256 -c candidate.sha256
work="${1:?Supply a new absolute output directory}"
case "$work" in /*) ;; *) exit 2 ;; esac
mkdir "$work"
cd "$work"
mkdir -p regress/cut regress/join
ln -s "$here/candidate" candidate
ln -s "$here/tests/split.py" split.py
for script in status codec test_layout differential; do
    timeout 30 "$py" -B "$here/tests/$script.py" -v
done
timeout 20 "$py" -B -c '
from pathlib import Path
import sys
sys.path.insert(0, sys.argv[1])
from setup_path import candidate, root
from ProgramExport import SourceMap, TestProgramExport as suite
assert all(Path(m.__file__).parent == candidate for m in (SourceMap, suite))
suite.ROOT = root
suite.source_map_main(Path("maps"))
' "$here/tests"
timeout 450 bash "$here/tests/split.sh"
timeout 12 "$py" -B "$here/tests/compare.py"
