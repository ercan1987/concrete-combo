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


def base(D=26.0):
    n = int(D * SR)
    return n, np.arange(n) / SR, np.zeros(n)


def birds(out, n, times, lo=2600, hi=4600, lvl=0.06):
    for start in times:
        pos = int(start * SR)
        for j in range(rng.integers(2, 6)):
            L = int(rng.uniform(0.05, 0.12) * SR)
            if pos + L >= n: break
            tt = np.arange(L) / SR
            fr = np.linspace(rng.uniform(lo, hi), rng.uniform(lo, hi), L)
            out[pos:pos + L] += np.sin(2 * np.pi * np.cumsum(fr) / SR) * np.sin(np.pi * tt / tt[-1]) ** 2 * lvl
            pos += L + int(rng.uniform(0.02, 0.08) * SR)


def murmur(n, seed, lvl):
    """Entferntes Stimmengewirr: bandbegrenztes Rauschen mit silbenartiger Hüllkurve."""
    x = bp(rng.standard_normal(n), 300, 1800)
    return x * smooth_env(n, 7, 0.8, seed) * smooth_env(n, 0.4, 0.6, seed + 1) * lvl


def school():
    n, t, out = base()
    out += lowp(rng.standard_normal(n), 400) * smooth_env(n, 0.3, 0.7, 11) * 0.6
    out += murmur(n, 12, 0.5)
    birds(out, n, [3.1, 9.4, 15.2, 20.6], lvl=0.05)
    loop_save("amb_school", out, gain=0.45)


def docks():
    n, t, out = base()
    out += bp(rng.standard_normal(n), 200, 900) * (smooth_env(n, 1.2, 1.0, 21) ** 3) * 0.6   # Wellen
    out += lowp(rng.standard_normal(n), 300) * smooth_env(n, 0.2, 0.6, 22) * 0.5
    for st in [2.0, 8.5, 9.3, 16.0, 22.4]:                                                    # Möwen
        s0 = int(st * SR); L = int(0.45 * SR)
        if s0 + L < n:
            tt = np.arange(L) / SR
            fr = 2300 - 900 * tt / tt[-1] + 120 * np.sin(2 * np.pi * 14 * tt)
            ph = 2 * np.pi * np.cumsum(fr) / SR
            env = np.sin(np.pi * tt / tt[-1]) ** 1.5
            out[s0:s0 + L] += (np.sin(ph) + 0.4 * np.sin(2 * ph)) * env * 0.05
    s0 = int(12.0 * SR); L = int(2.6 * SR)                                                      # Nebelhorn weit weg
    tt = np.arange(L) / SR
    out[s0:s0 + L] += lowp(np.sin(2 * np.pi * 110 * tt) + 0.5 * np.sin(2 * np.pi * 220 * tt), 500) * np.minimum(1, tt * 2) * np.minimum(1, (tt[-1] - tt) * 2) * 0.08
    loop_save("amb_docks", out, gain=0.5)


def mall():
    n, t, out = base()
    out += lowp(rng.standard_normal(n), 220) * 0.5                                              # Lüftung
    out += murmur(n, 31, 0.7)
    chords = [[261.6, 329.6, 392.0], [220.0, 261.6, 329.6], [174.6, 220.0, 261.6], [196.0, 246.9, 293.7]]
    seg = n // 8
    for k in range(8):                                                                          # leise Kaufhausmusik
        c = chords[k % 4]
        tt = np.arange(seg) / SR
        env = np.minimum(1, tt * 3) * np.minimum(1, (tt[-1] - tt) * 3)
        out[k * seg:(k + 1) * seg] += sum(np.sin(2 * np.pi * f * tt) for f in c) * env * 0.025
    loop_save("amb_mall", out, gain=0.45)


def park():
    n, t, out = base()
    out += lowp(rng.standard_normal(n), 380) * smooth_env(n, 0.25, 0.75, 41) * 0.8
    out += bp(rng.standard_normal(n), 2200, 6000) * smooth_env(n, 0.6, 0.95, 42) ** 3 * 0.3
    out += lowp(rng.standard_normal(n), 150) * 0.25                                             # Verkehr weit weg
    birds(out, n, [1.5, 4.8, 11.0, 14.6, 19.9, 23.0])
    loop_save("amb_park", out, gain=0.5)


def plaza():
    n, t, out = base()
    out += lowp(rng.standard_normal(n), 180) * 0.7                                              # Stadtrauschen
    for st in [3.0, 10.5, 18.0]:                                                                # vorbeifahrende Autos
        s0 = int(st * SR); L = int(3.0 * SR)
        if s0 + L < n:
            tt = np.arange(L) / SR
            out[s0:s0 + L] += bp(rng.standard_normal(L), 120, 900) * np.exp(-((tt - 1.5) ** 2) / 0.35) * 0.9
    out += (np.sin(2 * np.pi * 120 * t) + 0.3 * np.sin(2 * np.pi * 240 * t)) * 0.012          # Neon-Summen
    out += murmur(n, 51, 0.25)
    loop_save("amb_plaza", out, gain=0.45)


def canal():
    n, t, out = base()
    out += bp(rng.standard_normal(n), 500, 2500) * (smooth_env(n, 4, 1.0, 61) ** 2) * 0.35     # Rinnsal
    out += lowp(rng.standard_normal(n), 250) * smooth_env(n, 0.2, 0.6, 62) * 0.5
    for st in np.arange(0.7, 25, 1.9):                                                          # Tropfen mit Hall
        s0 = int(st * SR); L = int(0.5 * SR)
        if s0 + L < n:
            tt = np.arange(L) / SR
            f0 = rng.uniform(900, 1500)
            out[s0:s0 + L] += np.sin(2 * np.pi * f0 * tt * (1 + 0.3 * np.exp(-tt * 30))) * np.exp(-tt * 9) * 0.05
    loop_save("amb_canal", out, gain=0.45)


def roof():
    n, t, out = base()
    out += lowp(rng.standard_normal(n), 600) * smooth_env(n, 0.35, 0.85, 71) ** 1.5 * 1.0      # Wind
    out += lowp(rng.standard_normal(n), 160) * 0.35                                             # Stadt unten
    for st in [5.0, 5.6, 17.0, 17.5]:                                                           # Tauben
        s0 = int(st * SR); L = int(0.35 * SR)
        if s0 + L < n:
            tt = np.arange(L) / SR
            out[s0:s0 + L] += np.sin(2 * np.pi * (380 + 60 * np.sin(2 * np.pi * 7 * tt)) * tt) * np.sin(np.pi * tt / tt[-1]) * 0.05
    loop_save("amb_roof", out, gain=0.5)


def winter():
    n, t, out = base()
    out += lowp(rng.standard_normal(n), 500) * smooth_env(n, 0.3, 0.9, 81) ** 2 * 1.0
    out += bp(rng.standard_normal(n), 3000, 8000) * smooth_env(n, 0.5, 0.95, 82) ** 4 * 0.15  # Schneegriesel
    loop_save("amb_winter", out, gain=0.45)


def foundry():
    n, t, out = base()
    out += sum(np.sin(2 * np.pi * f * t) * a for f, a in [(50, 0.08), (100, 0.05), (150, 0.03)])  # Maschinen-Brummen
    out += lowp(rng.standard_normal(n), 120) * 0.6
    out += bp(rng.standard_normal(n), 2000, 7000) * 0.05                                           # Zischen
    for st in np.arange(1.3, 25, 2.7):                                                             # Metall-Schläge
        s0 = int(st * SR); L = int(0.8 * SR)
        if s0 + L < n:
            tt = np.arange(L) / SR
            hit = sum(np.sin(2 * np.pi * f * tt) * np.exp(-tt * d) for f, d in [(420, 6), (1130, 9), (2370, 14)])
            out[s0:s0 + L] += hit * rng.uniform(0.03, 0.07)
    loop_save("amb_foundry", out, gain=0.5)


if __name__ == "__main__":
    pool(); school(); docks(); mall(); park(); plaza(); canal(); roof(); winter(); foundry()
