#!/usr/bin/env python3
"""Kleine Boden-Details als Atlas (godot/assets/art/details.png) + Tabelle (godot/scripts/level/detail_atlas.gd).

Risse, Ölflecken, Blätter, Unkraut, Moos, Gullys, Kanaldeckel, Pfützen, Wachsspuren, Blumen, Grasbüschel,
Steine, Pilze, Fußspuren, Rost, Schrauben … – werden zur Laufzeit zufällig (aber fest pro Level) auf freie
Bodenflächen verteilt (siehe scripts/level/details.gd).
"""
import os
import random
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "godot")
C = 24          # Zellgröße
COLS = 10
sprites = []    # (name, image, mats, weight)


def hexc(h, a=255):
    h = h.lstrip("#"); return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def new(w=C, h=C):
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def put(im, x, y, c):
    if 0 <= x < im.size[0] and 0 <= y < im.size[1]:
        im.putpixel((int(x), int(y)), c)


def blob(im, cx, cy, rx, ry, c, rnd=0.0, r=None):
    r = r or random
    for y in range(im.size[1]):
        for x in range(im.size[0]):
            d = ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2
            if d <= 1.0 + (r.random() - 0.5) * rnd:
                put(im, x, y, c)


def add(name, im, mats, weight=1.0):
    sprites.append((name, im, mats, weight))


URBAN = ["concrete", "smooth", "asphalt", "pavers"]
INDOOR = ["tiles"]

# ---------- Risse ----------
for v in range(4):
    r = random.Random(10 + v)
    im = new()
    x, y = r.randint(2, 6), r.randint(4, 20)
    a = r.uniform(-0.6, 0.6)
    import math
    for i in range(r.randint(14, 22)):
        a += r.uniform(-0.6, 0.6)
        x += math.cos(a); y += math.sin(a)
        put(im, x, y, hexc("1c1a28", 190)); put(im, x, y + 1, hexc("ffffff", 40))
        if r.random() < 0.15:
            bx, by, ba = x, y, a + r.choice([-1.2, 1.2])
            for k in range(r.randint(3, 6)):
                bx += math.cos(ba); by += math.sin(ba); put(im, bx, by, hexc("1c1a28", 150))
    add("crack%d" % v, im, URBAN + ["metal"], 3.0)

# ---------- Ölflecken / Schmutz ----------
for v in range(3):
    r = random.Random(20 + v)
    im = new()
    blob(im, 12, 12, r.uniform(6, 10), r.uniform(3, 6), hexc("141220", 70), 0.5, r)
    blob(im, 12 + r.uniform(-2, 2), 12, r.uniform(3, 5), r.uniform(2, 3), hexc("141220", 70), 0.5, r)
    put(im, 10, 11, hexc("8a7cff", 60)); put(im, 14, 12, hexc("5fe0c0", 50))
    add("oil%d" % v, im, ["concrete", "asphalt", "smooth"], 1.2)
for v in range(2):
    r = random.Random(25 + v)
    im = new()
    for k in range(40):
        put(im, 12 + r.gauss(0, 4), 12 + r.gauss(0, 2.5), hexc("3a2c24", 90))
    add("dirt%d" % v, im, URBAN + ["tiles", "metal"], 2.0)

# ---------- Kaugummi / Kippen / Papier ----------
im = new()
for (x, y) in [(5, 6), (14, 9), (9, 15), (18, 17)]:
    put(im, x, y, hexc("2a2636", 160)); put(im, x + 1, y, hexc("2a2636", 120))
add("gum", im, URBAN + INDOOR, 1.5)
im = new()
for k, (x, y, a) in enumerate([(6, 8, 0), (15, 14, 1)]):
    for i in range(4):
        put(im, x + i, y + (i if a else 0) // 3, hexc("f0ece0"))
    put(im, x + 4, y + (4 if a else 0) // 3, hexc("e08a3a"))
add("butts", im, ["concrete", "asphalt", "pavers"], 0.6)
im = new()
for y in range(7, 13):
    for x in range(8, 16):
        put(im, x, y, hexc("e8e4f0") if (x + y) % 5 else hexc("c8c4d8"))
put(im, 9, 8, hexc("8a86a8")); put(im, 10, 8, hexc("8a86a8")); put(im, 9, 10, hexc("8a86a8"))
add("paper", im, URBAN + INDOOR, 0.5)

# ---------- Blätter ----------
LEAF = ["d9822b", "c45a2a", "e0b23a", "8a9a3a", "a84a2a"]
for v in range(3):
    r = random.Random(30 + v)
    im = new()
    for k in range(r.randint(2, 5)):
        x, y = r.randint(3, 19), r.randint(3, 19)
        c = hexc(r.choice(LEAF))
        for (dx, dy) in [(0, 0), (1, 0), (0, 1), (1, 1), (2, 1), (1, 2)]:
            put(im, x + dx, y + dy, c)
        put(im, x + 1, y + 1, (int(c[0] * 0.7), int(c[1] * 0.7), int(c[2] * 0.7), 255))
    add("leaves%d" % v, im, URBAN + ["grass", "gravel"], 2.5)

# ---------- Unkraut in Ritzen / Moos ----------
for v in range(3):
    r = random.Random(40 + v)
    im = new()
    for k in range(r.randint(5, 9)):
        x = 12 + r.randint(-5, 5); h = r.randint(2, 6)
        for i in range(h):
            put(im, x + (i // 3) * r.choice([-1, 1]), 18 - i, hexc(r.choice(["4f8a3c", "6aa84a", "3a6a34"])))
    add("weeds%d" % v, im, ["concrete", "asphalt", "pavers", "gravel", "smooth"], 1.4)
for v in range(2):
    r = random.Random(45 + v)
    im = new()
    for k in range(60):
        put(im, 12 + r.gauss(0, 4), 12 + r.gauss(0, 3), hexc(r.choice(["3f6a38", "4e7d40", "2f5530"]), 200))
    add("moss%d" % v, im, ["pavers", "concrete", "smooth"], 1.0)

# ---------- Gully / Kanaldeckel ----------
im = new(24, 24)
for y in range(8, 16):
    for x in range(4, 20):
        put(im, x, y, hexc("2a2838"))
for x in range(5, 19, 2):
    for y in range(9, 15):
        put(im, x, y, hexc("0e0c18"))
for x in range(4, 20):
    put(im, x, 8, hexc("6a6880")); put(im, x, 16, hexc("15131f"))
add("grate", im, ["asphalt", "concrete"], 0.5)
im = new(24, 24)
blob(im, 12, 12, 9, 9, hexc("3a3848"))
blob(im, 12, 12, 7.5, 7.5, hexc("4e4c5e"))
for y in range(5, 20, 3):
    for x in range(5, 20):
        if (x - 12) ** 2 + (y - 12) ** 2 < 50:
            put(im, x, y, hexc("3a3848"))
for a in range(0, 360, 10):
    put(im, 12 + 9 * math.cos(math.radians(a)), 12 + 9 * math.sin(math.radians(a)), hexc("6e6c84"))
add("manhole", im, ["asphalt", "concrete"], 0.4)

# ---------- Pfützen ----------
for v in range(2):
    r = random.Random(50 + v)
    im = new()
    blob(im, 12, 12, r.uniform(8, 11), r.uniform(4, 6), hexc("6fa8d8", 120), 0.4, r)
    blob(im, 10, 11, 4, 1.5, hexc("d8f0ff", 120), 0.3, r)
    add("puddle%d" % v, im, ["asphalt", "concrete", "gravel"], 0.6)

# ---------- Wachs-/Rollspuren (Skater-Spuren) ----------
for v in range(3):
    r = random.Random(60 + v)
    im = new()
    y = r.randint(8, 16)
    for x in range(2, 22):
        if r.random() < 0.9:
            put(im, x, y + (x // 9) * (1 if v == 1 else 0), hexc("15121f", 90))
        if r.random() < 0.5:
            put(im, x, y + 3, hexc("15121f", 60))
    add("marks%d" % v, im, URBAN + ["tiles", "metal", "wood", "planks"], 1.6)

# ---------- Wiese: Blumen, Büschel, Steine, Pilze ----------
FL = ["f4f1e8", "ffd166", "c9a7ff", "ff9fb0", "7cc4ff"]
for v in range(4):
    r = random.Random(70 + v)
    im = new()
    for k in range(r.randint(3, 6)):
        x, y = r.randint(4, 19), r.randint(4, 19)
        c = hexc(FL[(v + k) % len(FL)])
        put(im, x, y + 1, hexc("2f6b45")); put(im, x, y + 2, hexc("2f6b45"))
        for (dx, dy) in [(0, 0), (-1, 0), (1, 0), (0, -1)]:
            put(im, x + dx, y + dy, c)
        put(im, x, y, hexc("ffe08a"))
    add("flowers%d" % v, im, ["grass"], 2.5)
for v in range(3):
    r = random.Random(80 + v)
    im = new()
    for k in range(14):
        x = 12 + r.randint(-6, 6); h = r.randint(3, 8)
        c = hexc(r.choice(["7fbf5a", "5a9a46", "9ccc66", "3f7a3e"]))
        for i in range(h):
            put(im, x + (1 if i > h * 0.6 and k % 2 else 0), 20 - i, c)
    add("tuft%d" % v, im, ["grass"], 3.0)
for v in range(2):
    r = random.Random(85 + v)
    im = new()
    for k in range(r.randint(1, 3)):
        x, y = r.randint(6, 16), r.randint(8, 16)
        blob(im, x, y, r.uniform(1.5, 3), r.uniform(1.2, 2.2), hexc("8c8794"))
        put(im, x - 1, y - 1, hexc("c4bfcc"))
    add("stones%d" % v, im, ["grass", "gravel", "snow"], 1.0)
im = new()
for (x, y, c) in [(9, 13, "e05a4a"), (14, 15, "d8c4a8")]:
    put(im, x, y + 1, hexc("efe6d8")); put(im, x, y + 2, hexc("efe6d8"))
    for dx in (-1, 0, 1):
        put(im, x + dx, y, hexc(c))
    put(im, x, y, hexc("ffffff"))
add("mushrooms", im, ["grass"], 0.6)

# ---------- Schnee ----------
im = new()
for k, y in enumerate(range(3, 22, 5)):
    x = 9 + (k % 2) * 5
    for (dx, dy) in [(0, 0), (1, 0), (0, 1), (1, 1), (0, 2)]:
        put(im, x + dx, y + dy, hexc("9fb4d8", 180))
add("steps", im, ["snow"], 2.0)
for v in range(2):
    r = random.Random(90 + v)
    im = new()
    for k in range(4):
        x, y = r.randint(4, 18), r.randint(6, 18)
        for i in range(r.randint(3, 7)):
            put(im, x + i, y + (i % 3 == 0), hexc("5a4636"))
    add("twigs%d" % v, im, ["snow"], 1.2)
im = new()
blob(im, 12, 12, 9, 5, hexc("bfe2f6", 140), 0.4)
for x in range(6, 16):
    put(im, x, 10, hexc("ffffff", 160))
add("icepatch", im, ["snow"], 0.8)

# ---------- Industrie ----------
for v in range(2):
    r = random.Random(100 + v)
    im = new()
    blob(im, 12, 12, r.uniform(5, 9), r.uniform(4, 7), hexc("8a4a2c", 150), 0.6, r)
    add("rust%d" % v, im, ["metal"], 1.6)
im = new()
for (x, y) in [(5, 5), (18, 5), (5, 18), (18, 18)]:
    put(im, x, y, hexc("a8aec0")); put(im, x + 1, y + 1, hexc("2a2e3e"))
add("bolts", im, ["metal"], 1.0)
im = new()
for k in range(10):
    r = random.Random(110 + k)
    put(im, r.randint(4, 20), r.randint(4, 20), hexc("ff9a3a", 200))
add("slag", im, ["metal"], 0.8)

# ---------- Innen: Glanzstreifen, Wischspuren ----------
im = new()
for i in range(16):
    put(im, 4 + i, 18 - i, hexc("ffffff", 45)); put(im, 5 + i, 18 - i, hexc("ffffff", 25))
add("shine", im, ["tiles"], 2.0)
im = new()
for x in range(3, 21):
    put(im, x, 12 + int(2 * math.sin(x * 0.6)), hexc("ffffff", 30))
add("mop", im, ["tiles"], 0.6)

# ---------- Atlas schreiben ----------
rows = (len(sprites) + COLS - 1) // COLS
atlas = new(COLS * C, rows * C)
lines = []
for i, (nm, im, mats, w) in enumerate(sprites):
    x, y = (i % COLS) * C, (i // COLS) * C
    atlas.paste(im, (x, y), im)
    lines.append('\t{"n": "%s", "r": Rect2(%d, %d, %d, %d), "m": %s, "w": %.2f},' % (nm, x, y, C, C, str(mats).replace("'", '"'), w))
atlas.save(os.path.join(ROOT, "assets", "art", "details.png"))
with open(os.path.join(ROOT, "scripts", "level", "detail_atlas.gd"), "w") as fh:
    fh.write("extends RefCounted\nclass_name DetailAtlas\n## Erzeugt von tools/gen_details.py – nicht von Hand bearbeiten.\n\nconst ITEMS := [\n")
    fh.write("\n".join(lines))
    fh.write("\n]\n")
print(len(sprites), "Details,", atlas.size)
