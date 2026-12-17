set -eu
test "$(wc -l < "$r/bootstrap.log" | tr -d ' ')" = 6
timeout 55 "$py" -B "$z/archive_review.py" --admission-sha256 "$a37" --controls-sha256 "$ctrl37" > "$r/freeze.log" 2>&1 || { tail -8 "$r/freeze.log";exit 1; }
tail -1 "$r/freeze.log"|cut -c1-260
if timeout 30 "$py" -B "$z/post_export.py" --finalize --admission-sha256 "$a37" --pgid 1 > "$r/premature.log" 2>&1; then exit 1; fi
tail -1 "$r/premature.log"
test ! -e "$z/outcome-metadata-r1.json"
test ! -e "$z/prepared-r1/startup-guard.json"
