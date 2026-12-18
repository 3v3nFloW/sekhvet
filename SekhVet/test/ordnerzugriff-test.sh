#!/bin/bash
# Paket GS: unit test of SekhmetOrdnerzugriff.h (header only), without building SekhVet.
# Call from the repository root: bash SekhVet/test/ordnerzugriff-test.sh
# Three runs: normal cases; a folder denied by sandbox-exec (no data read or write, metadata visible, as with TCC;
# EPERM, the same errno as a TCC denial) as positive
# control; the same folder without sandbox as knockout. Each run ends with "ERGEBNIS n/m".
set -e
cd "$(dirname "$0")/../.."
out="${TMPDIR:-/tmp}/sekhvet-ordnerzugriff-test"
clang -fno-objc-arc -Wall -framework Foundation -I Nitrogen/Sources SekhVet/test/ordnerzugriff-test.m -o "$out"
"$out"
dir=$(cd "$(mktemp -d)" && pwd -P)   # real path: sandbox profiles do not follow /var -> /private/var
echo "SQLite format 3" > "$dir/Database.sql"
sandbox-exec -p "(version 1)(allow default)(deny file-read-data file-write* (subpath \"$dir\"))" "$out" --gesperrt "$dir"
"$out" --knockout "$dir"
rm -rf "$dir"
