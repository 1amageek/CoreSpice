"""Check file transport at the retained R42 extent, with no model inference."""
import json
from pathlib import Path
import struct
import sys
import tempfile
import time
from transport import digest, link

target = 1015594862
work = Path(sys.argv[1]).resolve(strict=True)
sdk = Path(sys.argv[2]).resolve(strict=True)
original = work / "input/linear.program"
if digest(original) != "9ba493ab36c5504dd239fdf256ef1127a1b85a4c87ed4538d95066f814451abd":
    raise ValueError("Expected the SDK analytic source")
data = bytearray(original.read_bytes())
# Enlarge only the unused tail of the final string pool. No model is loaded
# for evaluation and no large source initializer is compiled.
offset, count, stride = struct.unpack_from("<QII", data, 232)
if stride != 1 or offset + count != len(data):
    raise ValueError("String extent")
struct.pack_into("<Q", data, 16, target)
struct.pack_into("<I", data, 240, target-offset)
with tempfile.TemporaryDirectory(dir=work) as tmp:
    trial = Path(tmp)
    path = trial / "scale.program"
    with path.open("xb") as stream:
        stream.write(data)
        stream.truncate(target)
    sha = digest(path)
    start = time.monotonic()
    result = link(trial / "large", sdk, [work / "descriptor.o"], path, sha, data[40:72].hex(), 1,
                  work / "check")
    image = result.pop("image")
    result.update(linkAndVerifySeconds=time.monotonic()-start, imageBytes=image.stat().st_size,
                  fixtureOnly=True, sdkQueries=0)
    print(json.dumps(result, indent=2))
