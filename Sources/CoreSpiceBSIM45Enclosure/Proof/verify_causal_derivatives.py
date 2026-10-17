"""Conditional J1 smooth-box proof; point G/C and finite differences are differential challenges only."""
from pathlib import Path
from fractions import Fraction
from decimal import Decimal, localcontext
import argparse
import hashlib
import json
import math
import os
import signal
import struct
import subprocess
import sys
import time
sys.dont_write_bytecode = True
import verify_causal_values as values

HERE = Path(__file__).resolve().parent
COMPONENT, POINT, TOOLCHAIN = values.COMPONENT, values.POINT, values.TOOLCHAIN


def sanitizer_probe(out, compile_flags):
    source = out / 'sanitizer-overflow-probe.cpp'
    source.write_text('#include <climits>\nint main(int argc,char**){volatile int maximum=INT_MAX;'
                      'volatile int result=maximum+argc;return result==42;}\n')
    binary = out / 'sanitizer-overflow-probe'
    receipt = {'status': 'running', 'sourceSHA256': values.sha(source), 'commands': []}
    try:
        _, compiled = values.run([TOOLCHAIN / 'clang++', *compile_flags, source, '-o', binary],
                                 out, 'sanitizer-probe-compile', 15)
        receipt['commands'].append(compiled); receipt['binarySHA256'] = values.sha(binary)
        started = time.monotonic()
        child = subprocess.Popen([str(binary)], stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                                 text=True, start_new_session=True)
        timed_out = False
        try:
            stdout, stderr = child.communicate(timeout=10)
        except subprocess.TimeoutExpired:
            timed_out = True; os.killpg(child.pid, signal.SIGKILL)
            stdout, stderr = child.communicate()
        assert len(stdout.encode()) + len(stderr.encode()) <= 1024**2, 'Probe output bound'
        (out / 'sanitizer-probe-runtime.stdout').write_text(stdout)
        (out / 'sanitizer-probe-runtime.stderr').write_text(stderr)
        receipt['commands'].append({'command': [str(binary)], 'exitCode': child.returncode,
                                    'timeout': timed_out, 'seconds': time.monotonic() - started})
        receipt['stdoutSHA256'] = values.sha(out / 'sanitizer-probe-runtime.stdout')
        receipt['stderrSHA256'] = values.sha(out / 'sanitizer-probe-runtime.stderr')
        assert not timed_out and child.returncode != 0, 'UBSan must halt with nonzero status'
        assert 'signed integer overflow' in stderr, 'Expected UBSan signed-overflow diagnostic'
        assert values.sha(source) == receipt['sourceSHA256']
        receipt['status'] = 'passed'
        return receipt
    except BaseException as error:
        receipt.update(status='failed', error=repr(error)); raise
    finally:
        (out / 'sanitizer-probe-receipt.json').write_text(json.dumps(receipt, indent=2) + '\n')


def exact(bits):
    number = struct.unpack('>d', int(bits, 16).to_bytes(8, 'big'))[0]
    assert math.isfinite(number), 'Nonfinite emitted endpoint'
    return Fraction(number)


def parse_matrix(tokens):
    assert len(tokens) == 338
    matrix = [(exact(tokens[i]), exact(tokens[i + 1])) for i in range(0, 338, 2)]
    assert all(lo <= hi for lo, hi in matrix)
    return matrix


def inspect(stdout, baseline):
    lines = stdout.splitlines()
    regression = [line for line in lines if line.startswith(('ENCLOSURE ', 'RESULT '))
                  and not line.startswith('RESULT derivative-')]
    old = {line.split()[1] + ':' + line.split()[0]: line for line in baseline.splitlines()
           if line.startswith(('ENCLOSURE ', 'RESULT '))}
    assert len(regression) == 32, 'All 16 value cases must replay'
    for line in regression:
        assert old[line.split()[1] + ':' + line.split()[0]] == line, 'Value bits/work/replays/boxes/peak changed: ' + line.split()[1]
    matrices = {}
    topologies = {}
    value_records = {}
    finite_differences = []
    for line in lines:
        tokens = line.split()
        if line.startswith(('DI ', 'DQ ')):
            matrices[(tokens[0], tokens[1])] = parse_matrix(tokens[2:])
        elif line.startswith('RESULT derivative-'):
            topologies[tokens[1][len('derivative-'):]] = [int(x) for x in tokens[3:12]]
            value_records[tokens[1][len('derivative-'):]] = line.split(' ', 2)[2]
        elif line.startswith('FD '):
            finite_differences.append(tokens)
    assert len(matrices) == 12 and len(topologies) == 6
    for label, record in value_records.items():
        if label.endswith('-reused-after-refusal'):
            assert record == value_records[label[:-len('-reused-after-refusal')]], 'Reused output value bits differ'
    summaries = []
    for (kind, label), matrix in matrices.items():
        topology = topologies[label]
        count, charge = topology[0], topology[-1]
        active = [i for i in range(1, count + 1) if i != charge]
        inactive = set(range(13)) - set(active)
        for row in range(13):
            lo = sum((matrix[row * 13 + col][0] for col in active), Fraction())
            hi = sum((matrix[row * 13 + col][1] for col in active), Fraction())
            assert lo <= 0 <= hi, f'Gauge identity {kind} {label} row={row}'
        for col in range(13):
            lo = sum((matrix[row * 13 + col][0] for row in range(13)), Fraction())
            hi = sum((matrix[row * 13 + col][1] for row in range(13)), Fraction())
            assert lo <= 0 <= hi, f'Conservation identity {kind} {label} col={col}'
        for row in range(13):
            for col in range(13):
                if row in inactive or col in inactive:
                    assert matrix[row * 13 + col] == (0, 0), f'Unused seed/output {kind} {label} {row},{col}'
        summaries.append({'kind': kind, 'label': label, 'activeBiasCoordinates': active,
                          'gaugeAndConservation': 'Exact rational endpoint sums contain zero',
                          'unusedRowsAndColumns': 'Exact zero'})
    analytic_mismatches = 0
    max_fd_change = 0.0
    for tokens in finite_differences:
        _, label, kind, row, col, coarse, fine, analytic, tolerance = tokens
        coarse, fine, analytic, tolerance = map(float.fromhex, (coarse, fine, analytic, tolerance))
        assert all(map(math.isfinite, (coarse, fine, analytic, tolerance))) and tolerance >= 0
        interval = matrices[('DQ' if int(kind) else 'DI', label)][int(row) * 13 + int(col)]
        # This tolerance is a numerical challenge, not a certified finite-difference remainder.
        assert Fraction(fine) + Fraction(tolerance) >= interval[0] and Fraction(fine) - Fraction(tolerance) <= interval[1]
        analytic_mismatches += not (interval[0] <= Fraction(analytic) <= interval[1])
        max_fd_change = max(max_fd_change, abs(fine - coarse))
    vd_records = [line.split() for line in lines if line.startswith('VD ')]
    assert len(vd_records) == 32
    assert 'VDUPPER overlapFalse=1 premiseRefusals=7 unrelatedStrict=1' in stdout
    samples = [[0], [-.75], [.75], [-.25, 0, .25]]
    with localcontext() as context:
        context.prec = 100
        for tokens in vd_records:
            _, case, form, observable, *bits = tokens
            assert int(form) in [0, 1]
            intervals = [(exact(bits[n]), exact(bits[n + 1])) for n in range(0, 6, 2)]
            for sample in samples[int(case)]:
                t, a, delta = Decimal(sample), Decimal(1), Decimal('.25')
                s = (t * t + 4 * delta * a).sqrt()
                f = a - (t + s) / 2
                ft, fa = -(1 + t / s) / 2, 1 - delta / s
                ftt, fta, faa = -2 * delta * a / s**3, delta * t / s**3, 2 * delta**2 / s**3
                if int(observable) == 0:
                    expected = [f, ft, fa]
                else:
                    j = int(observable) - 1
                    da = [Decimal(2), Decimal('.25'), Decimal('-.5')][j]
                    drain = Decimal(1 if j == 1 else 0)
                    expected = [da * (fa + ft) - drain * ft,
                                da * (fta + ftt) - drain * ftt,
                                da * (faa + fta) - drain * fta]
                for (lo, hi), reference in zip(intervals, expected):
                    assert lo <= Fraction(reference) <= hi, f'Independent Vdseff closed form case={case} form={form} observable={observable}'
        difference_records = [line.split() for line in lines if line.startswith('VDDIFF ')]
        assert len(difference_records) == 4
        assert 'VDDIFF_GUARDS premiseRefusals=7 emptyIntersection=1 valueModeIdentity=1' in stdout
        def difference(a, d, delta):
            a, d, delta = [Decimal(x.numerator) / Decimal(x.denominator) for x in [a, d, delta]]
            return (((a-d-delta)**2+4*delta*a).sqrt()-(a-d+delta))/2
        for tokens in difference_records:
            _, case, *bits = tokens
            a, d, delta, original, refined = [(exact(bits[n]), exact(bits[n+1])) for n in range(0,10,2)]
            assert original[0] <= refined[0] <= refined[1] <= original[1]
            minimum = Fraction(difference(a[1],d[0],delta[0]))
            maximum = Fraction(difference(a[0],d[1],delta[1]))
            assert refined[0] <= minimum <= maximum <= refined[1], 'Independent monotone corner extrema'
            for av in a:
                for dv in d:
                    for parameter in delta:
                        reference = Fraction(difference(av,dv,parameter))
                        assert refined[0] <= reference <= refined[1], 'Every independent closed-form corner included'
            if int(case)<3:
                assert refined[0]>original[0] or refined[1]<original[1], 'No-op refinement rejected'
    assert len(finite_differences) > 0 and 'PASSED derivativeBoxes=4 valueRegressionCases=16' in stdout
    return {'matrices': summaries, 'finiteDifferenceComponents': len(finite_differences),
            'largestFiniteDifferenceScaleChange': max_fd_change,
            'originalAnalyticGCOutsideEnclosure': analytic_mismatches,
            'analyticGCMeaning': 'Differential observation only; it does not certify derivatives.',
            'vdseffClosedFormRecords': len(vd_records),
            'vdseffUpperBound': {'sourceDerivedOverlapFalse': 1, 'premiseRefusalsWithOriginalSite': 7, 'unrelatedStrictComparison': 1},
            'vdseffDifference': {'closedFormCornerBoxes': len(difference_records), 'oracle': 'Independent 100-digit closed form, monotone extrema and every corner'},
            'vdseffOracle': 'Independent value/gradient/Hessian closed form, 100-digit Decimal; exact rational zero/side fixtures and fixed straddle samples',
            'valueRegressionCases': 16, 'valueRegression': 'Exact bits and operational counters match frozen baseline'}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--inputs', required=True, type=Path)
    parser.add_argument('--baseline', required=True, type=Path, help='Frozen value proof directory containing report.json/native-runtime.stdout')
    parser.add_argument('--output', required=True, type=Path)
    parser.add_argument('--sanitize', action='store_true')
    args = parser.parse_args()
    out = args.output.resolve(); out.mkdir(parents=True, exist_ok=False)
    started = time.monotonic()
    report = {'scope': __doc__, 'status': 'running', 'commands': [], 'sanitized': args.sanitize}
    try:
        raw = args.inputs.resolve(); captured = raw.read_bytes()
        captured_sha = hashlib.sha256(captured).hexdigest(); document = json.loads(captured)
        generated, summary = values.fixtures(document)
        (out / 'actual_inputs.inc').write_text(generated)
        (out / 'actual-input-source.json').write_bytes(captured)
        base = args.baseline.resolve()
        base_report_bytes = (base / 'report.json').read_bytes()
        base_stdout_bytes = (base / 'native-runtime.stdout').read_bytes()
        base_report = json.loads(base_report_bytes)
        assert base_report['status'] == 'passed'
        binding = base_report['conditionalKernelProofBinding']
        assert hashlib.sha256(base_stdout_bytes).hexdigest() == binding['outputBitRecordSHA256']
        assert values.sha(out / 'actual_inputs.inc') == binding['generatedFixtureSHA256'], 'Baseline canonical numeric inputs differ'
        report['baseline'] = {'directory': str(base), 'reportSHA256': hashlib.sha256(base_report_bytes).hexdigest(),
                              'stdoutSHA256': hashlib.sha256(base_stdout_bytes).hexdigest(), 'requiredValueCommit': '938de2d'}
        files = [raw, Path(__file__).resolve(), HERE / 'causal_derivatives.cpp', HERE / 'causal_values.cpp', HERE / 'verify_causal_values.py',
                 base / 'report.json', base / 'native-runtime.stdout',
                 *sorted(COMPONENT.rglob('*.hpp')), *sorted(COMPONENT.rglob('*.cpp')), *sorted((COMPONENT / 'Generated').glob('*.inc')),
                 *sorted((POINT / 'Kernel').glob('*')), *sorted((POINT / 'include').rglob('*.h')),
                 *sorted((POINT / 'EnclosureArithmetic').glob('*.hpp')), COMPONENT / 'GenerateReplay.py',
                 COMPONENT / 'CanonicalSource.json', COMPONENT / 'Generated/GenerationReceipt.json',
                 COMPONENT / 'DESIGN.md', COMPONENT.parent / 'DESIGN.md', POINT / 'EnclosureArithmetic/DESIGN.md']
        before = {str(p): values.sha(p) for p in files if p.is_file()}
        assert before[str(raw)] == captured_sha
        assert before[str(base / 'report.json')] == report['baseline']['reportSHA256']
        assert before[str(base / 'native-runtime.stdout')] == report['baseline']['stdoutSHA256']
        report.update(sourceSHA256=before, actualInputs=summary, numericProfile=document['numericProfile'],
                      sourceInputIdentity=document['sourceInputIdentity'], configurationIdentity=document['configurationIdentity'])
        def run(command, label, timeout):
            stdout, receipt = values.run(command, out, label, timeout)
            report['commands'].append(receipt)
            return stdout
        sdk = Path(run(['/usr/bin/xcrun', '--sdk', 'macosx', '--show-sdk-path'], 'sdk-path', 15).strip())
        headers = sdk / 'usr/include/c++/v1'; assert (headers / 'algorithm').is_file()
        version = run(['/usr/bin/xcrun', '--sdk', 'macosx', '--show-sdk-version'], 'sdk-version', 15).strip()
        compiler = run([TOOLCHAIN / 'clang++', '--version'], 'compiler-version', 15).strip()
        report['environment'] = {'sdk': str(sdk), 'sdkVersion': version, 'compiler': compiler}
        shared = ['-isysroot', str(sdk), '-fno-fast-math', '-ffp-contract=off', '-frounding-math']
        sanitize = ['-gline-tables-only', '-fsanitize=address,undefined', '-fno-sanitize-recover=all', '-fno-omit-frame-pointer'] if args.sanitize else []
        cpp_flags = ['-std=c++20', *shared, '-O0' if args.sanitize else '-O1', *sanitize, '-isystem', headers]
        if args.sanitize:
            report['sanitizerConfigurationProbe'] = sanitizer_probe(out, cpp_flags)
        objects = []
        for source in sorted((POINT / 'Kernel').glob('*.c')):
            target = out / (source.name + '.o')
            run([TOOLCHAIN / 'clang', '-std=gnu17', '-Wno-deprecated-non-prototype', *shared, '-O0', *sanitize,
                 '-I' + str(POINT / 'Kernel'), '-I' + str(POINT / 'include'), '-c', source, '-o', target], 'point-' + source.stem, 240)
            objects.append(target)
        binary = out / 'causal-derivatives'
        run([TOOLCHAIN / 'clang++', *cpp_flags, '-I' + str(out),
             COMPONENT / 'CausalEnclosure.cpp', HERE / 'causal_derivatives.cpp', *objects, '-o', binary], 'compile-native', 240)
        stdout = run([binary], 'native-runtime', 240)
        report['checks'] = inspect(stdout, base_stdout_bytes.decode())
        assert {p: values.sha(Path(p)) for p in before} == before, 'Inputs/source/baseline changed during proof'
        report['conditionalKernelProofBinding'] = {'inputJSONSHA256': captured_sha,
            'completeInputCopy': 'actual-input-source.json', 'generatedFixtureSHA256': values.sha(out / 'actual_inputs.inc'),
            'sourceGeneratorArithmeticRuntimeSHA256': before, 'binarySHA256': values.sha(binary),
            'outputBitRecordSHA256': values.sha(out / 'native-runtime.stdout'),
            'gminBitsHex': struct.pack('>d', 1e-12).hex(),
            'authority': 'Exact resolved-binary64 parameters, conditions and smooth bias boxes; no deck-expression or foundry assertion'}
        report.update(status='passed', sourceUnchanged=True,
                      limitation='Smooth-box first derivatives only. No equality-face continuity, descriptor, all-history or crossing proof.')
    except BaseException as error:
        report.update(status='failed', error=repr(error))
        raise
    finally:
        report['seconds'] = time.monotonic() - started
        (out / 'report.json').write_text(json.dumps(report, indent=2, allow_nan=False) + '\n')
    print(json.dumps({'status': report['status'], 'seconds': report['seconds'], 'report': str(out / 'report.json')}))


if __name__ == '__main__':
    main()
