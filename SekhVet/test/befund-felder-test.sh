#!/bin/bash
# SekhVet Paket EW: unit test of the report template fields (SekhmetBefundFelder.m).
# Call from the repository root: bash SekhVet/test/befund-felder-test.sh
set -e
cd "$(dirname "$0")/../.."
out="${TMPDIR:-/tmp}/sekhvet-befund-felder-test"
clang -fno-objc-arc -Wall -DSEKHVET_LOGIC_TEST -framework Foundation -I Horos/Sources SekhVet/test/befund-felder-test.m Horos/Sources/SekhmetBefundFelder.m -o "$out"
"$out"
