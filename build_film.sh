#!/usr/bin/env bash
# Собирает фильм «Дорога домой» из принятых дублей в takes/ и звуковой подложки в sound/.
# Запуск: bash build_film.sh  → film/Doroga_domoy.mp4
set -euo pipefail
cd "$(dirname "$0")"
FF="${FF:-$(python -c 'import imageio_ffmpeg as f; print(f.get_ffmpeg_exe())')}"
mkdir -p film

X=0.6   # длина перехода между сценами, с
# Сцены: 1 = 9 с (уже с чёрно-белым началом), 2–5 = по 8 с, 6 = 8 с + 1 с черноты.
O1=8.4; O2=15.8; O3=23.2; O4=30.6; O5=38.0   # смещения переходов

N="scale=1280:720,fps=24,format=yuv420p,setsar=1"

"$FF" -v error -y \
  -i takes/1.mp4 -i takes/2.mp4 -i takes/3.mp4 -i takes/4.mp4 -i takes/5.mp4 -i takes/6_raw.mp4 \
  -i sound/bed_1.mp4 \
  -filter_complex "
  [0:v]$N[v1];
  [1:v]$N[v2];
  [2:v]$N,eq=brightness=0.03:saturation=1.05[v3];
  [3:v]$N[v4];
  [4:v]$N[v5];
  [5:v]$N,hue=s='1-0.5*(1-cos(PI*clip((t-5)/2.5,0,1)))',fade=t=out:st=6.8:d=1.2,tpad=stop_duration=1:stop_mode=add:color=black[v6];
  [v1][v2]xfade=transition=fade:duration=$X:offset=$O1[x1];
  [x1][v3]xfade=transition=fade:duration=$X:offset=$O2[x2];
  [x2][v4]xfade=transition=fade:duration=$X:offset=$O3[x3];
  [x3][v5]xfade=transition=fade:duration=$X:offset=$O4[x4];
  [x4][v6]xfade=transition=fade:duration=$X:offset=$O5[vout];

  [0:a]volume=7dB[a1];
  [1:a]volume=6dB[a2];
  [2:a]volume=7dB[a3];
  [3:a]volume=9dB[a4];
  [4:a]volume=6dB[a5];
  [5:a]volume=3dB,apad=pad_dur=1,afade=t=out:st=6.5:d=2.5[a6];
  [a1][a2]acrossfade=d=$X[b1];
  [b1][a3]acrossfade=d=$X[b2];
  [b2][a4]acrossfade=d=$X[b3];
  [b3][a5]acrossfade=d=$X[b4];
  [b4][a6]acrossfade=d=$X[main];

  [6:a]volume=-3dB,asplit=4[s1][s2][s3][s4];
  [s1]afade=t=in:d=0.5,afade=t=out:st=7.3:d=0.7,adelay=5000|5000[d1];
  [s2]afade=t=in:d=0.5,afade=t=out:st=7.3:d=0.7,adelay=14000|14000[d2];
  [s3]afade=t=in:d=0.5,afade=t=out:st=7.3:d=0.7,adelay=24000|24000[d3];
  [s4]afade=t=in:d=0.5,afade=t=out:st=7.3:d=0.7,adelay=34000|34000[d4];
  [main][d1][d2][d3][d4]amix=inputs=5:duration=first:normalize=0,alimiter=limit=0.8:level=false[aout]
  " \
  -map "[vout]" -map "[aout]" -c:v libx264 -crf 18 -preset slow -pix_fmt yuv420p \
  -c:a aac -b:a 192k -movflags +faststart film/Doroga_domoy.mp4

"$FF" -i film/Doroga_domoy.mp4 2>&1 | grep -E "Duration" || true
