#!/bin/bash
# Promo v3: map flythrough, bag with power, ten bosses on the drop, the shark fight and end card from v2. Run from assets-src/page/video.
set -e
T=clips/tmp_v3; rm -rf $T; mkdir -p $T
N="scale=1920:1080:flags=lanczos,fps=30,format=yuv420p,setsar=1"
E="-an -c:v libx264 -preset fast -crf 14"
# A 0.00-4.16: the high sweep from the hub (fly_v2, 1.5x)
ffmpeg -v error -y -ss 0.97 -t 6.24 -i clips/fly_v2.mp4 -vf "setpts=PTS/1.5,$N" -t 4.16 $E $T/a.mp4
# B 4.16-11.54: down the lane through all six zones (fly_v1, 1.37x)
ffmpeg -v error -y -ss 2.5 -t 10.1 -i clips/fly_v1.mp4 -vf "setpts=PTS/1.3686,$N" -t 7.38 $E $T/b.mp4
# C 11.54-15.47: the bag, power climbing (the Studio-only NOT SAVING label blurred out, full frame)
ffmpeg -v error -y -ss 1.6 -t 3.93 -i clips/bagpower_v2.mp4 -vf "delogo=x=6:y=52:w=176:h=40,$N" $E $T/c.mp4
# D 15.47-20.14: ten bosses, one per beat
i=1; : > $T/list.txt
while [ $i -le 10 ]; do
  if [ $((i % 2)) -eq 1 ]; then src=boss_v1; base=1.07; else src=boss_v3; base=0.90; fi
  st=$(python -c "print(round($base+0.9333*($i-1)+0.30,3))")
  ffmpeg -v error -y -ss $st -i clips/$src.mp4 -frames:v 14 -vf "$N" $E $T/d$i.mp4
  echo "file 'd$i.mp4'" >> $T/list.txt
  i=$((i+1))
done
ffmpeg -v error -y -f concat -safe 0 -i $T/list.txt -c copy $T/d.mp4
# E: the shark fight, the win and the end card, as in v2 (15.47 to the end)
ffmpeg -v error -y -ss 15.47 -i promo-v2-1920x1080.mp4 -vf "$N" $E $T/e.mp4
printf "file '%s'
" a.mp4 b.mp4 c.mp4 d.mp4 e.mp4 > $T/all.txt
ffmpeg -v error -y -f concat -safe 0 -i $T/all.txt -c copy $T/v.mp4
D=$(ffprobe -v error -show_entries format=duration -of csv=p=0 $T/v.mp4)
F=$(python -c "print(round($D-2.5,2))")
ffmpeg -v error -y -i $T/v.mp4 -ss 6.71 -i music/kiravale-gaming-music-593659.mp3 -t $D -af "afade=t=out:st=$F:d=2.5" -c:v libx264 -preset slow -crf 21 -pix_fmt yuv420p -c:a aac -b:a 192k -movflags +faststart promo-v3-1920x1080.mp4
echo "built promo-v3 $D s"
