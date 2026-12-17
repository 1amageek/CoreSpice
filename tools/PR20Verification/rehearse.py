"""Stage the current projection with the original local inputs for a preflight only."""
import argparse
import json
import shutil
from pathlib import Path
from materialize import HERE, ROOT, verify

BASE = ROOT / "Products/CoreSpice/.verification/guarantee-completion-20261025/program-export"
REFERENCE = BASE / "original-export-r46"


def stage(destination, review):
    if (destination.parent != BASE or not destination.name.startswith("rehearsal-")
            or destination.resolve() != destination or review.exists() or destination.exists()):
        raise ValueError("Require new isolated rehearsal directories")
    write_inputs(destination, review)


def write_inputs(destination, review):
    source = json.loads((HERE / "r46.json").read_bytes())
    inputs = ["qualification.json", "consumer-floor-qualification.json", "inventory-qualification.json",
              "original-SourceStageRematerialization.py", "original-TestSourceStageRematerialization.py",
              "original-TestSourceCStringCycles.py"]
    for name in inputs:
        verify(REFERENCE / name, source["guards"][str((REFERENCE / name).relative_to(ROOT))])
    for name, digest in source["fixtures"].items():
        verify(review.parent / "pr20-r46" / name, digest)
    checkpoint = (HERE / "candidate.sha256").read_text()
    pins = {name: digest for digest, name in (row.split() for row in checkpoint.splitlines())}
    if len(pins) != 11 or set(pins) != {str(f.relative_to(HERE)) for f in (HERE / "candidate").iterdir()}:
        raise ValueError("Unexpected projection")
    for name, digest in pins.items():
        verify(HERE / name, digest)
    destination.mkdir()
    review.mkdir()
    for name in inputs:
        shutil.copyfile(REFERENCE / name, destination / name)
    for folder, target in [("control", destination), ("review", review)]:
        for name in source["files"]:
            if Path(name).parent == Path(folder):
                data = (HERE / name).read_bytes().replace(b"@WORKSPACE@", bytes(ROOT))
                with (target / Path(name).name).open("xb") as out:
                    out.write(data)
    shutil.copytree(HERE / "candidate", destination / "projected")
    (review / "checkpoint.sha256").write_text(checkpoint)
    (review / "candidate").symlink_to(destination / "projected", target_is_directory=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("destination", type=Path)
    parser.add_argument("review", type=Path)
    args = parser.parse_args()
    stage(args.destination, args.review)
