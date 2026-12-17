"""Stage the unchanged R51b projection with a fully charged source interruption."""
from materialize import HERE, verify
from partial_review import interrupted_review, replace_once
from stage_sections import (
    CHANGES, DISK, NATIVE, NEXT, OUTCOME as PRIOR, REVIEW_DIR, RUN, SAVED,
    SUPERVISOR as PRIOR_STOP, UPDATES, WRITER, check_unissued, prepare_inputs, projection,
)

OUTCOME = '5b02e91b432735404b556035d5e01badb6179a0a7ecdeb1be3617084c5e59bb4'
SUPERVISOR = '527ae6b78d106856954bf3989016d68529a4ae061e1aa20bf7d86d798742f41b'
SAMPLES = '6bb80577e7b56e812842a46ad839ba3464b0991107f03a00a66373cbc6c1c1a1'
PREFIX = (
    ('R51', 'R52'), ('R50', 'R51b'), ('r51', 'r52'), ('r50', 'r51b'),
    (PRIOR, OUTCOME), (PRIOR_STOP, SUPERVISOR),
    ('bytes=32833', 'bytes=8750'), ('bytes=4112,sha256=', 'bytes=3822,sha256='),
    ('29470251719747', '31893306754073'), ('28397662181337', '29470320263117'),
)
REVIEW = REVIEW_DIR.with_name('pr20-r52')


def specialize(sources, run):
    projection(sources, run, REVIEW)
    path = run / 'reservation.py'
    marker = 'def check_stop(receipt):'
    if sources[path].count(marker) != 1:
        raise ValueError('Missing prior reservation boundary')
    sources[path] = sources[path].partition(marker)[0] + (HERE / 'r51b_stop.py.inc').read_text()
    review = REVIEW / 'final_check.py'
    sources[review] = interrupted_review(sources[review])
    tests = run / 'test_controls.py'
    text = replace_once(sources[tests], "('savedInnerCursor', None)", "('savedInnerCursor', 1)")
    text = replace_once(text, "stages[2]=dict(stages[2], **{'projection-stage':dict(stages[2]",
                        "stages[0]=dict(stages[0], **{'projection-stage':dict(stages[0]")
    start = text.index("failure = terminal['workerFailure']")
    end = text.index('from ProgramExport import Tables', start)
    sources[tests] = text[:start] + """
for key,value in [('priorCursor',0),('noRefund',False),('completedSupervisorCursor',0),
                  ('supervisorChargedWork',0),('carriedWork',0)]:
    altered = dict(terminal['accounting'], **{key:value})
    refuse(lambda:reservation.check_stop(dict(terminal,accounting=altered)), 'partial source debit '+key)
for key in ('producer-completed-stage','projection-stage'):
    partial = [dict(row) for row in terminal['sourceStages']]
    partial[1][key] = partial[0][key]
    refuse(lambda:reservation.check_stop(dict(terminal,sourceStages=partial)), 'invented stage '+key)
""" + text[end:]


def stage():
    check_unissued(RUN.with_name('original-export-r51'))
    prior = RUN.with_name('original-export-r51b')
    verify(prior / 'supervisor-r4.py', NATIVE)
    verify(prior / 'attempt-r1/actual-original-export.samples.jsonl', SAMPLES)
    verify(prior / 'projected/Tables.py', WRITER)
    prepare_inputs(REVIEW_DIR / 'matched', RUN.with_name('original-export-r52'), REVIEW, prior,
                   OUTCOME, SUPERVISOR, CHANGES + UPDATES + NEXT + DISK + SAVED + PREFIX, specialize)


if __name__ == '__main__':
    stage()
