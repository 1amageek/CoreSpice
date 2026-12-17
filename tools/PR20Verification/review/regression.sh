set -eu
timeout 45 "$py" -B "$z/test_controls.py" >"$r/controls.log" 2>&1 || { tail -10 "$r/controls.log";exit 1; }
cat "$r/controls.log"
timeout 30 "$py" -B "$z/test_streams.py" >"$r/streams.json"
cmp "$r/streams.json" "$prev/streams.json"
timeout 20 "$py" -B "$r/position_test.py" >"$r/position.log"
for i in cut/direct cut/implicit join/direct join/implicit connected phi;do
 cmp "$d/$i/fixture.program" "$prev/$i/fixture.program"
 mkdir -p "$r/$i"
 cp "$d/$i/fixture.program" "$r/$i/"
 shasum -a256 "$r/$i/fixture.program"
done >"$r/bootstrap.log"
