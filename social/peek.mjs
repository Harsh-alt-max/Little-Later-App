// Contact sheet of a scene: node peek.mjs scenes/meet.js 0.5,3,6 [cols]
import path from 'node:path';
import { pathToFileURL } from 'node:url';
import { renderScene } from './render.mjs';
const [sp, times, cols = 6] = process.argv.slice(2);
const sc = (await import(pathToFileURL(path.resolve(sp)).href)).default({});
const ts = times.split(',').map(Number), c = +cols, s = .25, cw = sc.w * s, ch = sc.h * s;
const rows = Math.ceil(ts.length / c);
await renderScene({ name: 'peek', w: c * cw, h: rows * (ch + 30), fps: 1, dur: 1, frame: () =>
  `<rect width="100%" height="100%" fill="#888"/>` + ts.map((t, i) => { const x = (i % c) * cw, y = Math.floor(i / c) * (ch + 30);
    return `<svg x="${x}" y="${y + 30}" width="${cw}" height="${ch}" viewBox="0 0 ${sc.w} ${sc.h}">${sc.frame(t)}</svg><text x="${x + 8}" y="${y + 22}" font-size="18" fill="#fff">${t}s</text>`; }).join('') }, { workers: 1 });
