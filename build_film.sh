#!/usr/bin/env bash
# Собирает фильм «Дорога домой» одним непрерывным проходом камеры.
# Порядок: 1 двор → b1 мост → 2 вдоль стены → b2 мост → 3 водоём и сад → b3 мост → 5 дом 2 → 6 прощание.
# Куски 1…5 стыкуются прямыми склейками по общему кадру, к прощанию — растворение 1 с.
# Шкала, с: 1 = 0–9, b1 = 9–14.75 (вторая половина ускорена вдвое), 2 = –22.75, b2 = –30.75,
# 3 = –38.75, b3 = –46.75, 5 = –54.75, 6 начинается на 53.75 (растворение), конец 62.75.
# Запуск: bash build_film.sh  → film/Doroga_domoy.mp4
set -euo pipefail
cd "$(dirname "$0")"
FF="${FF:-$(python -c 'import imageio_ffmpeg as f; print(f.get_ffmpeg_exe())')}"
mkdir -p film

N="scale=1280:720,fps=24,format=yuv420p,setsar=1"
AIN="afade=t=in:d=0.3"
BED="afade=t=in:d=0.5,afade=t=out:st=7.3:d=0.7"

"$FF" -v error -y \
  -i takes/1.mp4 -i takes/b1.mp4 -i takes/2.mp4 -i takes/b2.mp4 -i takes/3.mp4 -i takes/b3.mp4 \
  -i takes/5.mp4 -i takes/6_raw.mp4 -i sound/bed_1.mp4 \
  -filter_complex "
  [0:v]$N[v1];
  [1:v]$N,split[b1a][b1b];
  [b1a]trim=0:3.5,setpts=PTS-STARTPTS[b1x];
  [b1b]trim=3.5:8,setpts=(PTS-STARTPTS)/2[b1y];
  [b1x][b1y]concat=n=2:v=1:a=0[vb1];
  [2:v]$N[v2];
  [3:v]$N[vb2];
  [4:v]$N,eq=brightness=0.03:saturation=1.05[v3];
  [5:v]$N[vb3];
  [6:v]$N[v5];
  [7:v]$N,hue=s='1-0.5*(1-cos(PI*clip((t-5)/2.5,0,1)))',fade=t=out:st=6.8:d=1.2,tpad=stop_duration=1:stop_mode=add:color=black,settb=1/24[v6];
  [v1][vb1][v2][vb2][v3][vb3][v5]concat=n=7:v=1:a=0,fps=24,settb=1/24[walk];
  [walk][v6]xfade=transition=fade:duration=1:offset=53.75[vout];

  [0:a]volume=7dB,afade=t=out:st=8.7:d=0.3[a1];
  [1:a]volume=8dB,asplit[ab1a][ab1b];
  [ab1a]atrim=0:3.5,asetpts=PTS-STARTPTS[ab1x];
  [ab1b]atrim=3.5:8,asetpts=PTS-STARTPTS,atempo=2[ab1y];
  [ab1x][ab1y]concat=n=2:v=0:a=1,$AIN,afade=t=out:st=5.45:d=0.3,adelay=8850:all=1[ab1];
  [2:a]volume=6dB,$AIN,afade=t=out:st=7.7:d=0.3,adelay=14600:all=1[a2];
  [3:a]volume=6dB,$AIN,afade=t=out:st=7.7:d=0.3,adelay=22600:all=1[ab2];
  [4:a]volume=7dB,$AIN,afade=t=out:st=7.7:d=0.3,adelay=30600:all=1[a3];
  [5:a]volume=9dB,$AIN,afade=t=out:st=7.7:d=0.3,adelay=38600:all=1[ab3];
  [6:a]volume=6dB,$AIN,afade=t=out:st=7.0:d=1.0,adelay=46600:all=1[a5];
  [7:a]volume=3dB,afade=t=in:d=1.0,afade=t=out:st=5.5:d=2.5,adelay=53750:all=1[a6];

  [8:a]volume=-3dB,asplit=5[s1][s2][s3][s4][s5];
  [s1]$BED,adelay=8000:all=1[d1];
  [s2]$BED,adelay=20000:all=1[d2];
  [s3]$BED,adelay=29000:all=1[d3];
  [s4]$BED,adelay=36000:all=1[d4];
  [s5]$BED,adelay=45000:all=1[d5];

  [a1][ab1][a2][ab2][a3][ab3][a5][a6][d1][d2][d3][d4][d5]amix=inputs=13:duration=longest:normalize=0,atrim=0:62.75,alimiter=limit=0.8:level=false[aout]
  " \
  -map "[vout]" -map "[aout]" -c:v libx264 -crf 18 -preset slow -pix_fmt yuv420p \
  -c:a aac -b:a 192k -movflags +faststart film/Doroga_domoy.mp4

"$FF" -i film/Doroga_domoy.mp4 2>&1 | grep -E "Duration" || true
