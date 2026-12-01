#!/bin/bash
# Promo v4 (high quality): every clip re-recorded from the maximised Studio viewport (2016x744 at 60 fps, clips/hq/), the lower tilted flythrough.
# Run from assets-src/page/video.
set -e
T=clips/tmp_v4; rm -rf $T; mkdir -p $T
N="scale=1920:1080:flags=lanczos,fps=60,format=yuv420p,setsar=1"
E="-an -c:v libx264 -preset fast -crf 12"
H=clips/hq
FLY="crop=1322:744:445:0"   # the viewport's centre
BOX="crop=1322:744:334:0"   # the photo helper's framing box
# A 0.00-4.16: the opening sweep over the hub (fly_v2, 1.5x)
ffmpeg -v error -y -ss 0.5 -t 6.24 -i $H/fly_v2.mp4 -vf "$FLY,setpts=PTS/1.5,$N" -t 4.16 $E $T/a.mp4
# B 4.16-11.54: low down the lane through all six zones, banking (fly_v1, 1.26x)
ffmpeg -v error -y -ss 2.3 -t 9.3 -i $H/fly_v1.mp4 -vf "$FLY,setpts=PTS/1.26,$N" -t 7.38 $E $T/b.mp4
# C 11.54-15.47: the bag, Power climbing. The frame is cut to the avatar, bag and HUSS button; the Power and cash counters (top left of the real HUD) are laid back in at the top left.
ffmpeg -v error -y -ss 2.0 -t 3.93 -i $H/bagpower_v2.mp4 -filter_complex "[0:v]split[m][h];[m]crop=1322:744:620:0[mc];[h]crop=326:62:10:63[hc];[mc][hc]overlay=24:24,$N" $E $T/c.mp4
# D 15.47-20.14: ten bosses, one per beat (28 frames each), alternating sides
i=1; : > $T/list.txt
while [ $i -le 10 ]; do
  if [ $((i % 2)) -eq 1 ]; then src=boss_v1; base=1.07; else src=boss_v3; base=0.95; fi
  st=$(python -c "print(round($base+0.9333*($i-1)+0.30,3))")
  ffmpeg -v error -y -ss $st -i $H/$src.mp4 -frames:v 28 -vf "$BOX,$N" $E $T/d$i.mp4
  echo "file 'd$i.mp4'" >> $T/list.txt
  i=$((i+1))
done
ffmpeg -v error -y -f concat -safe 0 -i $T/list.txt -c copy $T/d.mp4
# E 20.14-28.40: the Titan Bit Shark fight, cut between over-the-shoulder (fight_v1) and side (fight_v2), then the win and the capture
j=1; : > $T/elist.txt
for spec in "fight_v1 7.0 1.857" "fight_v2 1.0 0.929" "fight_v1 10.0 0.929" "fight_v2 3.5 0.929" "fight_v1 13.0 0.929" "fight_v1 16.4 1.857"; do
  set -- $spec
  ffmpeg -v error -y -ss $2 -t $3 -i $H/$1.mp4 -vf "$BOX,$N" $E $T/e$j.mp4
  echo "file 'e$j.mp4'" >> $T/elist.txt
  j=$((j+1))
done
ffmpeg -v error -y -f concat -safe 0 -i $T/elist.txt -c copy $T/e.mp4
# F: the end card, as in v2 (2.3 s: the whole video stays under 30 s for the game page)
ffmpeg -v error -y -ss 23.83 -t 2.3 -i promo-v2-1920x1080.mp4 -vf "$N" $E $T/f.mp4
printf "file '%s'\n" a.mp4 b.mp4 c.mp4 d.mp4 e.mp4 f.mp4 > $T/all.txt
ffmpeg -v error -y -f concat -safe 0 -i $T/all.txt -c copy $T/v.mp4
D=$(ffprobe -v error -show_entries format=duration -of csv=p=0 $T/v.mp4)
F=$(python -c "print(round($D-2.5,2))")
ffmpeg -v error -y -i $T/v.mp4 -ss 6.71 -i music/kiravale-gaming-music-593659.mp3 -t $D -af "afade=t=out:st=$F:d=2.5" -c:v libx264 -preset slow -crf 20 -pix_fmt yuv420p -c:a aac -b:a 256k -movflags +faststart promo-v4-1920x1080-60fps.mp4
rm -rf $T
echo "built promo-v4 $D s"
