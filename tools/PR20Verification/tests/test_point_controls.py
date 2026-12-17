"""Recheck saved CLI transport, reject mutations and isolate version diagnostics."""
from copy import deepcopy
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from point_controls import (CATALOG, INSPECTION, LIB, IMAGE, MODEL, SUMMARY, TOOL,
                            bind, bits, compare, invoke, read, request, require, save, sha)


def refuse(operation, reason):
    try:
        operation()
    except ValueError as error:
        require(str(error).startswith(reason), f"Wrong rejection: {error}")
        return
    raise AssertionError(f"Accepted mutation: {reason}")


def mutations(report, ref):
    for key in "fqgc":
        values = deepcopy(report["evaluation"])
        values[key][0] += 1.0
        refuse(lambda: compare(values, ref), "Changed " + key + " slot")
    changed = deepcopy(report)
    changed["prepared"]["topology"]["nodes"][6]["activeUnknownIndex"] = 0
    refuse(lambda: bind(changed, ref), "Inconsistent alias")
    bad = deepcopy(ref)
    bad["rawBias"][6] += 1.0
    refuse(lambda: bind(report, bad), "Inconsistent alias")
    for key, value in [("resolvedValue", 3.0), ("parameterIndex", -1)]:
        bad = deepcopy(ref)
        bad["givenSetters"][0][key] = value
        refuse(lambda: bind(report, bad), "Changed setter")


def variant(cli, path, data, report):
    path.mkdir(parents=True)
    updated = deepcopy(data)
    version, = [p for p in updated["parameters"] if p["scope"] == "model" and p["name"] == "version"]
    require(version["value"] == {"kind": "string", "string": "4.5"}, "Expected short version")
    version["value"]["string"] = "4.5.0"
    result = invoke(cli, path, "version", updated)
    expected = deepcopy(report["prepared"])
    item, = [v for v in expected["resolvedParameters"] if v["scope"] == "model"
             and v["isGiven"] and "version" in v["parameter"]["names"]]
    item["value"]["string"] = "4.5.0"
    warning = dict(level=2, message="Warning: This model is BSIM4.5.0; you specified a wrong version number.\n")
    diagnostics = expected["diagnostics"]
    require(diagnostics.count(warning) == 2, "Original version diagnostics")
    expected["diagnostics"] = [d for d in diagnostics if d != warning]
    for terminal in ("Source", "Drain"):
        require(dict(level=2, message=f"Warning: {terminal} conductance reset to 1.0e3 mho.\n")
                in expected["diagnostics"], "Missing conductance diagnostic")
    require(result["descriptor"] == report["descriptor"] and result["prepared"] == expected,
            "Unexpected preparation difference")
    require(result["evaluation"] == report["evaluation"], "Evaluation changed")
    for key in "fqgc":
        require(list(map(bits, result["evaluation"][key])) == list(map(bits, report["evaluation"][key])),
                "Raw binary64 difference")
    return sha(path / "version.json")


def run(reference, original, out):
    out.mkdir()
    summary = read(original / "summary.json")
    pins = {Path(k): v for k, v in summary["inputs"].items()}
    require(all(sha(p) == h for p, h in pins.items()) and pins[reference / "summary.json"] == SUMMARY
            and pins[LIB / IMAGE] == MODEL, "Changed inputs")
    cli, = [p for p, digest in pins.items() if digest == TOOL]
    catalog, = [p for p, digest in pins.items() if digest == CATALOG]
    inspection, = [p for p, digest in pins.items() if digest == INSPECTION]
    limits, base = read(catalog)["evaluationLimits"], read(inspection)
    del base["verifyStorage"]
    checks = {}
    for case, recorded in zip(read(reference / "summary.json")["cases"], summary["cases"], strict=True):
        name = case["case"]
        directory = original / name
        require(recorded["case"] == name and all(sha(directory / k) == h
                for k, h in recorded["reports"].items()), "Changed point evidence")
        source = reference / name / "retained.stdout"
        require(sha(source) == case["observations"]["retained"], "Changed native input")
        ref = read(source)
        report = read(directory / "evaluate.json")
        active = bind(report, ref)
        data = dict(request(base, limits, ref), operation="evaluate", localUnknowns=active, previousState=[])
        require(data == report["input"] == read(directory / "evaluate.request.json"), "Original point input")
        compare(report["evaluation"], ref)
        if not checks:
            mutations(report, ref)
        checks[name] = variant(cli, out / name, data, report)
    require(len(checks) == 18 and all(sha(p) == h for p, h in pins.items()), "Incomplete version comparison")
    save(out / "results.json", dict(reference=sha(original / "summary.json"), versions=checks))
    print("Rejected eight mutations and isolated both version warnings in all 18 cases")


if __name__ == "__main__":
    run(*(Path(value).absolute() for value in sys.argv[1:]))
