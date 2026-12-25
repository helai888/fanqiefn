#!/usr/bin/env python3
"""Prepare the original fanqiefn core for the in-place wrapper package.

The original package remains the source of the core binary and its image assets.
This script only gives the core a distinct Mach-O install name so dyld can load it
under the new fanqiefn wrapper.
"""
from __future__ import annotations

import argparse
import io
import lzma
import struct
import tarfile
from pathlib import Path

OLD_ID = b"@rpath/fanqiefn.dylib"
CORE_ID = b"@rpath/fanqie3x.dylib"
CORE_SUFFIX = "/Library/MobileSubstrate/DynamicLibraries/fanqiefn.dylib"
ASSET_SUFFIX = "/Library/Application Support/fanqiefn/SettingsIcons/"


def deb_members(blob: bytes):
    if not blob.startswith(b"!<arch>\n"):
        raise ValueError("input is not a Debian ar archive")
    pos = 8
    while pos < len(blob):
        header = blob[pos : pos + 60]
        if len(header) != 60 or header[58:60] != b"`\n":
            raise ValueError(f"invalid ar header at offset {pos}")
        raw_name = header[:16].decode("ascii").strip()
        name = raw_name.rstrip("/")
        try:
            size = int(header[48:58].decode("ascii").strip())
        except ValueError as exc:
            raise ValueError(f"invalid ar member size for {name}") from exc
        start = pos + 60
        end = start + size
        if end > len(blob):
            raise ValueError(f"truncated ar member {name}")
        yield name, blob[start:end]
        pos = end + (size & 1)


def data_tar(deb: bytes) -> bytes:
    for name, payload in deb_members(deb):
        if name.startswith("data.tar"):
            if name.endswith((".lzma", ".xz")):
                return lzma.decompress(payload)
            if name.endswith(".gz"):
                import gzip

                return gzip.decompress(payload)
            if name.endswith(".bz2"):
                import bz2

                return bz2.decompress(payload)
            return payload
    raise ValueError("data.tar member not found")


def find_tar_file(tar: tarfile.TarFile, suffix: str) -> tuple[str, bytes]:
    for member in tar.getmembers():
        if member.isfile() and member.name.endswith(suffix):
            stream = tar.extractfile(member)
            if stream is not None:
                return member.name, stream.read()
    raise FileNotFoundError(suffix)


def patch_macho_id(blob: bytes) -> bytes:
    """Patch LC_ID_DYLIB in every arm64 slice without changing command sizes."""
    if len(OLD_ID) != len(CORE_ID):
        raise AssertionError("Mach-O replacement must preserve string length")
    if blob[:4] != b"\xca\xfe\xba\xbe":
        raise ValueError("expected a fat Mach-O binary")

    result = bytearray(blob)
    slice_count = struct.unpack_from(">I", result, 4)[0]
    patched = 0
    for index in range(slice_count):
        entry = 8 + index * 20
        _, _, offset, size, _ = struct.unpack_from(">IIIII", result, entry)
        magic = struct.unpack_from("<I", result, offset)[0]
        if magic != 0xfeedfacf:
            continue
        _, _, _, _, command_count, _, _, _ = struct.unpack_from(
            "<IIIIIIII", result, offset
        )
        command_pos = offset + 32
        for _ in range(command_count):
            command, command_size = struct.unpack_from("<II", result, command_pos)
            if command == 0xD:  # LC_ID_DYLIB
                name_offset = struct.unpack_from("<I", result, command_pos + 8)[0]
                name_pos = command_pos + name_offset
                end = result.find(b"\0", name_pos, command_pos + command_size)
                if end < 0:
                    raise ValueError("unterminated LC_ID_DYLIB name")
                current = bytes(result[name_pos:end])
                if current != OLD_ID:
                    raise ValueError(f"unexpected install name: {current!r}")
                result[name_pos:end] = CORE_ID
                patched += 1
            if command_size < 8:
                raise ValueError("invalid Mach-O load command size")
            command_pos += command_size
    if patched != 2:
        raise ValueError(f"expected two arm64 install names, patched {patched}")
    return bytes(result)


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("deb", type=Path, help="original fanqiefn .deb")
    parser.add_argument(
        "--project",
        type=Path,
        default=Path(__file__).resolve().parents[1],
        help="integrated project directory",
    )
    args = parser.parse_args()

    with args.deb.open("rb") as fh:
        archive = data_tar(fh.read())
    with tarfile.open(fileobj=io.BytesIO(archive), mode="r:") as tar:
        core_name, core = find_tar_file(tar, CORE_SUFFIX)
        assets = []
        for member in tar.getmembers():
            if member.isfile() and ASSET_SUFFIX in member.name:
                stream = tar.extractfile(member)
                if stream is not None:
                    assets.append((member.name.split(ASSET_SUFFIX, 1)[1], stream.read()))

    out_core = (
        args.project
        / "layout"
        / "Library"
        / "MobileSubstrate"
        / "DynamicLibraries"
        / "fanqie3x.dylib"
    )
    out_core.parent.mkdir(parents=True, exist_ok=True)
    out_core.write_bytes(patch_macho_id(core))

    out_assets = args.project / "layout" / "Library" / "Application Support" / "fanqiefn" / "SettingsIcons"
    out_assets.mkdir(parents=True, exist_ok=True)
    for relative, payload in assets:
        target = out_assets / relative
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(payload)

    print(f"core: {core_name} -> {out_core}")
    print(f"assets: {len(assets)} -> {out_assets}")
    print("The patched core must be code-signed by ldid during packaging.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
