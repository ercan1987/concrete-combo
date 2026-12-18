#!/usr/bin/env python3
"""Zusätzliche Geräusche (numpy-Synthese): Roll-Schleifen je Untergrund und neue Effekte
(Whoosh, Wand-Treffer, Landungen auf Holz/Metall, weitere Stürze).
Aufruf: python3 tools/gen_sfx2.py  → godot/assets/sfx/*.wav
"""
import os
import wave
import numpy as np

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "godot", "assets", "sfx")
rng = np.random.default_rng(7)


def save(name, a, gain=0.9):
    a = np.asarray(a, dtype=np.float64)
    a = a / max(1e-9, np.max(np.abs(a))) * gain
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((a * 32767).astype(np.int16).tobytes())
    print(name, round(len(a) / SR, 2), "s")


def t(d):
    return np.arange(int(d * SR)) / SR


def noise(d):
    return rng.standard_normal(int(d * SR))


def lp(x, fc):
    """Einfacher Tiefpass (1. Ordnung, zweimal)."""
    a = np.exp(-2 * np.pi * fc / SR)
    y = np.zeros_like(x)
    for _ in range(2):
        acc = 0.0
        out = np.empty_like(x)
        for i, v in enumerate(x):
            acc = (1 - a) * v + a * acc
            out[i] = acc
        x = out
    return x


def bp(x, lo, hi):
    return lp(x, hi) - lp(x, lo)


def env(n, a=0.002, d=0.2):
    tt = np.arange(n) / SR
    return np.minimum(1, tt / max(a, 1e-4)) * np.exp(-tt / max(d, 1e-4))


def loopify(x, fade=0.12):
    """Nahtlose Schleife: Ende in den Anfang überblenden."""
    f = int(fade * SR)
    head, tail = x[:f].copy(), x[-f:].copy()
    w = np.linspace(0, 1, f)
    x = x[:-f].copy()
    x[:f] = head * w + tail * (1 - w)
    return x


def ticks(d, rate, amp, fc_lo, fc_hi, dec=0.012, jitter=0.4):
    n = int(d * SR)
    out = np.zeros(n)
    tt = 0.0
    while tt < d:
        tt += (1.0 / rate) * (1 + rng.uniform(-jitter, jitter))
        i = int(tt * SR)
        if i >= n:
            break
        L = int(0.06 * SR)
        clk = bp(noise(0.06), fc_lo, fc_hi) * env(L, 0.0005, dec) * amp * rng.uniform(0.6, 1.0)
        out[i:i + L] += clk[:n - i]
    return out


def roll_loops():
    d = 1.6
    # glatt (Beton, Fliesen, Halle): weiches Rauschen
    base = lp(noise(d), 700) * 1.0 + lp(noise(d), 150) * 1.5
    save("roll_smooth", loopify(base), 0.7)
    # rau (Asphalt, Pflaster, Kies): körniger, mit Fugen-Klacken
    grit = bp(noise(d), 300, 3200) * (0.6 + 0.4 * lp(np.abs(noise(d)), 30))
    grit += ticks(d, 9, 2.5, 400, 2500, 0.01) + lp(noise(d), 160) * 1.2
    save("roll_rough", loopify(grit), 0.75)
    # Holz: dumpf, mit Brett-Fugen
    wood = bp(noise(d), 90, 420) * 1.6 + ticks(d, 5.5, 4.0, 120, 900, 0.03, 0.15)
    save("roll_wood", loopify(wood), 0.75)
    # Metall: hell, leicht singend
    tt = t(d)
    ring = 0.15 * np.sin(2 * np.pi * 1320 * tt) * (0.5 + 0.5 * np.sin(2 * np.pi * 0.625 * tt)) + 0.1 * np.sin(2 * np.pi * 1985 * tt)
    metal = bp(noise(d), 700, 4200) * 0.9 + ring + ticks(d, 7, 1.6, 1500, 5000, 0.006)
    save("roll_metal", loopify(metal), 0.6)
    # weich (Gras, Schnee): leises Rascheln/Knirschen
    soft = bp(noise(d), 1200, 6000) * 0.5 * (0.5 + 0.5 * lp(np.abs(noise(d)), 12)) + ticks(d, 14, 0.8, 2000, 7000, 0.004, 0.8)
    save("roll_soft", loopify(soft), 0.45)


def effects():
    # Whoosh (Spin/Grab): gefiltertes Rauschen, das an- und abschwillt
    d = 0.42
    tt = t(d)
    x = noise(d)
    e = np.sin(np.pi * tt / d) ** 2
    hi = bp(x, 500, 2600) * e
    save("whoosh", hi, 0.55)
    # Wand-Treffer: dumpfer Schlag + kurzer Kratzer
    d = 0.35
    th = np.sin(2 * np.pi * 70 * t(d) * np.exp(-t(d) * 6)) * env(int(d * SR), 0.001, 0.08)
    sc = bp(noise(d), 900, 4000) * env(int(d * SR), 0.005, 0.12) * 0.5
    save("wallhit", th + sc, 0.85)
    # Landung Holz: hohler Klang
    d = 0.3
    n = int(d * SR)
    w = (np.sin(2 * np.pi * 160 * t(d)) + 0.6 * np.sin(2 * np.pi * 245 * t(d))) * env(n, 0.001, 0.07) + bp(noise(d), 200, 1500) * env(n, 0.001, 0.03) * 0.8
    save("land_wood", w, 0.85)
    # Landung Metall: Klong mit Nachklang
    d = 0.5
    n = int(d * SR)
    m = (np.sin(2 * np.pi * 410 * t(d)) + 0.7 * np.sin(2 * np.pi * 1130 * t(d)) + 0.4 * np.sin(2 * np.pi * 1720 * t(d))) * env(n, 0.001, 0.16)
    m += bp(noise(d), 800, 5000) * env(n, 0.001, 0.02)
    save("land_metal", m, 0.7)
    # Sturz 2: Körper + Brett klappert davon
    d = 0.9
    n = int(d * SR)
    body = lp(noise(d), 300) * env(n, 0.002, 0.09) * 3
    board = ticks(d, 11, 3.0, 300, 2500, 0.02, 0.5) * np.exp(-t(d) * 3.5)
    save("bail2", body + board, 0.9)
    # Sturz 3: Rutschen über den Boden
    d = 0.8
    n = int(d * SR)
    slide = bp(noise(d), 400, 3000) * np.exp(-t(d) * 3) * (0.4 + 0.6 * env(n, 0.01, 0.3))
    thud = lp(noise(d), 200) * env(n, 0.001, 0.06) * 3
    save("bail3", slide + thud, 0.85)


if __name__ == "__main__":
    roll_loops()
    effects()
