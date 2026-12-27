#!/bin/sh
set -eu
cd "$(dirname "$0")"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
xcrun --sdk macosx clang -fobjc-arc -x objective-c tests/store.objc -framework Foundation -framework CoreFoundation -o "$work/store"
"$work/store"
