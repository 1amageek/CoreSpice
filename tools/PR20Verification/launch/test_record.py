import subprocess
import sys
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest import TestCase, main
from record import record, wait_for_receipt


class ResultTests(TestCase):
    def setUp(self):
        tmp = TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.output = self.root / "launch.stdout"
        self.output.touch()
        self.receipt = self.root / "attempt-r1/actual-original-export.json"
        self.receipt.parent.mkdir()

    def test_close_once(self):
        (self.root / "post_export.py").write_text(
            "import sys\nassert sys.argv[1:]==['--finalize','--admission-sha256','abc','--pgid','11']\nprint('post')")
        (self.root / "final_check.py").write_text("print('review')")
        with subprocess.Popen([sys.executable, "-B", "-c",
                "import time,sys,pathlib\ntime.sleep(.1)\npathlib.Path(sys.argv[1]).touch()\n"
                "pathlib.Path(sys.argv[2]).write_text('done')", self.receipt, self.output]) as child:
            record(self.root, self.root, "abc", "11", 3)
            self.assertEqual(child.wait(timeout=2), 0)
        with self.assertRaises(FileExistsError):
            record(self.root, self.root, "abc", "11", 1)
        self.assertEqual((self.root / "post.log").read_text(), "post\n")
        self.assertEqual((self.root / "verified.log").read_text(), "review\n")

    def test_incomplete_or_closed(self):
        with self.assertRaises(TimeoutError):
            wait_for_receipt(self.root, .02)
        self.output.write_text("done")
        with self.assertRaises(FileNotFoundError):
            wait_for_receipt(self.root, .02)
        self.receipt.touch()
        (self.root / "outcome-metadata-r1.json").touch()
        with self.assertRaises(FileExistsError):
            wait_for_receipt(self.root, .02)

    def test_post_failure(self):
        self.output.write_text("done")
        self.receipt.touch()
        (self.root / "post_export.py").write_text("raise SystemExit('post error')")
        with self.assertRaises(subprocess.CalledProcessError):
            record(self.root, self.root, "abc", "11", 1)
        self.assertEqual((self.root / "post.err").read_text(), "post error\n")
        self.assertFalse((self.root / "verified.log").exists())


if __name__ == "__main__":
    main()
