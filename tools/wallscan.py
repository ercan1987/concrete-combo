#!/usr/bin/env python3
"""Zeigt, wo an der Ost- und Südwand eines Levels Hindernisse anliegen (für Durchgänge bei der Erweiterung)."""
import re, sys, os
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "godot", "scenes", "levels")
lid = sys.argv[1]
src = open(os.path.join(ROOT, lid + ".tscn")).read()
W, H = map(int, re.search(r"^size = Vector2i\((\d+), (\d+)\)", src, re.M).groups())
if len(sys.argv) > 3: W, H = int(sys.argv[2]), int(sys.argv[3])
objs = []
for blk in src.split("[node ")[1:]:
    pm = re.search(r"\nposition = Vector2\(([-\d.]+), ([-\d.]+)\)", blk)
    sm = re.search(r"\nsize = Vector2i\((\d+), (\d+)\)", blk)
    nm = re.match(r'name="([^"]+)"', blk).group(1)
    em = re.search(r"\nend = Vector2i\(([-\d]+), ([-\d]+)\)", blk)
    if not pm: continue
    x, y = float(pm.group(1)), float(pm.group(2))
    if sm: w, h = int(sm.group(1)), int(sm.group(2))
    elif em:
        ex, ey = int(em.group(1)), int(em.group(2)); x, w = min(x, x + ex), abs(ex); y, h = min(y, y + ey), abs(ey)
    else: w, h = 20, 20
    if nm.startswith("Zone"): continue
    objs.append((nm, x, y, w, h))
M = 70
east = sorted([(o[2], o[2] + o[4], o[0]) for o in objs if o[1] + o[3] > W - 16 - M and o[1] < W])
south = sorted([(o[1], o[1] + o[3], o[0]) for o in objs if o[2] + o[4] > H - 16 - M and o[2] < H])
north = sorted([(o[1], o[1] + o[3], o[0]) for o in objs if o[2] < 16 + M and o[2] + o[4] > 0])
west = sorted([(o[2], o[2] + o[4], o[0]) for o in objs if o[1] < 16 + M and o[1] + o[3] > 0])
SKIP = ("Tree", "Lamp", "Bollard", "Sammel", "Geheim", "Barrel", "Plant", "Pine", "Bush", "Hydrant", "Cone", "Bin", "Deko", "Schalter", "Snowman", "Flag", "Buchstabe", "Ring", "Linie", "Licht", "Neon", "Gap")
def show(t, L):
    L = [e for e in L if not e[2].startswith(SKIP)]
    print(t); [print("   %5d-%5d %s" % e) for e in L]
print("Level %s %dx%d" % (lid, W, H))
show("NORD (x):", north); show("WEST (y):", west); show("OST (y):", east); show("SÜD (x):", south)
raise SystemExit
print("OST (y-Bereiche belegt):"); [print("   %5d-%5d %s" % e) for e in east]
print("SÜD (x-Bereiche belegt):"); [print("   %5d-%5d %s" % e) for e in south]
