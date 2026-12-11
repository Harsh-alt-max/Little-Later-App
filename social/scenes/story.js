// Video 2: the app story with Lil (9:16, ~25 s).
// Save a link -> it comes back tonight -> tap Done -> streak grows -> end card.
import { W, H, C, THEME, bg, caption, lilOn, endCard, vis, E, kf, clamp, spring, text, icon, mark, toMark } from './common.js';
import { track, trackCues } from '../rig/moves.js';

const L = THEME.light, D = THEME.dark;
const f = (n) => +(+n).toFixed(2);
const URL_TXT = 'medium.com/10-tiny-habits';
const TITLE = '10 tiny habits that stick';
const TYPE0 = 1.0, TYPE_DT = .055;
const B0 = 6.5, C0 = 11.8, D0 = 17.4, END = 21.8, DUR = 25.6;

const segs = [
  { at: 0, move: 'idle_loop', over: { stage: 3 } },
  { at: .7, move: 'typing_lean', over: { stage: 3, lookY: -.55 } },
  { at: 4.35, move: 'nod', over: { stage: 3, lookY: -.3 } },
  { at: B0 - .1, move: 'sleep_loop', over: { stage: 3 } },
  { at: 8.4 - .95, move: 'wake_up', over: { stage: 3 } },
  { at: 10.4, move: 'nod', over: { stage: 3 } },
  { at: C0, move: 'idle_loop', over: { stage: 3 } },
  { at: 13.65, move: 'celebrate', over: { stage: 3 } },
  { at: D0 + .9, move: 'level_up', opts: { from: 3, to: 4 }, over: {} },
];

function rect(x, y, w, h, r, fill, extra = '') { return `<rect x="${f(x)}" y="${f(y)}" width="${f(w)}" height="${f(h)}" rx="${f(r)}" fill="${fill}" ${extra}/>`; }
const press = (t, at) => 1 - .04 * Math.max(0, 1 - Math.abs(t - at - .08) / .08);
function pill(label, x, y, w, h, { solid = false, t = 0, at = -9, theme = L, ico = null, size = 40 } = {}) {
  const sc = press(t, at), cx = x + w / 2, cy = y + h / 2;
  const fg = solid ? theme.onSolid : theme.ink;
  const tw = label.length * size * .52 + (ico ? size * 1.1 : 0);
  return `<g transform="translate(${f(cx)} ${f(cy)}) scale(${f(sc)}) translate(${f(-cx)} ${f(-cy)})">${rect(x, y, w, h, h / 2, solid ? theme.solid : theme.chip)}`
    + (ico ? icon(ico, cx - tw / 2, cy - size * .5, size, fg, 2.4) : '')
    + text(label, cx + (ico ? size * .55 : 0), cy + size * .36, { size, weight: solid ? 600 : 500, fill: fg, ls: -.01 }) + '</g>';
}

// --- Scene A: the save sheet ------------------------------------------------
function sceneA(t) {
  let s = '';
  const rise = spring(t - .35, 11, .55), y0 = 560 + (1 - rise) * 900;
  const leave = clamp((t - 4.15) / .35);
  const x = 60, w = W - 120, h = 640;
  if (leave < 1) {
    s += `<g opacity="${f(1 - E.in(leave))}" transform="translate(${W / 2} ${y0 + h / 2}) scale(${f(1 - .12 * E.out(leave))}) translate(${-W / 2} ${-(y0 + h / 2)})">`;
    s += rect(x, y0, w, h, 88, L.surface);
    // field
    const n = clamp(Math.floor((t - TYPE0) / TYPE_DT) + 1, 0, URL_TXT.length);
    const typed = t >= TYPE0 ? URL_TXT.slice(0, n) : '';
    s += rect(x + 36, y0 + 40, w - 72, 150, 42, L.chip);
    s += icon('link', x + 74, y0 + 92, 46, typed ? L.ink : L.ink3, 2.2);
    s += typed ? text(typed, x + 146, y0 + 130, { size: 42, weight: 500, fill: L.ink, anchor: 'start', ls: -.01 })
      : text('Paste a link or type a reminder', x + 146, y0 + 130, { size: 40, weight: 400, fill: L.ink3, anchor: 'start', ls: -.01 });
    if (t > .8 && t < 4.1 && Math.floor(t * 2.2) % 2 === 0) s += rect(x + 150 + typed.length * 42 * .505, y0 + 92, 4, 52, 2, L.accent);
    // bring it back
    s += text('Bring it back', x + 50, y0 + 270, { size: 36, weight: 500, fill: L.ink2, anchor: 'start', ls: -.01 });
    const sel = t >= 3.05;
    const cw = [250, 230, 260];
    let cx = x + 36;
    ['In 1 hour', 'Tonight', 'Tomorrow'].forEach((lab, i) => {
      const on = i === 1 && sel;
      const pop = on ? 1 + .06 * Math.max(0, Math.sin(clamp((t - 3.05) / .3) * Math.PI)) : 1;
      s += `<g transform="translate(${f(cx + cw[i] / 2)} ${y0 + 348}) scale(${f(pop)}) translate(${f(-(cx + cw[i] / 2))} ${-(y0 + 348)})">` + pill(lab, cx, y0 + 300, cw[i], 96, { solid: on, t, at: i === 1 ? 2.97 : -9, size: 38 }) + '</g>';
      cx += cw[i] + 18;
    });
    s += pill('Cancel', x + 36, y0 + 460, 300, 128, { t, size: 42 });
    s += pill('Save', x + 360, y0 + 460, w - 396, 128, { solid: true, t, at: 3.85, size: 42 });
    s += '</g>';
  }
  // saved link card
  if (t > 4.2) {
    const sp = spring(t - 4.2, 13, .5), cy = 700, ch = 330;
    s += `<g opacity="${f(clamp((t - 4.2) / .15))}" transform="translate(${W / 2} ${cy + ch / 2}) scale(${f(.85 + .15 * sp)}) translate(${-W / 2} ${-(cy + ch / 2)})">`;
    s += rect(x, cy, w, ch, 78, L.surface);
    s += text('TONIGHT · 9:00 PM', x + 60, cy + 92, { size: 30, weight: 500, fill: L.accent, anchor: 'start', ls: .06, family: 'GeistMono' });
    s += text(TITLE, x + 60, cy + 178, { size: 56, weight: 600, fill: L.ink, anchor: 'start' });
    s += text('medium.com · 6 min read', x + 60, cy + 250, { size: 36, weight: 400, fill: L.ink3, anchor: 'start', ls: -.01 });
    s += '</g>';
  }
  s += caption([[['Save it ', 0], ['in a tap.', 3]]], t, .2, B0 - .5, 320);
  return s;
}

// --- Scene B: tonight, it comes back ------------------------------------------
function sceneB(t) {
  let s = '';
  const flip = clamp((t - 8.3) / .35);
  const big = 230, cy = 640;
  s += `<clipPath id="clk"><rect x="0" y="${cy - big * .8}" width="${W}" height="${big * 1.05}"/></clipPath><g clip-path="url(#clk)">`;
  s += text('8:59', W / 2 - 40, cy - E.inOut(flip) * big, { size: big, weight: 600, fill: D.ink, ls: -.05, op: 1 - flip });
  s += text('9:00', W / 2 - 40, cy + (1 - E.inOut(flip)) * big, { size: big, weight: 600, fill: D.ink, ls: -.05, op: flip });
  s += '</g>' + text('PM', W / 2 + 290, cy, { size: 64, weight: 500, fill: D.ink3, anchor: 'start', op: vis(t, B0 + .3).op });
  // notification
  if (t > 8.3) {
    const sp = spring(t - 8.3, 12, .5), y = -260 + (800 + 260) * sp, x = 60, w = W - 120, h = 210;
    s += rect(x, y, w, h, 56, D.surface);
    s += `<g transform="translate(${x + 40} ${y + 50}) scale(1.1)">${mark({ bg: '#FFFFFF', line: '#16161A' })}</g>`;
    s += text('Little Later', x + 186, y + 86, { size: 38, weight: 600, fill: D.ink, anchor: 'start', ls: -.01 });
    s += text('now', x + w - 50, y + 86, { size: 34, weight: 400, fill: D.ink3, anchor: 'end' });
    s += text('Tonight: ' + TITLE, x + 186, y + 150, { size: 38, weight: 400, fill: D.ink2, anchor: 'start', ls: -.01 });
  }
  s += caption([[['It comes back', 0]], [['when you have time.', 3]]], t, B0 + .25, C0 - .5, 280, { theme: D });
  return s;
}

// --- Scene C: tap Done ---------------------------------------------------------
function sceneC(t) {
  let s = '';
  const x = 60, w = W - 120, h = 580, y = 470;
  const inn = spring(t - C0 - .15, 11, .55);
  const fly = clamp((t - 13.55) / .3);
  if (fly < 1) {
    const ty = (1 - inn) * 500 - E.in(fly) * 1100, rot = -9 * E.in(fly);
    s += `<g opacity="${f(clamp((t - C0 - .15) / .2) * (1 - fly * fly))}" transform="translate(${W / 2} ${y + h / 2 + ty}) rotate(${f(rot)}) translate(${-W / 2} ${-(y + h / 2)})">`;
    s += rect(x, y, w, h, 78, L.surface);
    s += text('TONIGHT · 9:00 PM', x + 60, y + 96, { size: 30, weight: 500, fill: L.accent, anchor: 'start', ls: .06, family: 'GeistMono' });
    s += text('10 tiny habits', x + 60, y + 196, { size: 72, weight: 600, fill: L.ink, anchor: 'start' });
    s += text('that stick', x + 60, y + 280, { size: 72, weight: 600, fill: L.ink, anchor: 'start' });
    s += text('medium.com · 6 min read', x + 60, y + 350, { size: 36, weight: 400, fill: L.ink3, anchor: 'start', ls: -.01 });
    const bw = (w - 72 - 36) / 3;
    s += pill('Later', x + 36, y + h - 164, bw, 128, { t, size: 42 });
    s += pill('Open', x + 36 + bw + 18, y + h - 164, bw, 128, { t, size: 42 });
    s += pill('Done', x + 36 + 2 * (bw + 18), y + h - 164, bw, 128, { solid: true, t, at: 13.4, size: 42, ico: 'check' });
    s += '</g>';
  }
  // toast
  if (t > 13.7) {
    const v = vis(t, 13.7, D0 - .6), sp = spring(t - 13.7, 14, .5);
    const tw = 420, th = 120, tx = W / 2 - tw / 2, ty = 700 + (1 - sp) * 60;
    s += `<g opacity="${f(v.op)}">${rect(tx, ty, tw, th, 60, L.solid)}${icon('check', tx + 50, ty + 38, 44, L.onSolid, 2.6)}${text('Done', tx + 120, ty + 74, { size: 42, weight: 600, fill: L.onSolid, anchor: 'start' })}${text('Undo', tx + tw - 54, ty + 74, { size: 42, weight: 500, fill: '#9CCAFF', anchor: 'end' })}</g>`;
  }
  s += caption([[['Read it. ', 0], ['Tap Done.', 3]]], t, C0 + .2, D0 - .5, 300);
  return s;
}

// --- Scene D: the streak grows -----------------------------------------------
function sceneD(t) {
  let s = '';
  const v = vis(t, D0 + .2, END - .4), cy = 700;
  const tick = t >= D0 + .75;
  const sp = tick ? spring(t - D0 - .75, 15, .4) : 0;
  s += `<g opacity="${f(v.op)}" transform="translate(0 ${f((1 - v.k) * 40)})">`;
  s += `<g transform="translate(${W / 2 - 230} ${cy - 150}) scale(7.5)" fill="${C.flameCore}" stroke="${C.flame}" stroke-width="1.6" stroke-linejoin="round">${'<path d="M12 3c1 3.5 5 5.5 5 10a5 5 0 0 1-10 0c0-2.5 1.5-4 2.5-5 .3 1.6 1.2 2.6 2.5 3-.6-3 0-5.5 0-8z"/>'}</g>`;
  s += `<clipPath id="num"><rect x="${W / 2 - 40}" y="${cy - 190}" width="300" height="230"/></clipPath><g clip-path="url(#num)">`;
  s += text('6', W / 2 + 20, cy - sp * 220, { size: 220, weight: 600, fill: L.ink, anchor: 'start', ls: -.05, op: 1 - clamp(sp) });
  s += text('7', W / 2 + 20, cy + (1 - Math.min(sp, 1.15)) * 220, { size: 220, weight: 600, fill: L.ink, anchor: 'start', ls: -.05, op: tick ? 1 : 0 });
  s += '</g>' + text('day streak', W / 2, cy + 90, { size: 48, weight: 500, fill: L.ink2, ls: -.01 }) + '</g>';
  s += caption([[['Do a little each day.', 0]], [['Lil grows with you.', 3]]], t, D0 + .25, END - .4, 280);
  return s;
}

export default (o = {}) => {
  const typeCues = Array.from(URL_TXT, (_, i) => ({ t: +(TYPE0 + i * TYPE_DT).toFixed(3), sfx: 'type', gain: .55 + .2 * ((i * 7) % 3) / 2 }));
  return {
    name: o.name || 'app_story', w: W, h: H, fps: +(o.fps || 30), dur: DUR,
    cues: [
      ...trackCues(segs, END).filter((c) => !(c.sfx === 'snore' && c.t > 8.3)),
      { t: .35, sfx: 'swoosh', gain: .5 }, ...typeCues,
      { t: 2.97, sfx: 'tap', gain: .8 }, { t: 3.85, sfx: 'tap', gain: .8 }, { t: 4.2, sfx: 'pop', gain: .7 },
      { t: 8.3, sfx: 'ding', gain: .9 }, { t: 13.4, sfx: 'tap', gain: .9 }, { t: 13.55, sfx: 'swoosh', gain: .8 },
      { t: D0 + .75, sfx: 'tick', gain: .7 }, { t: END - .15, sfx: 'swoosh', gain: .6 }, { t: END + .1, sfx: 'chime', gain: .7 },
    ],
    frame: (t) => {
      // background: light -> dark for "tonight" -> light
      const dark = clamp((t - (B0 - .35)) / .5) * (1 - clamp((t - (C0 - .35)) / .5));
      let s = bg(dark);
      const th = dark > .5 ? D : L;
      if (t < END + .4) {
        const out = vis(t, 0, END - .35, .01, .4);
        s += `<g opacity="${f(out.op)}">`;
        if (t < B0 + .1) s += `<g opacity="${f(1 - clamp((t - (B0 - .35)) / .3))}">${sceneA(t)}</g>`;
        else if (t < C0 + .1) s += `<g opacity="${f(clamp((t - B0 + .1) / .3) * (1 - clamp((t - (C0 - .35)) / .3)))}">${sceneB(t)}</g>`;
        else if (t < D0 + .1) s += `<g opacity="${f(clamp((t - C0 + .1) / .3) * (1 - clamp((t - (D0 - .3)) / .3)))}">${sceneC(t)}</g>`;
        else s += sceneD(t);
        const st = track(segs, Math.min(t, END));
        if (t >= D0 + .9 + 3.3) st.stage = 4;
        const big = t >= D0 ? 3.2 : 2.6;
        const k = t > D0 - .3 && t < D0 + .3 ? 2.6 + .6 * E.inOut(clamp((t - D0 + .3) / .6)) : big;
        const lineCol = dark > .5 ? 'rgba(242,242,243,.85)' : C.navy;
        s += '</g>';
        const mc = toMark(t, END, 1600, k);
        s += mc.open + lilOn(st, W / 2, 1600, k, { uid: 's', lineColor: lineCol, lineOp: mc.lineOp }) + '</g>';
      }
      s += endCard(t, END + .05);
      return s;
    },
  };
};
