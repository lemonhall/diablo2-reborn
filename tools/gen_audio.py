"""Procedural dark-fantasy music loops and SFX (no samples, pure numpy synthesis)."""
import os, math, wave, json
import numpy as np
from art_common import GEN, save_manifest, load_manifest

SR = 32000
AUD = os.path.join(GEN, "audio")
os.makedirs(AUD, exist_ok=True)

def save_wav(name, data, sr=SR):
    data = np.asarray(data, dtype=np.float64)
    if data.ndim > 1:
        data = data.mean(axis=1)
    peak = np.max(np.abs(data)) or 1.0
    data = data / peak * 0.86
    pcm = (data * 32767).astype(np.int16)
    path = os.path.join(AUD, name + ".wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(sr)
        w.writeframes(pcm.tobytes())
    return path

def fft_filter(x, lo=None, hi=None, slope=2.0):
    n = len(x)
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(n, 1.0 / SR)
    g = np.ones_like(f)
    if hi is not None:
        g *= 1.0 / (1.0 + (f / hi) ** (2 * slope))
    if lo is not None:
        g *= 1.0 - 1.0 / (1.0 + (f / lo + 1e-9) ** (2 * slope))
    return np.fft.irfft(X * g, n)

def env_ad(n, a=0.01, d=0.3, power=2.0, sr=SR):
    t = np.arange(n) / sr
    e = np.minimum(t / max(a, 1e-4), 1.0) * np.exp(-np.maximum(t - a, 0) / max(d, 1e-3))
    return e ** power

def note_freq(semi):
    return 440.0 * 2 ** ((semi - 9) / 12.0)   # semi index: 0 = C4 (midi 60)

# midi helpers
def mf(m): return 440.0 * 2 ** ((m - 69) / 12.0)

def pluck(freq, dur, bright=0.5, seed=0, decay=0.996, gain=1.0):
    rng = np.random.default_rng(seed)
    n = int(SR * dur); N = max(2, int(SR / freq))
    buf = rng.uniform(-1, 1, N)
    for _ in range(int((1 - bright) * 4) + 1):
        buf = 0.5 * (buf + np.roll(buf, 1))
    out = np.zeros(n)
    idx = 0
    for i in range(n):
        v = buf[idx]
        out[i] = v
        nxt = (idx + 1) % N
        buf[idx] = decay * 0.5 * (v + buf[nxt])
        idx = nxt
    out *= env_ad(n, 0.002, dur * 0.5, 1.2)
    return out * gain

def pad(freqs, dur, amp=0.12, seed=0, vibrato=0.12, bright=0.5, attack=1.5):
    rng = np.random.default_rng(seed)
    n = int(SR * dur); t = np.arange(n) / SR
    out = np.zeros(n)
    for f in freqs:
        for h in range(1, 7):
            if h * f > 6000: break
            det = 1 + rng.uniform(-0.002, 0.002)
            lfo = 1 + 0.25 * np.sin(2 * np.pi * (0.07 + rng.uniform(0, 0.08)) * t + rng.uniform(0, 6))
            ph = rng.uniform(0, 6)
            vib = 1 + 0.003 * np.sin(2 * np.pi * vibrato * t + rng.uniform(0, 6))
            out += np.sin(2 * np.pi * f * h * det * vib * t + ph) * (1.0 / (h ** (1.6 - bright))) * lfo
    out /= max(1, len(freqs))
    e = np.minimum(t / attack, 1.0) * np.minimum((dur - t) / attack, 1.0)
    return out * e * amp

def bell(freq, dur=3.0, amp=0.25, seed=0, bright=1.0):
    rng = np.random.default_rng(seed)
    n = int(SR * dur); t = np.arange(n) / SR
    out = np.zeros(n)
    partials = [(1.0, 1.0, 1.2), (2.0, 0.5, 1.8), (2.76, 0.4, 2.6), (4.07, 0.25, 3.2), (5.4, 0.2, 4.0), (8.93, 0.12 * bright, 5.0)]
    for mult, a, d in partials:
        out += a * np.sin(2 * np.pi * freq * mult * t + rng.uniform(0, 6)) * np.exp(-t * d)
    out *= np.minimum(t / 0.004, 1.0)
    return out * amp

def noise(n, seed=0):
    return np.random.default_rng(seed).normal(0, 1, n)

def wind(dur, seed=0, lo=150, hi=700, amp=0.1):
    n = int(SR * dur)
    x = noise(n, seed)
    x = fft_filter(x, lo, hi, 1.5)
    t = np.arange(n) / SR
    lfo = 0.5 + 0.5 * np.sin(2 * np.pi * 0.05 * t + seed) * np.sin(2 * np.pi * 0.021 * t + 1)
    return x * lfo * amp * 2.0

def drum_hit(dur=0.5, f0=110, f1=42, amp=0.8, noise_amt=0.3, seed=0):
    n = int(SR * dur); t = np.arange(n) / SR
    f = f1 + (f0 - f1) * np.exp(-t * 28)
    ph = 2 * np.pi * np.cumsum(f) / SR
    x = np.sin(ph) * np.exp(-t * 9) + noise(n, seed) * np.exp(-t * 40) * noise_amt
    return x * amp

def reverb(x, decay=2.4, wet=0.3, seed=3, damp=3200, predelay=0.02):
    rng = np.random.default_rng(seed)
    n_ir = int(SR * decay)
    t = np.arange(n_ir) / SR
    ir = rng.normal(0, 1, n_ir) * np.exp(-t * (6.9 / decay))
    ir[:int(SR * predelay)] = 0
    ir = fft_filter(ir, 120, damp, 1.5)
    ir /= np.sqrt(np.sum(ir ** 2)) + 1e-9
    size = 1
    while size < len(x) + n_ir: size *= 2
    y = np.fft.irfft(np.fft.rfft(x, size) * np.fft.rfft(ir, size), size)[:len(x) + n_ir]
    out = np.zeros(len(x) + n_ir)
    out[:len(x)] += x
    out += y * wet
    return out

def loopify(x, loop_len, tail_fold=True):
    """Fold the tail (beyond loop_len) back onto the start for a seamless loop."""
    n = int(loop_len)
    out = x[:n].copy()
    if tail_fold and len(x) > n:
        tail = x[n:]
        reps = int(math.ceil(len(tail) / n))
        for r in range(reps):
            seg = tail[r * n:(r + 1) * n]
            out[:len(seg)] += seg
    return out

# ---------------------------------------------------------------------------
# music
# ---------------------------------------------------------------------------
def track(name, dur, build_fn, wet=0.3, decay=2.6):
    n = int(dur * SR)
    buf = np.zeros(n + int(SR * decay * 1.2))
    build_fn(buf)
    buf = reverb(buf, decay, wet)
    out = loopify(buf, n)
    # soft normalize & fade edges are not needed for loop
    save_wav(name, out)
    print("music", name, round(len(out) / SR, 1), "s")

def place(buf, start_s, sig, gain=1.0):
    i = int(start_s * SR)
    if i < 0: i = 0
    j = min(len(buf), i + len(sig))
    if j > i:
        buf[i:j] += sig[:j - i] * gain

def build_title(buf):
    dur = len(buf) / SR
    # drone
    place(buf, 0, pad([mf(26), mf(38), mf(45)], dur, 0.16, 1, 0.1, 0.35, 3.0), 1.0)   # D1 D2 A2
    place(buf, 0, pad([mf(50), mf(57)], dur, 0.05, 2, 0.2, 0.6, 4.0), 1.0)           # D3 A3
    place(buf, 0, wind(dur, 7, 120, 500, 0.06), 1.0)
    # slow choir motif
    motif = [(2, 62, 5), (8, 65, 5), (14, 69, 6), (21, 68, 5), (27, 65, 6), (34, 62, 7), (42, 60, 6), (49, 57, 8)]
    for (st, m, ln) in motif:
        place(buf, st, pad([mf(m), mf(m - 12)], ln, 0.08, m, 0.35, 0.55, 1.2), 1.0)
    for st in (0, 16, 32, 48):
        place(buf, st, bell(mf(62), 5.0, 0.12, st, 0.7), 1.0)
        place(buf, st + 0.5, bell(mf(50), 6.0, 0.08, st + 1, 0.5), 1.0)
    # deep drums
    for st in (0, 12, 24, 36, 48):
        place(buf, st, drum_hit(1.6, 80, 34, 0.5, 0.2, st), 1.0)

def build_town(buf):
    dur = len(buf) / SR
    place(buf, 0, pad([mf(38), mf(50), mf(57)], dur, 0.07, 3, 0.15, 0.4, 2.0), 1.0)
    place(buf, 0, wind(dur, 11, 250, 1100, 0.04), 1.0)
    # guitar-ish arpeggios Dm - Bb - F - C
    prog = [(38, [50, 57, 62, 65, 62, 57]), (34, [46, 53, 58, 62, 58, 53]), (41, [53, 57, 60, 65, 60, 57]), (36, [48, 55, 60, 64, 60, 55])]
    beat = 0.42
    t = 0.5
    for rep in range(6):
        for (bass, arp) in prog:
            place(buf, t, pluck(mf(bass), 2.2, 0.3, int(t * 10), 0.997, 0.5), 1.0)
            for k, m in enumerate(arp):
                place(buf, t + k * beat, pluck(mf(m), 1.6, 0.55, int(t * 10) + k, 0.996, 0.34), 1.0)
            t += beat * len(arp)
            if t > dur + 1: break
        if t > dur + 1: break
    # soft melody
    mel = [(2.0, 74, 2.0), (4.7, 72, 1.6), (7.0, 69, 2.2), (10.0, 70, 1.6), (12.0, 69, 2.0), (15.0, 65, 2.4), (18.5, 67, 2.0), (21.0, 69, 2.4), (25.0, 72, 2.0), (28.0, 74, 2.4), (32, 77, 2.6), (36, 74, 2.4), (40, 70, 3.0), (45, 69, 3.4)]
    for (st, m, ln) in mel:
        place(buf, st, pad([mf(m)], ln + 1.0, 0.07, m, 0.5, 0.7, 0.4), 1.0)
    for st in (0, 10.08, 20.16, 30.24):
        place(buf, st, bell(mf(62), 4.0, 0.07, int(st), 0.6), 1.0)

def build_wild(buf):
    dur = len(buf) / SR
    place(buf, 0, pad([mf(33), mf(45), mf(52)], dur, 0.1, 5, 0.12, 0.3, 3.0), 1.0)
    place(buf, 0, wind(dur, 21, 180, 900, 0.07), 1.0)
    # distant low pulse
    t = 1.0
    while t < dur - 2:
        place(buf, t, drum_hit(1.2, 70, 34, 0.35, 0.15, int(t)), 1.0)
        t += 3.2
    # sparse plucked motif
    seq = [57, 60, 62, 64, 62, 60, 57, 55, 53, 55, 57, 60, 62, 57]
    tt = 2.0
    i = 0
    while tt < dur - 2:
        m = seq[i % len(seq)]
        place(buf, tt, pluck(mf(m), 2.4, 0.45, i, 0.996, 0.3), 1.0)
        tt += 1.1 if i % 4 != 3 else 2.2
        i += 1
    for st in range(6, int(dur) - 4, 16):
        place(buf, st, bell(mf(69), 5.0, 0.06, st, 0.5), 1.0)
    # low strings swell
    for st in (4, 24, 44, 64):
        place(buf, st, pad([mf(38), mf(45)], 12, 0.08, int(st), 0.2, 0.55, 2.5), 1.0)

def build_dungeon(buf):
    dur = len(buf) / SR
    place(buf, 0, pad([mf(26), mf(33), mf(38)], dur, 0.12, 6, 0.1, 0.25, 4.0), 1.0)
    place(buf, 0, wind(dur, 31, 120, 600, 0.09), 1.0)
    rng = np.random.default_rng(77)
    # dripping / metallic ticks
    for _ in range(26):
        st = rng.uniform(0, dur - 2)
        place(buf, st, bell(rng.uniform(900, 2200), 0.5, 0.06, int(st * 10), 0.3), 1.0)
    # slow dissonant horn
    for st in (3, 21, 39, 57):
        place(buf, st, pad([mf(49), mf(50)], 9, 0.07, int(st), 0.25, 0.5, 2.0), 1.0)
    t = 2.0
    while t < dur - 3:
        place(buf, t, drum_hit(1.8, 64, 30, 0.4, 0.25, int(t * 3)), 1.0)
        t += 6.0
    # choir whispers
    for st in (8, 28, 48):
        place(buf, st, pad([mf(62), mf(63)], 8, 0.045, int(st), 0.3, 0.6, 3.0), 1.0)

def build_boss(buf):
    dur = len(buf) / SR
    place(buf, 0, pad([mf(24), mf(36), mf(43)], dur, 0.12, 8, 0.1, 0.25, 2.0), 1.0)
    # driving drums 120bpm
    beat = 0.25
    t = 0.0
    i = 0
    while t < dur - 1:
        if i % 8 in (0, 3, 6):
            place(buf, t, drum_hit(0.5, 130, 40, 0.8, 0.35, i), 1.0)
        elif i % 8 in (2, 5, 7):
            place(buf, t, drum_hit(0.25, 220, 120, 0.35, 0.7, i), 1.0)
        t += beat; i += 1
    # distorted riff: D D F D Ab G
    riff = [38, 38, 41, 38, 44, 43, 38, 38, 41, 38, 46, 45]
    t = 0.0
    k = 0
    while t < dur - 2:
        m = riff[k % len(riff)]
        n = int(SR * 0.48)
        tt = np.arange(n) / SR
        saw = 2 * ((tt * mf(m)) % 1.0) - 1 + 2 * ((tt * mf(m + 12) * 1.005) % 1.0) - 1
        e = np.exp(-tt * 5) * np.minimum(tt / 0.005, 1)
        x = fft_filter(saw * e, 90, 1500, 1.5)
        place(buf, t, x, 0.35)
        t += 0.5; k += 1
    # string stabs
    for st in range(4, int(dur) - 3, 8):
        place(buf, st, pad([mf(62), mf(65), mf(69)], 2.2, 0.1, int(st), 0.3, 0.7, 0.15), 1.0)
    place(buf, 0, pad([mf(50), mf(53)], dur, 0.05, 9, 0.2, 0.6, 2.0), 1.0)

def build_desert(buf):
    dur = len(buf) / SR
    place(buf, 0, pad([mf(38), mf(45), mf(50)], dur, 0.08, 12, 0.2, 0.4, 3.0), 1.0)
    place(buf, 0, wind(dur, 41, 200, 800, 0.06), 1.0)
    scale = [62, 63, 66, 67, 69, 70, 74]  # phrygian-ish
    t = 1.0; i = 0
    rng = np.random.default_rng(5)
    while t < dur - 2:
        m = scale[int(rng.integers(0, len(scale)))]
        place(buf, t, pluck(mf(m), 1.8, 0.6, i, 0.996, 0.3), 1.0)
        if i % 4 == 0:
            place(buf, t, pluck(mf(38), 2.0, 0.3, i + 100, 0.997, 0.4), 1.0)
            place(buf, t + 0.3, drum_hit(0.5, 150, 70, 0.3, 0.5, i), 1.0)
            place(buf, t + 0.42, drum_hit(0.4, 180, 90, 0.2, 0.6, i + 1), 1.0)
        t += 0.45; i += 1

def build_hell(buf):
    dur = len(buf) / SR
    place(buf, 0, pad([mf(33), mf(39), mf(45)], dur, 0.1, 14, 0.1, 0.35, 3.0), 1.0)
    place(buf, 0, wind(dur, 51, 100, 700, 0.08), 1.0)
    for st in range(0, int(dur) - 2, 6):
        place(buf, st, pad([mf(57), mf(60), mf(63)], 6.0, 0.07, int(st), 0.3, 0.6, 1.5), 1.0)
        place(buf, st, drum_hit(1.4, 90, 32, 0.5, 0.3, int(st)), 1.0)
    for st in range(3, int(dur) - 2, 4):
        place(buf, st, bell(mf(75), 2.2, 0.05, int(st), 0.4), 1.0)

# ---------------------------------------------------------------------------
# sfx
# ---------------------------------------------------------------------------
def sweep_noise(dur, f0, f1, seed=0, q=1.6, amp=0.6, attack=0.01, decay=0.15):
    n = int(SR * dur)
    x = noise(n, seed)
    out = np.zeros(n)
    # crude time-varying band-pass using overlapping block filters
    blocks = 8
    for b in range(blocks):
        i0 = int(n * b / blocks); i1 = int(n * (b + 1) / blocks)
        if i1 <= i0: continue
        f = f0 + (f1 - f0) * (b + 0.5) / blocks
        seg = x[max(0, i0 - 256):min(n, i1 + 256)]
        seg = fft_filter(seg, f / q, f * q, 1.5)
        seg = seg[i0 - max(0, i0 - 256):i0 - max(0, i0 - 256) + (i1 - i0)]
        out[i0:i1] = seg[:i1 - i0]
    out *= env_ad(n, attack, decay, 1.4)
    return out * amp

def sfx_swing(seed=0, dur=0.28):
    return sweep_noise(dur, 1800, 500, seed, 1.4, 0.55, 0.02, 0.08)

def sfx_hit(seed=0, low=90, dur=0.28, noise_amt=0.7):
    n = int(SR * dur); t = np.arange(n) / SR
    thud = np.sin(2 * np.pi * (low * t - 40 * t * t)) * np.exp(-t * 26)
    sq = fft_filter(noise(n, seed), 80, 900, 1.2) * np.exp(-t * 30) * noise_amt
    return thud * 0.9 + sq * 0.8

def sfx_cast(f0, f1, dur=0.6, seed=0, shimmer=0.3, wobble=6.0):
    n = int(SR * dur); t = np.arange(n) / SR
    f = f0 + (f1 - f0) * (1 - np.exp(-t * 5))
    ph = 2 * np.pi * np.cumsum(f) / SR
    x = np.sin(ph) + 0.5 * np.sin(2.01 * ph) + 0.25 * np.sin(3.02 * ph)
    x *= 1 + 0.3 * np.sin(2 * np.pi * wobble * t)
    x = x * env_ad(n, 0.02, dur * 0.35, 1.2)
    x += sweep_noise(dur, f0 * 2, f1 * 2, seed, 1.2, shimmer, 0.02, dur * 0.25)
    return x

def sfx_explosion(dur=0.9, seed=0, low=60):
    n = int(SR * dur); t = np.arange(n) / SR
    x = fft_filter(noise(n, seed), 30, 500, 1.0) * np.exp(-t * 6.0) * 1.4
    x += np.sin(2 * np.pi * (low * t + 30 * np.exp(-t * 8) * t)) * np.exp(-t * 5) * 1.0
    x += fft_filter(noise(n, seed + 1), 500, 3000, 1.0) * np.exp(-t * 14) * 0.5
    return x

def sfx_bell(freq, dur=2.0, amp=0.6, seed=0):
    return bell(freq, dur, amp, seed, 0.8)

def sfx_pickup(seed=0):
    n = int(SR * 0.35); out = np.zeros(n)
    for k, (f, st) in enumerate([(1320, 0.0), (1760, 0.07), (2200, 0.14)]):
        i = int(st * SR); seg = bell(f, 0.3, 0.3, seed + k, 0.5)[:n - i]
        out[i:i + len(seg)] += seg
    return out

def sfx_ui(seed=0, f=900):
    n = int(SR * 0.12); t = np.arange(n) / SR
    x = np.sin(2 * np.pi * f * t) * np.exp(-t * 45) + noise(n, seed) * np.exp(-t * 120) * 0.3
    return x

def sfx_growl(dur=0.8, seed=0, base=84, rough=28):
    n = int(SR * dur); t = np.arange(n) / SR
    f = base * (0.8 + 0.3 * np.sin(2 * np.pi * 2.2 * t + seed) + 0.15 * np.sin(2 * np.pi * 7 * t))
    saw = 2 * ((np.cumsum(f) / SR) % 1.0) - 1
    saw2 = 2 * ((np.cumsum(f * 1.5) / SR) % 1.0) - 1
    x = fft_filter(saw + 0.4 * saw2, 70, 900, 1.2)
    x *= (0.6 + 0.4 * np.sin(2 * np.pi * rough * t)) * env_ad(n, 0.05, dur * 0.45, 1.2)
    x += fft_filter(noise(n, seed + 5), 100, 600, 1.0) * 0.25 * env_ad(n, 0.03, dur * 0.4, 1.2)
    return x

def sfx_rattle(seed=0, dur=0.5):
    n = int(SR * dur); t = np.arange(n) / SR
    x = np.zeros(n)
    rng = np.random.default_rng(seed)
    for k in range(9):
        i = int(rng.uniform(0, dur - 0.05) * SR); ln = int(0.03 * SR)
        seg = fft_filter(noise(ln, seed + k), 1200, 4000, 1.5) * np.exp(-np.arange(ln) / SR * 90)
        x[i:i + ln] += seg
    return x

def sfx_roar(seed=3, dur=1.6, base=55):
    n = int(SR * dur); t = np.arange(n) / SR
    f = base * (0.7 + 0.6 * (1 - np.exp(-t * 3)) + 0.1 * np.sin(2 * np.pi * 5 * t))
    ph = np.cumsum(f) / SR
    x = (2 * (ph % 1.0) - 1) + 0.6 * (2 * ((ph * 2.02) % 1.0) - 1) + 0.4 * (2 * ((ph * 3.01) % 1.0) - 1)
    x = fft_filter(x, 45, 1600, 1.1)
    x *= env_ad(n, 0.08, dur * 0.45, 1.0) * (0.75 + 0.25 * np.sin(2 * np.pi * 13 * t))
    x += fft_filter(noise(n, seed), 80, 800, 1.0) * env_ad(n, 0.05, dur * 0.4, 1.0) * 0.5
    return x

def sfx_portal(seed=0, dur=1.2, up=True):
    n = int(SR * dur); t = np.arange(n) / SR
    f = 110 + (440 * (t / dur) if up else 440 - 330 * (t / dur))
    ph = np.cumsum(f) / SR
    x = np.sin(2 * np.pi * ph) * 0.5 + np.sin(2 * np.pi * ph * 1.5) * 0.25
    x *= 1 + 0.5 * np.sin(2 * np.pi * 11 * t)
    x += sweep_noise(dur, 600, 2400 if up else 400, seed, 1.3, 0.5, 0.05, 0.4)
    x *= env_ad(n, 0.05, dur * 0.5, 1.0)
    return x

def sfx_levelup():
    n = int(SR * 1.6); out = np.zeros(n)
    for k, m in enumerate([62, 65, 69, 74, 77]):
        seg = bell(mf(m + 12), 1.2, 0.35, k, 0.8)
        i = int(k * 0.09 * SR); seg = seg[:n - i]; out[i:i + len(seg)] += seg
    t = np.arange(n) / SR
    out += np.sin(2 * np.pi * mf(50) * t) * env_ad(n, 0.1, 0.6, 1.0) * 0.25
    return out

def sfx_chain(seed=0):
    n = int(SR * 0.4); out = np.zeros(n)
    rng = np.random.default_rng(seed)
    for k in range(5):
        ln = int(0.04 * SR); seg = fft_filter(noise(ln, seed + k), 1500, 6000, 1.5) * np.exp(-np.arange(ln) / SR * 70)
        i = int(k * 0.06 * SR); out[i:i + ln] += seg
    t = np.arange(n) / SR
    out += np.sin(2 * np.pi * (160 + 80 * np.sin(2 * np.pi * 30 * t)) * t) * env_ad(n, 0.01, 0.12, 1.0) * 0.4
    return out

def sfx_chest():
    """Layered chest opening: iron latch click, wooden hinge creak, lid stop thud,
    coin spill tinkles and a soft treasure sparkle."""
    dur = 1.5
    n = int(SR * dur)
    out = np.zeros(n)
    rng = np.random.default_rng(77)
    # 1) iron latch click + key turn
    cn = int(SR * 0.05)
    ct = np.arange(cn) / SR
    click = fft_filter(noise(cn, 71), 1800, 6500, 1.5) * np.exp(-ct * 95)
    click += np.sin(2 * np.pi * 2100 * ct) * np.exp(-ct * 160) * 0.5
    place(out, 0.0, click, 0.9)
    cn2 = int(SR * 0.035)
    ct2 = np.arange(cn2) / SR
    place(out, 0.09, fft_filter(noise(cn2, 72), 900, 4000, 1.4) * np.exp(-ct2 * 130), 0.45)
    # 2) hinge creak: woody saw with stick-slip tremolo, pitch rises as the lid swings
    creak_d = 0.72
    kn = int(SR * creak_d)
    kt = np.arange(kn) / SR
    f0 = 150 + 190 * (kt / creak_d) ** 1.4
    wob = 1.0 + 0.06 * np.sin(2 * np.pi * 2.7 * kt) + 0.035 * np.sin(2 * np.pi * 5.9 * kt)
    ph = 2 * np.pi * np.cumsum(f0 * wob) / SR
    saw = 2 * (ph % 1.0) - 1
    saw2 = 2 * ((ph * 2.01) % 1.0) - 1
    creak = fft_filter(saw * 0.8 + saw2 * 0.25, 140, 1400, 1.6)
    stick = 0.55 + 0.45 * np.abs(np.sin(2 * np.pi * 16.0 * kt + 0.6) * np.sin(2 * np.pi * 3.1 * kt)) ** 1.5
    creak *= stick * env_ad(kn, 0.06, 0.34, 1.2)
    creak += fft_filter(noise(kn, 73), 500, 3200, 1.2) * 0.22 * stick * env_ad(kn, 0.05, 0.3, 1.3)
    place(out, 0.14, creak, 0.62)
    # 3) airflow / wood groan as the lid opens wide
    place(out, 0.36, sweep_noise(0.32, 240, 900, 74, 1.5, 0.4, 0.03, 0.12), 0.32)
    # 4) lid hits the back stop: low wooden thud + body resonance + plank knock
    tn = int(SR * 0.22)
    tt = np.arange(tn) / SR
    thud = np.sin(2 * np.pi * (74 * tt + 16 * np.exp(-tt * 20) * tt)) * np.exp(-tt * 20) * 0.9
    thud += fft_filter(noise(tn, 75), 80, 520, 1.2) * np.exp(-tt * 34) * 0.55
    thud += fft_filter(noise(tn, 76), 700, 2600, 1.3) * np.exp(-tt * 55) * 0.25
    place(out, 0.80, thud, 0.55)
    # 5) coins spilling out: bright random metallic tinkles
    for k in range(16):
        st = 0.82 + rng.uniform(0.0, 0.42)
        ln = int(SR * rng.uniform(0.035, 0.075))
        bt = np.arange(ln) / SR
        fr = rng.uniform(2300, 5200)
        tick = np.sin(2 * np.pi * fr * bt + rng.uniform(0, 6)) * np.exp(-bt * rng.uniform(60, 110))
        tick += np.sin(2 * np.pi * fr * 1.52 * bt) * np.exp(-bt * 80) * 0.4
        tick *= rng.uniform(0.35, 0.8)
        i2 = int(st * SR)
        j2 = min(n, i2 + ln)
        if j2 > i2:
            out[i2:j2] += tick[:j2 - i2] * 0.2
    # 6) treasure sparkle + soft settle
    place(out, 0.88, sfx_pickup(78), 0.3)
    place(out, 0.97, bell(mf(86), 0.6, 0.10, 79, 0.7), 0.5)
    place(out, 1.06, bell(mf(93), 0.55, 0.08, 80, 0.7), 0.4)
    sn = int(SR * 0.12)
    place(out, 1.08, fft_filter(noise(sn, 81), 100, 600, 1.3) * np.exp(-np.arange(sn) / SR * 40), 0.16)
    out = fft_filter(out, 55, 9000, 1.0)
    out = reverb(out, decay=0.55, wet=0.18, seed=82, damp=4200, predelay=0.015)
    fade_n = int(SR * 0.15)
    if len(out) > fade_n:
        out[-fade_n:] *= np.linspace(1.0, 0.0, fade_n)
    return out


def addmix(*sigs):
    n = max(len(s) for s in sigs)
    out = np.zeros(n)
    for s in sigs:
        out[:len(s)] += s
    return out

def build_sfx():
    sounds = {}
    sounds["swing1"] = sfx_swing(1); sounds["swing2"] = sfx_swing(2, 0.24); sounds["swing3"] = sfx_swing(3, 0.3)
    sounds["hit1"] = sfx_hit(1, 95); sounds["hit2"] = sfx_hit(2, 120, 0.24); sounds["hit3"] = sfx_hit(3, 75, 0.32)
    sounds["hit_metal"] = sfx_hit(4, 220, 0.22, 0.4) + sfx_bell(1900, 0.22, 0.25, 4)
    sounds["hit_bone"] = sfx_rattle(9, 0.22)
    sounds["arrow"] = sweep_noise(0.18, 2400, 900, 5, 1.5, 0.5, 0.008, 0.06)
    sounds["cast_fire"] = sfx_cast(300, 900, 0.55, 1, 0.4)
    sounds["cast_ice"] = sfx_cast(1400, 600, 0.5, 2, 0.5, 9.0)
    sounds["cast_light"] = sfx_chain(3)[:int(0.35 * SR)] + sfx_cast(900, 1800, 0.35, 4, 0.4, 20.0)
    sounds["cast_holy"] = sfx_cast(520, 780, 0.7, 5, 0.35, 4.0)
    sounds["cast_dark"] = sfx_cast(160, 90, 0.7, 6, 0.3, 3.0)
    sounds["explosion"] = sfx_explosion(1.0, 7)
    sounds["explosion_small"] = sfx_explosion(0.55, 8, 80)
    sounds["lightning"] = sfx_chain(5) + sfx_explosion(0.4, 9, 100)
    sounds["frost"] = sweep_noise(0.7, 3000, 800, 10, 1.3, 0.6, 0.01, 0.25) + sfx_bell(2400, 0.7, 0.2, 10)
    sounds["heal"] = sfx_bell(660, 1.0, 0.3, 11) + sfx_bell(990, 1.0, 0.2, 12)
    sounds["potion"] = sfx_bell(500, 0.3, 0.2, 13) + sweep_noise(0.3, 400, 900, 14, 2.0, 0.35, 0.02, 0.1)
    sounds["level_up"] = sfx_levelup()
    sounds["pickup"] = sfx_pickup(15)
    sounds["gold"] = sfx_pickup(16) * 0.8
    sounds["ui_click"] = sfx_ui(17, 820)
    sounds["ui_deny"] = sfx_ui(18, 220)
    sounds["chest"] = sfx_chest()
    sounds["death1"] = sfx_growl(0.8, 1, 90, 26)
    sounds["death2"] = sfx_growl(1.0, 2, 70, 22)
    sounds["growl1"] = sfx_growl(0.7, 3, 96, 30)
    sounds["growl2"] = sfx_growl(0.9, 4, 74, 20)
    sounds["zombie"] = sfx_growl(1.2, 5, 60, 12)
    sounds["rattle"] = sfx_rattle(21, 0.5)
    sounds["boss_roar"] = sfx_roar(31, 1.8, 52)
    sounds["boss_roar2"] = sfx_roar(32, 2.2, 44)
    sounds["portal"] = sfx_portal(33, 1.2, True)
    sounds["portal_close"] = sfx_portal(34, 0.8, False)
    sounds["waypoint"] = sfx_levelup() * 0.8
    sounds["quest"] = sfx_levelup()[:int(1.3 * SR)] * 0.9
    sounds["shout"] = sfx_roar(35, 0.7, 130)
    sounds["whirl"] = sweep_noise(0.5, 600, 2400, 36, 1.2, 0.6, 0.05, 0.2) + sweep_noise(0.5, 2400, 600, 37, 1.2, 0.5, 0.05, 0.2)
    sounds["shrine"] = sfx_levelup()[:int(1.2 * SR)] * 0.7
    sounds["equip"] = sfx_hit(38, 160, 0.18, 0.5)
    sounds["sell"] = sfx_pickup(39) * 0.7
    sounds["swallow"] = sweep_noise(0.35, 300, 700, 40, 2.0, 0.5, 0.02, 0.12)
    sounds["hit_fire"] = sfx_explosion(0.4, 41, 100)
    sounds["freeze"] = addmix(sfx_bell(2800, 0.5, 0.3, 42), sweep_noise(0.4, 2500, 1200, 43, 1.4, 0.4, 0.01, 0.15))
    sounds["levitate"] = sfx_cast(300, 620, 0.4, 44, 0.3, 5.0)
    for name, data in sounds.items():
        save_wav("sfx_" + name, data)
    print("sfx", len(sounds))
    return list(sounds.keys())

def main():
    m = load_manifest()
    audio = {"music": [], "sfx": []}
    tracks = [
        ("music_title", 56, build_title, 0.42), ("music_town", 56, build_town, 0.3), ("music_wild", 68, build_wild, 0.3),
        ("music_dungeon", 68, build_dungeon, 0.4), ("music_boss", 48, build_boss, 0.25),
        ("music_desert", 60, build_desert, 0.3), ("music_hell", 60, build_hell, 0.35),
    ]
    for name, dur, fn, wet in tracks:
        track(name, dur, fn, wet)
        audio["music"].append(name)
    audio["sfx"] = ["sfx_" + s for s in build_sfx()]
    m["audio"] = audio
    save_manifest(m)
    print("audio done")

if __name__ == "__main__":
    main()
