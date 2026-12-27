#!/bin/sh
# Requires Xcode and a booted iOS simulator. No host application is replaced.
set -eu
cd "$(dirname "$0")"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
arch=$(uname -m)
sdk=$(xcrun --sdk iphonesimulator --show-sdk-path)
# bindings.objc imports FNConfigFileOperation.m: exclude that source here.
set --
for source in Original/*.m; do
    case "$source" in Original/FNConfigFileOperation.m) continue ;; esac
    set -- "$@" "$source"
done
xcrun --sdk iphonesimulator clang -target "$arch-apple-ios15.0-simulator" -isysroot "$sdk" \
    -fobjc-arc -fblocks -x objective-c "$@" tests/bindings.objc \
    -framework UIKit -framework Foundation -framework CoreFoundation -framework QuartzCore \
    -framework CoreGraphics -framework UniformTypeIdentifiers -o "$work/bindings"
xcrun simctl spawn booted "$work/bindings"
