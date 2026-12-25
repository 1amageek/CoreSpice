import json
import tempfile
import unittest
from hashlib import sha256
from itertools import product
from pathlib import Path

from case_inventory import InventoryError, ROLES, PVT, verify


class InventoryTests(unittest.TestCase):
    def test_actual_replay_and_substitution(self):
        with tempfile.TemporaryDirectory() as path:
            root = Path(path)
            subjects, corners = list("abcd"), ["min", "nom", "max"]
            rows = []
            for i, (s, r, p) in enumerate(product(subjects, corners, PVT)):
                pins = {}
                for role in ROLES:
                    name = f"{i}-{role}"
                    data = name.encode()
                    (root / name).write_bytes(data)
                    pins[role] = [name, len(data), sha256(data).hexdigest()]
                rows.append(dict(subject=s, rc=r, pvt=p, pins=pins))
            doc = dict(version=1, subjects=subjects, rc=corners, cases=rows)

            def check(data, budget=1000000):
                raw = json.dumps(data).encode()
                return verify(raw, sha256(raw).hexdigest(), root, budget)

            result = check(doc)
            self.assertEqual(len(set(result.values())), 36)
            for bad in [rows[:-1], rows[:-1]+rows[:1], rows+[rows[0]]]:
                with self.assertRaises(InventoryError):
                    check(dict(doc, cases=bad))
            with self.assertRaises(InventoryError):
                check(doc, 1)
            with self.assertRaises(InventoryError):
                verify(json.dumps(doc).encode(), "0"*64, root, 1000000)
            (root / "0-cards").write_bytes((root / "1-cards").read_bytes())
            with self.assertRaises(InventoryError):
                check(doc)
            (root / "0-cards").unlink()
            with self.assertRaises(InventoryError):
                check(doc)

    def test_reject_duplicate_manifest_keys(self):
        raw = b'{"version":1,"version":2}'
        with self.assertRaises(InventoryError):
            verify(raw, sha256(raw).hexdigest(), Path.cwd(), 1000)
