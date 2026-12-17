"""Prepare the original export after the measured R50 interruption."""
from materialize import HERE, verify
from successor_r47 import CHANGES, RUN, REVIEW, prepare_inputs
from successor_r48 import UPDATES
from successor_r49 import NEXT, NATIVE, specialize as native_inputs
from successor_r50 import DISK, OUTCOME as PRIOR, SUPERVISOR as PRIOR_STOP

OUTCOME = "1362ce9fb0621197770b4fa7c74888f393e1158c38ff8ac65cdfde0519f7ed61"
SUPERVISOR = "66bfc6f8c55826f04fb5c8e0b3dab3eca79f539111ff9e8c47cdb902c2b7a9f3"
SAMPLES = "9ffdb4df6791cfc5da87ad6d2e0506bb8d8e07f4cbafcbfc3f49864f6d98538c"
SAVED = (
    ("R50", "R51"), ("R49", "R50"), ("r50", "r51"), ("r49", "r50"),
    (PRIOR, OUTCOME), (PRIOR_STOP, SUPERVISOR),
    ("bytes=29980", "bytes=32833"), ("bytes=3834,sha256=", "bytes=4112,sha256="),
    ("28397593644320", "29470251719747"), ("25974604999817", "28397662181337"),
)


def specialize(sources, run):
    native_inputs(sources, run)
    launch = run / "prepare_export.py"
    stop = "outcome['supervisorReason']=='supervisor-TimeoutExpired'"
    if sources[launch].count(stop) != 1:
        raise ValueError("Missing previous stop boundary")
    sources[launch] = sources[launch].replace(stop, "outcome['supervisorReason']=='disk-floor-stop'")
    path = run / "reservation.py"
    marker = "def check_stop(receipt):"
    if sources[path].count(marker) != 1:
        raise ValueError("Missing previous reservation boundary")
    sources[path] = sources[path].partition(marker)[0] + (HERE / "r50_stop.py.inc").read_text()
    tests = run / "test_controls.py"
    old = "('primaryFailure', {})"
    if sources[tests].count(old) != 1:
        raise ValueError("Missing native monitor test")
    sources[tests] = sources[tests].replace(old, old + """, ('sampleCount', 0),
        ('ownedPGID', 1), ('supervisor', dict(supervisor['supervisor'], sha256='0'*64)),
        ('supervisorChargedWork', 0), ('savedInnerCursor', None)""")
    insertion = "pins={}"
    if sources[tests].count(insertion) != 1:
        raise ValueError("Missing test pinning boundary")
    cases = """
failure = terminal['workerFailure']
for key in ('consumerStart', 'check_occurrences.at', 'check_occurrences.count',
            'check_occurrences.stage', 'check_occurrences.function'):
    changed = dict(failure, position=dict(failure['position'], **{key:0}))
    refuse(lambda:reservation.check_stop(dict(terminal,workerFailure=changed)), 'altered position '+key)
"""
    sources[tests] = sources[tests].replace(insertion, cases + insertion)


if __name__ == "__main__":
    prior = RUN.with_name("original-export-r50")
    verify(prior / "supervisor-r4.py", NATIVE)
    verify(prior / "attempt-r1/actual-original-export.samples.jsonl", SAMPLES)
    prepare_inputs(REVIEW.with_name("pr20-r50") / "matched", RUN.with_name("original-export-r51"),
                   REVIEW.with_name("pr20-r51"), prior, OUTCOME, SUPERVISOR,
                   CHANGES + UPDATES + NEXT + DISK + SAVED, specialize)
