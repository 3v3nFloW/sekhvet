#!/bin/bash
# SekhVet Paket FC: MRI sequence list «Sequenzen» / «Sequences» against the reference lines.
# Call from the repository root: bash SekhVet/test/sequenzliste-test.sh
set -e
cd "$(dirname "$0")/../.."
out="${TMPDIR:-/tmp}/sekhvet-sequenzliste-test"
clang -fno-objc-arc -Wall -DSEKHVET_LOGIC_TEST -framework Foundation -I Horos/Sources SekhVet/test/sequenzliste-test.m Horos/Sources/SekhmetBefundFelder.m -o "$out"
"$out" SekhVet/test/sequenzliste-faelle.json
