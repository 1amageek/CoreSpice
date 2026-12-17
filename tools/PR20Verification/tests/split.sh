set -eu
for case in cut/direct cut/implicit cut/bypass join/direct join/implicit join/bypass connected phi;do
 log="split-${case//\//-}.log"
 timeout 300 "$py" -B split.py "$case" >"$log" 2>&1 || { tail -7 "$log"|cut -c1-175;exit 1; }
 tail -1 "$log"|cut -c1-120
done
