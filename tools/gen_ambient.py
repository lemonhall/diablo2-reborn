# -*- coding: utf-8 -*-
"""Procedural ambience loops (wind, forest, desert, jungle, snow, hell, dungeon, town)."""
import os, math, wave
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "gen", "audio")
os.makedirs(OUT, exist_ok=True)
SR = 22050
DUR = 14.0
N = int(SR * DUR)


def save_wav(name, data):
    data = np.asarray(data, dtype=np.float64)
    peak = max(1e-6, float(np.max(np.abs(data))))
    data = data / peak * 0.72
    pcm = np.clip(data * 32767.0, -32768, 32767).astype(np.int16)
    path = os.path.join(OUT, name + ".wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    print("wrote", name, len(pcm) // SR, "s")


def noise(seed):
    return np.random.default_rng(seed).standard_normal(N)


def band(x, lo, hi, order=4.0):
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1.0 / SR)
    g = np.ones_like(f)
    if lo:
        g *= 1.0 / (1.0 + (lo / np.maximum(f, 1e-6)) ** order)
    if hi:
        g *= 1.0 / (1.0 + (np.maximum(f, 1e-6) / hi) ** order)
    return np.fft.irfft(X * g, len(x))


def loopify(x, fade=1.6):
    f = int(SR * fade)
    out = x[:N].copy()
    out[:f] += x[N:N + f] * 0.5 if len(x) > N else 0.0
    # equal-power-ish crossfade of the tail into the head
    w = np.linspace(0.0, 1.0, f)
    out[:f] = x[:f] * np.sqrt(w) + x[N - f:N][::-1][::-1] * 0.0
    # simpler: fade-in at head, fade-out at tail over the same window, then the loop point is soft
    a = np.linspace(0.0, 1.0, f)
    out[:f] *= a
    out[N - f:] *= a[::-1]
    return out


def wind_bed(seed, lo, hi, gust_hz=(0.07, 0.13, 0.29), amp=1.0):
    t = np.arange(N) / SR
    x = band(noise(seed), lo, hi, 3.0)
    x /= max(1e-9, np.sqrt(np.mean(x * x)))
    lfo = np.ones(N) * 0.55
    rng = np.random.default_rng(seed + 7)
    for g in gust_hz:
        lfo += 0.22 * np.sin(2 * math.pi * g * t + rng.uniform(0, 6.28))
    return x * np.clip(lfo, 0.05, 1.6) * amp


def add_chirp(out, t0, dur, f0, f1, amp, wob=0.0, seed=0, harm=0.0):
    n = int(dur * SR)
    i0 = int(t0 * SR)
    if i0 + n >= N:
        return
    t = np.arange(n) / SR
    f = f0 + (f1 - f0) * (t / max(1e-6, dur))
    if wob > 0:
        f = f + np.sin(2 * math.pi * wob * t) * (f0 * 0.06)
    ph = 2 * math.pi * np.cumsum(f) / SR
    env = np.sin(np.pi * t / max(1e-6, dur)) ** 1.5
    sig = (np.sin(ph) + harm * np.sin(ph * 2.0)) * env * amp
    out[i0:i0 + n] += sig


def add_click(out, t0, amp, seed, lo=1800, hi=5200, dur=0.025):
    rng = np.random.default_rng(seed)
    n = int(dur * SR)
    i0 = int(t0 * SR)
    if i0 + n >= N:
        return
    x = rng.standard_normal(n) * np.exp(-np.arange(n) / (n * 0.28))
    x = band(x, lo, hi, 2.0)
    out[i0:i0 + n] += x / max(1e-6, np.max(np.abs(x))) * amp


def add_drip(out, t0, f, amp, seed):
    n = int(0.28 * SR)
    i0 = int(t0 * SR)
    if i0 + n >= N:
        return
    t = np.arange(n) / SR
    sig = np.sin(2 * math.pi * f * t * (1.0 - t * 1.5)) * np.exp(-t * 22.0) * amp
    out[i0:i0 + n] += sig
    # echo
    d = int(0.13 * SR)
    if i0 + n + d + n < N:
        out[i0 + n + d:i0 + n + d + n] += sig * 0.28
    if i0 + 2 * (n + d) + n < N:
        out[i0 + 2 * (n + d):i0 + 2 * (n + d) + n] += sig * 0.1


def make_forest():
    t = np.arange(N) / SR
    x = wind_bed(11, 180, 900, (0.09, 0.17, 0.31), 0.55)
    rng = np.random.default_rng(12)
    for k in range(16):
        t0 = rng.uniform(0.2, DUR - 0.6)
        base = rng.uniform(1700, 3600)
        ln = rng.uniform(0.05, 0.16)
        for rep in range(int(rng.integers(1, 4))):
            add_chirp(x, t0 + rep * rng.uniform(0.11, 0.2), ln, base, base * rng.uniform(0.82, 1.2), rng.uniform(0.05, 0.14), rng.uniform(5, 12), harm=0.15)
    # soft insect shimmer
    ins = np.sin(2 * math.pi * 4300 * t) * (0.5 + 0.5 * np.sin(2 * math.pi * 17 * t))
    ins *= (0.5 + 0.5 * np.sin(2 * math.pi * 0.11 * t + 1.0)) * 0.015
    x += ins
    return loopify(x, 1.5)


def make_desert():
    t = np.arange(N) / SR
    x = wind_bed(21, 140, 720, (0.06, 0.11, 0.24), 0.9)
    x += wind_bed(22, 300, 1300, (0.13, 0.21), 0.35)
    # dry whistle
    wh = np.sin(2 * math.pi * (420 + 60 * np.sin(2 * math.pi * 0.09 * t)) * t) * (0.5 + 0.5 * np.sin(2 * math.pi * 0.07 * t)) * 0.05
    x += wh
    return loopify(x, 1.5)


def make_jungle():
    t = np.arange(N) / SR
    x = wind_bed(31, 160, 950, (0.08, 0.15), 0.45)
    # insect trills
    for f, am, ph in [(4200, 27, 0.0), (5200, 33, 1.1), (3400, 19, 2.3)]:
        tr = np.sin(2 * math.pi * f * t) * (0.5 + 0.5 * np.sign(np.sin(2 * math.pi * am * t + ph)))
        tr *= np.clip(0.5 + 0.5 * np.sin(2 * math.pi * (0.05 + am * 0.002) * t + ph), 0, 1)
        x += tr * 0.03
    rng = np.random.default_rng(32)
    for k in range(10):
        t0 = rng.uniform(0.3, DUR - 0.8)
        base = rng.uniform(700, 1400)
        for rep in range(int(rng.integers(2, 5))):
            add_chirp(x, t0 + rep * rng.uniform(0.16, 0.26), rng.uniform(0.08, 0.2), base, base * rng.uniform(0.9, 1.25), rng.uniform(0.06, 0.13), 0.0, harm=0.3)
    return loopify(x, 1.5)


def make_snow():
    t = np.arange(N) / SR
    x = wind_bed(41, 90, 480, (0.05, 0.09, 0.17, 0.27), 1.0)
    x += wind_bed(42, 260, 900, (0.11, 0.19), 0.25)
    howl = np.sin(2 * math.pi * (170 + 40 * np.sin(2 * math.pi * 0.06 * t)) * t) * (0.5 + 0.5 * np.sin(2 * math.pi * 0.05 * t)) * 0.045
    x += howl
    return loopify(x, 1.5)


def make_hell():
    t = np.arange(N) / SR
    rumble = band(noise(51), 28, 95, 3.0)
    rumble /= max(1e-9, np.sqrt(np.mean(rumble * rumble)))
    rumble *= 0.55 + 0.25 * np.sin(2 * math.pi * 0.07 * t) + 0.15 * np.sin(2 * math.pi * 0.19 * t)
    x = rumble * 0.55
    x += wind_bed(52, 120, 600, (0.08, 0.14), 0.35)
    rng = np.random.default_rng(53)
    for k in range(110):
        add_click(x, rng.uniform(0, DUR - 0.05), rng.uniform(0.03, 0.16), 5000 + k, 900, 3600, 0.03)
    # slow fire roar
    x += wind_bed(54, 250, 1500, (0.23, 0.37), 0.22)
    return loopify(x, 1.5)


def make_dungeon():
    t = np.arange(N) / SR
    x = np.sin(2 * math.pi * 55 * t) * 0.12 + np.sin(2 * math.pi * 82.4 * t + 0.7) * 0.06
    x += wind_bed(61, 60, 320, (0.05, 0.09), 0.35)
    rng = np.random.default_rng(62)
    for k in range(11):
        add_drip(x, rng.uniform(0.3, DUR - 0.8), rng.uniform(1300, 2600), rng.uniform(0.1, 0.26), 6000 + k)
    for k in range(14):
        add_click(x, rng.uniform(0, DUR - 0.05), rng.uniform(0.015, 0.05), 7000 + k, 300, 1400, 0.04)
    return loopify(x, 1.5)


def make_town():
    t = np.arange(N) / SR
    x = wind_bed(71, 150, 700, (0.07, 0.12), 0.5)
    # evening crickets
    for f, am, ph, amp in [(3600, 21, 0.0, 0.035), (4400, 26, 1.7, 0.026), (3050, 16, 3.1, 0.03)]:
        gate = np.clip(np.sin(2 * math.pi * 0.07 * t + ph) * 2.0, 0, 1)
        car = np.sin(2 * math.pi * f * t) * (0.5 + 0.5 * np.sin(2 * math.pi * am * t + ph))
        x += car * gate * amp
    rng = np.random.default_rng(72)
    for k in range(3):
        add_chirp(x, rng.uniform(1.0, DUR - 2.0), 0.5, 640, 520, 0.05, 6.0, harm=0.2)
    return loopify(x, 1.5)


if __name__ == "__main__":
    save_wav("amb_forest", make_forest())
    save_wav("amb_desert", make_desert())
    save_wav("amb_jungle", make_jungle())
    save_wav("amb_snow", make_snow())
    save_wav("amb_hell", make_hell())
    save_wav("amb_dungeon", make_dungeon())
    save_wav("amb_town", make_town())
