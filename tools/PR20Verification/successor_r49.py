"""Bind the native group sampler to the verified R48 monitor timeout."""
import hashlib

from materialize import HERE, verify
from successor_r47 import CHANGES, RUN, REVIEW, prepare_inputs
from successor_r48 import UPDATES, OUTCOME as PREVIOUS, SUPERVISOR as PREVIOUS_STOP
from supervisor_source import native_supervisor

OUTCOME = "8806239bb3db8490004b551005d6383514c42db290cc350861ad7cf13724083a"
SUPERVISOR = "3098e34223c2dbbb0a9702faac8d171cd078ba5853e2bead4627dfb6c5105bb3"
ORIGINAL = "85945729aa91f2fa7bf1875c9a1d0dc5ea9dc56686ef0498764648340309a7d2"
NATIVE = "0a703bb7976cc5bd57b07f2d0ea8c22880d5a860312ecda234d13b08081653c5"
NEXT = (
    ("R48", "R49"), ("R47", "R48"), ("r48", "r49"), ("r47", "r48"),
    (PREVIOUS, OUTCOME), (PREVIOUS_STOP, SUPERVISOR),
    ("bytes=15216", "bytes=29967"), ("bytes=3818,sha256=", "bytes=5891,sha256="),
    ("23551479687170", "25974536460721"), ("21128492755456", "23551548206608"),
    (ORIGINAL, NATIVE),
    ("R48 disk floor interruption", "R48 monitor timeout"),
    ("Previous disk floor interruption remains guarded", "Previous monitor timeout remains guarded"),
)


def specialize(sources, run):
    supervisor = run / "supervisor-r4.py"
    verify(supervisor, ORIGINAL)
    sources[supervisor] = native_supervisor(supervisor.read_text())
    if hashlib.sha256(sources[supervisor].encode()).hexdigest() != NATIVE:
        raise ValueError("Unverified native supervisor")
    path = run / "reservation.py"
    marker = "def check_stop(receipt):"
    if sources[path].count(marker) != 1:
        raise ValueError("Missing prior reservation boundary")
    sources[path] = sources[path].split(marker)[0] + (HERE / "r48_stop.py.inc").read_text()

    def replace(name, old, new):
        target = run / name
        if sources[target].count(old) != 1:
            raise ValueError(f"Unexpected {name} boundary for {old}")
        sources[target] = sources[target].replace(old, new)

    replace("prepare_export.py", "outcome['supervisorReason']=='disk-floor-stop'",
            "outcome['supervisorReason']=='supervisor-TimeoutExpired'")
    replace("test_controls.py", "dict(terminal['workerFailure'],detail='other')", "dict(detail='other')")
    replace("test_controls.py", """refuse(lambda:reservation.check_stop(dict(terminal,workerFailure=dict(terminal['workerFailure'],position={}))), 'missing measured input')""",
            """stages=list(terminal['sourceStages'])
stages[2]=dict(stages[2], **{'projection-stage':dict(stages[2]['projection-stage'], candidatePairs=0)})
for key, value in [('phaseWork', {}), ('sourceSummary', {}), ('sourceStages', []), ('sourceStages', stages),
        ('completedSourceObservations', {}), ('exportSummary', {}), ('accounting',
        dict(terminal['accounting'], unknownInnerExtraUpperBound=0))]:
    refuse(lambda:reservation.check_stop(dict(terminal,**{key:value})), 'unverified source '+key)
for key, value in [('innerWork', {}), ('primaryFailure', {}), ('maximumWork', 0), ('lastObservedInnerCursor', 0)]:
    refuse(lambda:reservation.check_supervisor(dict(supervisor,**{key:value})), 'false supervisor '+key)""")


if __name__ == "__main__":
    prepare_inputs(REVIEW.with_name("pr20-r48") / "matched", RUN.with_name("original-export-r49"),
                   REVIEW.with_name("pr20-r49"), RUN.with_name("original-export-r48"),
                   OUTCOME, SUPERVISOR, CHANGES + UPDATES + NEXT, specialize)
