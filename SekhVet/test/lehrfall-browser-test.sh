#!/bin/bash
# SekhVet Paket FL: unit test of the pure logic of SekhmetLehrfallBrowser.m. Call from the repository root: bash SekhVet/test/lehrfall-browser-test.sh
set -e
cd "$(dirname "$0")/../.."
out="${TMPDIR:-/tmp}/sekhvet-lehrfall-browser-test"
clang -fno-objc-arc -Wall -DSEKHVET_LOGIC_TEST -framework Foundation -I Horos/Sources SekhVet/test/lehrfall-browser-test.m Horos/Sources/SekhmetLehrfallBrowser.m Horos/Sources/SekhmetSchlagwortKatalog.m -o "$out"
"$out"
