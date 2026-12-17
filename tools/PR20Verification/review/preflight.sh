set -eu
timeout 80 "$py" -B "$z/prepare_export.py" --nonvalue-qualification "$z/qualification.json" --nonvalue-sha256 8c36eecda9a3a1bf42dc9340b1ff104744d7808821f58b7a928c9a9b1d81b0f1 >"$z/preparation.stdout" 2>"$r/preparation.err" || { tail -14 "$r/preparation.err";exit 1; }
timeout 60 "$py" -B "$r/verify.py" >"$r/bind.log" 2>&1 || { tail -14 "$r/bind.log";exit 1; }
timeout 45 "$py" -B "$r/guard.py" >"$r/guard.log" 2>&1 || { tail -14 "$r/guard.log";exit 1; }
tail -1 "$r/bind.log"
tail -4 "$r/guard.log"
