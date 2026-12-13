#!/bin/bash
# SekhVet Paket FI: unit test of the pure logic of Teaching Cases (SekhmetTeachingCase.m).
# Call from the repository root: bash SekhVet/test/teaching-case-test.sh
set -e
cd "$(dirname "$0")/../.."
out="${TMPDIR:-/tmp}/sekhvet-teaching-case-test"
clang -fno-objc-arc -Wall -DSEKHVET_LOGIC_TEST -framework Foundation -I Horos/Sources SekhVet/test/teaching-case-test.m Horos/Sources/SekhmetTeachingCase.m Horos/Sources/SekhmetDICOMExport.m -o "$out"
"$out"
