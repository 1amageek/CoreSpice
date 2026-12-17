"""Prepare the successor to the interrupted source check without refunding work."""
from materialize import HERE
from successor_r47 import CHANGES, RUN, REVIEW, prepare_inputs


OUTCOME = "e9aaec026863d8f62b7f2028a264385a1031ac7335e3f1772853fc35d8545537"
SUPERVISOR = "a44ff2f71a4ad5c05d5490cb4c671b01b0a4fd0ee5d1e3d5af2fe7c206539ce8"
UPDATES = (
    ("R47", "R48"), ("R46", "R47"), ("r47", "r48"), ("r46", "r47"),
    ("61c218ee5d87e69f06d4e339da9f6c5388bc4898a5f0b25dac16658c60e90357", OUTCOME),
    ("a8dbed6a612e3ba07d2c8dcbd6c407b80ca781bc1694e7a49efb9fd1cb07878a", SUPERVISOR),
    ("bytes=32639", "bytes=15216"), ("bytes=4096,sha256=", "bytes=3818,sha256="),
    ("21128424218745", "23551479687170"), ("20459940244326", "21128492755456"),
)


def specialize(sources, run):
    path = run / "reservation.py"
    marker = "def check_stop(receipt):"
    if sources[path].count(marker) != 1:
        raise ValueError("Missing prior reservation boundary")
    sources[path] = sources[path].split(marker)[0] + (HERE / "r47_stop.py.inc").read_text()
    tests = run / "test_controls.py"
    old = "position={}))), 'missing measured input')"
    if sources[tests].count(old) != 1:
        raise ValueError("Missing position refusal")
    sources[tests] = sources[tests].replace(old, """position={'consumerStart':1}))), 'invented export position')
for key, value in [('phaseWork', {}), ('sourceSummary', {}), ('completedSourceObservations',
        dict(terminal['completedSourceObservations'], stages=[])), ('accounting',
        dict(terminal['accounting'], unknownInnerExtraUpperBound=0))]:
    refuse(lambda:reservation.check_stop(dict(terminal,**{key:value})), 'unverified partial source '+key)
for key, value in [('innerWork', {}), ('maximumWork', 0), ('lastObservedInnerCursor', 0)]:
    refuse(lambda:reservation.check_supervisor(dict(supervisor,**{key:value})), 'false saved work '+key)""")


if __name__ == "__main__":
    prepare_inputs(REVIEW / "matched", RUN.with_name("original-export-r48"), REVIEW.with_name("pr20-r48"),
                   RUN, OUTCOME, SUPERVISOR, CHANGES + UPDATES, specialize)
