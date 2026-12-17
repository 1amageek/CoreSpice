"""Replay the exact finite BSIM450 binary64 controls for PR20 on macOS arm64."""
from decimal import Decimal
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys

CORE = Path(__file__).resolve().parents[2]
ROOT = CORE.parents[1]
PROVIDER = ROOT / "tools/OfficialBSIM4Provider"
TOOLS = PROVIDER / "tests/IndependentOracle"
LIB = ROOT / ".verification/official-bsim450-diagnostic-r1"
IMAGE = "libofficial_bsim450.dylib"
ORIGINAL = ROOT / ".verification/independent-bsim450-oracle-20261019"
ORACLE = ORIGINAL / "independent_bsim450_oracle"
AUTHORITY = ORIGINAL / "original/oracle-source-manifest.json"
REVIEW = CORE / ".verification/compensated-norm-followup-20261019/provider/source-witness"
PLAN = REVIEW / "independent-finite-r2/finite-plan.json"
ADMISSION = CORE / ".verification/guarantee-completion-20261025/program-export/original-export-r46/prepared-r1/admission.json"
LIMITS = dict(relative=2e-7, currentAbsolute=1e-13, chargeAbsolute=1e-23)
UNITS = "b4set b4temp b4check b4geo b4ld b4acld b4noi b4par b4mpar b4ask b4mask".split()


def require(test, reason):
    if not test:
        raise ValueError(reason)


def read(path):
    return json.loads(path.read_bytes())


def save(path, value):
    with path.open("x") as stream:
        json.dump(value, stream, indent=2, allow_nan=False)


def sha(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def historical(path):
    path = Path(path)
    old = ROOT / "CoreSpice"
    return CORE / path.relative_to(old) if path.is_relative_to(old) else path


def inputs(compiler):
    pins = {}

    def check(path, digest, size=None):
        require(path.is_file() and (size is None or path.stat().st_size == size)
                and sha(path) == digest, f"Identity mismatch: {path}")
        pins[str(path)] = digest

    check(ADMISSION, "bb8da7b2acfe1c00937f2d2bcf1be96ec4cf99a2429ea0f42aef7e16cf5dc4e2")
    guarded = {Path(x["path"]): x for x in read(ADMISSION)["guardFacts"]}
    files = {"library": LIB / IMAGE, "sourceManifest": LIB / "generated/source-manifest.json",
             "compilerProfile": LIB / "compiler-profile.json"}
    for path in (files["library"], files["sourceManifest"], LIB / "library-manifest.json"):
        check(path, guarded[path]["sha256"], guarded[path]["bytes"])
    manifest = read(LIB / "library-manifest.json")
    for key, path in files.items():
        check(path, manifest[key]["sha256"], manifest[key]["byteCount"])
    sources = read(files["sourceManifest"])
    require(sources["adaptationVersion"] == 4 and sources["maximumNF"] == 64 and
            manifest["compiler"]["floatingPoint"] == "no-fast-math;ffp-contract=off", "Profile")
    for owner, table in ((PROVIDER, "adapter"), (LIB / "generated", "generatedInputs")):
        for name, digest in sources[table].items():
            check(owner / name, digest)
    check(compiler, "2301dabb68b7e854c7e65e975349addd00974beae38ef7d5e4e363d4e5edeb81")
    check(PROVIDER / "tests/ContractTests.c",
          "879c3a3d75fa86876a06a94cf6e31de8bc88e8f8230104ce53053db4bfb13ec2")
    check(PLAN, "2b09ee8f708bbda01be69433200b7d29e36e8231809f04190261423d9b5f2542")
    plan = read(PLAN)
    for item in plan["inputs"]:
        check(historical(item["path"]), item["sha256"], item["bytes"])
    earlier = read(historical(plan["inputs"][7]["path"]))
    require(earlier["parameterTable"] == sources["parameterTable"] and
            all(earlier[k] == sources[k] for k in ("bsimArchive", "spiceArchive", "maximumNF",
                                                  "osdiHeader")), "Original authority changed")
    require(all(str(path) in pins for path in (ORACLE, AUTHORITY, TOOLS / "compare.py",
                                               TOOLS / "execute_finite.py")), "Unpinned oracle")
    require(plan["thresholds"] == LIMITS and len(set(x["id"] for x in plan["commands"])) == 18,
            "Control coverage")
    for case in plan["commands"]:
        for name in ("request", "providerBinding"):
            item = case[name]
            require(pins[str(historical(item["path"]))] == item["sha256"], "Case binding")
    return pins


def execute(path, command, timeout=30, expected=0, trace=False):
    env = {key: value for key, value in os.environ.items() if not key.startswith("DYLD_")}
    if trace:
        env["DYLD_PRINT_LIBRARIES"] = "1"
    save(path.with_suffix(".command.json"), list(map(str, command)))
    with path.with_suffix(".stdout").open("xb") as out, path.with_suffix(".stderr").open("xb") as err:
        result = subprocess.run(command, stdout=out, stderr=err, timeout=timeout, env=env)
    require(result.returncode == expected, f"{path} exit {result.returncode}")


def build(work, compiler):
    output = work / "rebuilt"
    output.mkdir()
    src = PROVIDER / "src"
    gen = LIB / "generated"
    flags = [compiler, "-arch", "arm64", "-g", "-I", src, "-I", gen,
             "-fno-fast-math", "-ffp-contract=off", "-Wno-deprecated-non-prototype",
             "-Wno-implicit-int"]
    objects = []
    for path in [src / "Provider.c", src / "Compatibility.c", *(gen / (u + ".c") for u in UNITS)]:
        obj = output / (path.stem + ".o")
        execute(output / path.stem, [*flags, "-fPIC", "-fvisibility=hidden", "-DNOBYPASS=1",
                                      "-DPROVIDER_MAX_NF=64", "-Dofficial_bsim450_EXPORTS",
                                      "-c", path, "-o", obj])
        objects.append(obj)
    execute(output / "link", [compiler, "-arch", "arm64", "-dynamiclib", *objects,
                              "-install_name", "@rpath/" + IMAGE, "-lm", "-o", output / IMAGE])
    probes = {}
    for name, directory in (("retained", LIB), ("rebuilt", output)):
        probe = work / (name + "-probe")
        execute(work / (name + "-compile"), [*flags, PROVIDER / "tests/ContractTests.c",
                                            directory / IMAGE, "-Wl,-rpath," + str(directory),
                                            "-o", probe])
        execute(work / (name + "-contract"), [probe], trace=True)
        probes[name] = (probe, directory / IMAGE)
    return objects, probes


def compare(out, request, observation, negative=False):
    execute(out, [sys.executable, "-B", TOOLS / "compare.py", "--oracle", ORACLE,
                  "--source-manifest", AUTHORITY, "--request", request, "--provider-observation",
                  observation, "--relative", "2e-7", "--current-absolute", "1e-13",
                  "--charge-absolute", "1e-23", "--output", out], timeout=45, expected=int(negative))
    result = read(out / "receipt.json")
    require(result["exitCode"] == 0 and result["thresholds"] == LIMITS and
            result["requestSHA256"] == sha(request) and result["providerObservationSHA256"] == sha(observation)
            and result["oracleBinarySHA256"] == sha(ORACLE) and
            result["oracleSourceManifestSHA256"] == sha(AUTHORITY), "Comparison receipt")
    rows = result["rows"]
    mapped = set(read(observation)["mapping"])
    keys = {(row["field"], row["providerRow"]) for row in rows}
    require(len(rows) == len(keys) and keys == {(field, i) for i in mapped for field in ("f", "q")},
            "Incomplete F/Q rows")
    if negative:
        require(result["status"] == "failed" and result["failure"] ==
                "Independent original F/Q mismatch at fixed thresholds", "Negative control")
    else:
        require(result["status"] == "passed" and all(row["passed"] for row in rows), "F/Q gate")
    return rows


def replay(work, probes):
    sys.path.insert(0, str(TOOLS))
    from execute_finite import validate_observation, ROLES
    summary = []
    peaks = {field: Decimal(0) for field in ("f", "q")}
    for case in read(PLAN)["commands"]:
        directory = work / case["id"]
        directory.mkdir(parents=True)
        request = historical(case["request"]["path"])
        binding = historical(case["providerBinding"]["path"])
        data = read(request)
        bias = [data["rawBias"][role] for role in ROLES]
        args = [float(x).hex() for x in [data["ambientKelvin"], data["nominalKelvin"], *bias]]
        require(args == case["probe"][-13:], "Archived bias")
        hashes = {}
        for name, (probe, image) in probes.items():
            path = directory / name
            execute(path, [probe, "--probe-raw", binding, *args], trace=True)
            loaded = [s for s in path.with_suffix(".stderr").read_text().splitlines() if IMAGE in s]
            require(len(loaded) == 1 and loaded[0].endswith(" " + str(image)), "Loaded image identity")
            observation = path.with_suffix(".stdout")
            validate_observation(dict(providerObservation=observation, request=dict(path=request),
                                      providerBinding=dict(path=binding)))
            rows = compare(directory / (name + "-comparison"), request, observation)
            for row in rows:
                key = row["field"]
                peaks[key] = max(peaks[key], Decimal(row["absoluteError"]))
            hashes[name] = sha(observation)
        require(len(set(hashes.values())) == 1, "Native outputs differ: " + case["id"])
        if not summary:
            for field in peaks:
                changed = read(observation)
                index = changed["mapping"][0]
                changed[field][index] += 1
                target = directory / (field + "-changed.json")
                save(target, changed)
                failed = compare(directory / (field + "-negative"), request, target, True)
                require([(r["field"], r["providerRow"]) for r in failed if not r["passed"]]
                        == [(field, index)], "Unexpected rejection")
        summary.append(dict(case=case["id"], rowsPerBuild=len(rows), observations=hashes))
    return dict(cases=summary, maximumAbsoluteError={k: str(v) for k, v in peaks.items()})


def main(work):
    work.mkdir()
    compiler = Path(shutil.which("clang"))
    pins = inputs(compiler)
    save(work / "inputs.json", pins)
    execute(work / "compiler", [compiler, "--version"])
    execute(work / "system-sdk", ["xcrun", "--sdk", "macosx", "--show-sdk-version"])
    objects, probes = build(work, compiler)
    artifacts = {str(f): sha(f) for f in objects + [x for pair in probes.values() for x in pair]}
    report = replay(work, probes)
    require(inputs(compiler) == pins and all(sha(Path(f)) == h for f, h in artifacts.items()),
            "Changed during comparison")
    save(work / "summary.json", dict(scope="finite-native-binary64-only", limits=LIMITS,
                                      artifacts=artifacts, **report))
    print(len(report["cases"]), report["maximumAbsoluteError"])


if __name__ == "__main__":
    main(Path(sys.argv[1]).resolve())
