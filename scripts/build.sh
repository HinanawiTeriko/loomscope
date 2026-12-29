#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
moon build --target js --release --deny-warn
mkdir -p dist
cp -R web/. dist/
cp _build/js/release/build/browser/browser.js dist/engine.js
cp LICENSE dist/LICENSE
