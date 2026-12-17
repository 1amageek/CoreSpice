"""Restore the authored portion of a run without touching live evidence."""
import argparse
import hashlib
import json
import subprocess
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[3]


def verify(path, digest):
    if path.resolve(strict=True) != path or not path.is_file():
        raise ValueError(f"Unexpected location {path}")
    with path.open("rb") as stream:
        if hashlib.file_digest(stream, "sha256").hexdigest() != digest:
            raise ValueError(f"Identity mismatch for {path}")


def restore(destination, pins, *, baseline=False):
    pending = {}
    folders = {"control": "run", "review": "review", "candidate": "run/projected"}
    for name, digest in pins.items():
        folder, leaf = Path(name).parts
        if leaf in ("..", "."):
            raise ValueError(name)
        if baseline:
            revision = '738a53d74e88699585bf41222e962dc935049268'
            data = subprocess.check_output(
                ['git', 'show', f'{revision}:tools/PR20Verification/{name}'], cwd=HERE)
        else:
            data = (HERE / name).read_bytes()
        if folder == "control":
            data = data.replace(b"@WORKSPACE@", bytes(ROOT))
        if hashlib.sha256(data).hexdigest() != digest:
            raise ValueError(f"Source mismatch for {name}")
        pending[destination / folders[folder] / leaf] = data
    destination.mkdir()
    for path, data in pending.items():
        path.parent.mkdir(exist_ok=True, parents=True)
        with path.open("xb") as output:
            output.write(data)
    print("Materialized", len(pending), "files")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("destination", type=Path)
    parser.add_argument("--check-r46", action="store_true")
    args = parser.parse_args()
    record = json.loads((HERE / "r46.json").read_bytes())
    if args.check_r46:
        for relative, digest in record["guards"].items():
            verify(ROOT / relative, digest)
        print("Verified", len(record["guards"]), "guards")
    restore(args.destination, record["files"], baseline=True)
