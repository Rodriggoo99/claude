#!/bin/bash
# Prepara um contentor da cloud (Claude Code na web / thread de projeto) para renderizar. Idempotente.
#   bash cloud-render/setup.sh
set -e
here=$(cd "$(dirname "$0")" && pwd)
need(){ command -v "$1" >/dev/null 2>&1; }
if ! need ffmpeg; then (apt-get update -qq && apt-get install -y -qq ffmpeg) || { echo "falta ffmpeg"; exit 1; }; fi
python3 -c "import PIL, numpy" 2>/dev/null || pip install -q pillow numpy
if ! node -e "require('playwright')" 2>/dev/null && ! node -e "require('$(npm root -g)/playwright')" 2>/dev/null; then
  (cd "$here" && npm i --silent --no-save playwright)
fi
# browser: usa o Chromium já instalado no contentor (/opt/pw-browsers); se não houver, instala
node -e "
const p=(()=>{try{return require('playwright')}catch(e){try{return require('$here/node_modules/playwright')}catch(e){return require('$(npm root -g)/playwright')}}})();
p.chromium.launch().then(b=>b.close()).then(()=>console.log('chromium ok')).catch(()=>process.exit(3))" \
  || (cd "$here" && npx -y playwright install chromium)
# teste rápido: 3 frames de uma página mínima
t=$(mktemp -d); cat > $t/p.html <<'H'
<html><body style="margin:0;background:transparent"><div id=x style="font:bold 90px sans-serif;color:#D8693D;position:absolute;top:900px;left:100px">teste</div>
<script>window.setT=t=>{document.getElementById('x').style.left=(100+t*300)+'px'}</script></body></html>
H
echo '{"T":0.1,"words":[],"pieces":[]}' > $t/tl.json
node "$here/render.js" $t/p.html $t/tl.json $t/out && ls $t/out | grep -c png | xargs echo "frames de teste:"
echo "ffmpeg: $(ffmpeg -version | head -1 | cut -d' ' -f3) · CPUs: $(nproc)"
echo SETUP OK
