#!/usr/bin/env bash
# Exports every frame of a .figcraft in ../ beside it, prefixed: phones at 2x, desktop and notes at 1x.
# Usage: bash export.sh boss-book-v2 book   |   bash export.sh m8-screens m8
set -e
cd "$(dirname "$0")/.."
FILE="$1.figcraft"; PRE="$2"
CLI="/c/Program Files/ArtCraft/FigCraft/figcraft-cli.exe"
"$CLI" info "$FILE" | grep ' FRAME ' | while read -r id _ rest; do
  name=$(echo "$rest" | sed -E 's/^"([^"]*)".*/\1/')
  slug=$(echo "$name" | tr 'A-Z' 'a-z' | sed -E 's/[^a-z0-9]+/-/g; s/-+$//')
  sc=2; case "$name" in *desktop*|*Notes*) sc=1;; esac
  "$CLI" export "$FILE" --node "$id" --scale "$sc" -o "$PRE-$slug.png" > /dev/null
  echo "$PRE-$slug.png"
done
