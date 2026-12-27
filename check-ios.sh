#!/bin/sh
set -eu
cd "$(dirname "$0")"
python3 check.py
python3 audit.py --check
python3 tests/catalog.py
for f in tests/*.cpp; do
    clang++ -std=c++14 -Wall -Werror -fsyntax-only "$f"
done
sdk=$(xcrun --sdk iphoneos --show-sdk-path)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
for arch in arm64 arm64e; do
    xcrun --sdk iphoneos clang -target "$arch-apple-ios15.0" -isysroot "$sdk" \
        -fobjc-arc -fblocks -fvisibility=hidden -Wno-deprecated-declarations \
        -dynamiclib Original/*.m -framework UIKit -framework Foundation \
        -framework CoreFoundation -framework QuartzCore -framework CoreGraphics -framework UniformTypeIdentifiers \
        -o "$work/$arch.dylib"
    test -s "$work/$arch.dylib"
    echo "$arch OK"
done
