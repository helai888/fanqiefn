#!/bin/sh
# Build only in an exported source tree. No packaging or installation.
set -eu
cd "$(dirname "$0")"
if [ ! -f fanqiefn.plist ] || [ -d layout ] || [ ! -f Icons.m ]; then
    echo '请在独立的 fanqiefn 开发工程中运行此检查。' >&2
    exit 2
fi
if ! command -v xcrun >/dev/null 2>&1; then
    echo '需要包含 iPhoneOS SDK 的 Xcode 和 xcrun。' >&2
    exit 3
fi
sdk=$(xcrun --sdk iphoneos --show-sdk-path)
cc=$(xcrun --sdk iphoneos --find clang)
work=$(mktemp -d "${TMPDIR:-/tmp}/fanqiefn-check.XXXXXX")
trap 'rm -rf "$work"' EXIT
set --
for file in Icons.m Original/FN*.m; do
    obj="$work/$(basename "$file" .m).o"
    echo "检查 $file"
    "$cc" -target arm64-apple-ios15.0 -isysroot "$sdk" -DFN_SOURCE_TARGET=1 \
        -fobjc-arc -fblocks -fvisibility=hidden -Wno-deprecated-declarations -c "$file" -o "$obj"
    set -- "$@" "$obj"
done
"$cc" -target arm64-apple-ios15.0 -isysroot "$sdk" -dynamiclib -fobjc-arc -fblocks \
    -install_name @rpath/fanqiefn.dylib "$@" -framework UIKit -framework Foundation \
    -framework CoreFoundation -framework QuartzCore -framework ImageIO -framework CoreGraphics \
    -framework PhotosUI -framework UniformTypeIdentifiers -o "$work/fanqiefn.dylib"
test -s "$work/fanqiefn.dylib"
echo "已通过 $# 个编译单元的 iOS arm64 编译与链接检查。"
