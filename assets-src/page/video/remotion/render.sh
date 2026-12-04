#!/bin/bash
# Usage: render.sh <cutlist.json> <out.mp4>
# Env: HUSS_DEBUG_BOX=1 draws the safe box; HUSS_BITRATE (default 14M); HUSS_CONCURRENCY (default 4).
set -e
[ $# -ge 2 ] || { echo "usage: render.sh <cutlist.json> <out.mp4>"; exit 1; }
cd "$(dirname "$0")"
CUT=$(realpath "$1"); OUT=$(realpath -m "$2"); mkdir -p "$(dirname "$OUT")" .cache
scripts/with-media.sh "$CUT" render src/index.ts Vertical "$OUT" --codec=h264 \
  --video-bitrate="${HUSS_BITRATE:-14M}" --audio-bitrate=192k --pixel-format=yuv420p \
  --x264-preset=medium --concurrency="${HUSS_CONCURRENCY:-4}" --log=warn
# Level the sound: -14 LUFS, true peak under -1 dBTP (the video stream is copied, not re-encoded). HUSS_NO_LOUDNORM=1 skips it.
if [ -z "$HUSS_NO_LOUDNORM" ]; then
  ffmpeg -v error -y -i "$OUT" -c:v copy -af "loudnorm=I=-14:TP=-1.5:LRA=11" -ar 48000 -c:a aac -b:a 192k -movflags +faststart "$OUT.tmp.mp4"
  mv "$OUT.tmp.mp4" "$OUT"
fi
echo "rendered $OUT"
