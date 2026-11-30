#!/usr/bin/env bash
# Rebuilds boss-book.figcraft from build_book.py (replaces the file: edits made by hand in FigCraft are lost).
set -e
cd "$(dirname "$0")"
export TMPDIR="${TMPDIR:-$(cygpath -m "$TEMP")}"
python build_book.py "$TMPDIR/boss-book.json"
"/c/Program Files/ArtCraft/FigCraft/figcraft-cli.exe" run "$TMPDIR/boss-book.json" --out ../boss-book.figcraft > "$TMPDIR/boss-book.log" 2>&1 || true
grep -v '"ok":true' "$TMPDIR/boss-book.log" | head -c 2000
