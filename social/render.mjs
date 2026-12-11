// Frame-exact renderer: a scene is a pure function of time -> SVG.
//   node render.mjs <scene.js> [--key=value ...]
// Scene module exports: default (opts) => { w, h, fps, dur, alpha?, frame(t) => svgInner, cues?, name }
// Writes PNG frames to out/_frames/<name>/ and returns; encoding is done by encode.mjs.
import { createRequire } from 'node:module';
const { chromium } = createRequire(import.meta.url)('playwright');
import fs from 'node:fs';
import path from 'node:path';
import { pathToFileURL } from 'node:url';

const ROOT = path.dirname(new URL(import.meta.url).pathname);

export async function renderScene(sc, { workers = 4, scale = 1 } = {}) {
  const dir = path.join(ROOT, 'out/_frames', sc.name);
  fs.rmSync(dir, { recursive: true, force: true });
  fs.mkdirSync(dir, { recursive: true });
  const n = Math.round(sc.dur * sc.fps);
  const font = (f, w) => `@font-face{font-family:Geist;src:url(${pathToFileURL(path.join(ROOT, 'fonts', f)).href});font-weight:${w}}`;
  const html = `<!doctype html><html><head><style>${font('Geist-Regular.ttf', 400)}${font('Geist-Medium.ttf', 500)}${font('Geist-SemiBold.ttf', 600)}
@font-face{font-family:GeistMono;src:url(${pathToFileURL(path.join(ROOT, 'fonts/GeistMono-Medium.ttf')).href})}
html,body{margin:0;background:transparent}svg{display:block}</style></head><body>
<svg id="s" xmlns="http://www.w3.org/2000/svg" width="${sc.w}" height="${sc.h}" viewBox="0 0 ${sc.w} ${sc.h}" font-family="Geist"></svg>
<div style="font-family:Geist;font-weight:400;position:absolute;opacity:0">a<b style="font-weight:500">a</b><b style="font-weight:600">a</b><i style="font-family:GeistMono">a</i></div></body></html>`;
  const tmp = path.join(ROOT, 'out/_page.html');
  fs.writeFileSync(tmp, html);
  const browser = await chromium.launch();
  const per = Math.ceil(n / workers);
  const t0 = Date.now();
  await Promise.all(Array.from({ length: workers }, async (_, w) => {
    const page = await browser.newPage({ viewport: { width: sc.w, height: sc.h }, deviceScaleFactor: scale });
    await page.goto(pathToFileURL(tmp).href);
    await page.evaluate(() => document.fonts.ready);
    for (let i = w * per; i < Math.min(n, (w + 1) * per); i++) {
      const t = i / sc.fps;
      const svg = sc.frame(t);
      await page.evaluate((s) => { document.getElementById('s').innerHTML = s; }, svg);
      await page.screenshot({ path: path.join(dir, `f${String(i).padStart(5, '0')}.png`), omitBackground: !!sc.alpha, clip: { x: 0, y: 0, width: sc.w, height: sc.h } });
    }
    await page.close();
  }));
  await browser.close();
  console.log(`${sc.name}: ${n} frames in ${((Date.now() - t0) / 1000).toFixed(1)}s`);
  return dir;
}

if (import.meta.url === pathToFileURL(process.argv[1]).href) {
  const [scenePath, ...rest] = process.argv.slice(2);
  const opts = Object.fromEntries(rest.map((a) => a.replace(/^--/, '').split('=')));
  const mod = await import(pathToFileURL(path.resolve(scenePath)).href);
  const sc = await mod.default(opts);
  await renderScene(sc, { workers: +(opts.workers || 4) });
}
