"""Exercise rejection and identity of the isolated storage projection."""
import hashlib
from pathlib import Path
import sys
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import stage_sections as stage
from materialize import HERE
from section_source import section_writer


class StageTests(unittest.TestCase):
    def test_reject_old_start(self):
        with TemporaryDirectory() as d:
            other = Path(d)
            stage.check_unissued(other)
            for name in stage.EXCLUDED:
                path = other / name
                path.touch()
                with self.assertRaises(FileExistsError):
                    stage.check_unissued(other)
                path.unlink()
                path.symlink_to(other / 'absent')
                with self.assertRaises(FileExistsError):
                    stage.check_unissued(other)
                path.unlink()

    def test_version(self):
        source = (HERE / 'candidate/Tables.py').read_bytes()
        self.assertEqual(hashlib.sha256(section_writer(source)).hexdigest(), stage.WRITER)
        with self.assertRaises(ValueError):
            section_writer(source + b' ')
        for source in ('', 'xyzxyz'):
            with self.assertRaises(ValueError):
                stage.change(source, 'xyz', 'abc')

    def test_stale_writer_and_history(self):
        with TemporaryDirectory() as d, patch.object(stage, 'prepare_inputs') as prepare:
            base = Path(d).resolve()
            table = base / 'candidate/Tables.py'
            table.parent.mkdir()
            table.write_bytes((HERE / 'candidate/Tables.py').read_bytes())
            with self.assertRaisesRegex(ValueError, 'Identity mismatch'):
                stage.stage(base / 'matched')
            table.write_bytes(section_writer(table.read_bytes()))
            with patch.object(stage, 'SAMPLES', '0'*64), self.assertRaisesRegex(ValueError, 'Identity mismatch'):
                stage.stage(base / 'matched')
            prepare.assert_not_called()


if __name__ == '__main__':
    unittest.main()
