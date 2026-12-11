// Shared pieces for the social videos, built from DESIGN.md (v3.0 "Sky").
import { lil, mark, C } from '../rig/lil.js';
import { E, kf, clamp, spring } from '../rig/moves.js';
export { lil, mark, C, E, kf, clamp, spring };

export const W = 1080, H = 1920;
const esc = (s) => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
const f = (n) => +(+n).toFixed(2);

// App icons (app/lib/widgets/icons.dart), 24-unit stroke icons.
export const ICONS = {
  flame: '<path d="M12 3c1 3.5 5 5.5 5 10a5 5 0 0 1-10 0c0-2.5 1.5-4 2.5-5 .3 1.6 1.2 2.6 2.5 3-.6-3 0-5.5 0-8z"/>',
  bell: '<path d="M6.5 16.5V11a5.5 5.5 0 0 1 11 0v5.5l1.5 1.5H5z"/><path d="M10 20.5a2.2 2.2 0 0 0 4 0"/>',
  link: '<path d="M10 14a4 4 0 0 0 5.7 0l3-3a4 4 0 0 0-5.7-5.7l-1 1M14 10a4 4 0 0 0-5.7 0l-3 3A4 4 0 0 0 11 18.7l1-1"/>',
  check: '<path d="m5.5 12.5 4 4 9-9"/>',
  clock: '<circle cx="12" cy="12" r="8.5"/><path d="M12 7.5V12l3 2"/>',
  mic: '<rect x="9" y="3.5" width="6" height="11" rx="3"/><path d="M5.5 11a6.5 6.5 0 0 0 13 0M12 17.5V21"/>',
};
export const icon = (n, x, y, size, color, sw = 2, fill = 'none') =>
  `<g transform="translate(${f(x)} ${f(y)}) scale(${f(size / 24)})" fill="${fill}" stroke="${color}" stroke-width="${sw}" stroke-linecap="round" stroke-linejoin="round">${ICONS[n]}</g>`;

export const THEME = {
  light: { bg: C.bg, surface: '#FFFFFF', ink: C.navy, ink2: 'rgba(20,32,58,.66)', ink3: 'rgba(20,32,58,.46)', chip: 'rgba(20,32,58,.05)', line: 'rgba(20,32,58,.08)', accent: C.accent, solid: C.navy, onSolid: '#FFFFFF', glow: C.glow },
  dark: { bg: C.darkBg, surface: '#1A1A1D', ink: C.darkInk, ink2: 'rgba(242,242,243,.66)', ink3: 'rgba(242,242,243,.46)', chip: 'rgba(255,255,255,.065)', line: 'rgba(255,255,255,.07)', accent: C.darkAccent, solid: C.darkInk, onSolid: C.darkBg, glow: null },
};

/** background; dark = 0..1 crossfade to the dark theme */
export function bg(dark = 0) {
  const L = THEME.light, D = THEME.dark;
  return `<defs><radialGradient id="glow" cx="0" cy="0" r="1"><stop offset="0" stop-color="${L.glow}"/><stop offset="1" stop-color="${L.glow}" stop-opacity="0"/></radialGradient></defs>
<rect width="${W}" height="${H}" fill="${L.bg}"/><circle cx="0" cy="0" r="1100" fill="url(#glow)"/>
${dark > 0 ? `<rect width="${W}" height="${H}" fill="${D.bg}" opacity="${f(dark)}"/>` : ''}`;
}

export function text(s, x, y, { size = 64, weight = 600, fill = C.navy, anchor = 'middle', op = 1, ls = -0.03, family = 'Geist' } = {}) {
  return `<text x="${f(x)}" y="${f(y)}" font-family="${family}" font-size="${size}" font-weight="${weight}" fill="${fill}" text-anchor="${anchor}" letter-spacing="${f(ls * size)}" opacity="${f(op)}">${esc(s)}</text>`;
}
/** rich line: [[text, fill], ...] using tspans */
export function rich(parts, x, y, { size = 64, weight = 600, anchor = 'middle', op = 1, ls = -0.035 } = {}) {
  return `<text x="${f(x)}" y="${f(y)}" font-size="${size}" font-weight="${weight}" text-anchor="${anchor}" letter-spacing="${f(ls * size)}" opacity="${f(op)}">${parts.map(([s, c]) => `<tspan fill="${c}">${esc(s)}</tspan>`).join('')}</text>`;
}
export const textW = (s, size, weight = 600) => s.length * size * (weight >= 600 ? .54 : .52);

/** in/out envelope for anything that appears at t0 and leaves at t1 */
export function vis(t, t0, t1 = 1e9, fin = .45, fout = .3) {
  if (t < t0 || t > t1 + fout) return { op: 0, k: 0, out: 1 };
  const k = clamp((t - t0) / fin), o = clamp((t - t1) / fout);
  return { op: E.out(k) * (1 - E.in(o)), k: E.out(k), out: o };
}

/** caption lines (each line = string or rich parts), rising in line by line */
export function caption(lines, t, t0, t1, y, { size = 92, gap = 1.12, theme = THEME.light, stagger = .12 } = {}) {
  let s = '';
  lines.forEach((ln, i) => {
    const v = vis(t, t0 + i * stagger, t1);
    if (v.op <= 0) return;
    const dy = (1 - v.k) * 34 - v.out * 14;
    const yy = y + i * size * gap + dy;
    s += `<g style="filter:blur(${f((1 - v.k) * 8)}px)">` + (typeof ln === 'string' ? text(ln, W / 2, yy, { size, fill: theme.ink, op: v.op }) : rich(ln.map(([a, c]) => [a, c === 3 ? theme.ink3 : c === 2 ? theme.ink2 : c || theme.ink]), W / 2, yy, { size, op: v.op })) + '</g>';
  });
  return s;
}

/** Lil's speech bubble; tail points at (ax, ay) */
export function bubble(str, x, y, t, t0, t1, { size = 60, theme = THEME.light, side = 'left' } = {}) {
  if (t < t0 || t > t1 + .3) return '';
  const sp = spring(t - t0, 16, .42), o = clamp((t - t1) / .25);
  const sc = sp * (1 - .2 * o), op = clamp((t - t0) / .08) * (1 - o);
  const w = textW(str, size) + size * 1.1, h = size * 1.9, r = h / 2;
  const tx = side === 'left' ? x + r * .9 : x + w - r * .9;
  return `<g transform="translate(${f(tx)} ${f(y + h)}) scale(${f(sc)}) translate(${f(-tx)} ${f(-(y + h))})" opacity="${f(op)}">
<rect x="${f(x)}" y="${f(y)}" width="${f(w)}" height="${f(h)}" rx="${f(r)}" fill="${theme.surface}"/>
<path d="M${f(tx - 18)} ${f(y + h - 2)} L${f(tx)} ${f(y + h + 26)} L${f(tx + 22)} ${f(y + h - 2)}Z" fill="${theme.surface}"/>
${text(str, x + w / 2, y + h / 2 + size * .36, { size, fill: theme.ink })}</g>`;
}

/** Lil standing on his line. k = pixels per Lil unit, feet at (x, lineY). */
export function lilOn(state, x, lineY, k, { uid = 'L', line = true, lineColor = C.navy, x1 = 90, x2 = W - 90, lineOp = 1 } = {}) {
  return (line ? `<line x1="${x1}" x2="${x2}" y1="${f(lineY)}" y2="${f(lineY)}" stroke="${lineColor}" stroke-width="${f(5 * k)}" stroke-linecap="round" opacity="${f(lineOp)}"/>` : '')
    + `<g transform="translate(${f(x - 100 * k)} ${f(lineY - 186 * k)}) scale(${f(k)})">${lil({ zzColor: '#8A90A8', ...state, uid })}</g>`;
}

/** end card: the app mark springs in, then the name and the line */
export function endCard(t, t0, { theme = THEME.light, tagline = ['For the things you', 'mean to come back to'], cta = 'Link in bio' } = {}) {
  if (t < t0) return '';
  const u = t - t0, sp = spring(u, 12, .4), size = 300;
  const cy = 760;
  let s = `<g transform="translate(${W / 2} ${cy}) scale(${f(sp)}) translate(${-size / 2} ${-size / 2}) scale(${size / 100})">${mark({ bg: theme.surface, line: theme.ink })}</g>`;
  s += caption(['Little Later'], t, t0 + .25, 1e9, cy + 280, { size: 116, theme });
  s += caption([[[tagline[0], 2]], [[tagline[1], 2]]], t, t0 + .45, 1e9, cy + 410, { size: 62, theme, stagger: .08 });
  if (cta) { const v = vis(t, t0 + .9); s += `<g opacity="${f(v.op)}"><rect x="${W / 2 - 200}" y="${cy + 580 + (1 - v.k) * 20}" width="400" height="112" rx="56" fill="${theme.solid}"/>${text(cta, W / 2, cy + 652 + (1 - v.k) * 20, { size: 46, fill: theme.onSolid })}</g>`; }
  return s;
}

/** short fade through the background colour at a cut */
export const dip = (t, at, d = .35, color = C.bg) => { const k = 1 - Math.abs(t - at) / d; return k > 0 ? `<rect width="${W}" height="${H}" fill="${color}" opacity="${f(E.inOut(k))}"/>` : ''; };

/** match cut into the end card: Lil shrinks and rises to where the logo appears */
export function toMark(t, end, feetY, k) {
  const u = clamp((t - (end - .4)) / .5), e = E.inOut(u);
  const cy = feetY - 113 * k, dy = (760 - cy) * e, sc = 1 - .72 * e;
  return { u, open: `<g opacity="${f(1 - clamp((u - .55) / .45))}" transform="translate(0 ${f(dy)}) translate(${W / 2} ${f(cy)}) scale(${f(sc)}) translate(${-W / 2} ${f(-cy)})">`, lineOp: 1 - clamp(u / .4) };
}
