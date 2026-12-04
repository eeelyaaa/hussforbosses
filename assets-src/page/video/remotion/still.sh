#!/bin/bash
# Usage: still.sh <cutlist.json> <frame> <out.png>   (frame = composition frame at 60 fps)
set -e
[ $# -ge 3 ] || { echo "usage: still.sh <cutlist.json> <frame> <out.png>"; exit 1; }
cd "$(dirname "$0")"
CUT=$(realpath "$1"); OUT=$(realpath -m "$3"); mkdir -p "$(dirname "$OUT")" .cache
scripts/with-media.sh "$CUT" still src/index.ts Vertical "$OUT" --frame="$2" --log=warn
echo "still $OUT"
