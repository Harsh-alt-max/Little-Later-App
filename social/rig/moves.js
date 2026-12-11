// Lil's move library. Every move is a pure function of time, so the same
// move renders identically every time, at any frame rate.
//
//   MOVES[name] = { dur, loop, cues: [[t, sfx, gain?]], fn(t, g, o) => state }
//   t = seconds into the move, g = global time (keeps the breathing continuous),
//   o = options (e.g. { from: 3, to: 4 } for level_up).
//
// Moves start and end in the plain idle pose, so any two can be chained.

import { star, twinkle, STAGE_SCALE } from './lil.js';

export const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x));
export const E = {
  lin: (k) => k,
  inOut: (k) => (k < .5 ? 4 * k * k * k : 1 - Math.pow(-2 * k + 2, 3) / 2),
  out: (k) => 1 - Math.pow(1 - k, 3),
  in: (k) => k * k * k,
  outBack: (k) => { const c = 1.9; return 1 + (c + 1) * Math.pow(k - 1, 3) + c * Math.pow(k - 1, 2); },
  sine: (k) => -(Math.cos(Math.PI * k) - 1) / 2,
};
/** keyframes: [[t, v, ease?], ...]; ease applies to the segment that ends at that key */
export function kf(t, pts, def = E.inOut) {
  if (t <= pts[0][0]) return pts[0][1];
  for (let i = 1; i < pts.length; i++) {
    if (t <= pts[i][0]) {
      const [t0, v0] = pts[i - 1], [t1, v1, e] = pts[i];
      return v0 + (v1 - v0) * (e || def)((t - t0) / (t1 - t0));
    }
  }
  return pts[pts.length - 1][1];
}
/** damped spring from 0 to 1, starting at t=0 */
export const spring = (t, w = 14, z = .38) => t <= 0 ? 0 : 1 - Math.exp(-z * w * t) * Math.cos(w * Math.sqrt(1 - z * z) * t);

/** breathing: a soft rise and stretch every 2 s */
export function breathe(g, amp = 1) {
  const b = (1 - Math.cos(g * Math.PI)) / 2;
  return { ty: -3 * b * amp, sx: 1 - .012 * b * amp, sy: 1 + .016 * b * amp };
}
/** eyelid for a blink that starts at t0 (160 ms: fast close, slower open) */
export function blink(t, t0) {
  const k = t - t0;
  if (k < 0 || k > .2) return 0;
  return k < .06 ? k / .06 : k < .09 ? 1 : 1 - (k - .09) / .11;
}
/** an ear flick at t0 (follow-through: overshoots back, then settles) */
export function flick(t, t0, amp = 16) {
  return kf(t - t0, [[0, 0], [.06, amp, E.out], [.17, -amp * .35], [.32, amp * .12], [.45, 0]]);
}
/** sparkles bursting out from (x,y) at t0 */
export function burst(t, t0, x, y, n = 10, R = 120, life = .8, seed = 1) {
  const k = (t - t0) / life;
  if (k < 0 || k > 1) return [];
  const out = [];
  for (let i = 0; i < n; i++) {
    const a = (i / n) * Math.PI * 2 + seed * 1.7 + Math.sin(i * 12.9898 + seed) * .25;
    const rr = R * (.55 + .45 * ((i * 7 + seed) % 5) / 4) * E.out(k);
    const size = (i % 3 === 0 ? 14 : 9) * (k < .2 ? k / .2 : 1 - (k - .2) / .8 * .9);
    out.push(twinkle(x + Math.cos(a) * rr, y + Math.sin(a) * rr, size, k * 120 + i * 30, k < .7 ? 1 : (1 - k) / .3));
  }
  return out;
}
function ring(t, t0, x, y, R = 140, life = .7) {
  const k = (t - t0) / life;
  if (k < 0 || k > 1) return [];
  return [`<circle cx="${x}" cy="${y}" r="${(R * E.out(k)).toFixed(1)}" fill="none" stroke="#FFD54A" stroke-width="${(8 * (1 - k)).toFixed(1)}" opacity="${(1 - k).toFixed(2)}"/>`];
}
const mix = (a, b) => ({ ...a, ...b, sx: (a.sx ?? 1) * (b.sx ?? 1), sy: (a.sy ?? 1) * (b.sy ?? 1), ty: (a.ty ?? 0) + (b.ty ?? 0), rot: (a.rot ?? 0) + (b.rot ?? 0) });
/** squash then stretch (a quick "boing") at t0 */
const boing = (t, t0, k = 1) => ({
  sx: kf(t - t0, [[0, 1], [.08, 1 + .09 * k, E.out], [.2, 1 - .05 * k], [.34, 1 + .02 * k], [.46, 1]]),
  sy: kf(t - t0, [[0, 1], [.08, 1 - .11 * k, E.out], [.2, 1 + .07 * k], [.34, 1 - .02 * k], [.46, 1]]),
});
/** a jump: anticipation squash, airtime on a gravity arc, landing squash */
function jump(t, t0, h = 40, air = .5, k = 1) {
  const u = t - t0;
  let ty = 0, sx = 1, sy = 1;
  if (u >= 0 && u < .18) { const q = E.out(u / .18); sx = 1 + .1 * k * q; sy = 1 - .14 * k * q; }
  else if (u >= .18 && u < .18 + air) {
    const p = (u - .18) / air; ty = -h * 4 * p * (1 - p);
    const v = 1 - 2 * p; sy = 1 + .1 * k * v; sx = 1 - .06 * k * v;
  } else if (u >= .18 + air && u < .18 + air + .4) {
    const p = (u - .18 - air) / .4;
    sy = 1 - .13 * k * Math.exp(-5 * p) * Math.cos(p * 9); sx = 1 + .1 * k * Math.exp(-5 * p) * Math.cos(p * 9);
  }
  return { ty, sx, sy };
}

export const MOVES = {
  idle_loop: {
    dur: 4, loop: true, cues: [],
    fn: (t, g) => ({ mood: 'idle', ...breathe(g ?? t), lid: blink(t, 1.2) + blink(t, 3.0) + blink(t, 3.24), earR: flick(t, 2.2, 12) }),
  },
  glance: {
    dur: 3.2, cues: [[.3, 'tick', .3], [1.2, 'tick', .3], [2.4, 'tick', .3]],
    fn: (t, g) => {
      const lookX = kf(t, [[.3, 0], [.42, -1, E.out], [1.2, -1], [1.32, 1, E.out], [2.4, 1], [2.52, 0, E.out]]);
      const lag = kf(t, [[.3, 0], [.6, -1], [1.2, -1], [1.55, 1], [2.4, 1], [2.75, 0]]);
      return { mood: 'idle', ...breathe(g), lookX, lookY: -.1 * Math.abs(lookX), rot: lag * 3, tx: lag * 3, earL: flick(t, .34, 8) + flick(t, 2.44, 6), earR: flick(t, 1.25, 8), lid: blink(t, 1.22) };
    },
  },
  ear_twitch: {
    dur: 1.6, cues: [[.2, 'flick', .5], [.6, 'flick', .5], [1.0, 'flick', .6]],
    fn: (t, g) => ({ mood: 'idle', ...breathe(g), earL: flick(t, .2) + flick(t, 1.0, 18), earR: flick(t, .6) + flick(t, 1.05, 18), lookX: kf(t, [[0, 0], [.15, -.3], [.55, -.3], [.65, .3], [1.3, .3], [1.5, 0]]), lid: blink(t, 1.3) }),
  },
  sleep_loop: {
    dur: 4, loop: true, cues: [[0, 'snore', .45], [2, 'snore', .35]],
    fn: (t) => { const b = (1 - Math.cos(t / 2 * Math.PI * 2)) / 2; return { mood: 'sleep', sx: 1 - .022 * b, sy: 1 + .04 * b, ty: 0, zz: t / 4, earL: -3 * b, earR: -3 * b }; },
  },
  wake_up: {
    dur: 2.8, cues: [[.6, 'flick', .5], [.95, 'pop', .9], [1.95, 'tick', .25]],
    fn: (t, g) => {
      if (t < .95) { const b = (1 - Math.cos(t / 2 * Math.PI * 2)) / 2; return { mood: 'sleep', sx: 1 - .022 * b, sy: 1 + .04 * b, zz: t / 4, earR: flick(t, .6, 14) }; }
      const u = t - .95;
      const sy = kf(u, [[0, .9], [.12, 1.13, E.out], [.3, .94], [.48, 1.03], [.65, 1]]);
      const sx = kf(u, [[0, 1.08], [.12, .92, E.out], [.3, 1.05], [.48, .99], [.65, 1]]);
      const ty = kf(u, [[0, 0], [.12, -14, E.out], [.3, 0, E.in]]);
      const mood = u < .8 ? 'wow' : 'idle';
      return { mood, sx, sy, ty, earL: flick(u, 0, 22), earR: flick(u, .03, 22), lid: blink(t, 1.95) + blink(t, 2.2), lookX: kf(t, [[2.3, 0], [2.4, .6, E.out], [2.6, .6], [2.7, 0, E.out]]), mouthOpen: kf(u, [[0, .2], [.15, 1.1], [.6, .8]]) };
    },
  },
  happy_squash: {
    dur: 2, cues: [[.42, 'pop', .8]],
    fn: (t, g) => {
      const s = boing(t, .3, 1.1), s2 = boing(t, 1.5, .6);
      return { mood: t > .42 && t < 1.58 ? 'happy' : 'idle', ...mix(mix(breathe(g), s), s2), earL: flick(t, .42, 12), earR: flick(t, .44, 12) };
    },
  },
  wave: {
    dur: 2.2, cues: [[.2, 'boing', .7]],
    fn: (t, g) => {
      const env = kf(t, [[.15, 0], [.35, 1], [1.6, 1], [1.9, 0]]);
      const rot = kf(t, [[.15, 0], [.35, -8], [.65, 7], [.95, -5], [1.25, 4], [1.55, -2], [1.85, 0]], E.sine);
      const ty = kf(t, [[.15, 0], [.32, -10, E.out], [.55, 0, E.in]]);
      return { mood: t > .2 && t < 1.95 ? 'happy' : 'idle', ...mix(breathe(g), boing(t, .15, .8)), rot, ty: ty + breathe(g).ty, earL: env * (20 + 22 * Math.sin((t - .3) * Math.PI * 2 * 3.2)), earR: env * 6, lid: blink(t, 2.0) };
    },
  },
  nod: {
    dur: 1.3, cues: [[.18, 'tick', .5], [.58, 'tick', .5]],
    fn: (t, g) => {
      const n = kf(t, [[0, 0], [.18, 1, E.out], [.38, 0], [.58, .8, E.out], [.85, 0]]);
      return { mood: 'idle', ...breathe(g), ty: 7 * n, sy: 1 - .05 * n, sx: 1 + .03 * n, rot: 2 * n, lookY: .7 * n, earL: -6 * n, earR: -6 * n, lid: n * .35 + blink(t, 1.05) };
    },
  },
  catch_star: {
    dur: 2.9, cues: [[.15, 'whoosh', .7], [1.0, 'boing', .8], [1.3, 'chime', 1], [1.3, 'sparkle', .7], [1.62, 'thud', .5]],
    fn: (t, g) => {
      // star flies in on an arc from the top right and lands on his head
      const p = clamp((t - .15) / 1.15);
      const sxp = 330 - 230 * E.out(p), syp = -150 + 150 * p * p - 120 * Math.sin(p * Math.PI) * .6 + (-10 - 0) * p;
      const j = jump(t, .98, 36, .3);
      const caught = t >= 1.3;
      const extras = [];
      if (!caught) extras.push(star(sxp, syp, 3.2 * (.6 + .4 * p), t * 500, clamp(t / .2)));
      else extras.push(star(100, 14 + j.ty - (t - 1.3) * 10, 3.2 * (1 - E.in(clamp((t - 1.3) / .25))), 600 + t * 300, 1 - clamp((t - 1.4) / .15)));
      extras.push(...burst(t, 1.3, 100, 10 + j.ty, 12, 150, .9, 3));
      // eyes follow the star
      const ex = caught ? 0 : clamp((sxp - 100) / 160, -1, 1), ey = caught ? 0 : clamp((syp - 108) / 160, -1, 1);
      const mood = caught && t < 2.65 ? 'happy' : t > .75 && t < .98 ? 'wow' : 'idle';
      return { mood, ...mix(breathe(g), j), lookX: ex, lookY: ey, earL: flick(t, .7, 14) + flick(t, 1.62, 10), earR: flick(t, .72, 14) + flick(t, 1.64, 10), extras, lid: blink(t, 2.7), mouthOpen: .7 };
    },
  },
  typing_lean: {
    dur: 3, cues: [],
    fn: (t, g) => {
      const lean = kf(t, [[0, 0], [.45, 1, E.out], [2.45, 1], [2.75, -.12], [3, 0]]);
      const read = t > .5 && t < 2.4 ? Math.abs(Math.sin((t - .5) * Math.PI * 3)) : 0;
      return { mood: 'idle', ...breathe(g), rot: 7 * lean, tx: 8 * lean, ty: breathe(g).ty + 2.2 * read, lookX: .85 * lean, lookY: .45 * lean + .15 * read, earL: -10 * lean, earR: -10 * lean + flick(t, 1.6, 8), lid: blink(t, 1.45) };
    },
  },
  celebrate: {
    dur: 2.7, cues: [[.12, 'boing', 1], [.5, 'yay', .9], [.55, 'sparkle', .8], [.98, 'thud', .6], [1.3, 'boing', .6], [1.75, 'thud', .4]],
    fn: (t, g) => {
      const a = jump(t, 0, 62, .62, 1.3), b = jump(t, 1.2, 24, .38, .8);
      const j = t < 1.2 ? a : b;
      const extras = [...burst(t, .5, 100, 60, 14, 190, 1, 1), ...burst(t, .62, 100, 60, 10, 140, .9, 5)];
      return { mood: t > .15 && t < 2.45 ? 'happy' : 'idle', ...mix(breathe(g), j), rot: kf(t, [[.18, 0], [.5, -6], [.8, 4], [1.0, 0]]), earL: flick(t, .2, 20) + flick(t, .98, 16) + flick(t, 1.75, 10), earR: flick(t, .22, 20) + flick(t, 1.0, 16) + flick(t, 1.77, 10), extras };
    },
  },
  dizzy: {
    dur: 3.5, cues: [[.2, 'boop', .8], [.5, 'boop2', .8], [.8, 'boop3', .9], [1.0, 'dizzy', .8], [2.75, 'shake', .7]],
    fn: (t, g) => {
      let s = mix(mix(mix(breathe(g), boing(t, .2, 1.2)), boing(t, .5, 1.2)), boing(t, .8, 1.4));
      let mood = 'idle', lid = (t > .18 && t < 1.0) ? .55 : 0, rot = 0, tx = 0;
      const extras = [];
      if (t >= 1.0 && t < 2.95) {
        mood = 'dizzy';
        const u = t - 1.0, d = kf(u, [[0, 0], [.2, 1], [1.5, 1], [1.95, .3]]);
        rot = 7 * d * Math.sin(u * Math.PI * 2 * 1.3); tx = 6 * d * Math.sin(u * Math.PI * 2 * 1.3 - .8);
        for (let i = 0; i < 3; i++) {
          const a = u * 5 + i * 2.094, x = 100 + Math.cos(a) * 70, y = 22 + Math.sin(a) * 14;
          extras.push(star(x, y, 1.15 + .35 * Math.sin(a), u * 200 + i * 40, clamp(u / .2) * (Math.sin(a) > -.2 || true ? 1 : .6)));
        }
      }
      if (t >= 2.7 && t < 3.15) rot += kf(t, [[2.7, 0], [2.76, -7], [2.84, 7], [2.92, -6], [3.0, 5], [3.08, -2], [3.15, 0]], E.lin);
      return { ...s, mood, lid: lid + blink(t, 3.2), rot, tx, dizzyAng: t * 7, extras, earL: flick(t, .2, 10) + flick(t, .5, 12) + flick(t, .8, 16) + (t > 2.7 && t < 3.15 ? 10 * Math.sin(t * 60) : 0), earR: flick(t, .22, 10) + flick(t, .52, 12) + flick(t, .82, 16) + (t > 2.7 && t < 3.15 ? -10 * Math.sin(t * 60) : 0) };
    },
  },
  level_up: {
    dur: 3.3, cues: [[.25, 'rise', .7], [.8, 'popbig', 1], [.8, 'sparkle', .9], [.85, 'yay', .7]],
    fn: (t, g, o = {}) => {
      const from = o.from ?? 3, to = o.to ?? 4;
      const s0 = STAGE_SCALE[from - 1], s1 = STAGE_SCALE[to - 1];
      const grow = t < .8 ? 0 : spring(t - .8, 13, .32);
      const stageScale = s0 + (s1 - s0) * grow;
      const sq = kf(t, [[.25, 0], [.8, 1, E.inOut], [.88, -1, E.out], [1.1, 0]]);
      const extras = [...ring(t, .8, 100, 120, 200, .8), ...ring(t, .95, 100, 120, 150, .7), ...burst(t, .8, 100, 100, 16, 210, 1.1, 2)];
      const mood = t < .25 ? 'idle' : t < .82 ? 'wow' : t < 2.8 ? 'happy' : 'idle';
      const shiver = t > .3 && t < .8 ? Math.sin(t * 90) * 1.2 * (t - .3) * 2 : 0;
      return { mood, ...breathe(g), stageScale, sy: 1 - .13 * Math.max(0, sq) + .12 * Math.max(0, -sq), sx: 1 + .1 * Math.max(0, sq) - .07 * Math.max(0, -sq), tx: shiver, extras, earL: flick(t, .85, 22), earR: flick(t, .87, 22), lid: blink(t, 2.95), mouthOpen: kf(t, [[.25, .3], [.7, 1.1]]) };
    },
  },
  listen_loop: {
    dur: 2, loop: true, cues: [],
    fn: (t, g) => ({ mood: 'listen', ...breathe(g ?? t), listenPulse: t / 1, earL: 4 * Math.sin(t * Math.PI * 2), earR: 4 * Math.sin(t * Math.PI * 2 + 1), lid: blink(t, 1.4) }),
  },
  wow: {
    dur: 1.7, cues: [[.2, 'pop', .7]],
    fn: (t, g) => ({ mood: t > .2 && t < 1.3 ? 'wow' : 'idle', ...mix(mix(breathe(g), boing(t, .2, -1)), boing(t, 1.3, .4)), earL: flick(t, .2, 18), earR: flick(t, .22, 18), mouthOpen: kf(t, [[.2, .3], [.35, 1.2, E.out], [1, .9]]), lid: blink(t, 1.45) }),
  },
  hop: {
    dur: 1.1, cues: [[.05, 'boing', .6], [.62, 'thud', .4]],
    fn: (t, g) => ({ mood: t > .1 && t < .95 ? 'happy' : 'idle', ...mix(breathe(g), jump(t, 0, 30, .42)), earL: flick(t, .62, 12), earR: flick(t, .64, 12) }),
  },
  squish: {
    dur: .7, cues: [[0, 'boop', .6]],
    fn: (t, g) => ({ mood: 'idle', ...mix(breathe(g), boing(t, 0, 1.3)), lid: t < .3 ? .6 : 0, earL: flick(t, 0, 12), earR: flick(t, .02, 12) }),
  },
};

/** Lil's state at time t on a timeline of moves. Gaps are filled with idle (or `hold`). */
export function track(segs, t, base = {}) {
  let cur = null;
  for (const s of segs) if (s.at <= t) cur = s;
  if (!cur) {
    const h = MOVES[segs[0]?.before || 'idle_loop'];
    return { ...base, ...h.fn(t % h.dur, t) };
  }
  const m = MOVES[cur.move];
  const lt = t - cur.at;
  if (lt < m.dur || m.loop) return { ...base, ...m.fn(m.loop ? lt % m.dur : lt, t, cur.opts), ...(cur.over || {}) };
  const h = MOVES[cur.hold || 'idle_loop'];
  const ht = lt - m.dur;
  return { ...base, ...h.fn(ht % h.dur, t, cur.opts), ...(cur.over || {}) };
}
/** sound cues of a timeline, in global seconds */
export function trackCues(segs, end = Infinity) {
  const out = [];
  segs.forEach((s, i) => {
    const m = MOVES[s.move];
    const next = segs[i + 1]?.at ?? end;
    const span = m.loop ? next - s.at : m.dur;
    for (let k = 0; k * m.dur < span; k++) {
      for (const [ct, sfx, gain = 1] of m.cues) { const at = s.at + k * m.dur + ct; if (at < next && at < end && (k === 0 || m.loop)) out.push({ t: +at.toFixed(3), sfx, gain }); }
      if (!m.loop) break;
    }
    if (!m.loop && s.hold) {
      const h = MOVES[s.hold];
      for (let k = 0; s.at + m.dur + k * h.dur < Math.min(next, end); k++)
        for (const [ct, sfx, gain = 1] of h.cues) { const at = s.at + m.dur + k * h.dur + ct; if (at < next && at < end) out.push({ t: +at.toFixed(3), sfx, gain }); }
    }
  });
  return out;
}
