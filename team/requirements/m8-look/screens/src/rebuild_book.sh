#!/usr/bin/env bash
# Rebuilds ../boss-book-v2.figcraft from build_book_v2.py (replaces the file: hand edits in FigCraft are lost).
set -e
cd "$(dirname "$0")"
export TMPDIR="${TMPDIR:-$(cygpath -m "$TEMP")}"
python prep_images.py > /dev/null
python build_book_v2.py "$TMPDIR/boss-book-v2.json"
"/c/Program Files/ArtCraft/FigCraft/figcraft-cli.exe" run "$TMPDIR/boss-book-v2.json" --out ../boss-book-v2.figcraft > "$TMPDIR/boss-book-v2.log" 2>&1 || true
grep -v '"ok":true' "$TMPDIR/boss-book-v2.log" | head -c 3000
