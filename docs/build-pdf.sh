#!/bin/zsh
# SekhVet Paket EM: Handbuecher als PDF. docs/Anleitung-DE.md + docs/Manual-EN.md -> pandoc (GFM -> HTML mit
# sekhvet-doc.css) -> Chrome/Chromium headless (A4, ohne Kopf-/Fusszeile).
# Aufruf: docs/build-pdf.sh [Zielordner]   (Vorgabe: docs/pdf, nicht im Repo)
# Schreibt SekhVet-Anleitung-DE.pdf, SekhVet-Manual-EN.pdf und quelle.sha256 (Pruefsumme der Quellen, siehe
# sekhvet_manual_hash unten). Der Xcode-Bau (Phase "SekhVet Manuals") ruft das Skript, wenn die Pruefsumme nicht passt.
# Braucht pandoc (brew install pandoc) und Chrome: $SEKHVET_CHROME, sonst Google Chrome, sonst Playwrights
# chrome-headless-shell oder Chromium unter ~/Library/Caches/ms-playwright.
set -e
setopt null_glob
DOCS=${0:A:h}
export PATH=/opt/homebrew/bin:/usr/local/bin:$PATH

sekhvet_manual_hash() { cat "$DOCS/Anleitung-DE.md" "$DOCS/Manual-EN.md" "$DOCS/sekhvet-doc.css" "$DOCS/sekhvet-wordmark.svg" "$DOCS/build-pdf.sh" | shasum -a 256 | cut -c1-64; }
[[ $1 == --hash ]] && { sekhvet_manual_hash; exit 0; }

OUT=${1:-$DOCS/pdf}
mkdir -p "$OUT"

command -v pandoc >/dev/null || { echo "error: SekhVet manuals: pandoc missing (brew install pandoc)"; exit 1; }
CHROME=$SEKHVET_CHROME
[[ -z $CHROME && -x "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" ]] && CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
if [[ -z $CHROME ]]; then
  for c in $(ls -d ~/Library/Caches/ms-playwright/chromium_headless_shell-*/chrome-headless-shell-mac-*/chrome-headless-shell ~/Library/Caches/ms-playwright/chromium-*/chrome-mac*/Chromium.app/Contents/MacOS/Chromium 2>/dev/null | sort -t- -k3 -n -r); do
    [[ -x $c ]] && { CHROME=$c; break; }
  done
fi
[[ -n $CHROME ]] || { echo "error: SekhVet manuals: no Chrome/Chromium found (set SEKHVET_CHROME)"; exit 1; }

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
rm -f "$OUT/quelle.sha256"
for pair in "Anleitung-DE:SekhVet-Anleitung-DE:SekhVet — Anleitung:de-CH" "Manual-EN:SekhVet-Manual-EN:SekhVet — User Guide:en"; do
  src=${pair%%:*}; rest=${pair#*:}; dst=${rest%%:*}; rest=${rest#*:}; title=${rest%%:*}; lang=${rest#*:}
  pandoc "$DOCS/$src.md" -f gfm -t html5 -s --metadata pagetitle="$title" --metadata lang=$lang --css "$DOCS/sekhvet-doc.css" --resource-path="$DOCS" --embed-resources -o "$TMP/$dst.html"
  rm -f "$OUT/$dst.pdf"
  "$CHROME" --headless --disable-gpu --no-pdf-header-footer --user-data-dir="$TMP/profil" --print-to-pdf="$OUT/$dst.pdf" "file://$TMP/$dst.html" >/dev/null 2>&1 || true
  pages=$(python3 -c "import re,sys;d=open(sys.argv[1],'rb').read();print(len(re.findall(rb'/Type\s*/Page[^s]',d)))" "$OUT/$dst.pdf" 2>/dev/null || echo 0)
  (( pages >= 5 )) || { echo "error: SekhVet manuals: $dst.pdf not written or too short ($pages pages, Chrome: $CHROME)"; exit 1; }
  chmod 0644 "$OUT/$dst.pdf"
  echo "$dst.pdf: $pages pages"
done
sekhvet_manual_hash > "$OUT/quelle.sha256"
