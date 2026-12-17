"""Wait for stable resources. The authorized launcher rechecks before exec."""
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import time


def main():
    run = Path(os.environ["z"])
    raw = (run / "prepared-r1/admission.json").read_bytes()
    if hashlib.sha256(raw).hexdigest() != os.environ["a37"]:
        sys.exit("Admission digest mismatch")
    admission = json.loads(raw)
    memory = admission["startAvailableMemoryBytes"]
    disk = admission["startDiskFloorBytes"]
    if (memory, disk) != (16 * 2**30, 11 * 2**30 + 64 * 2**20):
        sys.exit("Unexpected PR20 startup floors")

    physical = int(subprocess.check_output(["/usr/sbin/sysctl", "-n", "hw.memsize"], timeout=3))
    streak = 0
    for _ in range(900):
        pressure = subprocess.check_output(["/usr/bin/memory_pressure", "-Q"], timeout=3)
        match = re.search(rb"System-wide memory free percentage: (\d+)%", pressure)
        if match is None or int(match[1]) > 100:
            sys.exit("Invalid system memory observation")
        percent = int(match[1])
        available = physical * max(0, percent - 1) // 100
        free = shutil.disk_usage(run).free
        print(time.strftime("%FT%T%z"), percent, available, free, flush=True)
        streak = streak + 1 if available >= memory and free >= disk else 0
        if streak >= 3:
            return
        time.sleep(2)
    sys.exit(2)


if __name__ == "__main__":
    main()
