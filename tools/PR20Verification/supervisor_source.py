"""Materialize the checked native sampler in the single pinned script."""
from pathlib import Path

HERE = Path(__file__).resolve().parent


def native_supervisor(original):
    start = "        with tempfile.TemporaryFile(dir=prefix.parent)"
    end = "        live=rows;rss="
    mark = "    def sample(paid=budget):"
    if any(original.count(token) != 1 for token in (start, end, mark)):
        raise ValueError("Unexpected baseline sample layout")
    before, block = original.split(start)
    removed, after = block.split(end)
    if removed.count("subprocess.run(['/bin/ps','-g'") != 1:
        raise ValueError("Missing baseline group read")
    before = before.replace(mark, "    sampler=GroupSample()\n" + mark)
    body = before + "        rows=sampler.read(pgid,paid,before+2)\n" + end + after
    return (HERE / "group_sample.py").read_text() + "\n\n" + body
