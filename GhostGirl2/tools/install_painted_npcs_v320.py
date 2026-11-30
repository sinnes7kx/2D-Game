#!/usr/bin/env python3
"""Verify/install the four exact v319 painted atlases. Run from any directory."""
import argparse
import hashlib
from pathlib import Path
import struct
import zipfile

PROJECT = Path(__file__).resolve().parents[1]
ASSET_DIR = PROJECT / "assets/world/residents"
HASHES = {
    "edrin_v319.png": "2c04027d025d8aedf366aae3dc311daec7445f6458755024295a28e99c6f2640",
    "mirelle_v319.png": "bfc070e749f01a4d1db397b5bc8f8f959a55db1e4434f0e1e62c992539609f48",
    "vesper_v319.png": "b7a2187b461c360ca655e0e2097901e963efc303cd0ae80ebb3d675efac21a82",
    "yselle_v319.png": "120bb07994e32a25322492b35ded2596ebf9a89221edb8d3cbb9e30ef27563fa"
}

def validate(name, data):
    if hashlib.sha256(data).hexdigest() != HASHES[name]:
        raise ValueError(f"{name}: wrong SHA256")
    if data[:8] != b"\x89PNG\r\n\x1a\n" or data[12:16] != b"IHDR":
        raise ValueError(f"{name}: not a PNG")
    width, height, depth, color = struct.unpack(">IIBB", data[16:26])
    if (width, height, depth, color) != (512, 864, 8, 6):
        raise ValueError(f"{name}: expected 512 x 864 RGBA")

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive", nargs="?", type=Path, help="Painted NPC asset ZIP; omit to verify installed files")
    args = parser.parse_args()
    try:
        if args.archive:
            with zipfile.ZipFile(args.archive) as z:
                if z.testzip() is not None:
                    raise ValueError("ZIP CRC check failed")
                files = {name: z.read("GhostGirl2/assets/world/residents/" + name) for name in HASHES}
            # Verify every member before replacing anything.
            for name, data in files.items():
                validate(name, data)
                dest = ASSET_DIR / name
                if dest.exists() and dest.read_bytes() != data:
                    raise ValueError(f"{dest}: existing different file; refusing overwrite")
            ASSET_DIR.mkdir(parents=True, exist_ok=True)
            for name, data in files.items():
                dest = ASSET_DIR / name
                if not dest.exists():
                    dest.write_bytes(data)
        for name in HASHES:
            validate(name, (ASSET_DIR / name).read_bytes())
            print(f"PASS {name}")
    except (OSError, ValueError, KeyError, zipfile.BadZipFile) as exc:
        parser.exit(1, f"ERROR: {exc}\n")
    print("Painted NPC pack: 4/4 verified")

if __name__ == "__main__":
    main()
