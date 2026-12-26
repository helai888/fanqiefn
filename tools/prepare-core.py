#!/usr/bin/env python3
"""Copy the unmodified original module, its filter and settings images into layout/."""
from __future__ import annotations

import argparse
import io
import lzma
import plistlib
import tarfile
from pathlib import Path

LIBRARY = "/Library/MobileSubstrate/DynamicLibraries/"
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

    with tarfile.open(fileobj=io.BytesIO(data_tar(args.deb.read_bytes())), mode="r:") as tf:
        _, core = find_tar_file(tf, LIBRARY + "fanqiefn.dylib")
        _, config = find_tar_file(tf, LIBRARY + "fanqiefn.plist")
        if plistlib.loads(config) != {"Filter": {"Bundles": ["com.dragon.read"]}}:
            raise ValueError("unexpected original bundle filter")
        assets = {}
        for member in tf:
            if not member.isfile() or ASSET_SUFFIX not in member.name:
                continue
            leaf = member.name.split(ASSET_SUFFIX, 1)[1]
            if Path(leaf).name != leaf or not leaf.endswith((".png", ".svg")):
                raise ValueError("invalid settings image name")
            assets[leaf] = tf.extractfile(member).read()
        if not assets:
            raise ValueError("settings images missing")

    layout = args.project / "layout"
    dest = layout / LIBRARY.strip("/")
    if (dest / "fanqie3x.dylib").exists():
        raise ValueError("legacy layout detected: use a clean 3.5.3.3 project")
    dest.mkdir(parents=True, exist_ok=True)
    (dest / "fanqiefn.dylib").write_bytes(core)
    (dest / "fanqiefn.plist").write_bytes(config)
    image_dir = layout / ASSET_SUFFIX.strip("/")
    image_dir.mkdir(parents=True, exist_ok=True)
    for name, payload in assets.items():
        (image_dir / name).write_bytes(payload)
    print(f"original module and filter: {dest}, {len(assets)} images")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
