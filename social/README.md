# Lil motion kit

Social videos for Little Later, made from code. Lil is drawn from the exact shapes in
`app/lib/mascot/mascot_svg.dart` (nothing redrawn) and moves on rules from DESIGN.md:
soft and physical, flat, always sitting on his line.

Everything is a pure function of time, so any clip or video re-renders the same way,
at any size or frame rate. All sounds and music are synthesized in `audio/synth.py`,
so you own them and can use them anywhere.

Rendered files (`library/`, `videos/`) are not committed: run the build commands below to make them.

## What's here

| Folder | What it is | Use it for |
|---|---|---|
| `library/<move>/` | Every move on its own, 1080x1080, 60 fps | Dropping Lil into any edit |
| `videos/meet_lil/` | Video 1: Meet Lil, 21.5 s, 9:16 | Intro post |
| `videos/app_story/` | Video 2: what the app does, 25.6 s, 9:16 | Explainer post or ad |
| `videos/loops/` | Seamless 9:16 loops, light and dark | Stories, filler posts, backgrounds |
| `audio/sfx/` | 21 sound effects (WAV) | Any edit |

### Clip library formats (per move)

- `<move>_alpha.mov`: ProRes 4444 with transparency. After Effects, Premiere, Final Cut, DaVinci, CapCut desktop.
- `<move>_alpha.webm`: VP9 with transparency. Web pages, Canva, browsers.
- `<move>_greenscreen.mp4`: on pure green (#00FF00). For phone editors (CapCut, InShot): use Chroma key.
- `<move>_preview.mp4`: on the app's sky background, ready to post.
- `<move>_sticker.gif`: transparent GIF, 480 px.
- `library/cues.json`: when each move's sound effects hit, so you can sync your own sounds.

### Video files (per video)

- `<name>.mp4`: with music and sound effects, mixed to -14 LUFS (Instagram, TikTok, YouTube Shorts).
- `<name>_silent.mp4`: no audio, for adding trending sounds in the app you post from.
- `stems/music.wav`, `stems/sfx.wav`, `stems/mix_-14LUFS.wav`: remix or replace any layer.
- `<name>_poster.png`: a thumbnail.
- `cues.json`: the sound timeline.

## Lil's moves

| Move | Length | What happens |
|---|---|---|
| `idle_loop` | 4 s, loops | Breathes, blinks, an ear twitches |
| `glance` | 3.2 s | Looks left, then right (eyes first, body follows, blinks on the turn) |
| `ear_twitch` | 1.6 s | Left ear, right ear, both |
| `sleep_loop` | 4 s, loops | Slow breathing, z's drifting up, soft snore |
| `wake_up` | 2.8 s | Ear twitch, startled stretch, double blink |
| `happy_squash` | 2 s | Squash into a smile and back |
| `wave` | 2.2 s | Rocks and waves an ear |
| `nod` | 1.3 s | Two nods ("got it") |
| `catch_star` | 2.9 s | Eyes track a star, he jumps, catches it, sparkles |
| `typing_lean` | 3 s | Leans in and reads along while you type |
| `celebrate` | 2.7 s | Big jump and a small one, sparkles |
| `dizzy` | 3.5 s | Poked 3 times, spiral eyes, stars circle, shakes it off |
| `level_up` | 3.3 s | Grows one stage with a pop, rings and sparkles |
| `listen_loop` | 2 s, loops | The mic pose: ears up, sound waves pulse |
| `wow` | 1.7 s | Surprised face |
| `hop` | 1.1 s | Small happy hop |
| `squish` | 0.7 s | Poked once |

Every move starts and ends in the idle pose, so any two can be chained.

## Make something new

Needs Node 18+, Playwright with Chromium, ffmpeg, Python 3 with numpy and scipy.

```sh
node build-library.mjs                 # all clips (or: node build-library.mjs wave,nod)
node build-videos.mjs meet             # or: story, loops, all
node peek.mjs scenes/meet.js 1,5,9     # contact sheet of chosen moments, to check a layout fast
python3 audio/synth.py kit             # rebuild the sound effects
```

A new video is a file in `scenes/`: a timeline of moves plus captions. Copy `scenes/meet.js`:

```js
const segs = [
  { at: 0,   move: 'sleep_loop' },
  { at: 2.6, move: 'wake_up' },
  { at: 5.5, move: 'wave' },
];
// frame(t): bg() + lilOn(track(segs, t), x, lineY, size) + caption([...], t, start, end, y)
// cues: trackCues(segs, end) gives the sound effects for free
```

Options on any state: `outfit` (0 Everyday, 1 Cozy scarf, 2 Headphones, 3 Star crown),
`stage` (1 Tiny to 5 Mega), `lookX/lookY`, `mood`. Add new moves in `rig/moves.js`.

## Rules kept (from DESIGN.md)

- Lil is copied from the app's shapes, flat, with only his own gradient. Orange is his alone.
- He always sits on the line, and the line never cuts through him.
- Geist type, sentence case, short words. Exclamation marks only in Lil's speech.
- Light (Sky) and dark (soft black #0E0E10) themes use the app's colours.
