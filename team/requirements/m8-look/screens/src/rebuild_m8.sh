#!/usr/bin/env bash
# Rebuilds ../m8-screens.figcraft from build_m8.py (replaces the file: hand edits in FigCraft are lost).
set -e
cd "$(dirname "$0")"
export TMPDIR="${TMPDIR:-$(cygpath -m "$TEMP")}"
python prep_images.py > /dev/null
python build_m8.py "$TMPDIR/m8-screens.json"
"/c/Program Files/ArtCraft/FigCraft/figcraft-cli.exe" run "$TMPDIR/m8-screens.json" --out ../m8-screens.figcraft > "$TMPDIR/m8-screens.log" 2>&1 || true
grep -v '"ok":true' "$TMPDIR/m8-screens.log" | head -c 3000
