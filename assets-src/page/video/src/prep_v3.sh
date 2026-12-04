#!/bin/bash
# Vertical clips for the Remotion edit from the 2026-12-04 shoot (clips/v3: the Studio viewport, 2210x822 at 60 fps, camera rolled 90 degrees).
# Slowed captures (rig time scale 1/N) are sped up N times with N-frame blending: every output frame is the mean of N real frames,
# which removes the capture's repeated frames and gives motion blur. Real-time captures (avatar animation) lose their repeated
# frames and get blended in-between frames instead. Run from assets-src/page/video.
set -e
V="crop=1462:822,transpose=1,scale=1080:1920:flags=lanczos"
E="-an -c:v libx264 -preset medium -crf 12 -pix_fmt yuv420p"
slow () { # name src in dur N
  ffmpeg -v error -y -ss $3 -t $4 -i clips/v3/$2.mp4 -vf "$V,tmix=frames=$5,select='not(mod(n\,$5))',setpts=N/60/TB,unsharp=5:5:0.5" -r 60 $E clips/v3/proc/$1.mp4; }
live () { # name src in dur
  ffmpeg -v error -y -ss $3 -t $4 -i clips/v3/$2.mp4 -vf "mpdecimate=hi=64*12:lo=64*5:frac=0.6,$V,minterpolate=fps=60:mi_mode=blend,unsharp=5:5:0.5" -r 60 $E clips/v3/proc/$1.mp4; }
slow lane_a   lane_slow        2.0 10.0 4
slow lane_b   lane_slow       16.0 13.0 4
slow push     boss_push_slow   2.2  6.4 2
slow orbit    boss_orbit_slow  2.0 10.0 2
slow base     base_rise_slow   3.2 12.6 2
live bag      bag_push         1.6  7.8
live carry    carry_follow     1.2  3.4
for f in clips/v3/proc/*.mp4; do echo "$f $(ffprobe -v error -show_entries format=duration -of csv=p=0 $f)"; done
