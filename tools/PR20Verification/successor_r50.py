"""Prepare a fresh export after the verified R49 disk interruption."""
from materialize import HERE, verify
from successor_r47 import CHANGES, RUN, REVIEW, prepare_inputs
from successor_r48 import UPDATES
from successor_r49 import NEXT, NATIVE, OUTCOME as PRIOR, SUPERVISOR as PRIOR_STOP, specialize as native_inputs

OUTCOME = "0c6dd09bfbea7fc3a636dcd25458b9f56b0efdf084f1870df016f00b511cedf7"
SUPERVISOR = "2fa283ba2945e5579b36a8802ae0b620195c9fdd450b4e2b9f46db3d827f7420"
SAMPLES = "4c941b25b22937e1ff317a6056960892b165289e2560bec7735e4fec93ba749d"
DISK = (
    ("R49", "R50"), ("R48", "R49"), ("r49", "r50"), ("r48", "r49"),
    (PRIOR, OUTCOME), (PRIOR_STOP, SUPERVISOR),
    ("bytes=29967", "bytes=29980"), ("bytes=5891,sha256=", "bytes=3834,sha256="),
    ("25974536460721", "28397593644320"), ("23551548206608", "25974604999817"),
    ("R49 monitor timeout", "R49 disk floor interruption"),
    ("Previous monitor timeout remains guarded", "Previous disk floor interruption remains guarded"),
)


def specialize(sources, run):
    native_inputs(sources, run)
    launch = run / "prepare_export.py"
    previous = "outcome['supervisorReason']=='supervisor-TimeoutExpired'"
    if sources[launch].count(previous) != 1:
        raise ValueError("Missing prior stop")
    sources[launch] = sources[launch].replace(previous, "outcome['supervisorReason']=='disk-floor-stop'")
    path = run / "reservation.py"
    # The full source projection checks are unchanged. Only substitute the
    # closed predecessor's facts, never the live supervisor or final review.
    header, marker, checks = sources[path].partition("def check_stop(receipt):")
    if not marker or not checks:
        raise ValueError("Missing prior receipt checks")
    for old, new, count in (
        ("supervisor-TimeoutExpired", "disk-floor-stop", 2),
        ("preserved monitor failure", "preserved disk stop", 1),
        ("23551548206608", "25974604999817", 1),
        ("2282839713608", "2282839667510", 1),
        ("25974484289491", "28397541082700", 2),
        ("52171230", "52561620", 1),
        ("23691497398578", "26114554237885", 1),
        ("25974337112186", "28397393905395", 1),
        ("""type(failure) is dict and failure.get('error') == 'TimeoutExpired'
            and "'/bin/ps', '-g', '41595'" in failure['detail']""",
         """failure is None and record['supervisor']['sha256'] == SUPERVISOR_SHA
            and record['sampleCount'] == 61241""", 1),
        ("41595", "34202", 1), ("Reaped R48", "Reaped R49", 1),
    ):
        if checks.count(old) != count:
            raise ValueError(f"Unexpected receipt boundary for {old}")
        checks = checks.replace(old, new)
    sources[path] = header + marker + checks
    tests = run / "test_controls.py"
    old = "('primaryFailure', {})"
    if sources[tests].count(old) != 1:
        raise ValueError("Missing native monitor test")
    sources[tests] = sources[tests].replace(old, old + """, ('sampleCount', 0),
        ('ownedPGID', 1), ('supervisor', dict(supervisor['supervisor'], sha256='0'*64))""")


if __name__ == "__main__":
    reference = RUN.with_name("original-export-r49")
    verify(reference / "supervisor-r4.py", NATIVE)
    verify(reference / "attempt-r1/actual-original-export.samples.jsonl", SAMPLES)
    prepare_inputs(REVIEW.with_name("pr20-r49") / "matched", RUN.with_name("original-export-r50"),
                   REVIEW.with_name("pr20-r50"), reference, OUTCOME, SUPERVISOR,
                   CHANGES + UPDATES + NEXT + DISK, specialize)
