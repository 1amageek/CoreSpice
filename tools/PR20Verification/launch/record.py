"""Wait once for the macOS supervisor and run the original post-checks."""
from contextlib import closing
import os
from pathlib import Path
import select
import subprocess
import sys


def wait_for_receipt(run, seconds):
    with (run / "launch.stdout").open("rb") as stream, closing(select.kqueue()) as queue:
        event = select.kevent(stream.fileno(), filter=select.KQ_FILTER_VNODE,
                              flags=select.KQ_EV_ADD | select.KQ_EV_ONESHOT,
                              fflags=select.KQ_NOTE_WRITE)
        queue.control([event], 0, 0)
        if not os.fstat(stream.fileno()).st_size:
            if not queue.control(None, 1, seconds):
                raise TimeoutError("No supervisor output")
        if not os.fstat(stream.fileno()).st_size:
            raise RuntimeError("Empty supervisor output")
    if not (run / "attempt-r1/actual-original-export.json").is_file():
        raise FileNotFoundError("Missing terminal supervisor receipt")
    if (run / "outcome-metadata-r1.json").exists():
        raise FileExistsError("Outcome already recorded")


def record(run, review, digest, group, seconds):
    wait_for_receipt(run, seconds)
    with (review / "post.log").open("xb") as out, (review / "post.err").open("xb") as err:
        subprocess.run([sys.executable, "-B", run / "post_export.py", "--finalize",
                        "--admission-sha256", digest, "--pgid", group],
                       check=True, timeout=105, stdout=out, stderr=err)
    with (review / "verified.log").open("xb") as log:
        subprocess.run([sys.executable, "-B", review / "final_check.py"],
                       check=True, timeout=90, stdout=log, stderr=subprocess.STDOUT)


if __name__ == "__main__":
    if not __debug__ or os.environ.get("PYTHONOPTIMIZE"):
        raise RuntimeError("Verification requires assertions")
    record(Path(os.environ["z"]), Path(os.environ["r"]), os.environ["a37"],
           os.environ["group37"], int(sys.argv[1]))
