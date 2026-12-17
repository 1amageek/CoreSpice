#!/bin/bash
set -eu
test ! -e "$z/prepared-r1/startup-guard.json"
here=$(cd "$(dirname "$0")" && pwd)
timeout 2380 "$py" -B "$here/ready.py" >> "$r/readiness.log"
exec "$py" -B "$z/prepare_export.py" --launch "$z/prepared-r1/admission.json" --sha256 "$a37" > "$z/launch.stdout" 2> "$z/launch.stderr"
