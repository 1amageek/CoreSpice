"""Bind the reviewed projection to the terminal R46 disk-floor receipt."""
import argparse
import ast
import hashlib
import json
from pathlib import Path
import shutil

from materialize import HERE, ROOT, verify
from rehearse import BASE, REFERENCE, write_inputs

OUTCOME = "61c218ee5d87e69f06d4e339da9f6c5388bc4898a5f0b25dac16658c60e90357"
SUPERVISOR = "a8dbed6a612e3ba07d2c8dcbd6c407b80ca781bc1694e7a49efb9fd1cb07878a"
PRIOR_POST = "f26f02e4018f66562d4f3032ba76970d843f2c6712087141a17def584c361c66"
PROJECTION = "be5fbbd879b7f07d97189350b0e2a0915a266af55d0128e550907cced2ef6cdd"
RUN = BASE / "original-export-r47"
REVIEW = ROOT / ".verification/runs/20261214-review/pr20-r47"

# Exact literals in the R45 → R46 controls. Each expected fact must occur.
CHANGES = (
    ("R46", "R47"), ("R45", "R46"), ("r46", "r47"), ("r45", "r46"),
    ("c622fab68fd6958572d2929e47dcf745a59759b52521899cdfb1f5efbaf95c85", OUTCOME),
    ("f3fbc8757219071daaf647d3b4dc96a64c25714604634bc190f61b6df52593ee", SUPERVISOR),
    ("bytes=32611", "bytes=32639"), ("bytes=4101", "bytes=4096"),
    ("==61076", "==81991"), ("20459871722754", "21128424218745"),
    ("20122945263548", "20459940244326"), ("20459809030871", "21128348722191"),
    ("20459819971198", "21128372017406"), ("20262934280261", "20599929260018"),
    ("20454068759458", "20791063739215"), ("196974717157", "528519427699"),
    ("pos.get('_compile_bound_stages.number')==0", "pos.get('_compile_bound_stages.number')==2"),
    ("pos.get('emit_occurrence.at')==37902", "pos.get('emit_occurrence.at')==323635"),
    ("pos.get('_compile_bound_stages.source')==2890", "pos.get('_compile_bound_stages.source')==49686"),
)


def stage(matched):
    prepare_inputs(matched, RUN, REVIEW, REFERENCE, OUTCOME, SUPERVISOR, CHANGES)


def prepare_inputs(matched, run, review, reference, outcome, supervisor, changes, specialize=None):
    for path in (run, review):
        if path.resolve() != path or path.exists() or path.is_symlink():
            raise FileExistsError(path)
    verify(reference / "outcome-metadata-r1.json", outcome)
    verify(reference / "attempt-r1/actual-original-export.json", supervisor)
    verify(HERE / "candidate.sha256", PROJECTION)
    fixtures = json.loads((HERE / "r46.json").read_bytes())["fixtures"]
    for name, digest in fixtures.items():
        verify(matched / name, digest)
    write_inputs(run, review)
    for name, digest in fixtures.items():
        destination = review / "matched" / name
        destination.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(matched / name, destination)
        verify(destination, digest)
    post = run / "post_export.py"
    verify(post, PRIOR_POST)
    files = [run / (name + ".py") for name in (
        "post_export", "prepare_export", "archive_review", "reservation", "run_export", "test_controls"
    )] + [review / (name + ".py") for name in ("final_check", "monitor", "verify")]
    sources = {p: p.read_text() for p in files}
    for old, new in changes:
        if not any(old in text for text in sources.values()):
            raise ValueError(f"Missing predecessor fact {old}")
        sources = {p: text.replace(old, new) for p, text in sources.items()}
    if specialize is not None:
        specialize(sources, run)
    launch = run / "prepare_export.py"
    if sources[launch].count(PRIOR_POST) != 1:
        raise ValueError("Unexpected post-check binding")
    digest = hashlib.sha256(sources[post].encode()).hexdigest()
    sources[launch] = sources[launch].replace(PRIOR_POST, digest)
    for path, text in sources.items():
        ast.parse(text)
        path.write_text(text)
    verify(post, digest)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("matched", type=Path)
    stage(parser.parse_args().matched)
