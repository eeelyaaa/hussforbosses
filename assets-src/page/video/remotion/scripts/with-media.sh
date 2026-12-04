#!/bin/bash
# Usage: with-media.sh <cutlist.json> <remotion args...>   (run from the remotion folder)
# Prepares the cut list, serves its media on 127.0.0.1, runs `npx remotion <args>` with --props, stops the server.
set -e
CUT=$1; shift
PROPS=$(node scripts/prepare.mjs "$CUT")
PORT=${HUSS_MEDIA_PORT:-3399}
node scripts/serve-media.mjs "$PORT" .cache/media-map.json > .cache/media-server.log 2>&1 &
SRV=$!
trap 'kill $SRV 2>/dev/null' EXIT
for i in 1 2 3 4 5 6 7 8 9 10; do grep -q listening .cache/media-server.log 2>/dev/null && break; grep -q "media server" .cache/media-server.log && break; sleep 0.3; done
npx remotion "$@" --props="$PROPS" --ipv4
