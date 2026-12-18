#!/bin/bash
# SekhVet Paket GN: unit test of the window on opening (SekhmetFensterRegel.h), same cases as SekhVet To-Go.
# Call from the repository root: bash SekhVet/test/fenster-regel-test.sh
set -e
cd "$(dirname "$0")/../.."
out="${TMPDIR:-/tmp}/sekhvet-fenster-regel-test"
clang -fno-objc-arc -Wall -framework Foundation -I Horos/Sources SekhVet/test/fenster-regel-test.m -o "$out"
"$out"
