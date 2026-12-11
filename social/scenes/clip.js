// One move of Lil, alone, for the reusable clip library.
//   --move=wave  --size=1080  --line=1  --fps=60  --opts='{"from":3,"to":4}'
import { lil, C } from '../rig/lil.js';
import { MOVES } from '../rig/moves.js';
export default (o) => {
  const m = MOVES[o.move];
  if (!m) throw new Error('unknown move ' + o.move);
  const S = +(o.size || 1080), k = S / 1080 * 3.0, line = o.line !== '0';
  const opts = o.opts ? JSON.parse(o.opts) : undefined;
  const ox = S / 2 - 100 * k, oy = S * 0.78 - 186 * k;
  return {
    name: o.name || `clip_${o.move}${line ? '' : '_noline'}`, w: S, h: S, fps: +(o.fps || 60), dur: m.dur, alpha: true,
    cues: m.cues.map(([t, sfx, gain = 1]) => ({ t, sfx, gain })),
    frame: (t) => (line ? `<line x1="${S * .06}" x2="${S * .94}" y1="${oy + 186 * k}" y2="${oy + 186 * k}" stroke="${C.navy}" stroke-width="${5 * k}" stroke-linecap="round"/>` : '')
      + `<g transform="translate(${ox} ${oy}) scale(${k})">${lil({ ...m.fn(t, t, opts), uid: 'c' })}</g>`,
  };
};
