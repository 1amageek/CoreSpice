#!/usr/bin/env python3
"""Exercise replay admission with saved lane records and one change at a time."""
import argparse
from pathlib import Path

import driver


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--inputs', required=True, type=Path)
    args = parser.parse_args()
    inputs = driver.read(args.inputs)
    driver.require(len(inputs['cases']) == 4, 'case_count')
    checks = 0
    for case in inputs['cases']:
        directory = Path(case['directory'])
        records = [driver.read(directory / (name + '.json')) for name in ('api', 'batch', 'prepared')]
        driver.check_lanes(records, case)
        for index, record in enumerate(records):
            for field, value, expected in (
                ('status', 'failed', 'incomplete_lane'),
                ('solverIdentity', 'changed', 'lane_identity_disagreement'),
                ('configurationIdentity', 'changed', 'lane_identity_disagreement'),
                ('sourceInputIdentity', 'changed', 'lane_identity_disagreement'),
                ('osdiModels', [], 'lane_identity_disagreement'),
                ('osdiExecution', {}, 'lane_candidate_disagreement'),
            ):
                damaged = records.copy()
                damaged[index] = {**record, field: value}
                try:
                    driver.check_lanes(damaged, case)
                except ValueError as error:
                    driver.require(str(error) == expected + ':' + case['id'], 'unexpected_refusal:' + str(error))
                    checks += 1
                else:
                    raise RuntimeError(f"Accepted changed {field} in lane {index} for {case['id']}")
    print(f'{checks} lane refusals passed without point evaluation.')


if __name__ == '__main__':
    main()
