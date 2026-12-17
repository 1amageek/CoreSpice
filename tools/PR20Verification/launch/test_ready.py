"""Exercise either readiness script with deterministic host observations."""
import contextlib
import hashlib
import io
import json
import os
from pathlib import Path
import runpy
import shutil
import subprocess
import sys
from tempfile import TemporaryDirectory
from unittest.mock import patch

MEMORY = 16 * 2**30
DISK = 11 * 2**30 + 64 * 2**20
PHYSICAL = 36 * 2**30
HERE = Path(__file__).resolve().parent


def replay(script, samples, memory=MEMORY, bad_digest=False):
    with TemporaryDirectory() as tmp:
        path = Path(tmp) / "prepared-r1"
        path.mkdir()
        raw = json.dumps(dict(startAvailableMemoryBytes=MEMORY, startDiskFloorBytes=DISK)).encode()
        (path / "admission.json").write_bytes(raw)
        digest = "0"*64 if bad_digest else hashlib.sha256(raw).hexdigest()
        index = 0
        usage = shutil.disk_usage(path)

        def observe(cmd, **kwargs):
            if cmd[0] == "/usr/sbin/sysctl":
                return str(memory).encode()
            assert cmd == ["/usr/bin/memory_pressure", "-Q"]
            return f"System-wide memory free percentage: {samples[index][0]}%".encode()

        def disk(directory):
            nonlocal index
            assert Path(directory) == Path(tmp)
            free = samples[index][1]
            index += 1
            return usage._replace(free=free)

        with patch.dict(os.environ, z=tmp, a37=digest), patch(
            "subprocess.check_output", side_effect=observe
        ), patch("shutil.disk_usage", side_effect=disk), patch("time.sleep"), contextlib.redirect_stdout(io.StringIO()):
            try:
                runpy.run_path(str(script), run_name="__main__")
            except SystemExit as stop:
                return (stop.code if isinstance(stop.code, int) else 1), index
        return 0, index


def check(script, history):
    assert replay(script, history, PHYSICAL) == (0, 12)
    good = (46, DISK)
    assert replay(script, [good, good, (46, DISK-1), good, good, good], PHYSICAL) == (0, 6)
    assert replay(script, [good, good, (45, DISK), good, good, good], PHYSICAL) == (0, 6)
    assert replay(script, [(51, DISK)]*3, 2*MEMORY) == (0, 3)
    assert replay(script, [(51, DISK)]*900, 2*MEMORY-1) == (2, 900)
    assert replay(script, [(46, DISK-1)]*900, PHYSICAL) == (2, 900)
    assert replay(script, [], bad_digest=True) == (1, 0)


if __name__ == "__main__":
    samples = [(45, DISK)]*9 + [(46, DISK)]*3
    if len(sys.argv) > 1:
        observed = [line.split() for line in Path(sys.argv[1]).read_text().splitlines()]
        samples = [(int(row[1]), int(row[3])) for row in observed[:900]]
    if len(sys.argv) > 2:
        for name in ("ready.py", "admission-ready.py"):
            print(name, replay(Path(sys.argv[2])/name, samples, PHYSICAL))
    else:
        check(HERE / "ready.py", samples)
        for name in ("start.sh", "resume.sh"):
            with TemporaryDirectory() as tmp:
                guard = Path(tmp)/"prepared-r1/startup-guard.json"
                guard.parent.mkdir()
                guard.write_text("closed")
                result = subprocess.run(["bash", str(HERE/name)], env=dict(os.environ,z=tmp), timeout=3)
                assert result.returncode == 1 and guard.read_text() == "closed"
        print("passed readiness replay, boundary, resets, exhaustion, integrity and closed attempts")
