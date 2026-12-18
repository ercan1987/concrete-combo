#!/usr/bin/env python3
"""Neue Bodentexturen (Version 2): größer (bis 512 px), kachelbar, mit Farbverläufen mit Farbverschiebung
(Schatten kühler, Lichter wärmer), großflächiger Variation gegen das Kachelmuster, Fugen, Rissen, Flecken,
Moos, Grashalmen, Kieseln usw.

Aufruf: python3 tools/bake_materials2.py  → godot/assets/art/materials/*.png
Vorschau: python3 tools/bake_materials2.py --preview  → /tmp/materials_preview.png
"""
import os
import sys
import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "godot/assets/art/materials")
rng_global = np.random.default_rng(1234)


# ---------------- Werkzeuge ----------------
def tnoise(n, cells, seed):
    """Kachelbare Wertrauschen-Fläche n×n mit cells×cells Gitterpunkten (Werte 0..1)."""
    r = np.random.default_rng(seed).random((cells, cells))
    t = np.arange(n) * cells / n
    i0 = np.floor(t).astype(int)
    f = t - i0
    f = f * f * (3 - 2 * f)
    i1 = (i0 + 1) % cells
    i0 = i0 % cells
    a = r[np.ix_(i0, i0)]; b = r[np.ix_(i0, i1)]; c = r[np.ix_(i1, i0)]; d = r[np.ix_(i1, i1)]
    fx = f[None, :]; fy = f[:, None]
    return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy


def fbm(n, base, octaves, seed, gain=0.5):
    v = np.zeros((n, n)); a = 1.0; s = 0.0; c = base
    for o in range(octaves):
        if c > n: break
        v += a * tnoise(n, c, seed + o * 17); s += a; a *= gain; c *= 2
    return v / s


def ramp(v, stops):
    """v (0..1) → Farbe über Farbstopps [(pos, (r,g,b)), ...]."""
    v = np.clip(v, 0, 1)
    out = np.zeros(v.shape + (3,))
    pos = [p for p, _ in stops]
    cols = np.array([c for _, c in stops], dtype=float)
    for ch in range(3):
        out[..., ch] = np.interp(v, pos, cols[:, ch])
    return out


def hexc(h):
    h = h.lstrip("#"); return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def speck(n, density, seed):
    return np.random.default_rng(seed).random((n, n)) < density


def cracks(n, count, seed, length=(30, 120)):
    """Haarrisse als Zufallswege (kachelbar). Rückgabe: Maske."""
    m = np.zeros((n, n), bool)
    r = np.random.default_rng(seed)
    for _ in range(count):
        x, y = r.integers(0, n, 2)
        a = r.random() * 6.283
        for _ in range(r.integers(*length)):
            a += r.normal(0, 0.35)
            x = (x + np.cos(a)) % n; y = (y + np.sin(a)) % n
            m[int(y), int(x)] = True
            if r.random() < 0.02:  # Verästelung
                a += r.choice([-1.2, 1.2])
    return m


def shift(m, dx, dy):
    return np.roll(np.roll(m, dy, 0), dx, 1)


BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0 - 0.5


def pixelize(rgb, colors=16, dith=10.0):
    """Pixel-Art-Look: leichtes geordnetes Dithering, dann auf wenige Farben reduzieren (klare Flächen statt weicher Verläufe)."""
    n0, n1 = rgb.shape[:2]
    b = np.tile(BAYER, (n0 // 4 + 1, n1 // 4 + 1))[:n0, :n1]
    rgb = rgb + b[..., None] * dith
    im = Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8), "RGB")
    return im.quantize(colors=colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")


PALN = {"grass": 22, "pavers": 22, "gravel": 18, "tiles": 14, "planks": 16, "wood": 16, "metal": 16, "water": 10, "lava": 10, "void": 4, "convE": 6}


def save(name, rgb):
    im = pixelize(rgb, PALN.get(name, 14))
    im.save(os.path.join(OUT, name + ".png"))
    return im


def dither(n, seed, amp=6):
    return (np.random.default_rng(seed).random((n, n)) - 0.5) * amp


# ---------------- Materialien ----------------
def concrete(n=512, seed=1, stops=None, joint=128):
    low = fbm(n, 3, 3, seed)
    mid = fbm(n, 24, 3, seed + 5)
    v = 0.5 + (low - 0.5) * 0.28 + (mid - 0.5) * 0.16
    stain = fbm(n, 6, 4, seed + 9)
    v -= np.clip(stain - 0.66, 0, 1) * 0.7
    grain = fbm(n, 128, 2, seed + 13)
    v += (grain - 0.5) * 0.16 + dither(n, seed, 0.07)
    sp = speck(n, 0.015, seed + 3); v[sp] -= 0.12
    sp2 = speck(n, 0.01, seed + 4); v[sp2] += 0.09
    cr = cracks(n, 7, seed + 11)
    v[cr] -= 0.28; v[shift(cr, 0, 1) & ~cr] += 0.06
    yy, xx = np.mgrid[0:n, 0:n]
    j = (xx % joint == 0) | (yy % joint == 0)
    jl = ((xx % joint == 1) | (yy % joint == 1)) & ~j
    v[j] -= 0.3; v[jl] += 0.07
    stops = stops or [(0, hexc("3b3d52")), (0.35, hexc("5f6073")), (0.6, hexc("7e7c8a")), (0.85, hexc("9a96a0")), (1, hexc("b3ada9"))]
    return ramp(v, stops)


def smooth(n=512, seed=21):
    return concrete(n, seed, [(0, hexc("4a4f66")), (0.35, hexc("7a7d92")), (0.6, hexc("9c9cae")), (0.85, hexc("b7b4c0")), (1, hexc("d2ccc6"))], joint=256)


def asphalt(n=512, seed=31):
    low = fbm(n, 4, 3, seed)
    v = 0.42 + (low - 0.5) * 0.3 + dither(n, seed, 0.1)
    # Ausbesserungen (rechteckige Flicken)
    r = np.random.default_rng(seed)
    for _ in range(5):
        x, y = r.integers(0, n, 2); w, h = r.integers(40, 140, 2)
        ys = (np.arange(y, y + h) % n)[:, None]; xs = (np.arange(x, x + w) % n)[None, :]
        v[ys, xs] -= 0.07
    agg = speck(n, 0.06, seed + 1); v[agg] += 0.16
    agg2 = speck(n, 0.05, seed + 2); v[agg2] -= 0.12
    cr = cracks(n, 9, seed + 7, (40, 160))
    tar = cr | shift(cr, 1, 0)
    v[tar] = 0.12
    return ramp(v, [(0, hexc("1d1e2c")), (0.3, hexc("33354a")), (0.5, hexc("45475c")), (0.7, hexc("5c5d70")), (1, hexc("8a8796"))])


def tiles(n=512, seed=41, S=32, a=("c9cad8", "b4b8cc"), grout="6f6f86"):
    yy, xx = np.mgrid[0:n, 0:n]
    tx, ty = xx // S, yy // S
    r = np.random.default_rng(seed).random((n // S + 1, n // S + 1))
    base = np.where(((tx + ty) % 2)[..., None] == 0, np.array(hexc(a[0]), float), np.array(hexc(a[1]), float))
    var = (r[ty, tx] - 0.5) * 14
    rgb = base + var[..., None]
    low = fbm(n, 4, 3, seed) - 0.5
    rgb += low[..., None] * 26
    lx, ly = xx % S, yy % S
    hl = (lx == 1) | (ly == 1)
    sh = (lx == S - 1) | (ly == S - 1)
    rgb[hl] += 18; rgb[sh] -= 16
    # Glanzlicht diagonal
    gl = ((lx + ly) > S * 0.35) & ((lx + ly) < S * 0.45) & (lx > 3) & (ly > 3)
    rgb[gl] += 8
    g = (lx == 0) | (ly == 0)
    rgb[g] = np.array(hexc(grout), float) + (low[g, None] * 20)
    rgb += dither(n, seed, 5)[..., None]
    return rgb


def pavers(n=512, seed=51, cols=("8f7f8e", "a08f92", "7d7488", "968a9c", "a79a90"), moss=True):
    """Pflastersteine im Läuferverband (32×16), Farbmix, Moos/Schmutz in den Fugen."""
    yy, xx = np.mgrid[0:n, 0:n]
    bw, bh = 32, 16
    row = yy // bh
    ox = (row % 2) * (bw // 2)
    bx = (xx + ox) // bw
    lx = (xx + ox) % bw; ly = yy % bh
    r = np.random.default_rng(seed)
    pal = np.array([hexc(c) for c in cols], float)
    idx = r.integers(0, len(cols), (n // bh + 1, n // bw + 2))
    tone = (r.random((n // bh + 1, n // bw + 2)) - 0.5) * 16
    rgb = pal[idx[row, bx % idx.shape[1]]] + tone[row, bx % idx.shape[1]][..., None]
    low = fbm(n, 4, 4, seed + 1) - 0.5
    rgb += low[..., None] * 30
    tex = fbm(n, 64, 2, seed + 2) - 0.5
    rgb += tex[..., None] * 14
    # Kantenlicht oben/links, Schatten unten/rechts, abgerundete Ecken
    rgb[(ly == 1) | (lx == 1)] += 16
    rgb[(ly == bh - 2) | (lx == bw - 2)] -= 14
    joint = (ly == 0) | (lx == 0) | (ly == bh - 1) & (lx < 2) | (lx == bw - 1) & (ly < 2)
    jc = np.array(hexc("3b3446"), float)
    if moss:
        mm = fbm(n, 8, 3, seed + 5)
        mossc = np.array(hexc("4f6b3e"), float)
        jcol = np.where((mm > 0.56)[..., None], mossc, jc)
    else:
        jcol = np.broadcast_to(jc, rgb.shape)
    rgb[joint] = jcol[joint] + (low[joint, None] * 20)
    rgb += dither(n, seed, 5)[..., None]
    return rgb


def grass(n=512, seed=61):
    low = fbm(n, 4, 4, seed)
    v = 0.45 + (low - 0.5) * 0.7
    rgb = ramp(v, [(0, hexc("1f4a39")), (0.35, hexc("2f6b45")), (0.6, hexc("4a8f4c")), (0.82, hexc("6fae55")), (1, hexc("9ccc66"))])
    r = np.random.default_rng(seed)
    # Grashalme: kurze senkrechte Striche hell/dunkel
    for _ in range(9000):
        x, y = r.integers(0, n, 2); h = r.integers(2, 5)
        light = r.random() < 0.55
        c = np.array(hexc("8fd06a") if light else hexc("1c4434"), float)
        k = 0.35 + r.random() * 0.4
        for i in range(h):
            yy = (y - i) % n; xx = (x + (1 if i == h - 1 and r.random() < 0.3 else 0)) % n
            rgb[yy, xx] = rgb[yy, xx] * (1 - k) + c * k
    # Blümchen
    for _ in range(140):
        x, y = r.integers(0, n, 2)
        c = np.array(hexc(r.choice(["f4f1e8", "ffd166", "c9a7ff", "ff9fb0"])), float)
        rgb[y, x] = c; rgb[(y + 1) % n, x] = c * 0.7
    # Kleeflecken
    cl = fbm(n, 16, 2, seed + 3) > 0.72
    rgb[cl] = rgb[cl] * 0.85 + np.array(hexc("5fa557"), float) * 0.15
    return rgb


def gravel(n=512, seed=71):
    low = fbm(n, 4, 3, seed)
    rgb = ramp(0.45 + (low - 0.5) * 0.5, [(0, hexc("4a4552")), (0.5, hexc("6f6874")), (1, hexc("9b928f"))])
    r = np.random.default_rng(seed)
    pal = [hexc(c) for c in ["a39c98", "8d8794", "b8aea2", "7a7380", "c5bdb0", "8f8578"]]
    for _ in range(15000):
        x, y = r.integers(0, n, 2); s = r.integers(1, 4)
        c = np.array(pal[r.integers(0, len(pal))], float)
        for dy in range(s + 1):
            for dx in range(s + 1):
                rgb[(y + dy) % n, (x + dx) % n] = c * (1.12 if dy == 0 and dx == 0 else (0.78 if dy == s else 1.0))
    return rgb


def snow(n=512, seed=81):
    low = fbm(n, 3, 4, seed)
    v = 0.6 + (low - 0.5) * 0.6
    rgb = ramp(v, [(0, hexc("9fb4d8")), (0.4, hexc("c6d4ee")), (0.7, hexc("e4ecf8")), (1, hexc("fbfdff"))])
    sp = speck(n, 0.004, seed); rgb[sp] = 255
    sp2 = speck(n, 0.01, seed + 1); rgb[sp2] -= 14
    # Windgeriffel
    yy, xx = np.mgrid[0:n, 0:n]
    w = np.sin((xx * 0.11 + yy * 0.03) + fbm(n, 8, 2, seed + 2) * 5) > 0.97
    rgb[w] -= 7
    return rgb


def ice(n=512, seed=91):
    low = fbm(n, 3, 4, seed)
    rgb = ramp(0.5 + (low - 0.5) * 0.7, [(0, hexc("4d8fc0")), (0.5, hexc("8cc6e6")), (1, hexc("d4f1ff"))])
    cr = cracks(n, 14, seed + 1, (50, 200))
    rgb[cr] = rgb[cr] * 0.6 + 255 * 0.4
    return rgb


def metal(n=512, seed=101):
    """Riffelblech mit Kratzern und Rost."""
    yy, xx = np.mgrid[0:n, 0:n]
    low = fbm(n, 4, 3, seed)
    rgb = ramp(0.5 + (low - 0.5) * 0.4, [(0, hexc("3e4458")), (0.5, hexc("5e6478")), (1, hexc("878da0"))])
    S = 12
    lx = xx % S; ly = (yy + (xx // S % 2) * (S // 2)) % S
    d1 = (np.abs(lx - ly) <= 1) & (lx > 2) & (lx < S - 2)
    rgb[d1] += 26
    rgb[shift(d1, 1, 1) & ~d1] -= 18
    rust = fbm(n, 8, 4, seed + 4) > 0.71
    rgb[rust] = rgb[rust] * 0.55 + np.array(hexc("8a4a2c"), float) * 0.45
    sc = cracks(n, 30, seed + 5, (10, 50))
    rgb[sc] += 22
    yy2 = yy % 128 == 0; xx2 = xx % 128 == 0
    rgb[yy2 | xx2] -= 30
    return rgb


def planks(n=512, seed=111, horizontal=True):
    yy, xx = np.mgrid[0:n, 0:n]
    if not horizontal:
        xx, yy = yy, xx
    H = 12
    row = yy // H
    r = np.random.default_rng(seed)
    off = r.integers(0, 256, n // H + 1)
    seg = (xx + off[row]) // 96
    tone = r.random((n // H + 1, 8)) - 0.5
    base = 0.55 + tone[row, seg % 8] * 0.3
    gfull = fbm(n, 64, 3, seed + 3)
    grain = gfull[yy % n, (xx // 8) % n]
    gr = (grain - 0.5) * 0.28 + np.sin(xx * 0.05 + grain * 10 + row * 3.1) * 0.03
    v = base + gr + dither(n, seed, 0.05)
    ly = yy % H
    v[ly == 0] = 0.12; v[ly == 1] += 0.08; v[ly == H - 1] -= 0.08
    endj = (xx + off[row]) % 96 == 0
    v[endj] = 0.16
    nails = ((xx + off[row]) % 96 == 4) & ((ly == 3) | (ly == H - 4))
    v[nails] = 0.85
    rgb = ramp(v, [(0, hexc("2e1a1c")), (0.3, hexc("6b3f2e")), (0.55, hexc("9c6440")), (0.8, hexc("c38a56")), (1, hexc("e8b778"))])
    if not horizontal:
        rgb = rgb.transpose(1, 0, 2)
    return rgb


def wood(n=512, seed=121):
    return planks(n, seed, horizontal=False)


def court(n=512, seed=131):
    low = fbm(n, 4, 3, seed)
    rgb = ramp(0.5 + (low - 0.5) * 0.35, [(0, hexc("2f5a8c")), (0.5, hexc("3f74a8")), (1, hexc("5a8fc0"))])
    rgb += dither(n, seed, 6)[..., None]
    return rgb


def carpet(n=256, seed=141, c1="6a2c40", c2="5a2536"):
    yy, xx = np.mgrid[0:n, 0:n]
    base = np.where((((xx // 2) + (yy // 2)) % 2 == 0)[..., None], np.array(hexc(c1), float), np.array(hexc(c2), float))
    low = fbm(n, 4, 3, seed) - 0.5
    return base + low[..., None] * 24 + dither(n, seed, 6)[..., None]


def water(n=256, seed=151):
    low = fbm(n, 4, 4, seed)
    return ramp(low, [(0, hexc("164a64")), (0.5, hexc("23788f")), (0.8, hexc("3fa6b8")), (1, hexc("9fe4ec"))])


def lava(n=256, seed=161):
    low = fbm(n, 4, 4, seed)
    return ramp(low, [(0, hexc("5a1410")), (0.4, hexc("c43c1a")), (0.7, hexc("ff8a2a")), (1, hexc("ffe08a"))])


def void(n=256, seed=171):
    rgb = np.zeros((n, n, 3)) + np.array(hexc("0e1022"), float)
    sp = speck(n, 0.003, seed); rgb[sp] = hexc("ffdc78")
    return rgb


def convE(n=256, seed=181):
    yy, xx = np.mgrid[0:n, 0:n]
    rgb = np.zeros((n, n, 3)) + np.array(hexc("373a46"), float)
    slat = (xx % 8 == 0); rgb[slat] = hexc("5a5e70")
    edge = (yy % 64 < 3) | (yy % 64 > 60); rgb[edge] = hexc("e6be3c")
    return rgb


MATS = {
    "concrete": concrete, "smooth": smooth, "asphalt": asphalt, "tiles": tiles, "pavers": pavers, "grass": grass,
    "gravel": gravel, "snow": snow, "ice": ice, "metal": metal, "planks": planks, "wood": wood, "court": court,
    "carpet": carpet, "carpetb": lambda: carpet(256, 142, "2c3768", "26305c"), "water": water, "lava": lava, "void": void, "convE": convE,
}

if __name__ == "__main__":
    only = [a for a in sys.argv[1:] if not a.startswith("--")]
    ims = []
    for name, f in MATS.items():
        if only and name not in only:
            continue
        rgb = f()
        if "--preview" in sys.argv:
            ims.append((name, Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8))))
        else:
            save(name, rgb); print(name, rgb.shape[:2])
    if ims:
        W = 4
        sheet = Image.new("RGB", (W * 300, ((len(ims) + W - 1) // W) * 300), (20, 20, 30))
        for i, (nm, im) in enumerate(ims):
            sheet.paste(im.crop((0, 0, 300, 300)) if im.size[0] >= 300 else im.resize((300, 300), Image.NEAREST), ((i % W) * 300, (i // W) * 300))
        sheet.save("/tmp/materials_preview.png")
        print("preview")
