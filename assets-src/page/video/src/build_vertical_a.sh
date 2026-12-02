#!/bin/bash
# Vertical 9:16 draft A for Shorts/TikTok (1080x1920, 60 fps). Run from assets-src/page/video.
# Each shot: a square crop of real gameplay at 1080x1080, a blurred copy behind, the line above it (top band, clear of both apps' bottom UI).
# Usage: build_vertical_a.sh "LINE1" "LINE2" "LINE3" "LINE4" out.mp4
set -e
L1=${1:-BUILD YOUR HUSS}; L2=${2:-CAPTURE POWERFUL BOSSES}; L3=${3:-EARN CASH}; L4=${4:-BUILD YOUR HUSS EMPIRE}; OUT=${5:-vertical/vertical-a-draft.mp4}
T=clips/tmp_vert; rm -rf $T; mkdir -p $T
H=clips/hq2; M="/c/Users/elya/Videos/2026-11-30 15-38-12.mkv"
cp /c/Windows/Fonts/impact.ttf $T/impact.ttf; FONT=$T/impact.ttf
E="-an -c:v libx264 -preset fast -crf 14 -r 60"
shot () { # $1 out, $2 crop filter (to a square), $3 caption, then ffmpeg input args
  o=$1; c=$2; cap=$3; shift 3
  if [ -n "$cap" ]; then dt=",drawtext=fontfile=$FONT:text='$cap':fontsize=96:fontcolor=white:borderw=8:bordercolor=black:x=(w-tw)/2:y=300"; else dt=""; fi
  ffmpeg -v error -y "$@" -filter_complex "[0:v]$c,setsar=1,split[a][b];[a]scale=1080:1080:flags=lanczos[fg];[b]scale=1920:1920,crop=1080:1920,boxblur=30:2,eq=brightness=-0.15[bg];[bg][fg]overlay=0:470$dt,fps=60,format=yuv420p[v]" -map "[v]" $E $T/$o.mp4
}
shot s1 "crop=684:684:266:60" "$L1" -ss 0.4 -t 3.6 -i $H/bagpower_c.mp4
shot s2 "crop=744:744:623:0" "$L2" -ss 18.0 -t 4.0 -i $H/fight_v1.mp4
shot s3 "crop=1080:1080:420:0" "$L3" -ss 17.0 -t 3.5 -i "$M"
shot s4 "crop=744:744:623:0,setpts=PTS/2" "$L4" -ss 1.7 -t 5.6 -i $H/boss16_v1.mp4
shot s5 "crop=1080:1080:420:0" "" -ss 23.83 -t 2.3 -i promo-v2-1920x1080.mp4
printf "file '%s'\n" s1.mp4 s2.mp4 s3.mp4 s4.mp4 s5.mp4 > $T/all.txt
ffmpeg -v error -y -f concat -safe 0 -i $T/all.txt -c copy $T/v.mp4
D=$(ffprobe -v error -show_entries format=duration -of csv=p=0 $T/v.mp4)
F=$(python -c "print(round($D-2.0,2))")
# The manager's huss huss huss at 0 s, the promo music under it from its first hit.
ffmpeg -v error -y -i $T/v.mp4 -i ../../audio/a_huss4_full_levelled.wav -ss 6.71 -i music/kiravale-gaming-music-593659.mp3 \
  -filter_complex "[2:a]volume=0.55,afade=t=out:st=$F:d=2[m];[1:a]volume=1.0[h];[h][m]amix=inputs=2:duration=longest:normalize=0,atrim=0:$D[a]" \
  -map 0:v -map "[a]" -c:v libx264 -preset slow -b:v 12M -pix_fmt yuv420p -c:a aac -b:a 192k -movflags +faststart "$OUT"
rm -rf $T; echo "built $OUT $D s"
