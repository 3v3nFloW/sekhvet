#!/bin/bash
# SekhVet Paket FF: unit test of the pure logic of DICOM Export (SekhmetDICOMExport.m).
# Call from the repository root: bash SekhVet/test/dicom-export-test.sh
set -e
cd "$(dirname "$0")/../.."
out="${TMPDIR:-/tmp}/sekhvet-dicom-export-test"
clang -fno-objc-arc -Wall -DSEKHVET_LOGIC_TEST -framework Foundation -I Horos/Sources SekhVet/test/dicom-export-test.m Horos/Sources/SekhmetDICOMExport.m -o "$out"
"$out"
