// Contact sheet: every move sampled at 6 moments. For checking poses by eye.
import { lil, C } from '../rig/lil.js';
import { MOVES } from '../rig/moves.js';
export default (o) => {
  const names = (o.moves || Object.keys(MOVES).join(',')).split(',');
  const cols = 6, cw = 260, ch = 280;
  return {
    name: o.name || 'sheet', w: cols * cw, h: names.length * ch, fps: 1, dur: 1,
    frame: () => {
      let s = `<rect width="100%" height="100%" fill="${C.bg}"/>`;
      names.forEach((n, r) => {
        const m = MOVES[n];
        for (let c = 0; c < cols; c++) {
          const t = (c / (cols - 1)) * m.dur * .999;
          const x = c * cw, y = r * ch;
          s += `<g transform="translate(${x + 20} ${y + 40}) scale(1.0)"><line x1="-10" x2="230" y1="186" y2="186" stroke="${C.navy}" stroke-width="4" stroke-linecap="round"/>${lil({ ...m.fn(t, t), uid: `u${r}_${c}`, zzColor: '#8A90A8' })}</g>`;
          s += `<text x="${x + 10}" y="${y + 22}" font-size="15" fill="${C.navy}">${n} ${t.toFixed(2)}s</text>`;
        }
      });
      return s;
    },
  };
};
