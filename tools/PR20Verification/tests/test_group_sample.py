"""Verify the native monitor against stable sleeping processes and failed reads."""
import ctypes
import errno
import os
from pathlib import Path
import subprocess
import sys
import time
import unittest
from unittest.mock import patch

here = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(here))
sys.path.insert(0, str(here.parents[3]/'tools/OfficialBSIM4Provider/SourcePrecision'))
from Budget import Budget, Refusal
from group_sample import GroupSample


class Groups(unittest.TestCase):
    def setUp(self):
        self.monitor = GroupSample()
        self.paid = Budget(40_000_000)

    def sample(self, group):
        return self.monitor.read(group, self.paid, time.monotonic()+2)

    def test_inputs(self):
        def listing(*args):
            self.monitor.pids[0] = self.monitor.pids[1] = os.getpid()
            return size
        for size in (-1, 2, 8, 65536):
            with patch.object(self.monitor, 'members', listing), self.assertRaises((OSError, ValueError)):
                self.sample(os.getpgrp())
        size = 4
        with patch.object(self.monitor, 'members', listing):
            for length in (-1, 0, 95, 97):
                with patch.object(self.monitor, 'info', return_value=length), self.assertRaises(RuntimeError):
                    self.sample(os.getpgrp())
            with patch.object(self.monitor, 'info', return_value=96), patch('os.getpgid', side_effect=[7, 8]):
                self.assertEqual(self.sample(7), [])
            with patch.object(self.monitor, 'info', side_effect=PermissionError()), self.assertRaises(PermissionError):
                self.sample(os.getpgrp())
            with self.assertRaises(Refusal):
                self.monitor.read(os.getpgrp(), Budget(1), time.monotonic()+2)
        def denied(*args):
            ctypes.set_errno(errno.EPERM)
            return 0
        with patch.object(self.monitor, 'members', denied), self.assertRaises(PermissionError):
            self.sample(os.getpgrp())
        with self.assertRaises(TimeoutError):
            self.monitor.read(os.getpgrp(), self.paid, time.monotonic()-1)
        with patch.object(self.monitor, 'members', return_value=0), patch('time.monotonic', side_effect=[1., 3.]):
            with self.assertRaises(TimeoutError):
                self.monitor.read(os.getpgrp(), self.paid, 2.)

    def test_live(self):
        leader = subprocess.Popen(['/bin/sleep', '110'], process_group=0)
        peer = None
        try:
            group = leader.pid
            peer = subprocess.Popen(['/bin/sleep', '110'], process_group=group)
            time.sleep(.35)
            def native():
                return {x['pid']:x['rssBytes'] for x in self.sample(group)}
            def legacy():
                rows = subprocess.check_output(['/bin/ps','-g',str(group),'-o','pid=,pgid=,rss=,state='],
                                               timeout=2, text=True).splitlines()
                return {int(pid):1024*int(size) for pid, pgid, size, state in
                        (row.split() for row in rows) if int(pgid)==group and not state.startswith('Z')}
            matched = 0
            for _ in range(5):
                first = native()
                old = legacy()
                last = native()
                self.assertEqual(set(first), {leader.pid,peer.pid})
                self.assertEqual(set(old), set(first))
                if first==last:
                    self.assertEqual(first, old)
                    matched += 1
            self.assertGreater(matched, 0)
            for fn, count in ((legacy, 10), (native, 10000)):
                start = time.monotonic()
                for _ in range(count):
                    self.assertEqual(set(fn()), {leader.pid,peer.pid})
                print(fn.__name__, count, time.monotonic()-start, flush=True)
            peer.terminate()
            deadline = time.monotonic()+5
            while True:
                state = subprocess.check_output(['/bin/ps','-p',str(peer.pid),'-o','state='],
                                                timeout=2, text=True).strip()
                if state.startswith('Z'):
                    break
                self.assertLess(time.monotonic(), deadline)
                time.sleep(.05)
            self.assertEqual(set(native()), {group})
            peer.wait(timeout=3)
            leader.terminate()
            leader.wait(timeout=3)
            self.assertEqual(native(), {})
        finally:
            for child in (leader,peer):
                if child is not None and child.poll() is None:
                    child.kill()
                    child.wait(timeout=5)


if __name__ == '__main__':
    unittest.main()
