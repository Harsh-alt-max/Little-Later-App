// Renders every move into the clip library: library/<move>/{alpha.mov, alpha.webm, greenscreen.mp4, preview.mp4, sticker.gif}
//   node build-library.mjs [move,move...]
import fs from 'node:fs';
import path from 'node:path';
import { MOVES } from './rig/moves.js';
import { renderScene } from './render.mjs';
import clip from './scenes/clip.js';
import { enc } from './encode.mjs';
const ROOT = path.dirname(new URL(import.meta.url).pathname);
const list = process.argv[2] ? process.argv[2].split(',') : Object.keys(MOVES);
const cues = {};
for (const move of list) {
  const sc = clip({ move });
  const dir = await renderScene(sc);
  const od = path.join(ROOT, 'library', move);
  fs.mkdirSync(od, { recursive: true });
  enc.prores(dir, sc.fps, `${od}/${move}_alpha.mov`);
  enc.webm(dir, sc.fps, `${od}/${move}_alpha.webm`);
  enc.flat(dir, sc.fps, `${od}/${move}_greenscreen.mp4`, '0x00FF00', '1080x1080');
  enc.flat(dir, sc.fps, `${od}/${move}_preview.mp4`, '0xF1F5FB', '1080x1080');
  enc.gif(dir, sc.fps, `${od}/${move}_sticker.gif`);
  cues[move] = { dur: MOVES[move].dur, loop: !!MOVES[move].loop, cues: sc.cues };
  fs.rmSync(dir, { recursive: true, force: true });
}
const cf = path.join(ROOT, 'library/cues.json');
const all = fs.existsSync(cf) ? JSON.parse(fs.readFileSync(cf)) : {};
fs.writeFileSync(cf, JSON.stringify({ ...all, ...cues }, null, 1));
