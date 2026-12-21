#!/usr/bin/env python3
"""Soundeffekte v3: physikalisch modellierte Skate-Geräusche (Modal-Resonatoren für Brett, Achsen, Rampen)
plus echte CC0-Schlagzeug-Aufnahmen als Körper-Schicht. Mehrere Varianten je Effekt (name, name_2, name_3 …),
das Spiel wählt zufällig. Aufruf: python3 tools/sfx3.py → godot/assets/sfx/*.wav
"""
import os, sys
import numpy as np
import soundfile as sf
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "music"))
import engine as E

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "godot", "assets", "sfx")
R = np.random.default_rng(42)
PR = E.Rng(42).r


def T(d):
    return np.arange(int(d * SR)) / SR


def nz(d, rng=None):
    return (rng or R).standard_normal(int(d * SR)).astype(np.float32)


def pad(x, n):
    return np.pad(x, ((0, max(0, n - len(x))),) + (((0, 0),) if x.ndim == 2 else ()))[:n]


def mix(n, *parts):
    """parts: (Signal, Startzeit, Gain)"""
    st = any(p[0].ndim == 2 for p in parts)
    y = np.zeros((n, 2) if st else n, np.float32)
    for x, t0, g in parts:
        if st and x.ndim == 1:
            x = np.stack([x, x], 1) * 0.7071
        i = int(t0 * SR)
        if i >= n:
            continue
        e = min(n, i + len(x))
        y[i:e] += x[: e - i] * g
    return y


def modal(d, modes, strike=0.0008, rng=None, jitter=0.02):
    """modes: [(Frequenz, Abklingzeit, Amplitude)] – Resonatorbank, angeregt durch kurzen Impuls"""
    rng = rng or R
    t = T(d)
    y = np.zeros(len(t), np.float32)
    for f, dc, a in modes:
        f *= 1 + rng.uniform(-jitter, jitter)
        y += a * np.exp(-t / dc) * np.sin(2 * np.pi * f * t + rng.uniform(0, 6.28))
    # Anschlag: weiches Einschwingen gegen Klicks
    k = max(2, int(strike * SR))
    y[:k] *= np.linspace(0, 1, k)
    return y


def burst(d, lo, hi, dec, rng=None, att=0.0004):
    x = nz(d, rng)
    x = E.eq(x, ("hp", lo, 2), ("lp", hi, 2))
    t = T(d)
    env = np.exp(-t / dec)
    k = max(2, int(att * SR)); env[:k] *= np.linspace(0, 1, k)
    return (x * env).astype(np.float32)


# Ziel-Lautheit (lautestes 50-ms-Fenster, dB) – bestimmt die Balance der Effekte untereinander
LEVEL = {"pop": -15, "land": -14, "land_wood": -14, "land_metal": -15, "flick": -21, "trick": -22, "bail": -12, "bail2": -12,
         "bail3": -12, "bump": -19, "wallhit": -13, "whoosh": -21, "splash": -14, "collect": -17, "goal": -13, "cash": -16,
         "special": -14, "ui": -23, "buy": -16, "deny": -20, "bank": -15, "chime": -16, "jet": -12, "cheer": -15, "siren": -12,
         "roll": -30.0, "grind": -21.0}


def loud(x):
    m = x.mean(1) if x.ndim == 2 else x
    m = E.eq(m, ("hp", 120))
    w = min(len(m), int(0.05 * SR))
    e = np.convolve(m ** 2, np.ones(w) / w, "valid")
    return 10 * np.log10(e.max() + 1e-12)


def norm_save(name, y, peak=0.97, lufs=None):
    y = np.asarray(y, np.float32)
    y = E.fade(y, 0, min(len(y), int(0.01 * SR)))
    key = name.split("_")[0].rstrip("0123456789") if not name.startswith(("land_", "bail")) else name.rstrip("_0123456789")
    if name.startswith("bank"):
        key = "bank"
    tgt = LEVEL.get(key, LEVEL.get(name.split("_")[0], -16))
    y = y * 10 ** ((tgt - loud(y)) / 20)
    m = np.abs(y).max()
    if m > peak:
        y = E.limit(y, peak) if y.ndim == 2 or True else y
    if y.ndim == 1:
        sf.write(os.path.join(OUT, name + ".wav"), y, SR, subtype="PCM_16")
    else:
        sf.write(os.path.join(OUT, name + ".wav"), y, SR, subtype="PCM_16")
    print("%-14s %.2fs %s" % (name, len(y) / SR, "stereo" if y.ndim == 2 else "mono"))


def variants(name, fn, n, **kw):
    for i in range(n):
        rng = np.random.default_rng(1000 + i * 17 + hash(name) % 997)
        y = fn(rng, i, **kw)
        norm_save(name if i == 0 else "%s_%d" % (name, i + 1), y)


# ------------------------------------------------------------ Bausteine Skateboard
def deck(rng, d=0.18, hard=1.0):
    """Ahorn-Deck: hölzerne Moden"""
    return modal(d, [(190, 0.035, 0.7), (415, 0.03, 1.0), (780, 0.022, 0.8), (1260, 0.016, 0.6), (2050, 0.01, 0.45 * hard),
                     (3300, 0.006, 0.3 * hard)], rng=rng, jitter=0.04)


def trucks(rng, d=0.12, amt=1.0):
    """Achsen/Kugellager: kurzes metallisches Scheppern"""
    return modal(d, [(1830, 0.03, 0.5), (2710, 0.022, 0.45), (3920, 0.016, 0.35), (5180, 0.01, 0.25), (6900, 0.006, 0.2)],
                 rng=rng, jitter=0.03) * amt


def concrete_tick(rng, d=0.05):
    return burst(d, 1500, 9000, 0.004, rng)


def thump(rng, freq=70, d=0.25, dec=0.06):
    t = T(d)
    f = freq * (1 + 0.8 * np.exp(-t * 40))
    y = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / dec)
    return y.astype(np.float32)


def kick_layer(rng, vel=0.8, tune=-4):
    x = E.drum_hit("kick", vel, PR, tune)[:, 0]
    return E.eq(x, ("lp", 1800), ("hp", 35))


def tom_layer(rng, vel=0.7, tune=-6, part="tom2"):
    x = E.drum_hit(part, vel, PR, tune)[:, 0]
    return E.eq(x, ("lp", 2500))


# ------------------------------------------------------------ Effekte
def s_pop(rng, i):
    """Ollie: Tail knallt auf den Boden – scharfer Holz-Knall, Beton-Tick, Achsen-Scheppern"""
    n = int(0.3 * SR)
    return mix(n,
               (deck(rng, 0.2, 1.2), 0, 1.0),
               (concrete_tick(rng), 0, 0.9),
               (trucks(rng, 0.14, 0.6), 0.002, 0.7),
               (thump(rng, 95, 0.12, 0.02), 0, 0.5),
               (burst(0.08, 200, 1200, 0.012, rng), 0.0, 0.5))


def s_land(rng, i, surface="concrete"):
    """Landung: vier Rollen + Achsen schlagen auf, Brett federt"""
    n = int(0.45 * SR)
    parts = [(kick_layer(rng, 0.75, -5 + rng.uniform(-1, 1)), 0, 0.9),
             (deck(rng, 0.2, 0.8), 0.001, 0.75),
             (trucks(rng, 0.16, 1.0), 0.0015, 0.55),
             (trucks(rng, 0.12, 0.7), 0.009 + rng.uniform(0, 0.01), 0.4),  # zweite Achse knapp danach
             (burst(0.12, 150, 2500, 0.02, rng), 0.0, 0.6),
             (concrete_tick(rng), 0.0, 0.35)]
    if surface == "wood":
        parts = [(kick_layer(rng, 0.7, -2), 0, 0.6),
                 (modal(0.4, [(105, 0.12, 1.0), (180, 0.09, 0.8), (262, 0.07, 0.6), (410, 0.05, 0.4), (690, 0.03, 0.3)], rng=rng), 0, 1.0),
                 (deck(rng, 0.2, 0.7), 0.001, 0.5), (trucks(rng, 0.12, 0.8), 0.002, 0.4),
                 (burst(0.1, 120, 1500, 0.025, rng), 0, 0.5)]
    if surface == "metal":
        parts = [(kick_layer(rng, 0.6, 0), 0, 0.5),
                 (modal(0.9, [(312, 0.35, 0.8), (587, 0.28, 0.7), (1043, 0.22, 0.6), (1611, 0.18, 0.5), (2390, 0.12, 0.4),
                               (3150, 0.08, 0.3)], rng=rng, jitter=0.05), 0, 0.9),
                 (trucks(rng, 0.16, 1.0), 0.001, 0.6), (burst(0.06, 800, 9000, 0.008, rng), 0, 0.4)]
        n = int(0.9 * SR)
    return mix(n, *parts)


def s_flick(rng, i):
    """Kickflip: Schuh streift das Griptape (Ratsch) + Luftzug des drehenden Bretts"""
    n = int(0.32 * SR)
    sc = burst(0.06, 2500, 11000, 0.02, rng) * (1 + 0.6 * np.sin(2 * np.pi * 180 * T(0.06)))
    t = T(0.3)
    w = E.eq(nz(0.3, rng), ("bp", 900, 0.8)) * np.sin(np.pi * np.clip(t / 0.28, 0, 1)) ** 2
    am = 0.6 + 0.4 * np.sin(2 * np.pi * (14 + 6 * i) * t)  # Brett dreht sich
    return mix(n, (sc, 0, 0.9), (w * am, 0.02, 0.35))


def s_trick(rng, i):
    """Trick erkannt: kurzer, heller, musikalischer Klick"""
    t = T(0.18)
    y = np.sin(2 * np.pi * 1568 * t) * np.exp(-t / 0.05) + 0.5 * np.sin(2 * np.pi * 2349 * t) * np.exp(-t / 0.035)
    return mix(int(0.2 * SR), (y.astype(np.float32), 0, 0.7), (burst(0.02, 4000, 12000, 0.003, rng), 0, 0.3))


def s_bail(rng, i):
    """Sturz: Körper schlägt auf, Brett klappert weg, Schürfen"""
    d = 1.1
    n = int(d * SR)
    parts = [(tom_layer(rng, 0.9, -9 + rng.uniform(-2, 2)), 0, 0.9), (kick_layer(rng, 0.9, -7), 0, 0.8),
             (burst(0.5, 300, 3500, 0.12, rng) * 0.6, 0.03, 0.5)]
    # Brett hüpft weg: immer kürzere, leisere Schläge
    tt = 0.05 + rng.uniform(0, 0.04); g = 0.9
    for k in range(6):
        parts.append((deck(rng, 0.15, 1.0), tt, g))
        parts.append((trucks(rng, 0.1, 0.8), tt + 0.002, g * 0.6))
        tt += 0.13 * (0.75 ** k) + rng.uniform(0, 0.03); g *= 0.68
    if i == 2:  # rutscht über den Boden
        parts.append((burst(0.7, 400, 5000, 0.25, rng), 0.04, 0.5))
    return mix(n, *parts)


def s_bump(rng, i):
    n = int(0.25 * SR)
    return mix(n, (kick_layer(rng, 0.5, 2), 0, 0.6), (deck(rng, 0.12, 0.6), 0, 0.6), (trucks(rng, 0.08, 0.5), 0.002, 0.3))


def s_wallhit(rng, i):
    n = int(0.5 * SR)
    return mix(n, (tom_layer(rng, 0.85, -8), 0, 0.9), (kick_layer(rng, 0.8, -6), 0, 0.6), (deck(rng, 0.2, 1.0), 0.004, 0.7),
               (trucks(rng, 0.15, 1.0), 0.006, 0.5), (burst(0.25, 600, 4000, 0.06, rng), 0.01, 0.35))


def s_whoosh(rng, i):
    d = 0.5; t = T(d)
    x = nz(d, rng)
    # Bandpass gleitet hoch und runter (Doppler-artig), stereo leicht versetzt
    out = []
    for ch in range(2):
        seg = []
        hop = 512
        for k in range(0, len(x), hop):
            pos = k / len(x)
            fc = 500 + 2200 * np.sin(np.pi * pos)
            seg.append(E.eq(x[k:k + hop + 256], ("bp", fc, 1.2))[:hop])
        y = np.concatenate(seg)[: len(x)]
        y *= np.sin(np.pi * np.clip((t - ch * 0.01) / d, 0, 1)) ** 2.5
        out.append(y)
    return np.stack(out, 1)


def s_splash(rng, i):
    d = 1.4; n = int(d * SR); t = T(d)
    body = burst(d, 200, 6000, 0.18, rng) * 1.2
    parts = [(body, 0, 1.0), (thump(rng, 60, 0.4, 0.08), 0, 0.8)]
    for k in range(40):  # Blasen: kurze aufwärts gleitende Sinus-Chirps
        f0 = rng.uniform(300, 1400); dd = rng.uniform(0.02, 0.06)
        tt = T(dd); f = f0 * (1 + 2.5 * tt / dd)
        b = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * tt / dd)
        parts.append((b.astype(np.float32), rng.uniform(0.05, 1.1), 0.18 * np.exp(-k / 25)))
    return mix(n, *parts)


def bellnote(f, d, dec=0.6, bright=1.0):
    t = T(d)
    y = (np.sin(2 * np.pi * f * t + bright * 1.2 * np.sin(2 * np.pi * f * 2.0 * t) * np.exp(-t * 6)) * np.exp(-t / dec)
         + 0.25 * np.sin(2 * np.pi * f * 3.01 * t) * np.exp(-t / (dec * 0.4)))
    k = int(0.002 * SR); y[:k] *= np.linspace(0, 1, k)
    return y.astype(np.float32)


def stereo_space(y, decay=0.9, wet=0.25):
    return E.stereo(y) * 0.7071 + E.reverb(y, decay, 0.01, 8000) * wet


def s_collect(rng, i):
    f = [1318.5, 1975.5]
    n = int(0.6 * SR)
    y = mix(n, (bellnote(f[0], 0.5, 0.2), 0, 0.8), (bellnote(f[1], 0.5, 0.25), 0.055, 0.8),
            (burst(0.05, 6000, 14000, 0.01, rng), 0.055, 0.25))
    return stereo_space(y, 0.7, 0.3)


def s_goal(rng, i):
    """Ziel geschafft: aufsteigendes Arpeggio, Akkord-Schimmer, echtes Becken"""
    notes = [523.25, 659.25, 783.99, 1046.5]
    n = int(1.8 * SR)
    parts = [(bellnote(f, 1.4, 0.5), k * 0.07, 0.7) for k, f in enumerate(notes)]
    parts += [(E.rhodes_note(m, 1.0, 0.8, PR)[:, 0], 0.28, 0.5) for m in (60, 64, 67, 72)]
    cr = E.drum_hit("crash", 0.75, PR)[:, 0]
    parts.append((E.eq(cr, ("hp", 2000)), 0.28, 0.25))
    y = mix(n, *parts)
    return stereo_space(y, 1.2, 0.3)


def s_cash(rng, i):
    n = int(0.8 * SR)
    coins = [(modal(0.4, [(f, 0.12, 1.0), (f * 2.76, 0.06, 0.6), (f * 5.4, 0.03, 0.4)], rng=rng), k * 0.035, 0.5)
             for k, f in enumerate([2600, 3100, 2850, 3400])]
    y = mix(n, (burst(0.05, 800, 6000, 0.01, rng), 0, 0.6), *coins, (bellnote(1760, 0.7, 0.3), 0.1, 0.6), (bellnote(2637, 0.7, 0.3), 0.16, 0.5))
    return stereo_space(y, 0.6, 0.2)


def s_special(rng, i):
    """Special-Leiste voll: aufsteigender Schimmer mit Whoosh"""
    d = 1.0; t = T(d); n = int(d * SR)
    f = 220 * 2 ** (3 * np.clip(t / 0.6, 0, 1))
    saw = sum(np.sin(2 * np.pi * np.cumsum(f * k) / SR) / k for k in range(1, 6)).astype(np.float32)
    saw = E.eq(saw, ("lp", 5000)) * np.sin(np.pi * np.clip(t / d, 0, 1)) ** 1.5
    sh = [(bellnote(f0, 0.6, 0.25), 0.45 + k * 0.05, 0.4) for k, f0 in enumerate([1046.5, 1318.5, 1568, 2093])]
    y = mix(n, (saw * 0.35, 0, 1.0), (s_whoosh(rng, 0)[:, 0], 0.1, 0.5), *sh)
    return stereo_space(y, 1.0, 0.3)


def s_ui(rng, i):
    n = int(0.07 * SR)
    y = modal(0.07, [(2200, 0.012, 1.0), (3500, 0.008, 0.5), (900, 0.01, 0.3)], rng=rng)
    return y[:n]


def s_buy(rng, i):
    n = int(0.6 * SR)
    y = mix(n, (bellnote(880, 0.4, 0.15), 0, 0.7), (bellnote(1318.5, 0.5, 0.25), 0.08, 0.7), (s_cash(rng, 0)[:, 0], 0.0, 0.35))
    return y


def s_deny(rng, i):
    t = T(0.28)
    f = np.where(t < 0.12, 196, 155.6)
    y = sum(np.sin(2 * np.pi * np.cumsum(f * k) / SR) / k for k in (1, 2, 3, 4))
    y = E.eq(y.astype(np.float32), ("lp", 2200)) * np.minimum(1, (0.28 - t) / 0.05) * np.minimum(1, t / 0.003)
    return y.astype(np.float32) * 0.6


def s_bank(rng, i):
    """Combo gebankt: je höher die Stufe, desto höher und reicher"""
    base = [523.25, 587.33, 659.25, 783.99, 880.0][i]
    n = int((0.7 + 0.15 * i) * SR)
    parts = [(bellnote(base * r, 0.8, 0.35), k * 0.045, 0.7) for k, r in enumerate([1, 1.25, 1.5, 2][: 2 + min(2, i)])]
    if i >= 2:
        parts.append((E.eq(E.drum_hit("bell", 0.6, PR)[:, 0], ("hp", 1500)), 0.0, 0.25 + 0.05 * i))
    if i >= 3:
        parts.append((s_cash(rng, 0)[:, 0], 0.05, 0.3))
    return stereo_space(mix(n, *parts), 0.8, 0.25)


def s_chime(rng, i):
    n = int(0.9 * SR)
    y = mix(n, (bellnote(1567.98, 0.8, 0.4), 0, 0.7), (bellnote(2349.3, 0.8, 0.35), 0.09, 0.6))
    return stereo_space(y, 0.9, 0.3)


def s_jet(rng, i):
    d = 1.2; t = T(d)
    x = nz(d, rng)
    roar = E.eq(x, ("bp", 700, 0.7)) * 0.8 + E.eq(x, ("lp", 200)) * 1.2 + E.eq(x, ("bp", 3000, 1.0)) * 0.4
    env = np.minimum(1, t / 0.08) * np.exp(-np.maximum(0, t - 0.5) / 0.35)
    return E.stereo((roar * env).astype(np.float32)) * 0.7 + E.reverb(roar * env, 0.8, 0.01, 6000) * 0.1


def s_cheer(rng, i):
    """Publikum: viele Stimmen ('Yeah!/Woo!') mit Formanten + Applaus, stereo verteilt"""
    d = 2.4; n = int(d * SR); t = T(d)
    L = np.zeros(n, np.float32); Rr = np.zeros(n, np.float32)
    vowels = [(730, 1090, 2440), (530, 1840, 2480), (300, 870, 2240), (660, 1720, 2410)]
    for v in range(70):
        st = rng.uniform(0, 0.35); dur = rng.uniform(0.5, 1.6)
        tt = T(dur)
        f0 = rng.uniform(110, 320) * (1 + 0.25 * np.sin(np.pi * tt / dur)) * (1 + 0.01 * np.sin(2 * np.pi * 5.5 * tt))
        src = np.zeros(len(tt), np.float32)
        ph = np.cumsum(f0) / SR
        src = (2 * (ph % 1) - 1).astype(np.float32) + nz(dur, rng) * 0.3
        fo = vowels[rng.integers(0, 4)]
        y = sum(E.eq(src, ("bp", f, 6.0)) * a for f, a in zip(fo, (1.0, 0.7, 0.35)))
        env = np.sin(np.pi * np.clip(tt / dur, 0, 1)) ** 0.7
        y = y * env * rng.uniform(0.3, 1.0)
        p = rng.uniform(-1, 1)
        i0 = int(st * SR); e = min(n, i0 + len(y))
        L[i0:e] += y[: e - i0] * (1 - p) * 0.5; Rr[i0:e] += y[: e - i0] * (1 + p) * 0.5
    # Applaus: viele kurze Klatscher
    for k in range(700):
        ti = rng.uniform(0.0, d - 0.1)
        c = burst(0.03, 700, 5000, rng.uniform(0.004, 0.009), rng) * rng.uniform(0.2, 1.0) * np.exp(-ti / 1.6)
        p = rng.uniform(-1, 1); i0 = int(ti * SR); e = min(n, i0 + len(c))
        L[i0:e] += c[: e - i0] * (1 - p) * 0.3; Rr[i0:e] += c[: e - i0] * (1 + p) * 0.3
    y = np.stack([L, Rr], 1)
    y *= np.minimum(1, (d - t) / 0.8)[:, None]
    return y + E.reverb(y, 1.4, 0.02, 7000) * 0.25


def s_siren(rng, i):
    d = 3.0; t = T(d)
    f = 650 + 350 * (0.5 + 0.5 * np.sin(2 * np.pi * 0.5 * t - np.pi / 2))
    y = sum(np.sin(2 * np.pi * np.cumsum(f * k) / SR) / k ** 1.3 for k in range(1, 7)).astype(np.float32)
    y = E.eq(y, ("bp", 1100, 0.5)) * np.minimum(1, t / 0.2) * np.minimum(1, (d - t) / 0.4)
    return stereo_space(y * 0.5, 1.6, 0.35)


# ------------------------------------------------------------ Schleifen
def loopify(x, xf=0.15):
    k = int(xf * SR)
    a = x[:k]; b = x[-k:]
    w = np.linspace(0, 1, k)
    if x.ndim == 2:
        w = w[:, None]
    body = x[k:-k] if len(x) > 2 * k else x
    head = b * (1 - w) + a * w
    return np.concatenate([head, body[: len(body)]]).astype(np.float32)[: len(x) - k]


def roll_loop(kind, rng):
    """Rollgeräusch: Urethan-Rollen auf Untergrund – Grundrauschen, Lager-Surren, Fugen-Klacks"""
    d = 3.2; t = T(d)
    x = nz(d, rng)
    rumble = E.eq(x, ("lp", 220, 2)) * 1.4 + E.eq(x, ("bp", 450, 0.7)) * 0.6
    grain_env = 0.6 + 0.4 * E.eq(np.abs(nz(d, rng)), ("lp", 25))
    bearing = (np.sin(2 * np.pi * 620 * t) * 0.012 + np.sin(2 * np.pi * 1240 * t) * 0.006) * (1 + 0.3 * np.sin(2 * np.pi * 3 * t))
    if kind == "smooth":
        y = rumble * 0.9 + E.eq(x, ("bp", 1500, 0.7)) * 0.12 * grain_env + bearing
        ticks = 0
    elif kind == "rough":
        y = rumble * 1.1 + E.eq(x, ("bp", 1800, 0.6)) * 0.5 * grain_env ** 2 + bearing
        ticks = 14
    elif kind == "wood":
        y = E.eq(rumble, ("peak", 140, 2.0, 8), ("peak", 260, 2.0, 5)) * 0.9 + bearing
        ticks = 0
        # Brett-Fugen in regelmäßigen Abständen
        for k in range(8):
            tt = k * d / 8
            y = y + pad(np.concatenate([np.zeros(int(tt * SR), np.float32), modal(0.12, [(140, 0.04, 1), (260, 0.03, 0.6), (520, 0.02, 0.3)], rng=rng) * 0.25]), len(y))
            y = y + pad(np.concatenate([np.zeros(int((tt + 0.045) * SR), np.float32), modal(0.12, [(150, 0.04, 1), (280, 0.03, 0.6)], rng=rng) * 0.2]), len(y))
    elif kind == "metal":
        y = rumble * 0.6 + E.eq(x, ("bp", 1200, 3.0)) * 0.25 + E.eq(x, ("bp", 2650, 4.0)) * 0.18 + bearing * 2
        y = y + 0.03 * np.sin(2 * np.pi * 1330 * t) * (0.6 + 0.4 * np.sin(2 * np.pi * 0.62 * t))
        ticks = 6
    else:  # soft
        y = E.eq(x, ("bp", 2500, 0.5)) * 0.35 * grain_env ** 3 + E.eq(x, ("lp", 300)) * 0.4
        ticks = 22
    for k in range(ticks):
        tt = rng.uniform(0, d - 0.05)
        c = concrete_tick(rng, 0.03) * rng.uniform(0.15, 0.5) if kind != "metal" else trucks(rng, 0.05, 0.3)
        i0 = int(tt * SR); y[i0:i0 + len(c)] += c[: len(y) - i0]
    return loopify(y.astype(np.float32))


def grind_loop(rng):
    """Metall-auf-Metall-Kratzen: Rauschen durch resonante Kammfilter + unregelmäßiges Rattern"""
    d = 3.0; t = T(d)
    x = nz(d, rng)
    grit = E.eq(x, ("bp", 2400, 0.6)) * (0.5 + 0.5 * E.eq(np.abs(nz(d, rng)), ("lp", 40)))
    ring = sum(E.eq(x, ("bp", f, 18.0)) * a for f, a in [(1430, 1.0), (2210, 0.8), (3380, 0.6), (4870, 0.45), (6120, 0.3)])
    ring = ring * (0.7 + 0.3 * np.sin(2 * np.pi * 2.3 * t + 1) * np.sin(2 * np.pi * 0.7 * t))
    chatter = np.zeros(len(t), np.float32)
    for k in range(int(d * 22)):
        c = trucks(rng, 0.05, 0.4)
        i0 = int(rng.uniform(0, d - 0.06) * SR); chatter[i0:i0 + len(c)] += c[: len(chatter) - i0]
    low = E.eq(x, ("lp", 300)) * 0.5
    y = grit * 0.55 + ring * 2.2 + chatter * 0.6 + low
    st = np.stack([y, np.roll(y, int(0.006 * SR))], 1)
    return loopify(st.astype(np.float32))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    variants("pop", s_pop, 4)
    variants("land", s_land, 4)
    variants("land_wood", lambda r, i: s_land(r, i, "wood"), 3)
    variants("land_metal", lambda r, i: s_land(r, i, "metal"), 3)
    variants("flick", s_flick, 3)
    variants("trick", s_trick, 1)
    variants("bail", s_bail, 1)
    norm_save("bail2", s_bail(np.random.default_rng(77), 1))
    norm_save("bail3", s_bail(np.random.default_rng(78), 2))
    variants("bump", s_bump, 3)
    variants("wallhit", s_wallhit, 3)
    variants("whoosh", s_whoosh, 3)
    variants("splash", s_splash, 1)
    variants("collect", s_collect, 1)
    variants("goal", s_goal, 1)
    variants("cash", s_cash, 1)
    variants("special", s_special, 1)
    variants("ui", s_ui, 1)
    variants("buy", s_buy, 1)
    variants("deny", s_deny, 1)
    for k in range(5):
        norm_save("bank%d" % (k + 1), s_bank(np.random.default_rng(300 + k), k))
    variants("chime", s_chime, 1)
    variants("jet", s_jet, 1)
    variants("cheer", s_cheer, 1)
    variants("siren", s_siren, 1)
    for k in ("smooth", "rough", "wood", "metal", "soft"):
        norm_save("roll_" + k, roll_loop(k, np.random.default_rng(500 + len(k))), 0.7)
    norm_save("roll_loop", roll_loop("smooth", np.random.default_rng(600)), 0.7)
    norm_save("grind_loop", grind_loop(np.random.default_rng(700)), 0.8)
