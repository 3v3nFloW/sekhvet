#!/bin/bash
# SekhVet Paket EV: unit test of the pure logic of Send Report (SekhmetBefundVersand.m).
# Call from the repository root: bash SekhVet/test/befund-versand-test.sh
set -e
cd "$(dirname "$0")/../.."
out="${TMPDIR:-/tmp}/sekhvet-befund-versand-test"
clang -fno-objc-arc -Wall -DSEKHVET_LOGIC_TEST -framework Foundation -I Horos/Sources SekhVet/test/befund-versand-test.m Horos/Sources/SekhmetBefundVersand.m -o "$out"
"$out"
