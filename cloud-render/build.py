# Monta a cara (face.mov), a voz (voice.wav) e a timeline (tl.json) a partir das gravações IMG_xxxx.MOV — versão cloud do ~/v1612/build.py.
#   python3 build.py cortes.cuts "H,P1,P1b,..." pasta_saida --sp 1.15 --mode full|half --crop x0,y0,w --zooms 1,1.1
# As gravações procuram-se em SRC_DIRS (separadas por ':'), por omissão ./fontes e /mnt/project-files/fontes.
import json, subprocess, numpy as np, wave, os, argparse, hashlib
FF = os.environ.get('FFMPEG', 'ffmpeg')
DIRS = [d for d in os.environ.get('SRC_DIRS', 'fontes:/mnt/project-files/fontes').split(':') if d]
def SRCP(n):
    for d in DIRS:
        for ext in ('MOV', 'mov', 'MP4', 'mp4'):
            f = os.path.join(d, f'IMG_{n}.{ext}')
            if os.path.exists(f): return f
    raise SystemExit(f'gravação IMG_{n} não encontrada em {DIRS}')
p = argparse.ArgumentParser(); p.add_argument('cuts'); p.add_argument('order'); p.add_argument('out')
p.add_argument('--sp', type=float, default=1.15); p.add_argument('--mode', default='full')
p.add_argument('--crop', default='180,200,1800'); p.add_argument('--zooms', default='1,1.1')
a = p.parse_args()
C = json.load(open(a.cuts)); SP = a.sp; os.makedirs(a.out, exist_ok=True); os.makedirs('cache', exist_ok=True)
Z = [float(v) for v in a.zooms.split(',')]
OUTW, OUTH = (1080, 1920) if a.mode == 'full' else (1080, 1075)
off = 0; tl = []; pcs = []; auds = []; vids = []
for pi, k in enumerate(a.order.split(',')):
    c = C[k]; src = SRCP(c['src']); z = float(c.get('z') or Z[pi % len(Z)])
    x0, y0, cw = [int(v) for v in (c.get('crop') or a.crop).split(',')]; ch = int(cw * OUTH / OUTW)
    zw = int(cw / z) // 2 * 2; zh = int(ch / z) // 2 * 2; zx = x0 + (cw - zw) // 2; zy = y0 + int((ch - zh) * 0.35)
    pst = off; SPp = SP * c.get('sp', 1.0)
    for (sa, sb) in c['segs']:
        n = round((sb - sa) / SPp * 30); d = n / 30
        if n <= 0: continue
        hk = hashlib.md5(f'IMG_{c["src"]}{sa:.3f}{sb:.3f}{SPp}{zw}{zh}{zx}{zy}{OUTW}'.encode()).hexdigest()[:10]
        vo = f'cache/v{hk}.mov'; ao = f'cache/a{hk}.wav'
        if not os.path.exists(vo):
            subprocess.run([FF, '-v', 'error', '-y', '-ss', f'{sa:.3f}', '-t', f'{sb-sa+0.4:.3f}', '-i', src,
                '-vf', f'crop={zw}:{zh}:{zx}:{zy},scale={OUTW}:{OUTH}:flags=lanczos,setpts=(PTS-STARTPTS)/{SPp},fps=30,setsar=1',
                '-frames:v', str(n), '-an', '-c:v', 'prores_ks', '-profile:v', '2', vo], check=True)
        subprocess.run([FF, '-v', 'error', '-y', '-ss', f'{sa:.3f}', '-t', f'{sb-sa:.3f}', '-i', src, '-vn',
            '-af', f'highpass=f=70,atempo={SPp},afade=t=in:d=0.012,afade=t=out:st={max(0,d-0.02):.3f}:d=0.02',
            '-ar', '48000', '-ac', '1', ao], check=True)
        w = wave.open(ao); x = np.frombuffer(w.readframes(w.getnframes()), np.int16)
        N = int(round(d * 48000)); auds.append(np.pad(x, (0, max(0, N - len(x))))[:N]); vids.append(vo)
        for wd, s, e in c['words']:
            if sa - 0.03 <= s < sb: tl.append(dict(w=wd, s=round(off + (max(s, sa) - sa) / SPp, 3), e=round(off + (min(e, sb) - sa) / SPp, 3), k=k, p=pi))
        off += d
    pcs.append(dict(k=k, s=round(pst, 3), e=round(off, 3)))
    print(k, f'{off:6.2f}', flush=True)
A = np.concatenate(auds); w = wave.open(f'{a.out}/voice.wav', 'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(48000); w.writeframes(A.tobytes()); w.close()
inp = sum([['-i', v] for v in vids], []); fc = ''.join(f'[{i}:v]' for i in range(len(vids))) + f'concat=n={len(vids)}:v=1:a=0[v]'
subprocess.run([FF, '-v', 'error', '-y', *inp, '-filter_complex', fc, '-map', '[v]', '-c:v', 'prores_ks', '-profile:v', '2', f'{a.out}/face.mov'], check=True)
json.dump(dict(T=off, words=tl, pieces=pcs), open(f'{a.out}/tl.json', 'w'), ensure_ascii=False)
print('T', round(off, 2))
