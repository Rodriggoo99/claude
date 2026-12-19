#!/bin/bash
# Teste de ponta a ponta com dados sintéticos: gravação 4K falsa → build.py → render.js → comp.sh → MP4.
#   bash cloud-render/test.sh
set -euo pipefail
CR=$(cd "$(dirname "$0")" && pwd); W=$(mktemp -d); cd "$W"; mkdir -p fontes serie
ffmpeg -v error -y -f lavfi -i testsrc2=s=2160x3840:r=60:d=6 -f lavfi -i "sine=f=220:d=6:sample_rate=48000" \
  -c:v libx265 -preset ultrafast -x265-params log-level=error -pix_fmt yuv420p10le -c:a aac fontes/IMG_0001.MOV
cat > t.cuts <<'J'
{"H":{"src":"0001","segs":[[0.3,2.4]],"words":[["Se",0.4,0.6],["eu",0.7,0.9],["perdesse",1.0,1.6]]},
 "P1":{"src":"0001","segs":[[3.0,4.2],[4.6,5.6]],"words":[["tudo",3.1,3.5],["amanhã",4.7,5.2]],"sp":0.97}}
J
cd serie
SRC_DIRS=../fontes python3 "$CR/build.py" ../t.cuts H,P1 A --sp 1.15 --mode half --crop 420,1060,1240 --zooms 1.05,1
cp A/tl.json A/tl2.json
ffmpeg -v error -y -f lavfi -i "anoisesrc=d=5:a=0.02:r=48000" -ac 1 A/sfx.wav
cat > p.html <<'H'
<html><body style="margin:0;width:1080px;height:1920px;background:transparent;font-family:sans-serif">
<div id=c style="position:absolute;top:800px;left:0;width:1080px;text-align:center;font:800 70px sans-serif;color:#fff;background:#171715"></div>
<script>window.setT=t=>{const w=TL.words.filter(x=>x.s<=t).pop();document.getElementById('c').textContent=w?w.w:''}</script></body></html>
H
FRAMES=$W/frames bash "$CR/comp.sh" p.html A A.mp4
python3 - A/tl.json A.mp4 <<'PY'
import json,subprocess,sys
T=json.load(open(sys.argv[1]))['T']
o=subprocess.run(['ffprobe','-v','error','-count_frames','-select_streams','v','-show_entries','stream=nb_read_frames,width,height','-of','csv=p=0',sys.argv[2]],capture_output=True,text=True).stdout.strip()
w,h,n=map(int,o.split(','));exp=round(T*30)
assert (w,h)==(1080,1920) and abs(n-exp)<=1, (w,h,n,exp)
print(f'TESTE OK: {n} frames 1080x1920 (esperado {exp})')
PY
rm -rf "$W"
