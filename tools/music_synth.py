"""Synthesises the story's mood loops (no samples, no downloads):
  mystery.wav  - the cabin and the walk to the square: D minor, slow pad, music box, wind
  battle.wav   - the snow battle: driving string ostinato, timpani, sleigh bells, brass
  boss.wav     - the Mouse King: darker and heavier, choir pad, low brass melody
Run with Blender's python (it has numpy):  <blender>/python/bin/python3.13 tools/music_synth.py <out_dir>
Each file loops seamlessly (the reverb tail is wrapped round to the start)."""
import sys, os, wave
import numpy as np

SR = 32000
rng = np.random.default_rng(7)
NOTE = {"C": 0, "C#": 1, "Db": 1, "D": 2, "D#": 3, "Eb": 3, "E": 4, "F": 5, "F#": 6, "Gb": 6, "G": 7, "G#": 8, "Ab": 8, "A": 9, "A#": 10, "Bb": 10, "B": 11}


def hz(n):
    """'D3' -> frequency"""
    name, octv = n[:-1], int(n[-1])
    return 440.0 * 2 ** ((NOTE[name] + 12 * (octv + 1) - 69) / 12)


def env(n, a, d, s, r, dur):
    t = np.arange(n) / SR
    e = np.where(t < a, t / max(a, 1e-4), s + (1 - s) * np.exp(-(t - a) / max(d, 1e-4)))
    rel = np.clip((t - dur) / max(r, 1e-4), 0, 1)
    return e * (1 - rel)


def add(buf, start, sig):
    i = int(start * SR)
    n = len(buf)
    j = i % n
    m = min(len(sig), n - j)
    buf[j:j + m] += sig[:m]
    if m < len(sig):                       # wrap (seamless loop)
        buf[:len(sig) - m] += sig[m:]


def saw(f, n, harm=12, bright=1.0, detune=0.0):
    t = np.arange(n) / SR
    out = np.zeros(n)
    for h in range(1, harm + 1):
        if f * h > SR / 2.2: break
        out += np.sin(2 * np.pi * f * h * t * (1 + detune) + h) / h ** (1.0 + 0.6 / bright)
    return out


def pad(f, dur, vol=0.12, att=0.8, rel=1.2, bright=0.6):
    n = int((dur + rel) * SR)
    s = saw(f, n, 10, bright, 0.0) + saw(f, n, 10, bright, 0.004) + saw(f, n, 10, bright, -0.0035)
    t = np.arange(n) / SR
    s *= 1 + 0.15 * np.sin(2 * np.pi * 0.3 * t)
    return s * env(n, att, 1.0, 1.0, rel, dur) * vol / 3


def bell(f, dur=1.6, vol=0.12):
    n = int(dur * SR); t = np.arange(n) / SR
    s = np.sin(2 * np.pi * f * t) + 0.45 * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-t * 3) + 0.25 * np.sin(2 * np.pi * f * 5.4 * t) * np.exp(-t * 6)
    return s * np.exp(-t * 2.6) * np.minimum(1, t * 400) * vol


def pluck(f, dur=0.22, vol=0.12, bright=1.0):
    n = int((dur + 0.15) * SR); t = np.arange(n) / SR
    s = saw(f, n, 14, bright) + 0.6 * saw(f * 1.003, n, 14, bright)
    return s * np.exp(-t / dur * 2.2) * np.minimum(1, t * 300) * vol


def brass(f, dur=0.5, vol=0.12):
    n = int((dur + 0.3) * SR); t = np.arange(n) / SR
    b = np.clip(t / 0.06, 0, 1)
    s = saw(f, n, 16, 0.4 + 1.2 * b.mean()) + saw(f * 1.004, n, 16, 1.2)
    return s * env(n, 0.05, 0.4, 0.7, 0.25, dur) * vol / 2


def timp(f=hz("D2"), vol=0.5, dur=1.2):
    n = int(dur * SR); t = np.arange(n) / SR
    fr = f * (1 + 0.25 * np.exp(-t * 18))
    ph = 2 * np.pi * np.cumsum(fr) / SR
    s = np.sin(ph) + 0.3 * np.sin(ph * 1.5) * np.exp(-t * 5)
    nz = rng.standard_normal(n) * np.exp(-t * 40) * 0.4
    return (s * np.exp(-t * 3.2) + nz) * vol


def noise_hit(dur, vol, hp=0.0, decay=25.0):
    n = int(dur * SR); t = np.arange(n) / SR
    x = rng.standard_normal(n)
    if hp > 0:
        x = np.diff(np.concatenate([[0], x]))
        if hp > 1: x = np.diff(np.concatenate([[0], x]))
    return x * np.exp(-t * decay) * vol


def bells_jingle(vol=0.05):
    s = noise_hit(0.12, vol, hp=2, decay=30)
    n = len(s); t = np.arange(n) / SR
    for f in (5200, 6900, 8300):
        s += np.sin(2 * np.pi * f * t) * np.exp(-t * 35) * vol * 0.5
    return s


def wind(n, vol=0.04):
    x = rng.standard_normal(n)
    # crude lowpass: moving averages
    k = 64
    x = np.convolve(x, np.ones(k) / k, mode="same")
    t = np.arange(n) / SR
    return x * vol * 6 * (0.5 + 0.5 * np.sin(2 * np.pi * t / 9.0) ** 2)


def reverb(buf, secs=2.2, wet=0.28):
    n = int(secs * SR); t = np.arange(n) / SR
    ir = rng.standard_normal(n) * np.exp(-t * 3.0 / secs * 2.3)
    ir = np.convolve(ir, np.ones(8) / 8, mode="same")
    ir /= np.sqrt((ir ** 2).sum())
    L = len(buf)
    F = np.fft.rfft(buf, L + n); G = np.fft.rfft(ir, L + n)
    y = np.fft.irfft(F * G, L + n)
    out = y[:L].copy(); out[:n] += y[L:L + n]       # wrap the tail for a seamless loop
    return buf * (1 - wet * 0.5) + out * wet


def stereo_write(path, mono, width=0.012):
    d = int(width * SR)
    l = mono; r = np.roll(mono, d) * 0.92 + mono * 0.08
    m = max(np.abs(l).max(), np.abs(r).max())
    st = np.stack([l, r], 1) / m * 0.89
    with wave.open(path, "w") as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((st * 32767).astype(np.int16).tobytes())
    print("wrote", path, round(len(mono) / SR, 1), "s")


# ---------------------------------------------------------------- tracks
def chord(root, kind):
    st = {"m": [0, 3, 7], "M": [0, 4, 7], "sus": [0, 5, 7]}[kind]
    f = hz(root)
    return [f * 2 ** (s / 12) for s in st]


def mystery(out):
    bpm = 66; beat = 60 / bpm; bars = 16
    L = int(bars * 4 * beat * SR); buf = np.zeros(L)
    prog = [("D3", "m"), ("Bb2", "M"), ("G2", "m"), ("A2", "sus"), ("D3", "m"), ("F2", "M"), ("G2", "m"), ("A2", "M")]
    box = [0, 2, 1, 2, 0, 2, 1, 2]
    for i, (r, k) in enumerate(prog):
        t0 = i * 2 * 4 * beat
        cs = chord(r, k)
        for f in cs: add(buf, t0, pad(f, 8 * beat - 0.3, 0.09, 1.6, 1.8, 0.5))
        add(buf, t0, pad(cs[0] / 2, 8 * beat, 0.07, 2.0, 1.5, 0.3))
        for j in range(16):                                   # music box eighths
            if (j % 8 == 7) or (i % 4 == 3 and j > 11): continue
            f = cs[box[j % 8]] * 4 * (2 if (j == 4 and i % 2) else 1)
            add(buf, t0 + j * beat / 2, bell(f, 2.0, 0.05 if j % 2 else 0.07))
    mel = [("A5", 0, 3), ("F5", 3, 1), ("E5", 4, 2), ("D5", 6, 2), ("C#5", 8, 3), ("E5", 11, 1), ("A4", 12, 4),
           ("D5", 16, 3), ("F5", 19, 1), ("G5", 20, 2), ("A5", 22, 2), ("Bb5", 24, 2), ("A5", 26, 2), ("E5", 28, 4)]
    for rep in (0,):
        base = 32 * beat
        for n_, b, d in mel: add(buf, base + b * beat, bell(hz(n_), d * beat + 1.2, 0.08))
    buf += wind(L, 0.035)
    stereo_write(os.path.join(out, "mystery.wav"), reverb(buf, 3.0, 0.4), 0.018)


def battle(out, boss=False):
    bpm = 150 if boss else 140; beat = 60 / bpm; bars = 32
    L = int(bars * 4 * beat * SR); buf = np.zeros(L)
    if boss:
        prog = [("C3", "m"), ("C3", "m"), ("Ab2", "M"), ("Ab2", "M"), ("F2", "m"), ("F2", "m"), ("G2", "M"), ("G2", "M")]
    else:
        prog = [("D3", "m"), ("D3", "m"), ("Bb2", "M"), ("Bb2", "M"), ("G2", "m"), ("G2", "m"), ("A2", "M"), ("A2", "M")]
    ost = [0, 0, 7, 0, 12, 0, 10, 7] if not boss else [0, 0, 12, 0, 0, 0, 13, 12]
    for bar in range(bars):
        r, k = prog[bar % 8]; cs = chord(r, k); root = cs[0]
        t0 = bar * 4 * beat
        sec = bar // 8                                         # 0 intro, 1-3 build
        for j in range(8):                                     # string ostinato eighths
            f = root * 2 ** (ost[j] / 12) / (2 if boss else 1)
            add(buf, t0 + j * beat / 2, pluck(f, 0.16, 0.11 if j % 2 == 0 else 0.08, 1.4))
            if boss or sec >= 2: add(buf, t0 + j * beat / 2, pluck(f / 2, 0.16, 0.08, 0.8))
        add(buf, t0, timp(root / 2 if root > 90 else root, 0.55))
        add(buf, t0 + 2 * beat, timp(root / 2 if root > 90 else root, 0.38))
        if boss and bar % 2 == 1:
            for q in range(4): add(buf, t0 + 3 * beat + q * beat / 4, timp(root * 0.75 / 2 if root > 90 else root, 0.22, 0.4))
        if sec >= 1:
            for b in (1, 3): add(buf, t0 + b * beat, noise_hit(0.16, 0.16, 1, 22))
        if not boss and sec >= 1:
            for j in range(8): add(buf, t0 + j * beat / 2, bells_jingle(0.05 if j % 2 else 0.07))
        if bar % 2 == 0 and sec >= 1:
            for f in cs: add(buf, t0, brass(f, beat * 1.5, 0.09))
        if boss:
            for f in cs: add(buf, t0, pad(f, 4 * beat - 0.2, 0.05, 0.3, 0.6, 0.3))
    if boss:
        mel = [("C4", 0, 2), ("Eb4", 2, 2), ("G4", 4, 3), ("F4", 7, 1), ("Eb4", 8, 2), ("D4", 10, 2), ("C4", 12, 4),
               ("Ab3", 16, 2), ("C4", 18, 2), ("F4", 20, 3), ("Eb4", 23, 1), ("D4", 24, 4), ("G3", 28, 4)]
    else:
        mel = [("A4", 0, 1), ("A4", 1, 1), ("D5", 2, 2), ("E5", 4, 1), ("F5", 5, 1), ("E5", 6, 2), ("D5", 8, 2), ("Bb4", 10, 2), ("A4", 12, 4),
               ("G4", 16, 1), ("A4", 17, 1), ("Bb4", 18, 2), ("D5", 20, 2), ("C#5", 22, 2), ("E5", 24, 2), ("A5", 26, 2), ("A4", 28, 4)]
    for rep in (2, 3):
        base = rep * 8 * 4 * beat
        for n_, b, d in mel:
            f = hz(n_)
            if boss: add(buf, base + b * beat, brass(f, d * beat * 0.92, 0.13))
            else: add(buf, base + b * beat, pluck(f, d * beat * 0.7, 0.07, 2.0)); add(buf, base + b * beat, brass(f, d * beat * 0.9, 0.07))
    stereo_write(os.path.join(out, "boss.wav" if boss else "battle.wav"), reverb(buf, 1.8, 0.22), 0.01)


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "."
    os.makedirs(out, exist_ok=True)
    mystery(out); battle(out); battle(out, True)
