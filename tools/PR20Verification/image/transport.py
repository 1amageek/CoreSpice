"""File-backed arm64 link for the pinned descriptor-zero transport."""
import hashlib
from pathlib import Path
import struct
import subprocess

HERE = Path(__file__).resolve().parent
CFLAGS = ["-std=c11", "-D_DARWIN_C_SOURCE", "-Wall", "-Wextra", "-Werror"]


def digest(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def validate(program, expected, profile, raw_nodes):
    if program.resolve(strict=True) != program or not program.is_file():
        raise ValueError("Program is not a direct regular file")
    size = program.stat().st_size
    if not 248 <= size <= 2**31:
        raise ValueError("Program extent")
    with program.open("rb") as stream:
        header = struct.unpack("<8sIIQIIII32s", stream.read(72))
    if header[:8] != (b"OSDIPR1\0", 1, 248, size, 1, 0, raw_nodes, 0):
        raise ValueError("OSDIPR1 descriptor or extent")
    if header[8].hex() != profile:
        raise ValueError("Semantic profile")
    if digest(program) != expected:
        raise ValueError("Program identity")
    return size


def link(directory, sdk, objects, program, expected, profile, raw_nodes, verifier):
    """Use trusted native objects only. Input qualification belongs to the caller."""
    size = validate(program, expected, profile, raw_nodes)
    directory.mkdir()
    record = directory / "precision.o"
    image = directory / "candidate.dylib"
    subprocess.run(["clang", *CFLAGS, "-arch", "arm64", "-fvisibility=hidden",
                    "-I", sdk / "Sources/COSDI/include", f"-DPROGRAM_BYTES={size}",
                    "-c", HERE / "PrecisionExport.c", "-o", record], check=True, timeout=30)
    subprocess.run(["clang", "-arch", "arm64", "-dynamiclib", *objects, record,
                    "-Xlinker", "-sectcreate", "-Xlinker", "__TEXT", "-Xlinker", "__osdipr1",
                    "-Xlinker", program, "-Wl,-sectalign,__TEXT,__osdipr1,8", "-o", image],
                   check=True, timeout=120)
    subprocess.run([verifier, image, program], check=True, timeout=90)
    if validate(program, expected, profile, raw_nodes) != size:
        raise ValueError("Input changed during link")
    return dict(image=image, imageSHA256=digest(image), programSHA256=expected,
                semanticProfileSHA256=profile, bytes=size, descriptorIndex=0)
