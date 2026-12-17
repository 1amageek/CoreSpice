"""Exercise the arm64 image and the unmodified Swift consumer, using analytic inputs only."""
import json
from pathlib import Path
import resource
import struct
import subprocess
import sys
from build_consumer import build, check_pins, require
from transport import HERE, CFLAGS, digest, link, validate

PROGRAM = "9ba493ab36c5504dd239fdf256ef1127a1b85a4c87ed4538d95066f814451abd"
SEMANTIC = "e55a477ef6e98000ad1f4cdc6430192783bc12665a1e99a9aee43804122b5dc9"
PROFILE = "dc61e3ffb7a93a6d63f84782317ecb19db9c5a68b72a5ae1323d74ed374e5043"
WORKER = "8a3f8c831c761906df967092ffe338e8573d3d3635a70b469087755bf08e05fb"


def run(*args):
    subprocess.run(args, check=True, timeout=35)


def compile_fixtures(work, sdk):
    templates = sdk / "Tools/OSDIConsumerVerification"
    inputs = work / "input"
    run(sys.executable, "-B", templates / "precision_fixture.py", inputs)
    program = inputs / "linear.program"
    require(validate(program, PROGRAM, SEMANTIC, 1) == 633, "Analytic program")
    flags = ["clang", *CFLAGS, "-I", sdk / "Sources/COSDI/include"]
    fixture = [*flags, "-I", sdk / "Tools/OSDIEvaluationVerification"]
    for name, mode in (("state", 12), ("fatal", 1)):
        run(*fixture, "-dynamiclib", f"-DPROTOCOL_MODE={mode}",
            sdk / "Tests/OSDIEvaluationTests/Fixtures/protocol.c", "-o", work / (name + ".dylib"))
    source = templates / "precision_fixture.c"
    run(*fixture, "-dynamiclib", "-I", inputs, source, "-o", work / "array.dylib")
    lines = source.read_text().splitlines(keepends=True)
    remove = ('#include "PrecisionProgram.h"', "uint32_t OSDI_PRECISION_V1_COUNT=",
              "CSOsdiPrecisionExportV1 OSDI_PRECISION_V1[]=")
    require(all(sum(line.startswith(s) for line in lines) == 1 for s in remove), "Fixture drift")
    descriptor = work / "descriptor.c"
    descriptor.write_text("".join(line for line in lines if not line.startswith(remove)))
    run(*fixture, "-c", descriptor, "-o", work / "descriptor.o")
    for binary, options in (("check", ["-O2"]), ("sanitized", ["-O1", "-fsanitize=address,undefined",
                                                            "-fno-sanitize-recover=all"])):
        run(*flags, *options, sdk / "Sources/COSDI/Loading/OSDILibrary.c",
            HERE / "VerifyView.c", "-o", work / binary)
    return program


def negatives(work, sdk, program, image):
    refusals = []
    for name, offset, sha, profile, reason in (
        ("digest", None, "0" * 64, SEMANTIC, "Program identity"),
        ("profile", None, PROGRAM, "0" * 64, "Semantic profile"),
        ("descriptor", 28, None, SEMANTIC, "OSDIPR1 descriptor or extent"),
        ("extent", 16, None, SEMANTIC, "OSDIPR1 descriptor or extent"),
        ("content", -1, PROGRAM, SEMANTIC, "Program identity"),
    ):
        path = program
        if offset is not None:
            data = bytearray(program.read_bytes())
            data[offset] ^= 1
            path = work / (name + ".program")
            path.write_bytes(data)
        try:
            validate(path, sha or digest(path), profile, 1)
        except ValueError as exc:
            require(str(exc) == reason, name)
            refusals.append(name)
        else:
            raise AssertionError(name)
    obj = work / "descriptor.o"
    run("clang", "-dynamiclib", obj, "-o", work / "missing.dylib")
    original = (HERE / "PrecisionExport.c").read_text()
    row = "{1, sizeof(CSOsdiPrecisionExportV1), 0, 0, PROGRAM_BYTES, program_start}"
    require(original.count(row) == 1, "Export record drift")
    for name, mutated in (
        ("duplicate", original.replace("_COUNT = 1", "_COUNT = 2").replace(row, row + ", " + row)),
        ("index", original.replace(", 0, 0, PROGRAM_BYTES", ", 1, 0, PROGRAM_BYTES")),
        ("short", original.replace(", PROGRAM_BYTES,", ", PROGRAM_BYTES-1,")),
    ):
        source = work / (name + ".c")
        source.write_text(mutated)
        run("clang", *CFLAGS, "-I", sdk / "Sources/COSDI/include", "-DPROGRAM_BYTES=633",
            "-dynamiclib", obj, source, "-Xlinker", "-sectcreate", "-Xlinker", "__TEXT",
            "-Xlinker", "__osdipr1", "-Xlinker", program, "-Wl,-sectalign,__TEXT,__osdipr1,8",
            "-o", work / (name + ".dylib"))
    for name, code, message in (("missing", 1, "Optional precision export is absent"),
                                ("duplicate", 1, "Invalid precision export table"),
                                ("index", 1, "Invalid precision export record"),
                                ("short", 2, ""), ("different", 5, "")):
        library = image if name == "different" else work / (name + ".dylib")
        expected = work / "content.program" if name == "different" else program
        for verifier in ("check", "sanitized"):
            result = subprocess.run([work / verifier, library, expected], capture_output=True,
                                    text=True, timeout=15)
            require(result.returncode == code and message in result.stderr and
                    "Sanitizer" not in result.stderr and "runtime error" not in result.stderr,
                    (name, result.returncode, result.stderr))
        refusals.append(name)
    # Keep a correct input identity in each mismatch case. The SDK must
    # independently observe the incompatible native descriptor.
    data = bytearray(program.read_bytes())
    struct.pack_into("<I", data, 32, 2)
    two = work / "two.program"
    two.write_bytes(data)
    stateful = work / "stateful.c"
    stateful.write_text((work / "descriptor.c").read_text().replace(
        ".num_states=0,.state_idx_off=0", ".num_states=1,.state_idx_off=4"))
    run("clang", *CFLAGS, "-I", sdk / "Sources/COSDI/include", "-I",
        sdk / "Tools/OSDIEvaluationVerification", "-c", stateful, "-o", work / "stateful.o")
    for case, source, count, descriptor, detail in (
        ("nodes", two, 2, obj, "nodes 1/2 states 0/0"),
        ("states", program, 1, work / "stateful.o", "nodes 1/1 states 1/0"),
    ):
        try:
            link(work / case, sdk, [descriptor], source, digest(source), SEMANTIC,
                 count, work / "check")
        except subprocess.CalledProcessError as exc:
            require(exc.returncode == 16 and exc.cmd[0] == work / "check", str(exc))
        else:
            raise AssertionError(case)
        refused = subprocess.run([work / "sanitized", work / case / "candidate.dylib", source],
                                 capture_output=True, text=True, timeout=15)
        require(refused.returncode == 16 and refused.stderr.strip() == "descriptor mismatch: " + detail,
                (case, refused.returncode, refused.stderr))
        refusals.append(case)
    return refusals


def consume(work, binary, numeric, name, image):
    dst = work / name
    staging = dst / "staging"
    staging.mkdir(parents=True)
    run(binary, work / "state.dylib", work / "fatal.dylib", staging, dst / "api.json", image,
        numeric / "osdi-precision-worker", PROFILE, PROGRAM, SEMANTIC, dst / "precision.json")
    require(not any(staging.iterdir()), "Retained staging data")
    api = json.loads((dst / "api.json").read_bytes())
    require(api == dict(c=[0], f=[5], q=[6], g=[1], nextState=[5, 7]), "Protocol behavior")
    obs = json.loads((dst / "precision.json").read_bytes())
    expected = dict(programDigest=PROGRAM, profileDigest=PROFILE, semanticDigest=SEMANTIC,
                    setupDigest="ab81148f4bf6f5b6bf1a596684a94975aadc75317e993b63135bb5b9fce71b83",
                    coefficients=[1, 1], kinds=[1, 2], representatives=[4294967295],
                    limitRefused=True, wrongOperationRefused=True, closedRefused=True,
                    controlledRefusals=["work", "storage", "cancelled"], programByteCount=633,
                    setupByteCount=104, finalRetainedBytes=0)
    require(expected.items() <= obs.items() and obs["cumulativeWork"] > 0 and
            obs["peakRetainedBytes"] >= obs["copiedRetainedBytes"] > 0 and
            obs["closedSessionRetainedBytes"] == obs["copiedRetainedBytes"], obs)
    return api, obs


def main(work, native):
    resource.setrlimit(resource.RLIMIT_CORE, (0, 0))
    work.mkdir()
    numeric = native / "numeric"
    require(digest(numeric / "osdi-precision-worker") == WORKER and
            digest(numeric / "numeric-profile.json") == PROFILE, "Worker identity")
    sdk, binary = build(work, native / "worker-source")
    program = compile_fixtures(work, sdk)
    result = link(work / "linked", sdk, [work / "descriptor.o"], program, PROGRAM, SEMANTIC,
                  1, work / "check")
    image = result.pop("image")
    run(work / "sanitized", image, program)
    result["refusals"] = negatives(work, sdk, program, image)
    baseline = consume(work, binary, numeric, "baseline", work / "array.dylib")
    observed = consume(work, binary, numeric, "trial", image)
    require(baseline == observed, "Public reports differ")
    require(check_pins(work / "consumer") == sdk and digest(image) == result["imageSHA256"],
            "Inputs changed")
    result.update(workerSHA256=WORKER, consumerSHA256=digest(binary), analyticOnly=True,
                  precision=observed[1], api=observed[0])
    print(json.dumps(result, indent=2))


if __name__ == "__main__":
    main(Path(sys.argv[1]).resolve(), Path(sys.argv[2]).resolve(strict=True))
