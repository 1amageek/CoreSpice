"""Exercise the actual table writer and fault boundaries without an SDK claim."""
import os
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, os.environ['pr'])
from Budget import Budget, Refusal
import ProgramExport

candidate = Path(sys.argv.pop(1)).resolve(strict=True)
ProgramExport.__path__ = [str(candidate), *ProgramExport.__path__]
from ProgramExport.Tables import Tables, ExportLimits, SECTIONS

assert Path(sys.modules[Tables.__module__].__file__).parent == candidate


class Sections(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory(dir=Path.cwd())
        self.root = Path(self.tmp.name)
        self.out = self.root / 'candidate.program'
        self.limits = ExportLimits(2**20, 20000, 2**22, 0)
        self.budget = Budget(2**25)
        self.before = len(os.listdir('/dev/fd'))

    def tearDown(self):
        self.tmp.cleanup()
        self.assertEqual(len(os.listdir('/dev/fd')), self.before)

    def writer(self):
        t = Tables(self.root / 'sections', self.budget, self.limits)
        self.addCleanup(t.close)
        for i in range(8193):
            t.row('registers', i, 0)
        for i in range(3):
            t.row('functions', *([i]*6))
        for i in range(11):
            t.row('nodes', *([i]*4))
        return t

    def test_lifetime(self):
        t = self.writer()
        try:
            self.assertFalse(list(t.directory.iterdir()))
            files = list(t.files.values())
            self.assertTrue(all(os.fstat(f.fileno()).st_nlink == 0 for f in files))
            read = os.pread
            sizes = []

            def inspect(fd, size, offset):
                self.assertTrue(0 < size <= 65536)
                index = next(i for i, f in enumerate(files) if not f.closed and f.fileno() == fd)
                self.assertTrue(all(f.closed for f in files[:index]))
                sizes.append(size)
                return read(fd, size, offset)

            with patch.object(os, 'pread', inspect):
                fact = t.finish(self.out, bytes(32))
            self.assertEqual(sizes, [65536, 8, 72, 176])
            self.assertTrue(all(f.closed for f in files))
            self.assertEqual(fact['storageOfferBytes'], 2*self.limits.bytes)
            self.assertEqual(t.files, {})
        finally:
            t.close()

    def test_reject_truncated(self):
        t = self.writer()
        try:
            with patch.object(os, 'pread', return_value=b''), self.assertRaisesRegex(Refusal, 'truncated'):
                t.finish(self.out, bytes(32))
        finally:
            t.close()

    def test_mutation(self):
        t = self.writer()
        read = os.pread

        def mutate(fd, size, offset):
            data = read(fd, size, offset)
            os.ftruncate(fd, 70000)
            return data

        try:
            with patch.object(os, 'pread', mutate), self.assertRaisesRegex(Refusal, 'changed during packing'):
                t.finish(self.out, bytes(32))
        finally:
            t.close()

    def test_cancel_and_retry_close(self):
        t = self.writer()
        stream = t.files['registers']
        self.budget.cancelled = lambda: stream.closed
        try:
            with self.assertRaisesRegex(Refusal, 'cancelled'):
                t.finish(self.out, bytes(32))
            self.assertTrue(stream.closed)
            self.assertNotIn('registers', t.files)
        finally:
            t.close()

    def test_close_failure(self):
        t = self.writer()
        stream = t.files['registers']
        try:
            with patch.object(stream, 'close', side_effect=OSError('live handle')):
                with self.assertRaisesRegex(OSError, 'live handle'):
                    t.finish(self.out, bytes(32))
                with self.assertRaisesRegex(OSError, 'live handle') as caught:
                    t.close()
                self.assertIs(caught.exception.cleanup_owner, t)
                self.assertEqual(t.files, {'registers': stream})
        finally:
            t.close()

    def test_setup_failure(self):
        real = tempfile.TemporaryFile
        files = []

        def fail(**kwargs):
            if len(files) == 5:
                raise OSError('injected open')
            files.append(real(**kwargs))
            return files[-1]

        with patch.object(tempfile, 'TemporaryFile', fail), self.assertRaisesRegex(OSError, 'injected open'):
            Tables(self.root / 'sections', self.budget, self.limits)
        self.assertTrue(all(f.closed for f in files))

    def test_count(self):
        with patch.object(tempfile, 'TemporaryFile', side_effect=AssertionError):
            t = Tables(self.root / 'sections', self.budget, self.limits, count_only=True)
            self.assertEqual(len(t.counts), len(SECTIONS))
            self.assertEqual(t.files, {})
            t.close()


if __name__ == '__main__':
    unittest.main()
