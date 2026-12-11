// Video 1: Meet Lil (9:16, ~21 s). Lil naps, wakes, says hi, shows what he does, grows.
import { W, H, C, THEME, bg, caption, bubble, lilOn, endCard, dip, vis, E, kf, toMark } from './common.js';
import { track, trackCues } from '../rig/moves.js';

const T = THEME.light;
const END = 17.4, DUR = 21.5;
const S3 = { stage: 3 }, S4 = { stage: 4 };
const segs = [
  { at: 0, move: 'sleep_loop', over: S3 },
  { at: 2.6, move: 'wake_up', over: S3 },
  { at: 5.5, move: 'wave', over: S3 },
  { at: 7.9, move: 'glance', over: S3 },
  { at: 11.1, move: 'catch_star', over: S3 },
  { at: 14.0, move: 'level_up', opts: { from: 3, to: 4 } , over: {}, hold: 'idle_loop' },
];

export default (o = {}) => ({
  name: o.name || 'meet_lil', w: W, h: H, fps: +(o.fps || 30), dur: DUR,
  cues: [...trackCues(segs, END), { t: END - .15, sfx: 'swoosh', gain: .6 }, { t: END + .1, sfx: 'chime', gain: .7 }],
  frame: (t) => {
    let s = bg();
    if (t < END + .4) {
      const st = track(segs, Math.min(t, END));
      // after the level-up he stays at stage 4
      if (t >= 14.0 + 3.3) st.stage = 4;
      const lineY = 1500, k = 4.2;
      const out = vis(t, 0, END - .35, .01, .4), mc = toMark(t, END, lineY, k);
      s += mc.open + lilOn({ ...st }, W / 2, lineY, k, { uid: 'm', lineOp: mc.lineOp }) + '</g>';
      s += `<g opacity="${out.op}" transform="translate(0 ${out.out * 30})">`;
      s += caption([[['Shh. ', 0], ['Lil is napping.', 3]]], t, .5, 2.7, 300);
      s += bubble('Oh!', W / 2 + 170, lineY - 800, t, 3.55, 4.9);
      s += bubble("Hi, I'm Lil!", W / 2 + 40, lineY - 820, t, 5.65, 7.6);
      s += caption(['Save a link,', [['a reminder or a to-do.', 3]]], t, 8.0, 10.9, 280);
      s += caption(['He brings it back', [['at the right time.', 3]]], t, 11.2, 13.8, 280);
      s += caption(['Finish things', [['and he grows.', 3]]], t, 14.1, END - .4, 280);
      s += '</g>';
    }
    s += endCard(t, END + .05);
    return s;
  },
});
