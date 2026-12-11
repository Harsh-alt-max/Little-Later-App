"""Little Later sound kit: every sound is synthesized here, so it is yours to reuse.

  python3 audio/synth.py kit                      -> audio/sfx/*.wav (one file per sound)
  python3 audio/synth.py music <seconds> <out.wav> [--end]   -> soft music bed
  python3 audio/synth.py mix <cues.json> <seconds> <outdir> [--music] [--nomusic]
        -> outdir/{sfx.wav, music.wav, mix.wav}  (stems + mix)
cues.json = [{"t": 1.2, "sfx": "pop", "gain": 0.8}, ...]
"""
import json, os, sys, wave
import numpy as np
from scipy.signal import butter, sosfilt

SR = 48000
HERE = os.path.dirname(os.path.abspath(__file__))
rng = np.random.default_rng(7)


def t_(d): return np.arange(int(d * SR)) / SR
def env(d, a=.005, r=None, curve=6.0):
    t = t_(d); e = np.minimum(1, t / max(a, 1e-4))
    return e * np.exp(-curve * t / d) if r is None else e * np.clip(1 - (t - (d - r)) / r, 0, 1)
def sweep(f0, f1, d, kind='exp'):
    t = t_(d)
    f = f0 * (f1 / f0) ** (t / d) if kind == 'exp' else f0 + (f1 - f0) * t / d
    return np.sin(2 * np.pi * np.cumsum(f) / SR)
def filt(x, lo=None, hi=None, order=2):
    if lo and hi: sos = butter(order, [lo, hi], 'bandpass', fs=SR, output='sos')
    elif lo: sos = butter(order, lo, 'highpass', fs=SR, output='sos')
    else: sos = butter(order, hi, 'lowpass', fs=SR, output='sos')
    return sosfilt(sos, x)
def noise(d): return rng.standard_normal(int(d * SR))
def bell(f, d, partials=((1, 1), (2.76, .4), (5.4, .2), (8.9, .08)), curve=5):
    t = t_(d); return sum(a * np.sin(2 * np.pi * f * m * t) * np.exp(-curve * m ** .5 * t / d) for m, a in partials) * np.minimum(1, t / .002)
def norm(x, peak=.9): m = np.max(np.abs(x)) or 1; return x / m * peak
def cat(*xs): return np.concatenate(xs)
def add(*xs):
    o = np.zeros(max(len(x) for x in xs))
    for x in xs: o[:len(x)] += x
    return o
def place(dst, x, at):
    i = int(at * SR)
    if i >= len(dst): return
    n = min(len(x), len(dst) - i); dst[i:i + n] += x[:n]


def kit():
    S = {}
    S['pop'] = norm(add(sweep(900, 260, .11) * env(.11, .001, curve=5), .3 * filt(noise(.02), 2000) * env(.02, .0005)))
    S['popbig'] = norm(add(sweep(520, 110, .28) * env(.28, .002, curve=4), .5 * filt(noise(.12), 300, 4000) * env(.12, .001, curve=8)))
    t = t_(.42); f = 210 + 340 * (1 - np.exp(-t * 9)); f = f * (1 + .09 * np.sin(2 * np.pi * 17 * t) * np.exp(-t * 6))
    S['boing'] = norm(np.sin(2 * np.pi * np.cumsum(f) / SR) * env(.42, .003, curve=4.5))
    S['thud'] = norm(add(sweep(150, 55, .16) * env(.16, .002, curve=5), .25 * filt(noise(.05), None, 900) * env(.05, .001))) * .8
    S['tick'] = norm(np.sin(2 * np.pi * 2300 * t_(.03)) * env(.03, .0005, curve=7)) * .6
    S['flick'] = norm(filt(noise(.06), 1500, 7000) * env(.06, .001, curve=9)) * .6
    w = filt(noise(.6), 400, 3000) * np.sin(np.pi * t_(.6) / .6) ** 2
    S['whoosh'] = norm(w) * .8
    S['chime'] = norm(add(bell(1046.5, 1.6), .6 * cat(np.zeros(int(.07 * SR)), bell(1568, 1.4))))
    sp = np.zeros(int(1.0 * SR))
    for i, fq in enumerate([2093, 2637, 3136, 4186, 3136, 4186]): place(sp, bell(fq, .5, curve=7) * (.9 - i * .08), i * .045)
    S['sparkle'] = norm(sp) * .7
    yy = np.zeros(int(1.0 * SR))
    for i, fq in enumerate([784, 1046.5, 1318.5]): place(yy, bell(fq, .7, ((1, 1), (4, .25), (10, .05)), curve=6), i * .09)
    S['yay'] = norm(yy)
    t = t_(1.6); sn = filt(noise(1.6), 120, 900) * (np.sin(np.pi * t / 1.6) ** 2) * (.6 + .4 * np.sin(2 * np.pi * 28 * t))
    S['snore'] = norm(sn + .5 * np.sin(2 * np.pi * 85 * t) * np.sin(np.pi * t / 1.6) ** 2) * .5
    for name, f0 in (('boop', 480), ('boop2', 580), ('boop3', 700)):
        S[name] = norm(sweep(f0, f0 * 1.5, .12) * env(.12, .002, curve=4))
    t = t_(1.3); f = 760 * np.exp(-t * .6) * (1 + .06 * np.sin(2 * np.pi * 6 * t))
    S['dizzy'] = norm(np.sin(2 * np.pi * np.cumsum(f) / SR) * env(1.3, .02, curve=2.2)) * .55
    sh = np.zeros(int(.5 * SR))
    for i in range(9): place(sh, filt(noise(.03), 800, 5000) * env(.03, .001, curve=6) * (1 - i / 10), i * .048)
    S['shake'] = norm(sh) * .7
    S['rise'] = norm(sweep(260, 1040, .6) * env(.6, .25, curve=1.5) * .7 + .3 * filt(noise(.6), 3000) * np.linspace(0, 1, int(.6 * SR)))
    S['type'] = norm(filt(noise(.018), 2500) * env(.018, .0005, curve=6)) * .45
    dg = np.zeros(int(1.2 * SR)); place(dg, bell(1318.5, 1.0), 0); place(dg, bell(1760, 1.0), .11)
    S['ding'] = norm(dg) * .85
    S['swoosh'] = norm(filt(noise(.35), 1200, 6000) * np.sin(np.pi * t_(.35) / .35) ** 3) * .7
    S['tap'] = norm(sweep(1200, 700, .04) * env(.04, .0005, curve=6)) * .6
    os.makedirs(f'{HERE}/sfx', exist_ok=True)
    for k, v in S.items(): write(f'{HERE}/sfx/{k}.wav', v)
    return S


# --- music: soft lo-fi bed, 92 BPM, Fmaj7 - Em7 - Dm7 - Cmaj7 -------------------
BPM = 92
def midi(n): return 440 * 2 ** ((n - 69) / 12)
CHORDS = [[53, 57, 60, 64], [52, 55, 59, 62], [50, 53, 57, 60], [48, 52, 55, 59]]
def epiano(f, d, v=1.0):
    t = t_(d)
    x = np.sin(2 * np.pi * f * t) + .25 * np.sin(2 * np.pi * 2 * f * t) * np.exp(-3 * t) + .08 * np.sin(2 * np.pi * 3 * f * t) * np.exp(-6 * t)
    return x * np.exp(-1.3 * t) * np.minimum(1, t / .01) * (1 + .1 * np.sin(2 * np.pi * 4.5 * t)) * v
def kalimba(f, d=.9, v=1.0):
    return bell(f, d, ((1, 1), (5.9, .18), (11.3, .05)), curve=6) * v
def music(seconds, end=True):
    beat = 60 / BPM; bar = 4 * beat
    out = np.zeros(int((seconds + 3) * SR)); drums = np.zeros_like(out)
    nb = int(np.ceil(seconds / bar)) + 1
    mel = [[72, 76, 79, 76, 74, 72, 76, 79], [71, 74, 76, 79, 76, 74, 71, 74], [69, 72, 77, 76, 74, 72, 69, 72], [67, 71, 74, 76, 79, 76, 74, 71]]
    for b in range(nb):
        t0 = b * bar
        if t0 > seconds: break
        ch = CHORDS[b % 4]
        for i, n in enumerate(ch): place(out, epiano(midi(n), bar * 1.1, .22), t0 + i * .012)
        place(out, epiano(midi(ch[0] - 12), bar, .3), t0)
        for k, n in enumerate(mel[b % 4]):
            if (b + k) % 3 == 2 and k % 2: continue
            place(out, kalimba(midi(n), .9, .16 if k % 2 else .22), t0 + k * beat / 2 + (.012 if k % 2 else 0))
        for q in range(4):
            tb = t0 + q * beat
            if q in (0, 2): place(drums, sweep(110, 45, .25) * env(.25, .002, curve=6) * .55, tb)
            if q in (1, 3): place(drums, filt(noise(.12), 1500, 6000) * env(.12, .001, curve=10) * .12, tb)
            for e in (0, .5): place(drums, filt(noise(.03), 6000) * env(.03, .0005, curve=8) * (.05 if e else .035), tb + e * beat)
    x = out + drums
    x = filt(x, None, 7000)
    n = int(seconds * SR)
    if end:  # gentle button: the groove fades and a final Cmaj9 rings out
        x = x[:n].copy()
        ring_at = max(0.0, seconds - 2.2)
        f = np.ones(n); i = int(ring_at * SR); f[i:] = np.linspace(1, 0, n - i) ** 2; x *= f
        tail = np.zeros(n)
        for k, n_ in enumerate(CHORDS[3] + [74, 79]): place(tail, add(epiano(midi(n_), 2.4, .28), kalimba(midi(n_ + 12), 1.2, .05)), ring_at + k * .03)
        x += tail * np.linspace(1, .0, n) ** .2
    else:
        x = x[:n]; f = np.linspace(1, 0, int(1.0 * SR)); x[-len(f):] *= f
    return norm(x, .6)


def write(path, x):
    x = np.clip(x, -1, 1); y = (x * 32767).astype('<i2')
    st = np.stack([y, y], 1) if y.ndim == 1 else y
    with wave.open(path, 'wb') as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes(st.tobytes())
def read(path):
    with wave.open(path) as w:
        a = np.frombuffer(w.readframes(w.getnframes()), '<i2').reshape(-1, w.getnchannels())[:, 0] / 32767
    return a


def mix(cues, seconds, outdir, with_music=True):
    S = {os.path.splitext(f)[0]: read(f'{HERE}/sfx/{f}') for f in os.listdir(f'{HERE}/sfx')} if os.path.isdir(f'{HERE}/sfx') else kit()
    sfx = np.zeros(int(seconds * SR))
    for c in cues:
        if c['sfx'] not in S: print('missing sfx', c['sfx']); continue
        place(sfx, S[c['sfx']] * c.get('gain', 1) * .5, c['t'])
    os.makedirs(outdir, exist_ok=True)
    write(f'{outdir}/sfx.wav', sfx)
    m = music(seconds) * .55 if with_music else np.zeros_like(sfx)
    if with_music: write(f'{outdir}/music.wav', m)
    write(f'{outdir}/mix.wav', np.tanh((m + sfx) * 1.1) * .9)


if __name__ == '__main__':
    cmd = sys.argv[1]
    if cmd == 'kit': kit(); print('kit ok')
    elif cmd == 'music': write(sys.argv[3], music(float(sys.argv[2]), '--loop' not in sys.argv))
    elif cmd == 'mix':
        mix(json.load(open(sys.argv[2])), float(sys.argv[3]), sys.argv[4], '--nomusic' not in sys.argv)
