// Renderizador de gráficos para a cloud (Linux). Mesmo uso que ~/v1612/ov/render.js no Mac:
//   node render.js pagina.html tl.json pasta_saida [frames separados por vírgulas]
// Variáveis: OVVARS (JSON com variáveis para a página), FPS (30), WORKERS (nº de páginas em paralelo, por omissão nº de CPUs),
//            CHROME (executável do Chromium, opcional).
// Cada frame é independente (a página expõe window.setT(t)), por isso as frames são repartidas por vários browsers.
const fs = require('fs'), path = require('path'), os = require('os');
function loadPlaywright() {
  const tries = ['playwright', path.join(__dirname, 'node_modules/playwright')];
  try { tries.push(path.join(require('child_process').execSync('npm root -g').toString().trim(), 'playwright')); } catch (e) {}
  for (const t of tries) { try { return require(t); } catch (e) {} }
  throw new Error('playwright não encontrado: corre cloud-render/setup.sh');
}
const { chromium } = loadPlaywright();
(async () => {
  const [page, tlf, out, only] = process.argv.slice(2);
  if (!page || !tlf || !out) { console.error('uso: node render.js pagina.html tl.json pasta_saida [frames]'); process.exit(2); }
  fs.mkdirSync(out, { recursive: true });
  const TL = JSON.parse(fs.readFileSync(tlf)); const V = JSON.parse(process.env.OVVARS || '{}');
  const FPS = +(process.env.FPS || 30);
  const N = Math.round(TL.T * FPS);
  const list = only ? only.split(',').filter(Boolean).map(Number) : [...Array(N).keys()];
  const W = Math.max(1, Math.min(+(process.env.WORKERS || os.cpus().length), list.length));
  const launch = { args: ['--disable-gpu', '--font-render-hinting=none'] };
  if (process.env.CHROME) launch.executablePath = process.env.CHROME;
  const url = 'file://' + path.resolve(page);
  const t0 = Date.now(); let done = 0;
  async function worker(w) {
    const b = await chromium.launch(launch);
    const p = await b.newPage({ viewport: { width: 1080, height: 1920 } });
    await p.addInitScript(([tl, v]) => { window.TL = tl; Object.assign(window, v); }, [TL, V]);
    await p.goto(url); await p.waitForTimeout(600);
    if (w === 0) { const WALL = await p.evaluate(() => window.WALL || []); fs.writeFileSync(out + '/wall.json', JSON.stringify(WALL)); }
    for (let j = w; j < list.length; j += W) {
      const i = list[j];
      await p.evaluate(t => { window.setT(t); return Promise.all([...document.images].filter(x => x.getAttribute('src')).map(x => x.decode().catch(() => {}))); }, i / FPS);
      await p.screenshot({ path: `${out}/${String(i).padStart(5, '0')}.png`, omitBackground: true });
      if (++done % 200 === 0) console.error(`  ${done}/${list.length} frames (${((Date.now() - t0) / 1000).toFixed(0)} s)`);
    }
    await b.close();
  }
  await Promise.all([...Array(W).keys()].map(worker));
  console.error(`render: ${list.length} frames em ${((Date.now() - t0) / 1000).toFixed(1)} s com ${W} browsers`);
})().catch(e => { console.error(e); process.exit(1); });
