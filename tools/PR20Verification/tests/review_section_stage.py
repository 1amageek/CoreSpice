"""Read back both never-started successors and test their launch exclusion."""
import hashlib
import json
from pathlib import Path
import sys
import tempfile
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from stage_sections import BASELINE, EXCLUDED, REVIEW_DIR, RUN, WRITER, check_unissued
from successor_r51 import OUTCOME, SUPERVISOR, SAMPLES, NATIVE, verify

if not __debug__:
    raise RuntimeError("Assertions required")
old = RUN.with_name("original-export-r51")
new = RUN.with_name("original-export-r51b")
source = RUN.with_name("original-export-r50")
check_unissued(old)
check_unissued(new)
sys.path.insert(0, str(new))
import prepare_export as launch
import reservation
from Budget import Refusal
from placement import PROJECTED_PINS, check_projection, require_environment

require_environment()
verify(source / "outcome-metadata-r1.json", OUTCOME)
verify(source / "attempt-r1/actual-original-export.json", SUPERVISOR)
verify(source / "attempt-r1/actual-original-export.samples.jsonl", SAMPLES)
verify(new / "supervisor-r4.py", NATIVE)
verify(new / "post_export.py", launch.POST_SHA)
prior = json.loads((source / "outcome-metadata-r1.json").read_bytes())
supervisor = json.loads((source / "attempt-r1/actual-original-export.json").read_bytes())
assert supervisor["accountingCursor"] + prior["postWork"] == prior["continuationCursor"]
assert prior["continuationCursor"] == reservation.FINAL == launch.PRIOR == 29470251719747
launch.check_terminal(prior)
reservation.check_supervisor(supervisor)
check_projection()
assert len(PROJECTED_PINS) == 11
assert PROJECTED_PINS["Tables.py"] == WRITER
verify(old / "projected/Tables.py", BASELINE)
for name, digest in PROJECTED_PINS.items():
    verify(new / "projected" / name, digest)
    if name != "Tables.py":
        verify(old / "projected" / name, digest)
rows = (REVIEW_DIR / "checkpoint.sha256").read_text().splitlines()
assert len(rows) == 11
assert {name: digest for digest, name in (line.split() for line in rows)} == {
    'candidate/' + name: digest for name, digest in PROJECTED_PINS.items()}
for case in ('cut/direct', 'cut/implicit', 'join/direct', 'join/implicit', 'connected', 'phi'):
    artifact = Path(case) / 'fixture.program'
    expected = REVIEW_DIR.parent / 'pr20-r50' / artifact
    verify(REVIEW_DIR / 'matched' / artifact, hashlib.sha256(expected.read_bytes()).hexdigest())

reservation.check_history()
with tempfile.TemporaryDirectory(dir=REVIEW_DIR) as scratch:
    sibling = Path(scratch) / old.name
    sibling.mkdir()
    with patch.object(reservation, 'HERE', Path(scratch) / new.name):
        reservation.check_history()
        for name in EXCLUDED:
            marker = sibling / name
            marker.touch()
            try:
                reservation.check_history()
            except Refusal as error:
                assert error.code == 'predecessor' and str(marker) in str(error)
            else:
                raise AssertionError(f'Accepted existing sibling {name}')
            marker.unlink()
check_unissued(new)
print('R50 saved charge verified, 11 projection pins, one writer change, six identical fixtures, three sibling exclusions')
