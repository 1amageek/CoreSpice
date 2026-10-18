#!/usr/bin/env python3
"""Compare complete node waveforms and independent original-edge DC/AC KCL."""
import argparse
import bisect
import csv
import hashlib
import json
import math
from pathlib import Path
import re


def require(condition, message):
    if not condition:
        raise ValueError(message)


def finite(value):
    require(math.isfinite(value.real) and math.isfinite(value.imag), "Nonfinite numerical evidence")
    return value


def read_csv(path):
    with path.open(newline="") as stream:
        rows = list(csv.reader(line for line in stream if line.strip() and not line.lstrip().startswith("#")))
    require(len(rows) >= 2, "Missing CSV samples")
    header = [re.sub(r"\s*\[[^]]*\]\s*$", "", name).lower().strip() for name in rows[0]]
    require(len(header) == len(set(header)), "Duplicate CSV column")
    coordinates, samples = [], []
    for row in rows[1:]:
        require(len(row) == len(header), "Truncated CSV row")
        values = [float(value) for value in row]
        require(all(math.isfinite(value) for value in values), "Nonfinite CSV row")
        coordinates.append(values[0]); sample = {}; index = 1
        while index < len(header):
            name = header[index]
            if name.endswith("_real"):
                base = name[:-5]
                require(index + 1 < len(header) and header[index + 1] == base + "_imag", "Unpaired AC lane")
                sample[base] = complex(values[index], values[index + 1]); index += 2
            else:
                sample[name] = complex(values[index]); index += 1
        samples.append(sample)
    require(all(b > a for a, b in zip(coordinates, coordinates[1:])), "Nonmonotonic CSV coordinates")
    return coordinates, samples


def read_raw(path):
    text = path.read_text()
    require(text.count("Values:") == 1 and "Binary:" not in text, "Expected one ngspice ASCII plot")
    header, body = text.split("Values:\n", 1)
    number_variables = int(re.search(r"No. Variables:\s*(\d+)", header)[1])
    number_points = int(re.search(r"No. Points:\s*(\d+)", header)[1])
    variables = [line.split()[1].lower() for line in header.split("Variables:\n", 1)[1].splitlines() if line.strip()]
    require(len(variables) == number_variables, "Raw variable table mismatch")
    variables = [re.sub(r"^(.+)#branch$", r"i(\1)", name) for name in variables]
    has_coordinate = variables[0] in ("frequency", "time", "v-sweep", "i-sweep")
    complex_plot = "complex" in re.search(r"Flags:\s*(.*)", header)[1].split()
    lines = [line.split() for line in body.splitlines() if line.strip()]
    require(len(lines) == number_variables * number_points, "Truncated ngspice raw values")
    coordinates, samples = [], []
    for point in range(number_points):
        values = []
        for index in range(number_variables):
            tokens = lines[point * number_variables + index]
            if index == 0:
                require(int(tokens[0]) == point and len(tokens) == 2, "Raw point index mismatch")
                token = tokens[1]
            else:
                require(len(tokens) == 1, "Unexpected raw value layout")
                token = tokens[0]
            parts = token.split(",")
            require(len(parts) == (2 if complex_plot else 1), "Raw complex layout mismatch")
            values.append(finite(complex(float(parts[0]), float(parts[1]) if complex_plot else 0)))
        coordinates.append(values[0].real if has_coordinate else float(point))
        samples.append(dict(zip(variables[1:] if has_coordinate else variables,
                                values[1:] if has_coordinate else values)))
    require(all(b > a for a, b in zip(coordinates, coordinates[1:])), "Nonmonotonic oracle coordinates")
    return coordinates, samples


def interpolate(coordinates, samples, value):
    index = bisect.bisect_left(coordinates, value)
    if index < len(coordinates) and abs(coordinates[index] - value) <= 5e-14 * max(abs(value), 1e-300):
        return samples[index], False
    if index > 0 and abs(coordinates[index - 1] - value) <= 5e-14 * max(abs(value), 1e-300):
        return samples[index - 1], False
    require(0 < index < len(coordinates), f"Coordinate outside oracle range: {value}")
    ratio = (value - coordinates[index - 1]) / (coordinates[index] - coordinates[index - 1])
    return {key: samples[index - 1][key] * (1 - ratio) + samples[index][key] * ratio for key in samples[index]}, True


def kcl(receipt, sample, frequency):
    sums, scales = {}, {}
    def add(node, value):
        if node != "0":
            sums[node] = sums.get(node, 0j) + value
            scales[node] = scales.get(node, 0) + abs(value)
    def voltage(node):
        return 0j if node == "0" else sample[f"v({node})"]
    for edge in receipt["edges"]:
        admittance = 1 / float(edge["value"]) if edge["kind"].startswith("R") else 2j * math.pi * frequency * float(edge["value"])
        current = finite(admittance * (voltage(edge["a"]) - voltage(edge["b"])))
        add(edge["a"], current); add(edge["b"], -current)
    drivers = {source["node"] for source in receipt["sources"]}
    worst, scaled = 0.0, 0.0
    for node, residual in sums.items():
        if node not in drivers:
            worst = max(worst, abs(residual))
            scaled = max(scaled, abs(residual) / (1e-10 + 2e-6 * scales[node]))
    require(scaled <= 1, f"Original-edge KCL exceeds tolerance: scaled={scaled}, absolute={worst}")
    return worst, scaled


def sampling_contract(edges_path, receipt, analysis):
    deck = receipt["decks"][analysis]
    data = (edges_path.parent / deck["file"]).read_bytes()
    require(hashlib.sha256(data).hexdigest() == deck["sha256"] and len(data) == deck["bytes"],
            "Retained analysis deck identity differs")
    statements = [line.lower().split() for line in data.decode().splitlines()]
    directives = [words for words in statements if words and words[0] in (".op", ".ac", ".tran")]
    require(len(directives) == 1, "Expected one retained analysis directive")
    words = directives[0]
    if analysis == "op":
        require(words == [".op"], "Retained OP contract differs")
        return {"points": 1}
    if analysis == "ac":
        require(len(words) == 5 and words[:2] == [".ac", "dec"], "Unsupported retained AC grid")
        density, start, stop = int(words[2]), float(words[3]), float(words[4])
        require(density > 0 and 0 < start <= stop and math.isfinite(stop), "Invalid retained AC grid")
        count = int(math.log10(stop / start) * density) + 1
        return {"coordinates": [start * 10 ** (index / density) for index in range(count)]}
    require(len(words) == 5 and words[0] == ".tran", "Unsupported retained transient grid")
    step, stop, start, maximum_gap = map(float, words[1:])
    require(0 < step and 0 <= start < stop and 0 < maximum_gap and all(map(math.isfinite, [step, stop, start, maximum_gap])),
            "Invalid retained transient grid")
    return {"start": start, "stop": stop, "maximum_gap": maximum_gap}


def check_complete(coordinates, samples, expected_variables, contract, analysis, role):
    require(coordinates and len(coordinates) == len(samples), f"Missing {role} samples")
    require(all(set(sample) == expected_variables for sample in samples), f"Incomplete or unexpected {role} variable set")
    if analysis == "op":
        require(len(coordinates) == 1, f"{role} OP must contain exactly one point")
    elif analysis == "ac":
        expected = contract["coordinates"]
        require(len(coordinates) == len(expected), f"Incomplete {role} AC sweep")
        require(all(abs(actual - wanted) <= 5e-13 * wanted for actual, wanted in zip(coordinates, expected)),
                f"{role} AC grid differs from retained input")
    else:
        tolerance = 5e-13 * contract["stop"]
        require(abs(coordinates[0] - contract["start"]) <= tolerance and abs(coordinates[-1] - contract["stop"]) <= tolerance,
                f"Incomplete {role} transient interval")
        require(all(b - a <= contract["maximum_gap"] * (1 + 5e-12) for a, b in zip(coordinates, coordinates[1:])),
                f"{role} transient output gap exceeds retained limit")


def verify(edges, candidate, oracle, analysis, absolute, relative):
    receipt = json.loads(edges.read_text())
    coords, samples = read_csv(candidate)
    oracle_coords, oracle_samples = read_raw(oracle)
    expected_nodes = {f"v(p{copy}_{name})" for copy in range(receipt["copies"]) for name in receipt["mapping"].values()}
    expected_variables = expected_nodes | {f"i({source['name'].lower()})" for source in receipt["sources"]}
    contract = sampling_contract(edges, receipt, analysis)
    check_complete(coords, samples, expected_variables, contract, analysis, "candidate")
    check_complete(oracle_coords, oracle_samples, expected_variables, contract, analysis, "oracle")
    compared_variables = expected_variables
    max_error, max_scaled, interpolated, max_kcl, max_scaled_kcl = 0.0, 0.0, 0, 0.0, 0.0
    for coordinate, sample in zip(coords, samples):
        if analysis == "op":
            reference, used_interpolation = oracle_samples[0], False
        else:
            reference, used_interpolation = interpolate(oracle_coords, oracle_samples, coordinate)
        require(analysis == "tran" or not used_interpolation, "AC oracle sampling differs")
        interpolated += int(used_interpolation)
        require(set(sample) == compared_variables, "Candidate variables changed between rows")
        for node in sorted(compared_variables):
            value, expected = finite(sample[node]), finite(reference[node])
            error = abs(value - expected)
            scaled = error / (absolute + relative * abs(expected))
            max_error, max_scaled = max(max_error, error), max(max_scaled, scaled)
            require(scaled <= 1, f"Oracle mismatch at {coordinate}, {node}: {value} vs {expected}, scaled={scaled}")
        if analysis in ("op", "ac"):
            residual, scaled = kcl(receipt, sample, coordinate if analysis == "ac" else 0)
            max_kcl, max_scaled_kcl = max(max_kcl, residual), max(max_scaled_kcl, scaled)
    return dict(status="passed", analysis=analysis, candidate_sha256=hashlib.sha256(candidate.read_bytes()).hexdigest(),
                oracle_sha256=hashlib.sha256(oracle.read_bytes()).hexdigest(), edges_sha256=hashlib.sha256(edges.read_bytes()).hexdigest(),
                compared_rows=len(coords), compared_nodes_per_row=len(expected_nodes),
                compared_variables_per_row=len(compared_variables),
                compared_complex_values=len(coords) * len(compared_variables), interpolated_transient_rows=interpolated,
                absolute_tolerance=absolute, relative_tolerance=relative, maximum_absolute_error=max_error,
                maximum_scaled_error=max_scaled, maximum_original_edge_kcl_absolute=max_kcl,
                maximum_original_edge_kcl_scaled=max_scaled_kcl,
                transient_kcl="not claimed; adaptive interpolation is not a derivative certificate")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("edges", type=Path)
    parser.add_argument("candidate", type=Path)
    parser.add_argument("oracle", type=Path)
    parser.add_argument("--analysis", choices=["op", "ac", "tran"], required=True)
    parser.add_argument("--absolute", type=float, required=True)
    parser.add_argument("--relative", type=float, required=True)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    require(args.absolute > 0 and args.relative >= 0, "Invalid comparison tolerance")
    result = verify(args.edges, args.candidate, args.oracle, args.analysis, args.absolute, args.relative)
    args.output.write_text(json.dumps(result, indent=2, sort_keys=True) + "\n")
    print(json.dumps(result, indent=2, sort_keys=True))
