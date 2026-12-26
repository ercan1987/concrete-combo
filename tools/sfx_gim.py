#!/usr/bin/env python3
"""Soundeffekte für die Level-Gimmicks (Trampolin, Bumper, Zerbrechliches, Kanone, Glocke, Hupe, Tauben, Motor, Rohrpost, Zünder).
Baut auf den Bausteinen aus sfx3.py auf. Aufruf: python3 tools/sfx_gim.py → godot/assets/sfx/*.wav
"""
import numpy as np
import sfx3 as S
from sfx3 import T, nz, mix, modal, burst, bellnote, stereo_space, norm_save, SR, E

S.LEVEL.update({"boing": -15, "ding": -16, "smash": -14, "boom": -12, "bell": -14, "horn": -17, "flap": -20, "motor": -19,
                "tube": -16, "fuse": -15, "gate": -17, "fanloop": -24})


def s_boing(rng, i):
    d = 0.55
    t = T(d)
    f = 140 + 260 * np.exp(-t * 7) + 30 * np.sin(2 * np.pi * 9 * t) * np.exp(-t * 4)
    ph = 2 * np.pi * np.cumsum(f) / SR
    y = np.sin(ph) * np.exp(-t * 5.5) + 0.3 * np.sin(2 * ph) * np.exp(-t * 9)
    y += 0.4 * modal(d, [(95, 0.08, 1.0), (190, 0.05, 0.4)], rng=rng)
    return stereo_space(y.astype(np.float32) * (1 + 0.1 * i), 0.5, 0.15)


def s_ding(rng, i):
    f = [880, 1046.5, 1318.5][i % 3]
    y = bellnote(f, 0.45, 0.18, 1.4) + 0.5 * S.pad(bellnote(f * 2, 0.3, 0.08, 0.6), int(0.45 * SR))
    return stereo_space(y, 0.6, 0.2)


def s_smash(rng, i):
    d = 0.7
    n = int(d * SR)
    parts = [(burst(0.25, 1500, 12000, 0.06, rng), 0.0, 0.8), (S.thump(rng, 90, 0.2, 0.04), 0.0, 0.7)]
    for k in range(14):
        f = rng.uniform(2500, 7500)
        parts.append((modal(0.15, [(f, 0.03, 1.0), (f * 1.53, 0.02, 0.5)], rng=rng), rng.uniform(0.01, 0.35), rng.uniform(0.15, 0.4)))
    return stereo_space(mix(n, *parts), 0.6, 0.2)


def s_boom(rng, i):
    d = 1.3
    n = int(d * SR)
    t = T(d)
    low = np.sin(2 * np.pi * (45 + 60 * np.exp(-t * 9)) * t) * np.exp(-t * 3.5)
    y = mix(n, (low.astype(np.float32), 0, 1.0), (burst(0.6, 80, 3000, 0.18, rng), 0, 0.9), (burst(0.08, 2000, 9000, 0.02, rng), 0, 0.4))
    return stereo_space(y, 1.2, 0.35)


def s_bell(rng, i):
    n = int(2.2 * SR)
    y = bellnote(523.25, 2.2, 0.9, 1.6) + 0.6 * S.pad(bellnote(659.25, 2.0, 0.7, 1.0), n) + 0.4 * S.pad(bellnote(783.99, 1.8, 0.6, 0.8), n)
    return stereo_space(y, 1.4, 0.35)


def s_horn(rng, i):
    d = 0.5
    t = T(d)
    f0 = 330 if i == 0 else 392
    y = sum(np.sign(np.sin(2 * np.pi * f * t)) * a for f, a in [(f0, 0.5), (f0 * 1.26, 0.4)])
    y = E.eq(y.astype(np.float32), ("lp", 2500), ("hp", 200))
    env = np.minimum(1, t / 0.02) * np.minimum(1, (d - t) / 0.06)
    return stereo_space(y * env, 0.4, 0.1)


def s_flap(rng, i):
    d = 0.8
    n = int(d * SR)
    parts = []
    for k in range(10):
        parts.append((burst(0.05, 300, 2500, 0.015, rng), k * 0.06 + rng.uniform(0, 0.03), rng.uniform(0.4, 0.9)))
    return stereo_space(mix(n, *parts), 0.4, 0.1)


def s_motor(rng, i):
    d = 1.0
    t = T(d)
    f = 48
    y = sum(np.sin(2 * np.pi * f * h * t + rng.uniform(0, 6)) / h for h in range(1, 9))
    y = y * (0.75 + 0.25 * np.sin(2 * np.pi * f / 2 * t))
    y = E.eq(y.astype(np.float32), ("lp", 1600))
    return np.stack([y, y], 1) * 0.6


def s_tube(rng, i):
    d = 0.9
    t = T(d)
    x = nz(d, rng)
    y = E.eq(x, ("bp", 1200, 0.7)) * np.sin(np.pi * t / d) ** 2
    y += 0.4 * np.sin(2 * np.pi * (200 + 700 * t / d) * t) * np.sin(np.pi * t / d)
    return stereo_space(y.astype(np.float32), 0.6, 0.2)


def s_fuse(rng, i):
    d = 1.0
    n = int(d * SR)
    hiss = E.eq(nz(0.6, rng), ("hp", 3000)) * np.linspace(0.2, 1, int(0.6 * SR))
    return stereo_space(mix(n, (hiss.astype(np.float32), 0, 0.4), (s_boom(rng, 0)[:, 0], 0.55, 0.6)), 0.8, 0.2)


def s_gate(rng, i):
    y = bellnote(1567.98, 0.35, 0.12, 1.0) + 0.6 * S.pad(bellnote(2093.0, 0.3, 0.1, 0.8), int(0.35 * SR))
    return stereo_space(y, 0.5, 0.15)


def s_fanloop(rng, i):
    d = 2.0
    x = nz(d, rng)
    y = E.eq(x, ("lp", 900)) + 0.3 * np.sin(2 * np.pi * 110 * T(d))
    k = int(0.05 * SR)
    y[:k] *= np.linspace(0, 1, k); y[-k:] *= np.linspace(1, 0, k)
    return np.stack([y, y], 1).astype(np.float32) * 0.5


if __name__ == "__main__":
    S.variants("boing", s_boing, 3)
    S.variants("ding", s_ding, 3)
    S.variants("smash", s_smash, 3)
    S.variants("boom", s_boom, 1)
    S.variants("bell", s_bell, 1)
    S.variants("horn", s_horn, 2)
    S.variants("flap", s_flap, 2)
    S.variants("motor", s_motor, 1)
    S.variants("tube", s_tube, 1)
    S.variants("fuse", s_fuse, 1)
    S.variants("gate", s_gate, 1)
