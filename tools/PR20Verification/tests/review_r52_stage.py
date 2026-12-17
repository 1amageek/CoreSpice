"""Check R52 staging, prior evidence, source identities and admission exclusion."""
from pathlib import Path
import json
import sys
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import successor_r52 as stage
from stage_sections import check_unissued
from materialize import verify

if not __debug__:
    raise RuntimeError('Assertions required')
prior = stage.RUN.with_name('original-export-r51b')
run = stage.RUN.with_name('original-export-r52')
check_unissued(run)
sys.path.insert(0, str(run))
import prepare_export as launch
import reservation
from placement import check_projection, require_environment, PROJECTED_PINS

require_environment()
check_projection()
assert len(PROJECTED_PINS) == 11
assert PROJECTED_PINS['Tables.py'] == stage.WRITER
for name, digest in PROJECTED_PINS.items():
    verify(run / 'projected' / name, digest)
    verify(prior / 'projected' / name, digest)
verify(run / 'post_export.py', launch.POST_SHA)
verify(run / 'supervisor-r4.py', stage.NATIVE)
assert reservation.FINAL == launch.PRIOR == 31893306754073
assert launch.CUMULATIVE_PREDECESSOR == prior
for path, expected in [(prior / 'outcome-metadata-r1.json', stage.OUTCOME),
                       (prior / 'attempt-r1/actual-original-export.json', stage.SUPERVISOR),
                       (prior / 'attempt-r1/actual-original-export.samples.jsonl', stage.SAMPLES)]:
    verify(path, expected)
terminal = json.loads((prior / 'outcome-metadata-r1.json').read_bytes())
supervisor = json.loads((prior / 'attempt-r1/actual-original-export.json').read_bytes())
launch.check_terminal(terminal)
reservation.check_supervisor(supervisor)
assert supervisor['maximumWork'] + terminal['postWork'] == launch.PRIOR
assert stage.REVIEW.joinpath('checkpoint.sha256').read_bytes() == stage.REVIEW_DIR.joinpath('checkpoint.sha256').read_bytes()
for case in ('cut/direct', 'cut/implicit', 'join/direct', 'join/implicit', 'connected', 'phi'):
    program = Path(case) / 'fixture.program'
    assert (stage.REVIEW / 'matched' / program).read_bytes() == (stage.REVIEW_DIR / program).read_bytes()
with patch.object(stage, 'SAMPLES', '0'*64), patch.object(stage, 'prepare_inputs') as write:
    try:
        stage.stage()
    except ValueError as error:
        assert 'Identity mismatch' in str(error)
    else:
        raise AssertionError('Accepted modified prior samples')
    write.assert_not_called()
try:
    stage.stage()
except FileExistsError as error:
    assert str(error) == str(run)
else:
    raise AssertionError('Restaged an existing run')
check_unissued(run)
print('R51b full debit, 11 pins, six programs, modified sample and duplicate staging refusal verified')
