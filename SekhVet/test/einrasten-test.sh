#!/bin/bash
# SekhVet Paket FX: unit test of the snap zones (SekhmetEinrasten.h).
# Call from the repository root: bash SekhVet/test/einrasten-test.sh
set -e
cd "$(dirname "$0")/../.."
out="${TMPDIR:-/tmp}/sekhvet-einrasten-test"
clang -fno-objc-arc -Wall -framework Foundation -I Horos/Sources SekhVet/test/einrasten-test.m -o "$out"
"$out"
