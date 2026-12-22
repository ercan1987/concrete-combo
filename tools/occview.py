#!/usr/bin/env python3
"""Belegungskarte eines Levels: rot Außen, grau Alt, blau Hindernis, hellblau Landezone, weiß frei. python3 occview.py park"""
import sys, importlib
sys.path.insert(0, __import__("os").path.dirname(__import__("os").path.abspath(__file__)))
import lvlgen
lid = sys.argv[1]
cap = {}
def w(self, start, *a): cap["m"] = self
lvlgen.Level.write = w
mod = importlib.import_module("gen_" + lid)
if hasattr(mod, "Level"): mod.Level.write = w
mod.build()
m = cap["m"]
from PIL import Image, ImageDraw
import numpy as np
W, H = m.size; sc = 0.2
im = Image.new("RGB", (int(W * sc), int(H * sc)), (255, 255, 255)); d = ImageDraw.Draw(im)
for e in sorted(m.occ, key=lambda e: 0 if (len(e) > 5 and e[5] == "clear") else 1):
    x, y, w_, h_, n = e[:5]; k = e[5] if len(e) > 5 else "solid"
    col = (210, 70, 70) if n == "Außenbereich" else ((130, 130, 130) if n == "Altbereich" else ((170, 210, 250) if k == "clear" else (50, 70, 190)))
    d.rectangle([x * sc, y * sc, (x + w_) * sc, (y + h_) * sc], fill=col)
im.save("/tmp/occ_%s.png" % lid)
a = np.asarray(im); print("frei %.0f%%" % ((a.sum(axis=2) == 765).mean() * 100))
