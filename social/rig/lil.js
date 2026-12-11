// Lil, drawn from the exact shapes in app/lib/mascot/mascot_svg.dart.
// Nothing is redrawn: body, ears, eyes, cheeks, outfits and the star are the
// app's own paths. This file only adds *controls* on top of them (where the
// eyes look, eyelids, each ear's angle, squash and stretch, sparkles...).
//
// lil(state) returns an SVG <g> in Lil's own units: the body is 144 wide and
// his feet touch the line at (100, 186). Place it with a transform.

export const C = {
  lilA: '#FFDCC0', lilB: '#FF8547', ear: '#FF9558', ink: '#1C1A33',
  lil: '#FF8A4E', star: '#FFD54A', starEdge: '#EBA700',
  bg: '#F1F5FB', surface: '#FFFFFF', navy: '#14203A', accent: '#2463AE',
  glow: '#D6E5FB', flame: '#FF7A3D', flameCore: '#FFD36B', heart: '#FF6B5B',
  darkBg: '#0E0E10', darkInk: '#F2F2F3', darkAccent: '#9CCAFF',
};

export const OUTFITS = ['Everyday', 'Cozy scarf', 'Headphones', 'Star crown'];
export const STAGE_SCALE = [0.7, 0.8, 0.9, 1.0, 1.1];

const f = (n) => +n.toFixed(2);

function outfitSvg(n, accent) {
  switch (n) {
    case 1: return '<path d="M33 144 q67 28 134 0 v19 q-67 28 -134 0z" fill="#E4573D"/><path d="M38 152 q62 25 124 0" stroke="#FFD9C9" stroke-width="3" fill="none" stroke-opacity=".55" stroke-dasharray="10 8"/><path d="M121 167 l15 -2 l7 30 l-16 4z" fill="#C9432C"/>';
    case 2: return `<path d="M34 96 C34 12 166 12 166 96" fill="none" stroke="#26262E" stroke-width="11" stroke-linecap="round"/><rect x="16" y="80" width="28" height="50" rx="13" fill="#26262E"/><rect x="156" y="80" width="28" height="50" rx="13" fill="#26262E"/><rect x="23" y="89" width="9" height="32" rx="4.5" fill="${accent}"/><rect x="168" y="89" width="9" height="32" rx="4.5" fill="${accent}"/>`;
    case 3: return '<path d="M72 48 L77 16 L91 32 L100 8 L109 32 L123 16 L128 48 Z" fill="#FFC94A" stroke="#E0A526" stroke-width="2.5" stroke-linejoin="round"/><circle cx="100" cy="38" r="4.5" fill="#E4573D"/><circle cx="83" cy="41" r="3" fill="#fff" fill-opacity=".8"/><circle cx="117" cy="41" r="3" fill="#fff" fill-opacity=".8"/>';
  }
  return '';
}

// Ear poses per mood, straight from the app: [cx, cy, rx, ry, angle] for the left ear.
const EARS = {
  idle: [62, 50, 17, 24, -20],
  happy: [58, 46, 17, 24, -30],
  wow: [58, 46, 17, 24, -30],
  sleep: [56, 58, 17, 24, -50],
  listen: [50, 40, 23, 36, -34],
  dizzy: [60, 52, 17, 24, -36],
};

function ear(side, mood, extra) {
  const [cx0, cy, rx, ry, a0] = EARS[mood] || EARS.idle;
  const cx = side < 0 ? cx0 : 200 - cx0;
  const a = side < 0 ? a0 : -a0;
  // pivot near the root of the ear, where it meets the head
  const px = cx + (side < 0 ? 8 : -8), py = cy + ry * 0.75;
  return `<g transform="rotate(${f(side * extra)} ${f(px)} ${f(py)})"><ellipse cx="${cx}" cy="${cy}" rx="${rx}" ry="${ry}" transform="rotate(${a} ${cx} ${cy})" fill="${C.ear}"/></g>`;
}

function spiral(cx, cy, r, ang) {
  let d = '';
  for (let i = 0; i <= 60; i++) {
    const t = i / 60, a = ang + t * Math.PI * 4.2, rr = r * t;
    d += (i ? 'L' : 'M') + f(cx + Math.cos(a) * rr) + ' ' + f(cy + Math.sin(a) * rr);
  }
  return `<path d="${d}" fill="none" stroke="${C.ink}" stroke-width="6.5" stroke-linecap="round" stroke-linejoin="round"/>`;
}

function face(s) {
  const { mood, lid = 0, lookX = 0, lookY = 0, dizzyAng = 0 } = s;
  const ink = C.ink;
  if (mood === 'happy')
    return `<path d="M58 112 q18 -24 36 0" fill="none" stroke="${ink}" stroke-width="9" stroke-linecap="round"/><path d="M106 112 q18 -24 36 0" fill="none" stroke="${ink}" stroke-width="9" stroke-linecap="round"/><path d="M90 138 q10 9 20 0" fill="none" stroke="${ink}" stroke-width="6" stroke-linecap="round"/>`;
  if (mood === 'sleep')
    return `<path d="M58 112 q18 14 36 0" fill="none" stroke="${ink}" stroke-width="8" stroke-linecap="round"/><path d="M106 112 q18 14 36 0" fill="none" stroke="${ink}" stroke-width="8" stroke-linecap="round"/>`;
  if (mood === 'dizzy')
    return spiral(76, 108, 22, dizzyAng) + spiral(124, 108, 22, dizzyAng + 1.3) + `<path d="M88 146 q6 -6 12 0 t12 0" fill="none" stroke="${ink}" stroke-width="5.5" stroke-linecap="round"/>`;
  const dx = lookX * 7, dy = lookY * 5;
  if (lid > 0.88)
    return `<g transform="translate(${f(dx)} ${f(dy)})"><path d="M58 110 q18 6 36 0" fill="none" stroke="${ink}" stroke-width="8" stroke-linecap="round"/><path d="M106 110 q18 6 36 0" fill="none" stroke="${ink}" stroke-width="8" stroke-linecap="round"/></g>`;
  const sy = 1 - lid * 0.85;
  const hx = lookX * 2.5, hy = lookY * 2;
  const wow = mood === 'wow';
  const eye = (cx) => wow
    ? `<ellipse cx="${cx}" cy="106" rx="23" ry="30" fill="${ink}"/><circle cx="${f(cx - 8 + hx)}" cy="${f(94 + hy)}" r="8" fill="#fff"/><circle cx="${f(cx + 8 + hx)}" cy="${f(114 + hy)}" r="3" fill="#fff"/>`
    : `<ellipse cx="${cx}" cy="108" rx="21" ry="27" fill="${ink}"/><ellipse cx="${cx}" cy="123" rx="14" ry="11" fill="${C.lilA}"/><circle cx="${f(cx - 7 + hx)}" cy="${f(97 + hy)}" r="6.5" fill="#fff"/><circle cx="${f(cx + 7 + hx)}" cy="${f(112 + hy)}" r="2.4" fill="#fff"/>`;
  const mouth = wow ? `<ellipse cx="${f(100 + dx * .6)}" cy="146" rx="7" ry="${f(8 * (s.mouthOpen ?? 1))}" fill="${ink}"/>` : '';
  return `<g transform="translate(${f(dx)} ${f(dy)}) translate(0 108) scale(1 ${f(sy)}) translate(0 -108)">${eye(76)}${eye(124)}</g>${mouth}`;
}

// four-point twinkle used for sparkles (same gold as the app's star)
export function twinkle(x, y, r, rot = 0, op = 1, col = C.star) {
  const k = r * 0.28;
  return `<path transform="translate(${f(x)} ${f(y)}) rotate(${f(rot)})" d="M0 ${-r} Q${k} ${-k} ${r} 0 Q${k} ${k} 0 ${r} Q${-k} ${k} ${-r} 0 Q${-k} ${-k} 0 ${-r}Z" fill="${col}" opacity="${f(op)}"/>`;
}

// The app's star (kStarSvg), centred on x,y, r ~ 11 at s=1.
export function star(x, y, s = 1, rot = 0, op = 1) {
  return `<g transform="translate(${f(x)} ${f(y)}) rotate(${f(rot)}) scale(${f(s)})" opacity="${f(op)}"><polygon points="0.0,-11.0 2.9,-4.0 10.5,-3.4 4.8,1.5 6.5,8.9 0.0,5.0 -6.5,8.9 -4.8,1.5 -10.5,-3.4 -2.9,-4.0" fill="${C.star}" stroke="${C.starEdge}" stroke-width="2" stroke-linejoin="round"/></g>`;
}

/**
 * state:
 *  mood     idle | happy | wow | sleep | listen | dizzy
 *  lid      0 open .. 1 closed (blink)
 *  lookX/Y  -1..1 where the eyes look
 *  earL/earR extra ear angle in degrees (+ = flick outward)
 *  sx, sy   squash/stretch around the feet; ty lift (negative = up); rot tilt (deg); tx
 *  stage    1..5 (growth); outfit 0..3
 *  zz       phase 0..1 for drifting z's (sleep)
 *  listenPulse 0..1 for the sound waves (listen)
 *  extras   array of SVG strings drawn in Lil space after him (stars, sparkles)
 *  under    SVG drawn behind him
 */
export function lil(s = {}) {
  const mood = s.mood || 'idle';
  const sx = s.sx ?? 1, sy = s.sy ?? 1, ty = s.ty ?? 0, tx = s.tx ?? 0, rot = s.rot ?? 0;
  const st = STAGE_SCALE[Math.round((s.stage ?? 4)) - 1] ?? 1;
  const g = s.stageScale ?? st;
  const accent = s.accent || '#FF9F7E';
  const uid = s.uid || 'l';
  let waves = '';
  if (mood === 'listen') {
    const p = s.listenPulse ?? 0.5;
    const o1 = 0.5 + 0.5 * Math.sin(p * Math.PI * 2), o2 = 0.5 + 0.5 * Math.sin(p * Math.PI * 2 - 1.4);
    waves = `<g fill="none" stroke="${C.accent}" stroke-width="5" stroke-linecap="round"><path d="M16 34 q-9 15 0 30" stroke-opacity="${f(.4 + .6 * o1)}"/><path d="M4 24 q-15 25 0 50" stroke-opacity="${f(.2 + .5 * o2)}"/><path d="M184 34 q9 15 0 30" stroke-opacity="${f(.4 + .6 * o1)}"/><path d="M196 24 q15 25 0 50" stroke-opacity="${f(.2 + .5 * o2)}"/></g>`;
  }
  let zz = '';
  if (s.zz != null) {
    for (let i = 0; i < 3; i++) {
      const p = (s.zz + i / 3) % 1;
      const op = p < .15 ? p / .15 : p > .7 ? (1 - p) / .3 : 1;
      const x = 160 + p * 34 + Math.sin(p * 6.28) * 5, y = 50 - p * 70, fs = 16 + p * 16;
      zz += `<text x="${f(x)}" y="${f(y)}" font-size="${f(fs)}" font-weight="600" fill="${s.zzColor || '#8A90A8'}" font-family="Geist, sans-serif" opacity="${f(op)}">z</text>`;
    }
  }
  const body = `${ear(-1, mood, s.earL ?? 0)}${ear(1, mood, s.earR ?? 0)}
<rect x="28" y="40" width="144" height="146" rx="64" fill="url(#${uid}b)"/><rect x="28" y="40" width="144" height="146" rx="64" fill="url(#${uid}h)"/>
${face({ ...s, mood })}${s.cover ? `<ellipse cx="74" cy="112" rx="30" ry="22" fill="${C.ear}"/><ellipse cx="126" cy="112" rx="30" ry="22" fill="${C.ear}"/>` : ''}${outfitSvg(s.outfit || 0, accent)}${waves}`;
  return `<defs><linearGradient id="${uid}b" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${C.lilA}"/><stop offset="1" stop-color="${C.lilB}"/></linearGradient>
<radialGradient id="${uid}h" cx=".35" cy=".2" r=".5"><stop offset="0" stop-color="#fff" stop-opacity=".45"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></radialGradient></defs>
${s.under || ''}<g transform="translate(${f(100 + tx)} ${f(186 + ty)}) rotate(${f(rot)}) scale(${f(sx * g)} ${f(sy * g)}) translate(-100 -186)">${body}</g>${zz}${(s.extras || []).join('')}`;
}

/** The app mark (markSvg): Lil peeking over a line, on a rounded tile. 100x100 units. */
export function mark({ fg = C.lil, bg = '#FFFFFF', line = '#16161A' } = {}) {
  const eye = (x, y, r) => `<ellipse cx="${x}" cy="${y}" rx="${6.2 * r}" ry="${8 * r}" fill="${C.ink}"/><ellipse cx="${x}" cy="${y + 4.4 * r}" rx="${4 * r}" ry="${3 * r}" fill="${C.lilA}"/><circle cx="${x - 1.8 * r}" cy="${y - 2.8 * r}" r="${2 * r}" fill="#fff"/>`;
  return `<clipPath id="mk"><rect width="100" height="100" rx="26"/></clipPath><g clip-path="url(#mk)"><rect width="100" height="100" fill="${bg}"/>`
    + `<ellipse cx="36" cy="42" rx="6" ry="9.5" transform="rotate(-24 36 42)" fill="${fg}"/><ellipse cx="64" cy="42" rx="6" ry="9.5" transform="rotate(24 64 42)" fill="${fg}"/>`
    + `<path d="M23 65.5V61a27 27 0 0 1 54 0v4.5a4.5 4.5 0 0 1-4.5 4.5h-45A4.5 4.5 0 0 1 23 65.5z" fill="${fg}"/>${eye(41.5, 60, 1.05)}${eye(58.5, 60, 1.05)}`
    + `<rect x="13" y="70.6" width="74" height="3.4" rx="1.7" fill="${line}"/></g>`;
}
