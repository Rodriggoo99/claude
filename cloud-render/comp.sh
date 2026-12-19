#!/bin/bash
# Composição na cloud — versão portátil do ~/v1912/comp2.sh do Mac (mesmo resultado, sem tocar no Mac).
#   bash comp.sh PAGINA.html PASTA SAIDA.mp4
# Corre dentro da pasta da série (ex.: zer/ ou fds/). PASTA tem tl.json, tl2.json, face.mov, voice.wav, sfx.wav.
# MODE=full | part:N (só frames 0..N-1, reaproveita o resto) | reuse (não renderiza)
# BG (cor de fundo, 0xF0F2E9), FY (y da cara, 845), TCUT (corta o fim), FRAMES (onde guardar as PNG; por omissão _frames/)
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
h=$1; d=$2; out="$3"; V=$(basename "$PWD"); MODE=${MODE:-full}
FF=${FFMPEG:-ffmpeg}
FRD=${FRAMES:-$PWD/_frames}; FR="$FRD/${V}_$d"; mkdir -p "$FRD/old"
T=$(python3 -c "import json;print(json.load(open('$d/tl.json'))['T'])"); TT=${TCUT:-$T}
if [ "$MODE" = full ]; then
  [ -d "$FR" ] && mv "$FR" "$FRD/old/${V}_${d}_$(date +%H%M%S)"; mkdir -p "$FR"
  node "$here/render.js" "$h" "$d/tl2.json" "$FR" || { echo RENDER FAIL; exit 1; }
elif [[ "$MODE" = part:* ]]; then
  N0=${MODE#part:}; mkdir -p "$FR"
  node "$here/render.js" "$h" "$d/tl2.json" "$FR" "$(seq -s, 0 $((N0-1)))" || { echo RENDER FAIL; exit 1; }
fi
N=$(ls "$FR" | grep -c png || true); EXP=$(python3 -c "print(round($T*30))"); [ "$N" -lt "$EXP" ] && { echo "MISSING $N/$EXP"; exit 1; }
python3 - "$FR" <<'PY'
import glob,sys
from PIL import Image
n=0
for f in glob.glob(sys.argv[1]+'/*.png'):
  im=Image.open(f)
  if im.mode!='RGBA': im.convert('RGBA').save(f);n+=1
print('rgba fixed',n)
PY
$FF -v error -y -i $d/voice.wav -af "highpass=f=80,afftdn=nr=10:nf=-45,loudnorm=I=-14:TP=-1.5:LRA=11,afade=t=out:st=$(python3 -c "print($TT-0.05)"):d=0.05" -ar 48000 -ac 1 $d/voice_ln.wav
$FF -v error -y -i $d/voice_ln.wav -i $d/sfx.wav -filter_complex "[0][1]amix=inputs=2:duration=first:normalize=0" -ar 48000 -ac 1 $d/mix0.wav
G=0; I=0
for k in 1 2 3 4 5; do
  $FF -v error -y -i $d/mix0.wav -af "volume=${G}dB,alimiter=limit=0.76:level=false:attack=3:release=40" -ar 48000 -ac 1 $d/mix.wav
  I=$($FF -hide_banner -i $d/mix.wav -af ebur128 -f null - 2>&1 | grep -E "^\s+I:" | tail -1 | awk '{print $2}')
  D=$(python3 -c "print(round(-14.0-($I),2))"); python3 -c "import sys;sys.exit(0 if abs($D)<=0.15 else 1)" && break
  G=$(python3 -c "print(round($G+$D,2))")
done; echo "gain $G I $I"
[ -e "$out" ] && mv "$out" "$FRD/old/$(date +%H%M%S)_$(basename "$out")"
BG=${BG:-0xF0F2E9}; FY=${FY:-845}
$FF -v error -y -f lavfi -i "color=${BG}:s=1080x1920:r=30" -i $d/face.mov -framerate 30 -i "$FR/%05d.png" -i $d/mix.wav \
  -filter_complex "[0][1]overlay=0:${FY}:shortest=1[a];[2:v]format=rgba[o];[a][o]overlay=0:0,format=yuv420p[v]" \
  -map "[v]" -map 3:a -c:v libx264 -crf 16 -preset medium -c:a aac -b:a 256k -t $TT -movflags +faststart "$out"
$FF -hide_banner -i "$out" -vn -af ebur128=peak=true -f null - 2>&1 | grep -E "^\s+(I|Peak):"
echo "done $out $TT"
