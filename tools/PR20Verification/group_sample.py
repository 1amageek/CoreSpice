"""Bounded group observation for the Darwin arm64 PR20 supervisor."""
import ctypes
import errno
import os
import struct
import sys
import time


class GroupSample:
    def __init__(self):
        if sys.platform != 'darwin' or os.uname().machine != 'arm64':
            raise RuntimeError("Require the verified Darwin arm64 libproc ABI")
        api = ctypes.CDLL('/usr/lib/libproc.dylib', use_errno=True)
        self.members = api.proc_listpids
        self.members.argtypes = (ctypes.c_uint32, ctypes.c_uint32, ctypes.c_void_p, ctypes.c_int)
        self.members.restype = ctypes.c_int
        self.info = api.proc_pidinfo
        self.info.argtypes = (ctypes.c_int, ctypes.c_int, ctypes.c_uint64, ctypes.c_void_p, ctypes.c_int)
        self.info.restype = ctypes.c_int
        # The sole supervisor thread owns and reuses both buffers. libproc
        # borrows each only during the call. Never unpack a partial record.
        self.pids = (ctypes.c_int32 * 16384)()
        self.task = ctypes.create_string_buffer(96)

    @staticmethod
    def check_time(deadline):
        if time.monotonic() >= deadline:
            raise TimeoutError("Process group observation exceeded two seconds")

    def read(self, group, budget, deadline):
        if not 0 < group < 2**31:
            raise ValueError("Invalid process group")
        self.check_time(deadline)
        capacity = ctypes.sizeof(self.pids)
        ctypes.set_errno(0)
        size = self.members(2, group, self.pids, capacity)  # PROC_PGRP_ONLY
        error = ctypes.get_errno()
        budget.charge(1 + 3 * min(capacity, max(0, size)))
        if size < 0 or (not size and error):
            raise OSError(error, "Group enumeration failed")
        if size >= capacity or size % 4:
            raise ValueError("Truncated process list")
        rows = []
        seen = set()
        for index in range(size // 4):
            self.check_time(deadline)
            pid = self.pids[index]
            budget.charge(3)
            if pid <= 0 or pid in seen:
                raise ValueError("Invalid group member")
            seen.add(pid)
            try:
                if os.getpgid(pid) != group:
                    continue
                ctypes.set_errno(0)
                length = self.info(pid, 4, 0, self.task, 96)  # PROC_PIDTASKINFO
                error = ctypes.get_errno()
                budget.charge(3 * min(96, max(0, length)))
                if length != 96:
                    if length == 0 and error == errno.ESRCH:
                        continue
                    raise RuntimeError(f"Invalid task record length {length}, errno {error}")
                if os.getpgid(pid) == group:
                    rows.append(dict(pid=pid, rssBytes=struct.unpack_from('=Q', self.task, 8)[0]))
            except ProcessLookupError:
                # A listed process exited between the group and task reads.
                continue
        self.check_time(deadline)
        return rows
