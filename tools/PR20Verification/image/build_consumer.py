"""Build a fresh analytic public consumer from the pinned SDK template."""
import json
from pathlib import Path
import shutil
import subprocess
import sys
from transport import digest

LOCK = "bc9ae90a5cc752c50010f21b6b0b182bcf3c7bc9ce56cb07a68e98dbe2f8394a"
REVISION = "d8b79384183781efee4e91458e5d0ab71d837e43"
URL = "https://github.com/1amageek/swift-osdi.git"


def require(condition, message):
    if not condition:
        raise RuntimeError(message)


def output(*args):
    return subprocess.check_output(args, text=True, timeout=30).strip()


def check_pins(package):
    lock = package / "Package.resolved"
    require(digest(lock) == LOCK, "Dependency lock changed")
    pins = {item["identity"]: item for item in json.loads(lock.read_bytes())["pins"]}
    state = json.loads((package / ".build/workspace-state.json").read_bytes())["object"]
    for dep in state["dependencies"]:
        pin = pins.pop(dep["packageRef"]["identity"])
        checkout = package / ".build/checkouts" / dep["subpath"]
        require(checkout.resolve(strict=True) == checkout and
                checkout.name.lower() == pin["identity"] and
                dep["packageRef"]["location"] == pin["location"] and
                dep["state"]["name"] == "sourceControlCheckout" and
                dep["state"]["checkoutState"] == pin["state"] and
                output("git", "-C", checkout, "rev-parse", "HEAD") == pin["state"]["revision"] and
                not output("git", "-C", checkout, "status", "--porcelain"), "Unexpected checkout")
    require(not pins, "Incomplete checkout")
    sdk = package / ".build/checkouts/swift-osdi"
    for source in (package / "Sources/OSDIConsumer").glob("*.swift"):
        require(digest(source) == digest(sdk / "Tools/OSDIConsumerVerification" / source.name),
                "Consumer source mismatch")
    return sdk


def build(work, retained):
    version = output("swift", "--version")
    require("(swift-6.4-RELEASE)" in version and "Target: arm64-apple-macosx" in version, version)
    (work / "swift.version").write_text(version + "\n")
    templates = retained / "Tools/OSDIConsumerVerification"
    require(digest(templates / "verify_consumer.py") ==
            "e577381c1080c04f0a222fe5d67248314868dc15ad3214c22836752bf1dde88f", "Template")
    sys.path.insert(0, str(templates))
    from verify_consumer import manifest
    package = work / "consumer"
    sources = package / "Sources/OSDIConsumer"
    sources.mkdir(parents=True)
    for name in ("ConsumerEntry", "ConsumerFailure", "ConsumerSnapshot", "PrecisionConsumerProbe"):
        shutil.copyfile(templates / (name + ".swift"), sources / (name + ".swift"))
    pins = json.loads((retained / "Package.resolved").read_bytes())["pins"]
    foundation = next(p for p in pins if p["identity"] == "circuitefoundation")
    pins.append(dict(identity="swift-osdi", kind="remoteSourceControl", location=URL,
                     state=dict(revision=REVISION, version="2.0.0")))
    lock = package / "Package.resolved"
    lock.write_text(json.dumps(dict(pins=pins, version=2), indent=2))
    require(digest(lock) == LOCK, "Unexpected dependency lock")
    (package / "Package.swift").write_text(manifest(
        URL, REVISION, "2.0.0", foundation["location"], foundation["state"]["revision"],
        foundation["state"]["version"]))
    command = ["swift", "build", "--package-path", package, "--force-resolved-versions"]
    with (work / "build.log").open("xb") as log:
        subprocess.run([*command, "--product", "OSDIConsumer", "--disable-index-store",
                        "-debug-info-format", "none", "-j", "2"], stdout=log,
                       stderr=subprocess.STDOUT, timeout=540, check=True)
    binary = Path(output(*command, "--show-bin-path")) / "OSDIConsumer"
    require(binary.resolve(strict=True).is_relative_to(package / ".build"), "Consumer path")
    return check_pins(package), binary
