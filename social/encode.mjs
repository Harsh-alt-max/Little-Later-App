// ffmpeg wrappers.
import { execFileSync } from 'node:child_process';
const ff = (args) => execFileSync('ffmpeg', ['-hide_banner', '-loglevel', 'error', '-y', ...args], { stdio: 'inherit' });
const seq = (dir, fps) => ['-framerate', String(fps), '-i', `${dir}/f%05d.png`];
export const enc = {
  // transparent: ProRes 4444 (After Effects, Premiere, Final Cut, DaVinci, CapCut desktop)
  prores: (dir, fps, out) => ff([...seq(dir, fps), '-c:v', 'prores_ks', '-profile:v', '4444', '-pix_fmt', 'yuva444p10le', '-alpha_bits', '16', '-vendor', 'apl0', out]),
  // transparent: WebM VP9 (web pages, Canva, browsers)
  webm: (dir, fps, out) => ff([...seq(dir, fps), '-c:v', 'libvpx-vp9', '-pix_fmt', 'yuva420p', '-b:v', '0', '-crf', '24', '-row-mt', '1', '-auto-alt-ref', '0', out]),
  // flat on a colour: green screen for phone editors, or the app's sky
  flat: (dir, fps, out, color, size) => ff(['-f', 'lavfi', '-i', `color=c=${color}:s=${size}:r=${fps}`, ...seq(dir, fps), '-filter_complex', '[0][1]overlay=shortest=1,format=yuv420p', '-c:v', 'libx264', '-crf', '16', '-preset', 'medium', '-movflags', '+faststart', out]),
  // opaque frames to H.264
  mp4: (dir, fps, out, audio) => ff([...seq(dir, fps), ...(audio ? ['-i', audio] : []), '-c:v', 'libx264', '-crf', '17', '-preset', 'medium', '-pix_fmt', 'yuv420p', ...(audio ? ['-c:a', 'aac', '-b:a', '192k', '-shortest'] : []), '-movflags', '+faststart', out]),
  gif: (dir, fps, out, w = 480) => ff([...seq(dir, fps), '-vf', `fps=24,scale=${w}:-1:flags=lanczos,split[a][b];[a]palettegen=reserve_transparent=1[p];[b][p]paletteuse=alpha_threshold=128`, out]),
};
export { ff };
