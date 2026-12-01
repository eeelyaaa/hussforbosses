#!/bin/bash
# Promo v6 at 1920x1080 (Roblox page video limits: max 1920x1080, 100 MB, 60 s, 16:9, about 15 Mbps). Same cut and sources as build_v6.sh.
# Run from assets-src/page/video. Sources: clips/hq/ (2016x744 at 60 fps).
set -e
T=clips/tmp_v6b; rm -rf $T; mkdir -p $T
N="scale=1920:1080:flags=lanczos,fps=60,format=yuv420p,setsar=1"
E="-an -c:v libx264 -preset fast -crf 12"
H=clips/hq2
FLY="crop=1322:744:445:0"
BOX="crop=1322:744:334:0"
# A 0.00-11.54: ONE take, the lobby to the Big Bag (fly_v1, 12 s played in 11.54)
ffmpeg -v error -y -ss 1.0 -t 12.0 -i $H/fly_v1.mp4 -vf "$FLY,setpts=PTS/1.04,$N" -t 11.54 $E $T/a.mp4
# C 11.54-15.47: the bag, avatar and bag in the middle, the real HUD in frame (Studio-only NOT SAVING label removed)
ffmpeg -v error -y -ss 0.4 -t 3.93 -i $H/bagpower_c.mp4 -vf "crop=1216:684:0:60,delogo=x=8:y=62:w=200:h=44,$N" $E $T/c.mp4
# D 15.47-22.94: sixteen bosses, one per beat (28 frames each), alternating sides
i=1; : > $T/list.txt
while [ $i -le 16 ]; do
  if [ $((i % 2)) -eq 1 ]; then src=boss16_v1; base=1.40; else src=boss16_v3; base=0.87; fi
  st=$(python -c "print(round($base+0.9333*($i-1)+0.30,3))")
  ffmpeg -v error -y -ss $st -i $H/$src.mp4 -frames:v 28 -vf "$BOX,$N" $E $T/d$i.mp4
  echo "file 'd$i.mp4'" >> $T/list.txt
  i=$((i+1))
done
ffmpeg -v error -y -f concat -safe 0 -i $T/list.txt -c copy $T/d.mp4
# E 22.94-26.65: the Titan Bit Shark, two beats of the fight, then the win and the capture
j=1; : > $T/elist.txt
for spec in "fight_v1 18.0 0.929" "fight_v2 17.0 0.929" "fight_v1 24.3 1.857"; do
  set -- $spec
  ffmpeg -v error -y -ss $2 -t $3 -i $H/$1.mp4 -vf "$BOX,$N" $E $T/e$j.mp4
  echo "file 'e$j.mp4'" >> $T/elist.txt
  j=$((j+1))
done
ffmpeg -v error -y -f concat -safe 0 -i $T/elist.txt -c copy $T/e.mp4
# F: the end card (2.3 s)
ffmpeg -v error -y -ss 23.83 -t 2.3 -i promo-v2-1920x1080.mp4 -vf "$N" $E $T/f.mp4
printf "file '%s'\n" a.mp4 c.mp4 d.mp4 e.mp4 f.mp4 > $T/all.txt
ffmpeg -v error -y -f concat -safe 0 -i $T/all.txt -c copy $T/v.mp4
D=$(ffprobe -v error -show_entries format=duration -of csv=p=0 $T/v.mp4)
F=$(python -c "print(round($D-2.5,2))")
ffmpeg -v error -y -i $T/v.mp4 -ss 6.71 -i music/kiravale-gaming-music-593659.mp3 -t $D -af "afade=t=out:st=$F:d=2.5" -c:v libx264 -preset slow -b:v 15M -maxrate 18M -bufsize 30M -pix_fmt yuv420p -c:a aac -b:a 256k -movflags +faststart promo-v6-1920x1080-60fps.mp4
rm -rf $T
echo "built promo-v6 $D s"
