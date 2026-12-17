"""Stage an isolated successor with the checked anonymous section writer."""
import argparse
from pathlib import Path

from materialize import verify
from section_source import section_writer
from successor_r51 import (
    CHANGES, DISK, NATIVE, NEXT, OUTCOME, REVIEW, RUN, SAMPLES, SAVED,
    SUPERVISOR, UPDATES, prepare_inputs, specialize,
)

BASELINE = "3ea7a33c029cceaf2d5aebdb5b4e1d5ab09ecd12f50ebe65cda835180d5ea92e"
WRITER = "2d40425602082e3cf4c7e20f2bb99b562dc2b8fcc697c0823a3a5fd5c5590930"
EXCLUDED = ('prepared-r1', 'attempt-r1', 'outcome-metadata-r1.json')
REVIEW_DIR = REVIEW.with_name('pr20-r51b')


def check_unissued(other):
    for name in EXCLUDED:
        path = other / name
        try:
            path.lstat()
        except FileNotFoundError:
            continue
        raise FileExistsError(path)


def change(text, old, new):
    if text.count(old) != 1:
        raise ValueError(f'Unexpected projection boundary {old!r}')
    return text.replace(old, new)


def projection(sources, run, review=REVIEW_DIR):
    specialize(sources, run)
    tables = run / 'projected/Tables.py'
    verify(tables, BASELINE)
    tables.write_bytes(section_writer(tables.read_bytes()))
    verify(tables, WRITER)
    for path in (run / 'placement.py', review / 'checkpoint.sha256'):
        path.write_text(change(path.read_text(), BASELINE, WRITER))

    history = run / 'reservation.py'
    marker = 'def check_history():'
    sources[history] = change(sources[history], marker, marker + f"""
    for name in {EXCLUDED!r}:
        history.require_missing(HERE.parent/'original-export-r51'/name)""")

    controls = run / 'test_controls.py'
    gate = "check(shutil.disk_usage('.').free>=11878268928,'startup disk precondition')"
    body = change(sources[controls], gate, '')
    # A rejected attempt can still diagnose the projection before admission.
    sources[controls] = change(body, 'pins={}', f"""
from ProgramExport import Tables
check(PROJECTED_PINS['Tables.py'] == '{WRITER}', 'anonymous writer identity')
with patch.object(Tables, '__file__', str(prior/'projected/Tables.py')):
    refuse(check_projection, 'stale table writer')
check_projection()
print('pre-admission checks', len(cases), 'no startup authorization', flush=True)
{gate}
pins={{}}""")


def stage(matched):
    check_unissued(RUN.with_name('original-export-r51'))
    prior = RUN.with_name('original-export-r50')
    verify(prior / 'supervisor-r4.py', NATIVE)
    verify(prior / 'attempt-r1/actual-original-export.samples.jsonl', SAMPLES)
    verify(matched.parent / 'candidate/Tables.py', WRITER)
    prepare_inputs(matched, RUN.with_name('original-export-r51b'), REVIEW_DIR, prior,
                   OUTCOME, SUPERVISOR, CHANGES + UPDATES + NEXT + DISK + SAVED +
                   (('R51', 'R51b'), ('r51', 'r51b')), projection)


if __name__ == '__main__':
    args = argparse.ArgumentParser()
    args.add_argument('matched', type=Path)
    stage(args.parse_args().matched)
