#!/bin/bash
# SekhVet 1.2: unit test of Horos/Sources/SekhmetZipPfad.h (ZIP names with [ ] * ?). Call from the repository root.
set -e
cd "$(dirname "$0")/../.."
out="${TMPDIR:-/tmp}/sekhvet-zip-muster-test"
clang -fno-objc-arc -Wall -framework Foundation -I Horos/Sources SekhVet/test/zip-muster-test.m -o "$out"
"$out"
