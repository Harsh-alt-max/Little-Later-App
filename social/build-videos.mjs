// Renders the social videos with sound.
//   node build-videos.mjs meet|story|loops|all
// Output: videos/<name>/<name>.mp4 (with sound), <name>_silent.mp4, stems/{music,sfx,mix}.wav, cues.json
import fs from 'node:fs';
import path from 'node:path';
import { execFileSync, spawnSync } from 'node:child_process';
import { renderScene } from './render.mjs';
import { enc, ff } from './encode.mjs';
import meet from './scenes/meet.js';
import story from './scenes/story.js';
import loop, { LOOPS } from './scenes/loop.js';
const ROOT = path.dirname(new URL(import.meta.url).pathname);
const which = process.argv[2] || 'all';

// sound-effects-only clips: bring peaks to -3 dBFS, but never boost more than +10 dB
function peakGain(wav) {
  const r = spawnSync('ffmpeg', ['-hide_banner', '-i', wav, '-af', 'volumedetect', '-f', 'null', '-']);
  const m = /max_volume: (-?[\d.]+) dB/.exec(r.stderr.toString());
  return Math.min(10, -3 - (m ? +m[1] : -3)).toFixed(1);
}
async function build(sc, { music = true, group = '' } = {}) {
  const od = path.join(ROOT, 'videos', group, sc.name);
  fs.mkdirSync(path.join(od, 'stems'), { recursive: true });
  const dir = await renderScene(sc);
  const cues = [...sc.cues].sort((a, b) => a.t - b.t);
  fs.writeFileSync(path.join(od, 'cues.json'), JSON.stringify(cues, null, 1));
  execFileSync('python3', [path.join(ROOT, 'audio/synth.py'), 'mix', path.join(od, 'cues.json'), String(sc.dur), path.join(od, 'stems'), ...(music ? [] : ['--nomusic'])], { stdio: 'inherit' });
  // loudness for social: -14 LUFS, true peak under -1.5 dB
  const norm = path.join(od, 'stems', '_mix_norm.wav');
  if (music) ff(['-i', path.join(od, 'stems/mix.wav'), '-af', 'loudnorm=I=-14:TP=-1.5:LRA=11', '-ar', '48000', norm]);
  else ff(['-i', path.join(od, 'stems/mix.wav'), '-af', `volume=${peakGain(path.join(od, 'stems/mix.wav'))}dB`, '-ar', '48000', norm]);
  enc.mp4(dir, sc.fps, path.join(od, `${sc.name}.mp4`), norm);
  enc.mp4(dir, sc.fps, path.join(od, `${sc.name}_silent.mp4`));
  fs.rmSync(path.join(od, 'stems', 'mix.wav'));
  fs.renameSync(norm, path.join(od, 'stems', music ? 'mix_-14LUFS.wav' : 'mix.wav'));
  // a poster frame for thumbnails
  ff(['-i', path.join(od, `${sc.name}_silent.mp4`), '-vf', `select=eq(n\\,${Math.round(sc.dur * sc.fps * .3)})`, '-frames:v', '1', path.join(od, `${sc.name}_poster.png`)]);
  fs.rmSync(dir, { recursive: true, force: true });
}
if (which === 'meet' || which === 'all') await build(meet());
if (which === 'story' || which === 'all') await build(story());
if (which === 'loops' || which === 'all') for (const k of Object.keys(LOOPS)) { await build(loop({ loop: k }), { music: false, group: 'loops' }); await build(loop({ loop: k, dark: '1' }), { music: false, group: 'loops' }); }
