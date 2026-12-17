"""Derive the anonymous section writer from the pinned historical projection."""
import hashlib
from pathlib import Path
import sys


def section_writer(original):
    if hashlib.sha256(original).hexdigest() != '3ea7a33c029cceaf2d5aebdb5b4e1d5ab09ecd12f50ebe65cda835180d5ea92e':
        raise ValueError('Unexpected table writer')
    source = original.decode()
    creation = "if not count_only:self.files[name]=(directory/(name+'.section')).open('xb',buffering=65536)"
    opening = "with (self.directory/(name+'.section')).open('rb',buffering=0)as source:"
    end = "            if written!=cursor:"
    for marker in (creation, opening, end):
        if source.count(marker) != 1:
            raise ValueError('Missing section lifetime boundary')
    source = source.replace('import struct\n', 'import struct\nimport tempfile\n')
    source = source.replace(creation, """if not count_only:
                    stream = tempfile.TemporaryFile(mode='w+b', buffering=65536, dir=directory)
                    self.files[name] = stream
                    if os.fstat(stream.fileno()).st_nlink != 0:
                        raise Refusal('export-identity', 'Anonymous section descriptor required')""")
    before, rest = source.split(opening)
    _, after = rest.split(end)
    return (before + """source = self.files[name]
                fd = source.fileno()
                initial = os.fstat(fd)
                if initial.st_size != remaining or initial.st_nlink != 0:
                    raise Refusal('export-identity', 'Section length or ownership changed before packing')
                while remaining:
                    self.budget.charge(0)
                    chunk = os.pread(fd, min(65536, remaining), initial.st_size - remaining)
                    if not chunk:
                        raise Refusal('export-identity', 'Section truncated during packing')
                    write(chunk)
                    remaining -= len(chunk)
                final = os.fstat(fd)
                if (initial.st_dev, initial.st_ino, initial.st_size, initial.st_mtime_ns, initial.st_ctime_ns) != (
                        final.st_dev, final.st_ino, final.st_size, final.st_mtime_ns, final.st_ctime_ns):
                    raise Refusal('export-identity', 'Section changed during packing')
                # Retain ownership until close succeeds, including for empty sections.
                source.close()
                del self.files[name]
""" + end + after).encode()


if __name__ == '__main__':
    original = Path(__file__).resolve().parent / 'candidate/Tables.py'
    with Path(sys.argv[1]).open('xb') as out:
        out.write(section_writer(original.read_bytes()))
