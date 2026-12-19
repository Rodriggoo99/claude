# Render na cloud (o Mac não renderiza)

O Mac só guarda as gravações e recebe os MP4 finais. Tudo o que é pesado — desenhar os gráficos frame a frame no Chromium,
compor com o ffmpeg, cortar as gravações 4K — corre num contentor da cloud (thread do projeto **Edição de vídeo** ou
Claude Code na web), ligado ao Mac só para copiar ficheiros.

| Ficheiro | O que faz | Equivalente no Mac |
|---|---|---|
| `setup.sh` | prepara o contentor (ffmpeg, Pillow, Playwright/Chromium) e faz um teste de 3 frames | `~/.kit-edicao` |
| `build.py` | gravações `IMG_xxxx.MOV` + `.cuts` → `face.mov`, `voice.wav`, `tl.json` | `~/v1612/build.py` |
| `render.js` | página HTML + `tl2.json` → PNG com transparência, várias páginas em paralelo | `~/v1612/ov/render.js` |
| `comp.sh` | gráficos + áudio (−14 LUFS) + cara → MP4 final; `MODE`, `BG`, `FY`, `TCUT` iguais | `~/v1912/comp2.sh` |

Os comandos e os argumentos são os mesmos do Mac, por isso um `run2.sh` passa para a cloud só trocando
`bash ../comp2.sh` por `bash $CR/comp.sh` e `python3 ~/v1612/build.py` por `python3 $CR/build.py`
(com `CR=/home/user/claude/cloud-render`).

## Fluxo de uma sessão

1. `bash cloud-render/setup.sh` (uma vez por contentor).
2. **Mac → cloud** com `device_stage_files` (até 400 MB por ficheiro, 50 por chamada). Copiar só o que o render usa:
   a página `.html` + `gfx/`, e da pasta do vídeo `tl.json`, `tl2.json`, `face.mov`, `voice.wav`, `sfx.wav`.
   Se a cara ainda não existe, enviar as gravações para `/mnt/project-files/fontes/` (ficam lá para as próximas threads
   do projeto) e correr `build.py` na cloud. Gravação maior que 400 MB: partir no Mac com `split -b 390m` (só copia
   bytes, não aquece) para uma pasta ligada com escrita, enviar as partes e juntar na cloud com `cat partes* > IMG_xxxx.MOV`.
3. Renderizar na cloud: `bash cloud-render/comp.sh pagina.html PASTA saida.mp4` (dentro da pasta da série).
4. **Cloud → Mac** com `device_commit_files`, só o MP4 final (e o que for para o CapCut).

Medido a 19.12 com o "Do zero com IA" Cb (37 s, 1120 frames): **68 s na cloud** (gráficos em 24 s com 4 browsers),
resultado igual ao do Mac (SSIM 0,995 no vídeo todo, pior frame 0,9925 — só diferenças de anti-aliasing).
Enviar a `face.mov` de 388 MB do Mac demorou ~4–5 min; por isso vale a pena mandar as gravações uma vez para
`/mnt/project-files/fontes/` e fazer o `build.py` na cloud, em vez de mandar uma `face.mov` por variante.

## Regras

- Nunca correr `render.js`, `comp2.sh`, `build.py`, `run*.sh`, ffmpeg de vídeo ou Chrome headless no Mac.
- Se algo tiver mesmo de correr no Mac (ex.: falta de rede), usar `mac-leve.sh` — prioridade baixa nos núcleos
  de eficiência, o Mac fica frio e utilizável — e só um render de cada vez.
- O repositório é **público**: não pôr gravações brutas nem vídeos de clientes no Git. Fontes vão para
  `/mnt/project-files/fontes/` (privado do projeto).
