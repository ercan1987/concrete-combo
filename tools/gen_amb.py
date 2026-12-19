#!/usr/bin/env python3
"""Umgebungs-Schleifen (numpy/scipy-Synthese) für Level-Themes.
  amb_pool: Freibad am Sommerabend – Wind in den Bäumen, Laubrascheln, Grillen, vereinzelte Vögel, leises Plätschern
Aufruf: python3 tools/gen_amb.py → godot/assets/sfx/amb_*.wav (nahtlos geloopt)
"""
import os
import wave
import numpy as np
from scipy.signal import butter, lfilter

SR = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "godot", "assets", "sfx")
rng = np.random.default_rng(42)


def bp(x, lo, hi, order=2):
    b, a = butter(order, [lo / (SR / 2), hi / (SR / 2)], btype="band")
    return lfilter(b, a, x)


def lowp(x, fc, order=2):
    b, a = butter(order, fc / (SR / 2))
    return lfilter(b, a, x)


def smooth_env(n, rate, depth, seed):
    r = np.random.default_rng(seed)
    k = max(4, int(n / SR * rate) + 4)
    pts = r.uniform(1 - depth, 1, k)
    return np.interp(np.arange(n), np.linspace(0, n, k), pts)


def loop_save(name, x, xf=2.0, gain=0.5):
    n = int(xf * SR)
    body = x[:-n].copy()
    tail = x[-n:]
    w = np.linspace(0, 1, n)
    body[:n] = body[:n] * w + tail * (1 - w)
    body = body / np.max(np.abs(body)) * gain
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR)
        f.writeframes((body * 32767).astype(np.int16).tobytes())
    print(name, round(len(body) / SR, 1), "s")


def pool():
    D = 26.0
    n = int(D * SR)
    t = np.arange(n) / SR
    out = np.zeros(n)
    # Wind: tiefes Rauschen mit langsamer Hüllkurve
    wind = lowp(rng.standard_normal(n), 420) * smooth_env(n, 0.25, 0.75, 1)
    out += wind * 0.9
    # Laub: helles Rauschen in Böen
    leaves = bp(rng.standard_normal(n), 2200, 6500) * smooth_env(n, 0.6, 0.95, 2) ** 3
    out += leaves * 0.35
    # Grillen: zwei Tiere, Zirp-Pakete
    for (f0, rep, ph, lvl) in [(4350, 0.82, 0.1, 0.05), (4720, 1.07, 0.5, 0.035)]:
        g = np.zeros(n)
        k = ph
        while k < D:
            for j in range(3):
                s = int((k + j * 0.034) * SR)
                L = int(0.022 * SR)
                if s + L < n:
                    tt = np.arange(L) / SR
                    g[s:s + L] += np.sin(2 * np.pi * f0 * tt) * np.sin(np.pi * tt / 0.022) ** 2
            k += rep * rng.uniform(0.92, 1.08)
        out += g * lvl
    # Vögel: kurze Triller und Pfiffe
    for start in [2.3, 6.8, 7.4, 13.1, 17.9, 21.2]:
        s = int(start * SR)
        notes = rng.integers(2, 6)
        pos = s
        for j in range(notes):
            L = int(rng.uniform(0.05, 0.12) * SR)
            if pos + L >= n: break
            tt = np.arange(L) / SR
            f1, f2 = rng.uniform(2600, 4200), rng.uniform(2200, 4800)
            fr = np.linspace(f1, f2, L)
            ph = 2 * np.pi * np.cumsum(fr) / SR
            env = np.sin(np.pi * tt / tt[-1]) ** 2
            out[pos:pos + L] += np.sin(ph) * env * 0.06
            pos += L + int(rng.uniform(0.02, 0.08) * SR)
    # leises Plätschern (Planschbecken, weit weg)
    lap = bp(rng.standard_normal(n), 300, 1400) * (smooth_env(n, 2.5, 1.0, 3) ** 4)
    out += lap * 0.12
    loop_save("amb_pool", out, gain=0.55)


if __name__ == "__main__":
    pool()
