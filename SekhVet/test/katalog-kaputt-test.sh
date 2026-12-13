#!/bin/bash
# SekhVet 1.2 review: katalog.json / bildpool-index.json with wrong types must not throw (SekhmetSchlagwortKatalog.m).
# Call from the repository root: bash SekhVet/test/katalog-kaputt-test.sh   -> "0 FAIL"
# Knockout: the same test against the catalogue of kandidat-1.2 (8cf4d1a39) gave 11 FAIL.
set -e
cd "$(dirname "$0")/../.."
out="${TMPDIR:-/tmp}/sekhvet-katalog-kaputt-test"
clang -fno-objc-arc -w -framework Foundation -I Horos/Sources SekhVet/test/katalog-kaputt-test.m Horos/Sources/SekhmetSchlagwortKatalog.m -o "$out"
"$out"
