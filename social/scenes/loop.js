// Video 3: seamless 9:16 loops of Lil, no text, for Stories and filler posts.
//   --loop=sleep|hello|dizzy|star|celebrate|listen|glance|levelup|wakeup  --dark=1
import { W, H, C, bg, lilOn } from './common.js';
import { track, trackCues } from '../rig/moves.js';
// durations are multiples of 2 s so the breathing lines up at the loop point
export const LOOPS = {
  sleep: { dur: 8, segs: [{ at: 0, move: 'sleep_loop' }] },
  hello: { dur: 4, segs: [{ at: 0, move: 'idle_loop' }, { at: .9, move: 'wave' }] },
  dizzy: { dur: 4, segs: [{ at: 0, move: 'dizzy' }] },
  star: { dur: 4, segs: [{ at: 0, move: 'idle_loop' }, { at: .5, move: 'catch_star' }] },
  celebrate: { dur: 4, segs: [{ at: 0, move: 'idle_loop' }, { at: .6, move: 'celebrate' }] },
  listen: { dur: 6, segs: [{ at: 0, move: 'listen_loop' }] },
  glance: { dur: 4, segs: [{ at: 0, move: 'idle_loop' }, { at: .4, move: 'glance' }] },
  wow: { dur: 2, segs: [{ at: 0, move: 'idle_loop' }, { at: .15, move: 'wow' }] },
  levelup: { dur: 4, segs: [{ at: 0, move: 'idle_loop', over: { stage: 3 } }, { at: .4, move: 'level_up', opts: { from: 3, to: 4 } }] },
  wakeup: { dur: 4, segs: [{ at: 0, move: 'sleep_loop' }, { at: .9, move: 'wake_up' }] },
};
export default (o = {}) => {
  const L = LOOPS[o.loop];
  if (!L) throw new Error('unknown loop ' + o.loop);
  const dark = o.dark === '1';
  return {
    name: o.name || `loop_${o.loop}${dark ? '_dark' : ''}`, w: W, h: H, fps: +(o.fps || 30), dur: L.dur,
    cues: trackCues(L.segs, L.dur),
    frame: (t) => {
      const st = track(L.segs, t);
      if (o.loop === 'levelup' && t >= 3.7) st.stage = 4;
      return bg(dark ? 1 : 0) + lilOn({ ...st, zzColor: dark ? '#6E7385' : '#8A90A8' }, W / 2, 1300, 4.8, { uid: 'p', lineColor: dark ? 'rgba(242,242,243,.85)' : C.navy, x1: 80, x2: W - 80 });
    },
  };
};
