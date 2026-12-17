#!/bin/bash
# Replay the R46 preparation in a separate, non-launchable directory.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
export root=$(cd "$here/../../../.." && pwd)
cd "$root"
export w="$root/.verification/runs/20261214-review"
export p="$root/Products/CoreSpice/.verification/guarantee-completion-20261025/program-export"
export py=$(command -v python3.12)
export PYTHONHASHSEED=0
unset PYTHONOPTIMIZE
export prev="$w/pr20-r46" u="$w/pr20-decode-59ebeca"
export d="${1:?Supply the absolute output directory from verify.sh}/matched"
id="${2:?Supply a fresh rehearsal identifier}"
case "$id" in *[!a-z0-9-]*) exit 2 ;; esac
export r="$w/pr20-rehearsal-$id" z="$p/rehearsal-$id"
export s="$r"
timeout 20 "$py" -B "$here/rehearse.py" "$z" "$r"
timeout 120 bash "$r/regression.sh"
timeout 210 bash "$r/preflight.sh"
timeout 40 "$py" -B "$here/tests/rehearsal.py"
shasum -a 256 "$z/prepared-r1/admission.json" "$z/controls-qualification-r1.json"
