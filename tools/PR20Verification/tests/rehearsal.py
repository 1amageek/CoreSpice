"""Check projection tampering and forbid dispatch even with resources available."""
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
from unittest.mock import patch

run = Path(os.environ["z"])
review = Path(os.environ["r"])
assert run.name.startswith("rehearsal-")
sys.path.insert(0, str(run))
import prepare_export
from Budget import Refusal

original_run = subprocess.run


def available(command, *args, **kwargs):
    if command == ["/usr/sbin/sysctl", "-n", "hw.memsize"]:
        return subprocess.CompletedProcess(command, 0, b"34359738368", b"")
    if command == ["/usr/bin/memory_pressure", "-Q"]:
        return subprocess.CompletedProcess(command, 0, b"System-wide memory free percentage: 75%", b"")
    return original_run(command, *args, **kwargs)


for case, reason in [("digest", "Fresh exact source"), ("eligible", "Rehearsal cannot launch")]:
    directory = review / case
    directory.mkdir()
    data = json.loads((run / "prepared-r1/admission.json").read_bytes())
    if case == "digest":
        fact, = [f for f in data["guardFacts"] if f["path"] == str(run / "projected/SourceMap.py")]
        fact["sha256"] = "0" * 64
    target = directory / "admission.json"
    target.write_text(json.dumps(data, separators=(",", ":")))
    usage = shutil.disk_usage(run)._replace(free=24 * 2**30)
    with (patch("os.execv", side_effect=AssertionError("unexpected dispatch")),
          patch("shutil.disk_usage", return_value=usage), patch("subprocess.run", side_effect=available)):
        try:
            prepare_export.launch(target, hashlib.sha256(target.read_bytes()).hexdigest())
        except Refusal as error:
            assert reason in str(error), error
            print(case, error)
        else:
            raise AssertionError("unexpected authorization")
    record = json.loads((directory / "startup-guard.json").read_bytes())
    assert record["status"] == "failed" and record["workerStarted"] is False
    assert record["work"] <= record["prepaid"]
assert not (run / "prepared-r1/startup-guard.json").exists()
assert not (run / "attempt-r1/worker-output").exists()
