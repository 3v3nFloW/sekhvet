#!/bin/bash
# Paket GO: unit test of the database-window name search (SekhmetNamensuche.h, header only).
# Call from the repository root: bash SekhVet/test/namensuche-test.sh
set -e
cd "$(dirname "$0")/../.."
out="${TMPDIR:-/tmp}/sekhvet-namensuche-test"
clang -fno-objc-arc -Wall -framework Foundation -I Horos/Sources SekhVet/test/namensuche-test.m -o "$out"
"$out"
