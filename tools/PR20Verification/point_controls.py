"""Check the Swift point CLI against the retained native BSIM450 observations."""
import math
from pathlib import Path
import struct
import subprocess
import sys

from native_controls import IMAGE, LIB, read, require, save, sha

TOOL = "0d075c338f048db47e0800793925e9662d7b6fed4110a85ce2f0e5dd3d732132"
MODEL = "20b564f4997f61673a69ee450b89dca846ab876ce3fc5abfeee4eea67c594d76"
SUMMARY = "e5ba699c60ccdbdb5d11c3b6ea99a743bbdc1d128e51ae5ce1d0f4c85314e8f1"
CATALOG = "f9e5ffb7e0c3ef4b9a0551530ff9e4972325d4fe27723996f798e1260a2945d8"
INSPECTION = "f91cd3eec4220cfbe6452c19fd76cfd8c08c930b61b4c1bd6e4747aab79670ba"


def bits(value):
    require(type(value) in (int, float) and math.isfinite(value), "Expected a finite number")
    return struct.pack("<d", value)


def typed(kind, value):
    return {"kind": kind, kind: value}


def request(base, limits, ref):
    setters = ref["givenSetters"]
    require(all(s["isGiven"] is True for s in setters), "Expected only Given setters")
    return dict(base, operation="prepare", profile="dc-static-point", descriptorIndex=0,
                connectedTerminalCount=4, evaluationLimits=limits, temperatureKelvin=ref["temperatureKelvin"],
                simulationParameters=[dict(name="tnom", value=typed("real", ref["nominalKelvin"]))],
                parameters=[dict(name=s["name"], scope=s["scope"], value=typed(s["type"], s["inputValue"]))
                            for s in setters])


def invoke(cli, directory, name, data, refusal=None):
    source = directory / (name + ".request.json")
    report = directory / (name + ".json")
    save(source, data)
    binding = dict(sha256=sha(source), byteCount=source.stat().st_size)
    with (directory / (name + ".log")).open("xb") as log:
        child = subprocess.run([cli, "evaluate", "--request", source, "--output", report],
                               cwd=directory, timeout=20, stdout=log, stderr=subprocess.STDOUT)
    result = read(report)
    require(result["requestBinding"] == binding and result["input"] == data
            and result["artifactBinding"] == dict(sha256=data["expectedSHA256"], byteCount=data["expectedByteCount"])
            and result["schemaVersion"] == 1 and result["osdiABIVersion"] == "0.4"
            and result["toolVersion"] == "swift-osdi/S2-schema1", "Point binding")
    if refusal:
        require(child.returncode == 1 and result["succeeded"] is False and result["failure"]["reason"] == refusal
                and "evaluation" not in result and "prepared" not in result, "Unexpected CLI refusal")
    else:
        require(child.returncode == 0 and result["succeeded"] is True and "failure" not in result
                and ("evaluation" in result) == (data["operation"] == "evaluate"), "Point command failed")
    return result


def bind(report, ref):
    descriptor = report["descriptor"]
    require((descriptor["name"], descriptor["index"], descriptor["terminalCount"], descriptor["nodeCount"],
             descriptor["stateCount"], descriptor["jacobianEntryCount"]) == ("bsim450", 0, 4, 11, 0, 121),
            "Unexpected device")
    prepared = report["prepared"]
    expected = {(s["scope"], s["parameterIndex"]): s for s in ref["givenSetters"]}
    require(len(expected) == len(ref["givenSetters"]), "Duplicate native setter")
    for item in prepared["resolvedParameters"]:
        if item["isGiven"] is False:
            continue
        p = item["parameter"]
        setter = expected.pop((item["scope"], p["index"]), None)
        require(setter is not None and item["isGiven"] is True and setter["name"] in p["names"]
                and setter["type"] == p["type"] and item["value"] == typed(p["type"], setter["resolvedValue"]),
                "Changed setter")
        if p["type"] == "real":
            require(bits(item["value"]["real"]) == bits(setter["resolvedValue"]), "Changed real setter")
    require(not expected, "Missing setter")
    topology = prepared["topology"]
    require(topology["stateCount"] == 0 and len(topology["nodes"]) == 11, "Unexpected topology")
    dense = {}
    for i, node in enumerate(topology["nodes"]):
        require(node["index"] == i and node["name"] == ref["rawRoleOrder"][i], "Node identity")
        index = node["activeUnknownIndex"]
        pair = (ref["mapping"][i], bits(ref["rawBias"][i]))
        require(type(index) is int and dense.setdefault(index, pair) == pair, "Inconsistent alias")
    require(set(dense) == set(range(topology["activeUnknownCount"]))
            and len(dense) == len(set(ref["mapping"])), "Node partition")
    return [struct.unpack("<d", dense[j][1])[0] for j in range(len(dense))]


def compare(values, ref):
    require(values["modelFlags"] == 0 and values["nextState"] == [], "Unexpected model status")
    mapping = ref["mapping"]
    require(len(mapping) == 11 and all(type(i) is int and 1 <= i <= 11 for i in mapping), "Node slots")
    matrix = [12*i + j for i in mapping for j in mapping]
    for key in "fqgc":
        slots = mapping if key in "fq" else matrix
        folded = [0.0] * (12 if key in "fq" else 144)
        for slot, value in zip(slots, values[key], strict=True):
            folded[slot] += value
        for i, (actual, expected) in enumerate(zip(folded, ref[key], strict=True)):
            require(bits(actual) == bits(expected), f"Changed {key} slot {i}")


def run(femto, reference, out):
    out.mkdir()
    cli = (femto / "sdk/.build/debug/osdi").resolve(strict=True)
    summary = reference / "summary.json"
    catalog = femto / "original/catalog.json"
    inspection = femto / "admitted.request.json"
    pins = {cli: TOOL, LIB / IMAGE: MODEL, summary: SUMMARY, catalog: CATALOG, inspection: INSPECTION}
    require(all(sha(p) == h for p, h in pins.items()), "Changed control inputs")
    base = read(inspection)
    del base["verifyStorage"]
    require(base["libraryPath"] == str(LIB / IMAGE) and base["expectedSHA256"] == MODEL, "Wrong model")
    limits = read(catalog)["evaluationLimits"]
    cases = read(summary)["cases"]
    require(len(cases) == len({row["case"] for row in cases}) == 18, "Incomplete coverage")
    results = []
    for case in cases:
        directory = out / case["case"]
        directory.mkdir(parents=True)
        path = reference / case["case"] / "retained.stdout"
        pins[path] = case["observations"]["retained"]
        require(sha(path) == pins[path] == case["observations"]["rebuilt"], "Native reference")
        ref = read(path)
        prepare = request(base, limits, ref)
        first = invoke(cli, directory, "prepare", prepare)
        active = bind(first, ref)
        evaluate = dict(prepare, operation="evaluate", localUnknowns=active, previousState=[])
        if not results:
            invoke(cli, directory, "wrong-image", dict(prepare, expectedSHA256="0"*64), "artifact_access")
            invoke(cli, directory, "short", dict(evaluate, localUnknowns=active[:-1]), "invalid_unknowns")
        report = invoke(cli, directory, "evaluate", evaluate)
        require(first["prepared"] == report["prepared"] and first["descriptor"] == report["descriptor"]
                and bind(report, ref) == active, "Changed preparation")
        compare(report["evaluation"], ref)
        results.append(dict(case=case["case"], active=len(active), given=len(prepare["parameters"]),
                            prepareDiagnostics=len(first["prepared"]["diagnostics"]),
                            evaluationDiagnostics=len(report["evaluation"]["diagnostics"]),
                            reports={p.name: sha(p) for p in sorted(directory.glob("*.json"))}))
    require(all(sha(p) == h for p, h in pins.items()), "Changed inputs during replay")
    save(out / "summary.json", dict(scope="finite-binary64-public-point-transport",
         inputs={str(p): h for p, h in pins.items()}, cases=results))
    print(len(results), "cases,", sum(r["given"] for r in results), "Given assignments")


if __name__ == "__main__":
    run(*(Path(value).absolute() for value in sys.argv[1:]))
