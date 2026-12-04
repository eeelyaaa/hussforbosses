#!/bin/bash
# prep_spin.sh: the boss-swap orbit (the manager, 2026-12-04). Eight takes of the rig's boss_spin shot (same spot, same angle at the same time,
# recorded at half speed), each sped up 2x with 2-frame blending, then cut together so the boss changes while the camera keeps circling.
# Usage: src/prep_spin.sh   (from assets-src/page/video). Output: clips/v3/proc/spin.mp4, 1080x1920, 60 fps, 5.0 s.
set -e
V="crop=1462:822,transpose=1,scale=1080:1920:flags=lanczos"
START=70                       # the frame the shot restarts on in the reference take (z5_t6)
ORDER=(z3_t6 z1_t5 z2_t4 z4_t6 z7_t6 z2_t6 z5_t6 z6_t6)
declare -A OFF=([z1_t5]=0 [z2_t4]=1 [z2_t6]=1 [z3_t6]=-4 [z4_t6]=1 [z5_t6]=0 [z7_t6]=1 [z6_t6]=2)   # frames against the reference, from matching the background
N=${#ORDER[@]}; TOTAL=300
mkdir -p clips/v3/proc/spin_parts; : > clips/v3/proc/spin_parts/list.txt
for i in "${!ORDER[@]}"; do
  id=${ORDER[$i]}; a=$(( TOTAL * i / N )); b=$(( TOTAL * (i + 1) / N ))
  s=$(( START + ${OFF[$id]} + 2 * a )); n=$(( 2 * (b - a) ))
  ffmpeg -v error -y -i clips/v3/spin_$id.mp4 -vf "select='between(n\,$s\,$(( s + n - 1 )))',setpts=N/60/TB,$V,tmix=frames=2,select='mod(n\,2)',setpts=N/60/TB,unsharp=5:5:0.5" -r 60 -an -c:v libx264 -preset medium -crf 12 -pix_fmt yuv420p clips/v3/proc/spin_parts/$i.mp4
  echo "file '$i.mp4'" >> clips/v3/proc/spin_parts/list.txt
done
ffmpeg -v error -y -f concat -safe 0 -i clips/v3/proc/spin_parts/list.txt -c:v libx264 -preset medium -crf 12 -pix_fmt yuv420p -r 60 clips/v3/proc/spin.mp4
ffprobe -v error -count_frames -show_entries stream=nb_read_frames,duration -of csv=p=0 clips/v3/proc/spin.mp4
