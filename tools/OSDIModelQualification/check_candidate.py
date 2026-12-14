#!/usr/bin/env python3
"""Replay real dynamic references and require rejection of isolated metadata changes."""
from argparse import ArgumentParser, Namespace
from contextlib import redirect_stdout
import copy
import io
from pathlib import Path
from unittest.mock import patch

import dynamic


def check_snapshot(manifest, case, output):
    saved_manifest = output / 'snapshot-manifest.json'
    saved_manifest.write_bytes(manifest.read_bytes())
    candidate = output / 'snapshot-result.json'
    dynamic.BASE.save(candidate, case['reference'])
    original = (dynamic.BASE.digest(saved_manifest), dynamic.BASE.digest(candidate))
    run = dynamic.BASE.run

    def replace_after_admission(*args, **kwargs):
        # Replace only the test copies, at a deterministic point before the real oracle runs.
        saved_manifest.write_bytes(b'{}')
        candidate.write_bytes(b'{"status":"failed"}')
        return run(*args, **kwargs)

    directory = output / 'snapshot'
    with patch.object(dynamic.BASE, 'run', replace_after_admission), redirect_stdout(io.StringIO()):
        dynamic.validate(Namespace(manifest=saved_manifest, case_id=case['id'], candidate=candidate, output=directory))
    receipt = dynamic.read_analysis_json(directory / 'receipt.json')
    if receipt['status'] != 'passed' or (receipt['manifestSHA256'], receipt['candidateSHA256']) != original:
        raise AssertionError('Receipt does not identify the evaluated inputs')


def check(manifest, output):
    cases = dynamic.read_analysis_json(manifest)['cases']
    output.mkdir(parents=True, exist_ok=False)
    checks = []

    def replay(label, candidate, refusal=None):
        path = output / (label + '.json')
        dynamic.BASE.save(path, candidate)
        directory = output / label
        receipt = directory / 'receipt.json'
        try:
            with redirect_stdout(io.StringIO()):
                dynamic.validate(Namespace(manifest=manifest, case_id=case['id'], candidate=path, output=directory))
        except ValueError as error:
            if str(error) != refusal:
                raise
            if receipt.exists() and dynamic.read_analysis_json(receipt)['status'] == 'passed':
                raise AssertionError('Passing receipt for rejected candidate: ' + label)
        else:
            if refusal is not None:
                raise AssertionError('Accepted changed candidate: ' + label)
            result = dynamic.read_analysis_json(receipt)
            if result['status'] != 'passed' or result['candidateSHA256'] != dynamic.BASE.digest(path):
                raise AssertionError('Invalid success receipt: ' + label)
        checks.append({'caseID': case['id'], 'label': label, 'expectedRefusal': refusal})

    for kind in ('ac', 'noise', 'transient'):
        case = next(c for c in cases if c['kind'] == kind and c['expectedOutcome'] == 'passed')
        original = case['reference']
        replay(kind, original)
        for field, value in (('status', 'failed'), ('schema', 'unknown'), ('kind', 'noise' if kind == 'ac' else 'ac')):
            replay(kind + '-' + field, {**original, field: value}, 'Invalid dynamic result identity')
        damaged = copy.deepcopy(original)
        if kind == 'noise':
            check_snapshot(manifest, case, output)
            checks.append({'caseID': case['id'], 'label': 'snapshot', 'expectedRefusal': None})
            damaged['operatingPoint'][0]['unit'] = 'invalid'
            duplicate = copy.deepcopy(original)
            channels = duplicate['points'][0]['channels']
            channels.append(channels[0])
            replay('duplicate-channel', duplicate, 'Duplicate dynamic row identity')
            for field, value in (('index', -1), ('index', False), ('name', 'wrong'), ('residualUnit', 'wrong')):
                changed = copy.deepcopy(original)
                changed['points'][-1]['channels'][0][field] = value
                replay('noise-' + field + '-' + str(value), changed, 'Noise source identity mismatch')
        else:
            damaged['points'][-1]['unknowns'][0]['unit'] = 'invalid'
        replay(kind + '-unit', damaged, 'Dynamic equation identity mismatch')
        if kind == 'transient':
            replay('initialization', {**original, 'initialization': 'wrong'}, 'Transient initialization mismatch')
            truncated = copy.deepcopy(original)
            truncated['points'].pop()
            truncated['acceptedSteps'].pop()
            replay('truncated', truncated, 'Transient candidate stop time mismatch')
    dynamic.BASE.save(output / 'checks.json', checks)
    print(f'{len(checks)} dynamic candidate checks passed.')


if __name__ == '__main__':
    parser = ArgumentParser(description=__doc__)
    parser.add_argument('--manifest', type=Path, required=True)
    parser.add_argument('--output', type=Path, required=True)
    options = parser.parse_args()
    check(options.manifest, options.output)
