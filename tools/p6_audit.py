"""Compare two clean AutoFight builds with the stock, unencrypted Godot 4.7.1 pack format."""
import argparse
import hashlib
import zipfile
from pathlib import Path
import struct

def package(folder):
    data = (folder/"AutoFight/AutoFight.pck").read_bytes()
    if data[:4] != b"GDPC" or struct.unpack_from("<I",data,4)[0] != 4:
        raise ValueError("Unsupported pack version")
    offset, pos = struct.unpack_from("<QQ",data,24)
    result = {}
    count, = struct.unpack_from("<I",data,pos)
    pos += 4
    for _ in range(count):
        size, = struct.unpack_from("<I",data,pos)
        pos += 4
        name = data[pos:pos+size].rstrip(b"\x00").decode("utf8")
        pos += size
        start, size = struct.unpack_from("<QQ",data,pos)
        pos += 36
        if start+offset+size > len(data):
            raise ValueError(name)
        result[name] = data[start+offset:start+offset+size]
    if not count or count != len(result) or pos > len(data):
        raise ValueError("Duplicate or missing pack entries")
    return result


def audit(build):
    player = build / "AutoFight"
    expected = {"AutoFight.exe", "AutoFight.pck", "BUILD.txt", "README.txt", "NOTICES.txt"}
    checksums = {name: digest for digest, name in (line.split("  ", 1)
                 for line in (player/"SHA256SUMS.txt").read_text().splitlines())}
    if checksums.keys() != expected:
        raise ValueError("Wrong manifest")
    archive, = build.glob("AutoFight-*-win64.zip")
    with zipfile.ZipFile(archive) as stream:
        contents = [p for p in stream.namelist() if not p.endswith("/")]
        if sorted(contents) != sorted("AutoFight/"+name for name in expected | {"SHA256SUMS.txt"}):
            raise ValueError("Unexpected file(s) in ZIP")
        for name in expected | {"SHA256SUMS.txt"}:
            data = stream.read("AutoFight/"+name)
            if data != (player/name).read_bytes():
                raise ValueError(f"Bad ZIP member {name}")
            if name in expected and hashlib.sha256(data).hexdigest().upper() != checksums[name]:
                raise ValueError(name)
    index = package(build)
    for name in index:
        if not (name.startswith(("src/", "assets/", ".godot/")) or name in ("project.binary", "main.tscn.remap")):
            raise ValueError(name)
        if any(bit in name.lower() for bit in ("tests/", "tools/", "qa-output", "route_strategy", "p6_package", ".env", ".md")):
            raise ValueError(name)
    listing = "".join(f"{hashlib.sha256(data).hexdigest()}  {name}\n" for name,data in sorted(index.items()))
    (build/"pack-index.txt").write_text(listing, encoding="utf8")
    print(build.name, len(index), "resources, ZIP SHA256", hashlib.sha256(archive.read_bytes()).hexdigest())
    return (build/"inputs.txt").read_bytes(), checksums, index


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("first", type=Path)
    parser.add_argument("second", type=Path)
    args = parser.parse_args()
    if args.first.resolve() == args.second.resolve() or audit(args.first) != audit(args.second):
        raise ValueError("Two different builds with identical source and payload are required")
    print("P6 AUDIT PASS")
