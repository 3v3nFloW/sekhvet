#!/bin/bash
# SekhVet Paket FO: unit + parity test of SekhmetSchlagwortKatalog. Call from the repository root: bash SekhVet/test/schlagwort-katalog-test.sh
# Without data: invented checks only. With the Bildpool data (katalog.json, bildpool-index.json, fo-fixture.json from
# ~/bildpool-sichtung, real folder names -> never in git) in $SEKHVET_BILDPOOL_DATEN (default ~/bildpool-daten): parity with index.py.
set -e
cd "$(dirname "$0")/../.."
out="${TMPDIR:-/tmp}/sekhvet-schlagwort-katalog-test"
clang -fno-objc-arc -Wall -framework Foundation -I Horos/Sources SekhVet/test/schlagwort-katalog-test.m Horos/Sources/SekhmetSchlagwortKatalog.m -o "$out"
"$out"
d="${SEKHVET_BILDPOOL_DATEN:-$HOME/bildpool-daten}"
if [ -f "$d/fo-fixture.json" ]; then "$out" "$d/katalog.json" "$d/bildpool-index.json" "$d/fo-fixture.json" | tail -30; else echo "(keine Bildpool-Daten in $d: Paritaetstest uebersprungen)"; fi
