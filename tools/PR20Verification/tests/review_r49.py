"""Replay the closed R49 disk stop without changing any archived file."""
from contextlib import redirect_stdout
import io
import json
import os
from pathlib import Path
import sys
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from successor_r47 import CHANGES, HERE, RUN, REVIEW, verify
from successor_r48 import UPDATES
from successor_r49 import NEXT

OUTCOME = "0c6dd09bfbea7fc3a636dcd25458b9f56b0efdf084f1870df016f00b511cedf7"
SUPERVISOR = "2fa283ba2945e5579b36a8802ae0b620195c9fdd450b4e2b9f46db3d827f7420"
SAMPLES = "4c941b25b22937e1ff317a6056960892b165289e2560bec7735e4fec93ba749d"
ADMISSION = "6b1a2d51f9932e24017fa67eb07555daec20878b60d000defb3619ace21e4fdc"


def replay():
    if not __debug__:
        raise RuntimeError("Assertions required")
    run = RUN.with_name("original-export-r49")
    review = REVIEW.with_name("pr20-r49")
    verify(run / "outcome-metadata-r1.json", OUTCOME)
    verify(run / "attempt-r1/actual-original-export.json", SUPERVISOR)
    verify(run / "attempt-r1/actual-original-export.samples.jsonl", SAMPLES)
    source = HERE / "review/final_check.py"
    text = source.read_text()
    for old, new in CHANGES + UPDATES + NEXT:
        text = text.replace(old, new)
    code = compile(text, str(source), "exec")
    with patch.dict(os.environ, z=str(run), v=str(RUN.with_name("original-export-r48")), r=str(review),
                    d=str(review / "matched"), group37="34202", a37=ADMISSION):
        exec(code, {})
        original = json.loads
        for key, value in [("phaseWork", {}), ("workerFailure", {}), ("sourceSummary", None),
                           ("sourceStages", []), ("exportSummary", {}), ("SDKRuns", 1),
                           ("supervisorReason", "supervisor-TimeoutExpired"), ("continuationCursor", 0),
                           ("primaryFailure", {"error": "TimeoutExpired"}), ("diskFloorBytes", 1),
                           ("cleanupSignals", []), ("savedInnerCursor", 1), ("sampleCount", 1),
                           ("sampledGroupPeakRSSBytes", 1), ("freeBytes", 2**40)]:
            def load(data):
                obj = original(data)
                if isinstance(obj, dict) and key in obj and (
                        obj.get("ownedPGID") == 34202 or obj.get("group") == 34202 or
                        (obj.get("continuationCursor") == 28397593644320 and "accounting" in obj)):
                    obj[key] = value
                if key == "exportSummary" and isinstance(obj, dict) and obj.get("continuationCursor") == 28397593644320:
                    obj[key] = value
                return obj

            with patch.object(json, "loads", load), redirect_stdout(io.StringIO()):
                try:
                    exec(code, {})
                except AssertionError:
                    continue
                raise AssertionError(f"Accepted false {key}")
        print("Rejected fifteen false interrupted export claims")


if __name__ == "__main__":
    replay()
