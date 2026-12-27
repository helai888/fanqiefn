#!/bin/sh
set -eu
cd "$(dirname "$0")"
python3 check.py
python3 audit.py --check
python3 tests/catalog.py
for f in tests/*.cpp; do
    clang++ -std=c++14 -Wall -Werror -fsyntax-only "$f"
    echo "$f compile-time assertions OK"
done
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
for f in tests/*.c; do
    cc -std=c11 "$f" -lm -o "$tmp/test"
    chmod +x "$tmp/test"
    # Optional single executable path, e.g. the native musl loader on iSH.
    if [ -n "${TEST_RUNNER:-}" ]; then
        "$TEST_RUNNER" "$tmp/test"
    else
        "$tmp/test"
    fi
    echo "$f OK"
done
