"""Check R47 source reconstruction and failure isolation without dispatch."""
import json
from pathlib import Path
import sys
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import successor_r47 as target


class SuccessorTests(unittest.TestCase):
    def test_rejects_closed_or_partial_directories(self):
        with TemporaryDirectory() as tmp:
            for occupied in ("run", "review"):
                base = Path(tmp).resolve() / occupied
                base.mkdir()
                (base / occupied).mkdir()
                with patch.object(target, "RUN", base / "run"), patch.object(target, "REVIEW", base / "review"):
                    with self.assertRaises(FileExistsError):
                        target.stage(base)
                    self.assertEqual(list(base.iterdir()), [base / occupied])

    def test_rejects_wrong_receipts_and_fixtures_before_output(self):
        with TemporaryDirectory() as tmp:
            base = Path(tmp).resolve()
            run, review = base / "run", base / "review"
            with patch.object(target, "RUN", run), patch.object(target, "REVIEW", review):
                for key in ("OUTCOME", "SUPERVISOR", "PROJECTION"):
                    with patch.object(target, key, "0" * 64), self.assertRaisesRegex(ValueError, "Identity mismatch"):
                        target.stage(base)
                fixtures = json.loads((target.HERE / "r46.json").read_bytes())["fixtures"]
                for name in fixtures:
                    (base / name).parent.mkdir(parents=True, exist_ok=True)
                    (base / name).write_bytes(b"wrong")
                with self.assertRaisesRegex(ValueError, "Identity mismatch"):
                    target.stage(base)
                self.assertFalse(run.exists() or review.exists())


if __name__ == "__main__":
    unittest.main()
