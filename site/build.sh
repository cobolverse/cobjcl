#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Build the page into build/site: site/ as it is, the examples, and the
# runner compiled to WebAssembly (site/wasm/build.sh says what that needs).
set -euo pipefail
cd "$(dirname "$0")/.."
OUT=${1:-build/site}
rm -rf "$OUT"
mkdir -p "$OUT/examples"
cp site/*.html site/*.css site/*.mjs site/*.svg "$OUT/"
cp examples/*.job "$OUT/examples/"
for f in examples/ACME/*/*; do
    cp "$f" "$OUT/examples/$(basename "$(dirname "$f")").$(basename "$f").txt"
done
site/wasm/build.sh "$OUT/wasm"
