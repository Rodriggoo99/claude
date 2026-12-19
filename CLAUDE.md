# Projeto: edição de vídeo do Rodrigo (Viral Wave Agency)

**Renders correm na cloud, nunca no Mac.** O Mac do Rodrigo só guarda as gravações e recebe os MP4: gráficos, composição, cortes 4K e encodes correm no contentor da cloud com `cloud-render/` (ver `cloud-render/README.md`). Ligar ao Mac só para copiar ficheiros (`device_stage_files` / `device_commit_files`).

Sempre que editares um vídeo do Rodrigo, segue **`GUIA-DE-ESTILO-VIDEOS.md`** — é a base aprovada (referência: vídeo "Dizer não a clientes", `videos/Dizer Nao a Clientes/`, e o pipeline em `edit-pipeline/dizer-nao/`).

Resumo obrigatório:
- Corte apertado, sem frases repetidas, melhor take por entoação + cara; 1.1x; se houver CTA com a mão à câmara, cortar quando a mão chega.
- **Não mexer na cor.** Trabalhar em 10-bit. Entregar separado para o CapCut: plate 10-bit sem texto, texto em ProRes 4444 com alpha (profundidade já recortada), áudio (mix + voz + efeitos), e versão completa.
- Legendas ao peito (1–3 palavras, etiqueta Inter Bold + palavra condensada Inter Tight / itálico Instrument Serif, destaque âmbar `#F2B24C`). Hook com palavra gigante a **entrar arrastada** e atrás da cabeça.
- Espaço de cima só em momentos-chave (não encher). Gráficos completos visíveis ~1 s antes de sair. Variar os motion graphics de vídeo para vídeo.
- Margens seguras Reels/TikTok verificadas frame a frame (medir letras reais, não caixas).
- Fluxo: primeiro uma **pré-visualização 1080p** para aprovação, só depois a final em 4K.
- Ficheiros grandes vão para o GitHub via Git LFS (o conector do Drive só aceita ≤10 MB; enviar no chat ≤30 MB).
