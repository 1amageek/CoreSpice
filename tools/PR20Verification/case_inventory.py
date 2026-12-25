"""Content admission for independently frozen PR20 requests and R29 calibration."""
import hashlib
import itertools
import json
import re
from pathlib import Path

PVT = {"tt": "tt_025C_1v80", "ss": "ss_100C_1v60", "ff": "ff_n40C_1v95"}
ROLES = ("design", "sdc", "spef", "request", "sourceFamilies", "observations",
         "tolerances", "resources", "pvtFacts", "cards", "model", "modelSetup")
R29 = {
    "ff": "9a084480959956e2c52d5fc434bca150b757725f0bd1e89de0eaabdaffe5aba1",
    "ss": "5116afad1af337792793f219a370b4666416958b48dc50aab835e91cc1b3e79c",
    "tt": "5c340c87e70199c9dfbfeeca1d4dc4bc30bf8866ed6eb6907f3539d52a0897e8",
}


class InventoryError(ValueError):
    """A required input cannot be identified or reproduced."""


def require(condition, context):
    if not condition:
        raise InventoryError(context)


def unique(pairs):
    obj = {}
    for key, value in pairs:
        require(key not in obj, key)
        obj[key] = value
    return obj


def load(raw, expected, limit):
    require(len(raw) <= limit and hashlib.sha256(raw).hexdigest() == expected, "manifest")
    try:
        return json.loads(raw, object_pairs_hook=unique)
    except (UnicodeError, RecursionError, ValueError) as error:
        raise InventoryError("invalid manifest") from error


def check(path, size, digest):
    hasher = hashlib.sha256()
    try:
        require(path.is_file() and path.stat().st_size == size, str(path))
        with path.open("rb") as stream:
            remaining = size
            while remaining:
                block = stream.read(min(remaining, 65536))
                require(block, str(path))
                remaining -= len(block)
                hasher.update(block)
            require(not stream.read(1), str(path))
    except OSError as error:
        raise InventoryError(str(path)) from error
    require(hasher.hexdigest() == digest, str(path))


def verify(raw, expected, root, budget):
    """Return the complete axis map only after every content pin matches."""
    doc = load(raw, expected, budget)
    require(type(doc) is dict and set(doc) == {"version", "subjects", "rc", "cases"}
            and type(doc["version"]) is int and doc["version"] == 1, "schema")
    for field, count in (("subjects", 4), ("rc", 3)):
        values = doc[field]
        require(type(values) is list and len(values) == count
                and all(type(x) is str and x.strip() for x in values)
                and len(set(values)) == count, field)
    pending = set(itertools.product(doc["subjects"], doc["rc"], PVT))
    require(type(doc["cases"]) is list and len(doc["cases"]) == len(pending), "matrix")
    remaining = budget - len(raw)
    root = root.resolve()
    result = {}
    for row in doc["cases"]:
        require(type(row) is dict and set(row) == {"subject", "rc", "pvt", "pins"}, "case")
        key = row["subject"], row["rc"], row["pvt"]
        require(all(type(x) is str for x in key) and key in pending, key)
        pending.remove(key)
        require(type(row["pins"]) is dict and set(row["pins"]) == set(ROLES), key)
        identity = ["CoreSpice.PR20.1", *key, PVT[key[2]]]
        for role in ROLES:
            pin = row["pins"][role]
            require(type(pin) is list and len(pin) == 3, role)
            name, size, digest = pin
            require(type(name) is str and name and not Path(name).is_absolute()
                    and type(size) is int and 0 < size <= remaining
                    and type(digest) is str and re.fullmatch("[a-f0-9]{64}", digest), role)
            path = (root / name).resolve()
            require(path.is_relative_to(root), role)
            remaining -= size
            check(path, size, digest)
            identity.append([role, size, digest])
        encoded = json.dumps(identity, separators=(",", ":"), ensure_ascii=True).encode()
        result[key] = hashlib.sha256(encoded).hexdigest()
    require(not pending, "missing cases")
    return result


def audit_calibration(root):
    """Read pinned R29 inputs and distinguish unavailable facts from verified files."""
    base = root / "Products/CoreSpice/.verification/guarantee-completion-20261025/pvt-current/canonical-pvt-r29"
    result = {}
    for corner, digest in R29.items():
        with (base / "inputs" / (corner + ".json")).open("rb") as stream:
            doc = load(stream.read(65537), digest, 65536)
        require(doc["pvt"]["conditionName"] == PVT[corner], corner)
        roles = {name: row for name, row in doc.items() if type(row) is dict and "path" in row}
        roles.update({row["key"]: row for row in doc["sourceFiles"]})
        roles.update({name: doc["pvt"][name] for name in ("admission", "summary")})
        passed, missing, changed = [], [], []
        for role, pin in roles.items():
            original = Path(pin["path"])
            parts = original.parts
            path = original
            if "LSI" in parts:
                relative = Path(*parts[parts.index("LSI")+1:])
                if relative.parts[0] in ("CoreSpice", "PEXEngine"):
                    relative = Path("Products") / relative
                path = root / relative
            if role == "sameCandidateLiberty" and not path.is_file():
                path = root / "Products/PhysicalDesignEngine/Tests/PhysicalLogicHandoffTests/Fixtures/NativeCTS/Sky130/timing.lib"
            if not path.is_file():
                missing.append(role)
                continue
            try:
                check(path, pin["bytes"], pin["sha256"])
            except InventoryError:
                changed.append(role)
            else:
                passed.append(role)
        result[corner] = dict(verified=passed, unavailable=missing, mismatched=changed)
    return result


if __name__ == "__main__":
    audit = audit_calibration(Path(__file__).resolve().parents[4])
    print(json.dumps(audit, sort_keys=True))
    raise SystemExit(1 if any(row["unavailable"] or row["mismatched"] for row in audit.values()) else 0)
