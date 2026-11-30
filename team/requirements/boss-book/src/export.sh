#!/usr/bin/env bash
# Exports every frame of boss-book.figcraft beside it: phones at 2x, desktop and notes at 1x.
set -e
cd "$(dirname "$0")/.."
export TMPDIR="${TMPDIR:-$(cygpath -m "$TEMP")}"
CLI="/c/Program Files/ArtCraft/FigCraft/figcraft-cli.exe"
"$CLI" info boss-book.figcraft | grep ' FRAME ' | while read -r id _ rest; do
  name=$(echo "$rest" | sed -E 's/^"([^"]*)".*/\1/')
  slug=$(echo "$name" | tr 'A-Z' 'a-z' | sed -E 's/[^a-z0-9]+/-/g; s/-+$//')
  sc=2; case "$name" in *desktop*|*Notes*) sc=1;; esac
  "$CLI" export boss-book.figcraft --node "$id" --scale "$sc" -o "$slug.png" > /dev/null
  echo "$slug.png"
done
