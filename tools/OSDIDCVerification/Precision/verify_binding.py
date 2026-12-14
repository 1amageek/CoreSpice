#!/usr/bin/env python3
"""Saved-current and forged-version Native binding controls without point evaluation."""
import argparse
import copy
from dataclasses import replace
import json
import math
from pathlib import Path
import signal
import sys

sys.dont_write_bytecode = True
import artifact as a
import binding
import driver
import replay_artifact as caller


def main():
    signal.alarm(30)
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--artifact', required=True)
    parser.add_argument('--precision-manifest', required=True)
    parser.add_argument('--analysis-manifest', required=True)
    parser.add_argument('--case-id', required=True)
    parser.add_argument('--output', required=True)
    args = parser.parse_args()
    output = Path(args.output).resolve()
    output.mkdir(parents=True, exist_ok=False)
    record, artifact_identity = a.strict_json(args.artifact)
    manifest, manifest_identity = a.strict_json(args.precision_manifest)
    analysis, analysis_identity = a.strict_json(args.analysis_manifest)
    cases = [x for x in analysis['cases'] if x['id'] == args.case_id]
    a.require(len(cases) == 1 and cases[0]['kind'] == 'transient', 'analysis_case')
    case = cases[0]
    point_calls = 0
    original_point = caller.point
    def forbidden_point(*args, **kwargs):
        nonlocal point_calls
        point_calls += 1
        raise AssertionError('binding_control_called_numerical_point')
    caller.point = forbidden_point
    checks = []
    try:
        precision = record['osdiExecution']['precision']
        a.require(precision['algorithmIdentity'] == a.ALGORITHM and precision['solverIdentity'] == binding.SOLVER,
                  'expected_current_saved_binding')
        admitted = a.decode(record, manifest, case)
        checks.append(dict(case='actual-saved-current-binding', passed=True,
                           configurationIdentity=record['configurationIdentity']))

        def reject_request(name, path, value, reason):
            changed = copy.deepcopy(case)
            owner = changed
            for key in path[:-1]:
                owner = owner[key]
            owner[path[-1]] = value
            try:
                a.decode(record, manifest, changed)
            except a.Refusal as error:
                a.require(str(error) == reason, 'unexpected_request_refusal:' + name + ':' + str(error))
                checks.append(dict(case=name, passed=True, reason=str(error)))
            else:
                raise AssertionError('request_corruption_accepted:' + name)

        analysis = case['input']['analysis']
        schedule = ('input', 'analysis', 'steps')
        stop = analysis['steps'][-1]['timeSeconds']
        for label, direction in [('extended', math.inf), ('truncated', 0.0)]:
            reject_request(label, schedule + (-1, 'timeSeconds'), math.nextafter(stop, direction), 'manifest_stop')
        reject_request('missing-steps', schedule, [], 'manifest_schedule')
        reject_request('different-step', schedule + (0, 'timeStepSeconds'),
                       analysis['steps'][0]['timeStepSeconds'] / 2, 'manifest_step')
        reject_request('wrong-kind', ('input', 'analysis', 'kind'), 'ac', 'manifest_analysis')
        reject_request('failed-case', ('expectedOutcome',), 'failed', 'manifest_analysis')
        reject_request('initialization', ('input', 'analysis', 'initialization'),
                       'uic' if analysis['initialization'] == 'operatingPoint' else 'operatingPoint',
                       'manifest_initialization')
        device = case['input']['circuit']['devices'][0]
        first = ('input', 'circuit', 'devices', 0)
        reject_request('other-library', first + ('library',), device['library'] + '-other', 'manifest_library')
        reject_request('other-selector', first + ('descriptorIndex',), device['descriptorIndex'] + 1, 'manifest_descriptor')
        reject_request('previous-state', first + ('previousState',), device['previousState'] + [0], 'manifest_previous_state')
        if analysis['initialization'] == 'operatingPoint':
            initials = case['input']['circuit']['initialUnknowns']
            name = next(key for key in initials if key.startswith('net:'))
            reject_request('initial-net', ('input', 'circuit', 'initialUnknowns', name),
                           math.nextafter(initials[name], math.inf), 'manifest_initial_values')

        def reject(name, changes, reason, outer=None):
            damaged = copy.deepcopy(record)
            damaged['osdiExecution']['precision'].update(changes)
            if outer is not None:
                damaged['solverIdentity'] = outer
            try:
                a.decode(damaged, manifest, case)
            except a.Refusal as error:
                assert str(error) == reason, (name, str(error), reason)
                checks.append(dict(case=name, passed=True, reason=str(error)))
            else:
                raise AssertionError('binding_corruption_accepted:' + name)

        for solver in ('CoreSpice.SparseLU.SwiftCSC.v4', 'CoreSpice.SparseLU.Accelerate.v2',
                       binding.LEGACY_SOLVER, binding.PREVIOUS_SOLVER):
            reject('wrong-solver-' + solver, dict(solverIdentity=solver), 'binding_algorithm_solver', solver)
        for version in ('v2', 'v4', 'v6'):
            algorithm = 'CoreSpice.NativeCPU.OSDI.op-ac-tran-noise.precision.' + version
            reject('unsupported-algorithm-' + version, dict(algorithmIdentity=algorithm), 'precision_algorithm_context')
        reject('crossed-pair', dict(algorithmIdentity=a.HISTORICAL_ALGORITHM), 'binding_algorithm_solver')
        reject('outer-solver', {}, 'outer_solver_mismatch', binding.PREVIOUS_SOLVER)
        reject('changed-legacy-base', dict(legacyBaseDigest='0' * 64), 'native_v6_configuration_mismatch')
        settings = copy.deepcopy(precision['settings'])
        settings['transient']['gradedGridResolution'] = 2
        reject('unbound-graded-grid', dict(settings=settings), 'unsupported_graded_grid')
        settings['transient'] = None
        reject('null-transient-settings', dict(settings=settings), 'malformed_transient_settings')
        models = copy.deepcopy(precision['coldModels'])
        models[0]['simulationParameters'] = [dict(name='gmin', type='real', value=1e-3)]
        reject('unbound-simulation-parameters', dict(coldModels=models), 'unsupported_simulation_parameters')

        # Reframed controls check version binding only. They never establish numerical provenance.
        for solver in (binding.LEGACY_SOLVER, binding.PREVIOUS_SOLVER):
            changes = dict(algorithmIdentity=a.HISTORICAL_ALGORITHM, solverIdentity=solver)
            reject('stale-commitment-' + solver, changes, 'native_v6_configuration_mismatch', solver)
            historical = copy.deepcopy(record)
            historical['solverIdentity'] = solver
            historical_precision = historical['osdiExecution']['precision']
            historical_precision.update(changes)
            historical_identity, _ = binding.expected_identity(replace(admitted, record=historical,
                execution=historical['osdiExecution'], precision=historical_precision))
            assert historical_identity != record['configurationIdentity']
            historical_precision['configurationSHA256'] = historical['configurationIdentity'] = historical_identity
            a.decode(historical, manifest, case)
            checks.append(dict(case='separately-framed-' + solver, passed=True,
                               configurationIdentity=historical_identity, numericalReplay=False))
    finally:
        caller.point = original_point
    assert point_calls == 0
    snapshots = output / 'sources'
    snapshots.mkdir()
    sources = []
    for path in (Path(__file__), Path(a.__file__), Path(binding.__file__), Path(caller.__file__)):
        target = snapshots / path.name
        target.write_bytes(path.read_bytes())
        sources.append(driver.identity(target))
    driver.write_json(output / 'verification.json', dict(schema='corespice.independent-binding-controls.v1',
        status='passed', artifact=artifact_identity, precisionManifest=manifest_identity,
        analysisManifest=analysis_identity, caseID=args.case_id, checks=checks, pointCalls=point_calls,
        sources=sources, scope='Saved current binding and exact version/commitment controls; no numerical replay'))
    print(json.dumps(dict(status='passed', controls=len(checks), pointCalls=point_calls)))


if __name__ == '__main__':
    main()
