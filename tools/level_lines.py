#!/usr/bin/env python3
"""Ergänzt die Karriere-Levels um Combo-Linien (Bausteine) und ersetzt das allgemeine Combo-Ziel
durch ein Linien-Ziel, das es nur in diesem Level gibt.

Aufruf: python3 tools/level_lines.py   (mehrfach ausführbar – alte „L_“-Bausteine werden vorher entfernt)

Bausteine:
  rail_line  Kicker → lange Rail → Manual-Pad
  pyramid    Podest mit Banks auf allen vier Seiten (auch Richtung Kamera, dir „S“), Kanten grindbar
  gap_pair   Kicker → Lücke → Landebank (mit Gap-Definition)
  stair_set  Podest mit Treppe und Ledge daneben
"""
import os
import re
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "godot", "scenes", "levels")
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))


def v2(s):
    m = re.match(r"Vector2i?\(([-\d.]+), ([-\d.]+)\)", s or "")
    return (float(m.group(1)), float(m.group(2))) if m else (0.0, 0.0)


def occupied(txt):
    """Rechtecke vorhandener Objekte (global), für die Kollisionsprüfung."""
    rects, pos, cur = [], {}, None
    for block in re.split(r"\n(?=\[)", txt):
        m = re.match(r'\[node name="([^"]+)" type="[^"]+"(?: parent="([^"]*)")?', block)
        if not m or m.group(2) is None:
            continue
        name, par = m.group(1), m.group(2)
        key = (par + "/" if par != "." else "") + name
        pp = (0, 0) if par == "." else pos.get(par, (0, 0))
        pm = re.search(r"\nposition = (Vector2\([^)]*\))", block)
        p = v2(pm.group(1)) if pm else (0, 0)
        g = (pp[0] + p[0], pp[1] + p[1])
        pos[key] = g
        sc = re.search(r'script = ExtResource\("(\w+)"\)', block)
        kind = sc.group(1) if sc else ""
        sz = re.search(r"\nsize = (Vector2i\([^)]*\))", block)
        if kind in ("ramp", "box") and sz:
            w, h = v2(sz.group(1))
            rects.append((g[0], g[1], w, h, key))
        elif kind == "rail":
            e = v2(re.search(r"\nend = (Vector2i\([^)]*\))", block).group(1))
            rects.append((min(g[0], g[0] + e[0]) - 6, min(g[1], g[1] + e[1]) - 6, abs(e[0]) + 12, abs(e[1]) + 12, key))
        elif kind == "zone":
            surf = re.search(r'\nsurface = "(\w+)"', block)
            if surf and surf.group(1) in ("water", "lava", "void") and sz:
                w, h = v2(sz.group(1))
                rects.append((g[0], g[1], w, h, key))
        elif name == "Start":
            rects.append((g[0] - 40, g[1] - 40, 80, 80, "Start"))
    return rects


class Add:
    def __init__(self, txt):
        self.nodes, self.gaps, self.n = [], [], 0
        self.occ = occupied(txt)
        self.size = v2(re.search(r"\nsize = (Vector2i\([^)]*\))", txt).group(1))
        self.problems = []

    def _chk(self, x, y, w, h, what):
        W, H = self.size
        if x < 16 or y < 16 or x + w > W - 16 or y + h > H - 16:
            self.problems.append("%s außerhalb (%d,%d %dx%d)" % (what, x, y, w, h))
        for (ox, oy, ow, oh, k) in self.occ:
            if k.startswith("neu:"):
                continue
            if x < ox + ow + 8 and x + w + 8 > ox and y < oy + oh + 8 and y + h + 8 > oy:
                self.problems.append("%s überlappt %s" % (what, k))
                break
        self.occ.append((x, y, w, h, "neu:" + what))

    def _node(self, parent, base, script, props):
        self.n += 1
        L = ['[node name="L_%s%d" type="Node2D" parent="%s"]' % (base, self.n, parent), 'script = ExtResource("%s")' % script]
        for k, v in props.items():
            L.append("%s = %s" % (k, v))
        self.nodes.append("\n".join(L))

    def box(self, x, y, w, h, height, kind, tag=""):
        self._chk(x, y, w, h, "Box " + tag)
        p = {"position": "Vector2(%d, %d)" % (x, y), "size": "Vector2i(%d, %d)" % (w, h), "height": height, "kind": '"%s"' % kind}
        if tag: p["tag"] = '"%s"' % tag
        self._node("Objects", "Box", "box", p)

    def ramp(self, x, y, w, h, height, d, kind, tag="", mat=""):
        self._chk(x, y, w, h, "Rampe " + tag)
        p = {"position": "Vector2(%d, %d)" % (x, y), "size": "Vector2i(%d, %d)" % (w, h), "dir": '"%s"' % d, "height": height, "kind": '"%s"' % kind}
        if tag: p["tag"] = '"%s"' % tag
        if mat: p["mat"] = '"%s"' % mat
        self._node("Ramps", "Ramp", "ramp", p)

    def rail(self, x, y, ex, ey, height, kind, tag):
        self._chk(min(x, x + ex) - 4, min(y, y + ey) - 4, abs(ex) + 8, abs(ey) + 8, "Rail " + tag)
        self._node("Objects", "Rail", "rail", {"position": "Vector2(%d, %d)" % (x, y), "end": "Vector2i(%d, %d)" % (ex, ey),
                   "height": height, "kind": '"%s"' % kind, "tag": '"%s"' % tag})

    def gap(self, name, pts, a, b):
        self._node("Gaps", "Gap", "gap", {"gap_name": '"%s"' % name, "points": pts, "takeoff": "Rect2i(%d, %d, %d, %d)" % a,
                   "landing": "Rect2i(%d, %d, %d, %d)" % b, "both_ways": "false"})

    # ---------- Bausteine ----------
    def rail_line(self, x, y, length, tag, height=12):
        """Kicker (nach Osten) → Rail → Manual-Pad. y = Höhe der Rail-Linie."""
        self.ramp(x, y - 24, 44, 48, 14, "E", "kicker", tag + "-Kicker")
        self.rail(x + 80, y, length, 0, height, "rail", tag)
        self.box(x + 80 + length + 60, y - 22, 150, 44, 6, "ledge", tag + "-Pad")

    def pyramid(self, x, y, w, h, height, tag, d=60):
        """Podest w×h mit Banks rundum. (x, y) = linke obere Ecke inkl. Banks."""
        self.ramp(x + d, y, w, d, height, "S", "bank", tag, "concrete")             # Nordseite: steigt nach Süden
        self.ramp(x, y + d, d, h, height, "E", "bank", tag, "concrete")             # Westseite
        self.box(x + d, y + d, w, h, height, "platform", tag)
        self.ramp(x + d + w, y + d, d, h, height, "W", "bank", tag, "concrete")     # Ostseite
        self.ramp(x + d, y + d + h, w, d, height, "N", "bank", tag, "concrete")     # Südseite

    def gap_pair(self, x, y, dist, name, pts=450, height=18):
        """Kicker nach Osten, Lücke, Landebank (fällt nach Osten ab)."""
        self.ramp(x, y, 50, 70, height, "E", "kicker", name + " (Absprung)")
        self.box(x + 50, y, 26, 70, height, "platform", name + " (Absprung)")
        self.box(x + 76 + dist, y, 26, 70, height, "platform", name + " (Landung)")
        self.ramp(x + 102 + dist, y, 70, 70, height, "W", "bank", name + " (Landung)", "concrete")
        self.gap(name, pts, (x, y - 10, 76, 90), (x + 76 + dist, y - 10, 100, 90))

    def stair_set(self, x, y, w, tag):
        """Podest (Höhe 24) mit Treppe nach Süden und Ledge-Kante."""
        self.box(x, y, w, 90, 24, "platform", tag)
        self.ramp(x + 30, y + 90, w - 60, 54, 24, "N", "stairs", tag + "-Treppe")
        self.box(x + w + 40, y + 40, 26, 104, 12, "ledge", tag + "-Ledge")


def apply(level, build, goal):
    path = os.path.join(ROOT, level + ".tscn")
    txt = open(path).read()
    # alte Bausteine entfernen
    txt = re.sub(r'\n\[node name="L_[^"]*"[^\n]*\n(?:(?!\[)[^\n]*\n?)*', "\n", txt)
    a = Add(txt)
    build(a)
    if a.problems:
        print(level, "PROBLEME:", *a.problems, sep="\n  ")
    # Combo-Ziel → Linien-Ziel
    gid, gtag, gtext, gcash = goal
    txt = re.sub(r'(\[sub_resource type="Resource" id="[^"]+"\]\nscript = ExtResource\("goal"\)\nid = "combo"\ntype = )"[^"]*"(\nvalue = )\d+(\ntag = )"[^"]*"(\ntext = )"[^"]*"(\ncash = )\d+',
                 lambda m: m.group(1) + '"line"' + m.group(2) + "0" + m.group(3) + '"%s"' % gtag + m.group(4) + '"%s"' % gtext + m.group(5) + str(gcash), txt)
    txt = txt.rstrip("\n") + "\n\n" + "\n\n".join(a.nodes) + "\n"
    open(path, "w").write(txt)
    print(level, "+", len(a.nodes), "Teile")


LEVELS = {
    "schule": (lambda a: (a.rail_line(660, 1010, 260, "Hofgeländer"), a.pyramid(1190, 70, 160, 80, 20, "Schulpyramide")),
               ("combo", "Hofgeländer+manual", "Linie: Hofgeländer grinden, dann Manual – in einem Zug", 600)),
    "docks": (lambda a: (a.gap_pair(1130, 160, 120, "Poller-Gap"), a.rail_line(1150, 470, 300, "Kaimauer-Rail")),
              ("combo", "Poller-Gap+Kaimauer-Rail", "Linie: Poller-Gap und Kaimauer-Rail in einer Combo", 650)),
    "mall": (lambda a: (a.pyramid(1100, 340, 150, 70, 18, "Atrium-Pyramide"), a.gap_pair(260, 640, 110, "Rolltreppen-Gap")),
             ("combo", "Rolltreppen-Gap+mallrail", "Linie: Rolltreppen-Gap, dann die untere Rail grinden", 650)),
    "park": (lambda a: (a.rail_line(90, 830, 200, "Betonrinne"), a.stair_set(1200, 420, 220, "Treppenpodest")),
             ("combo", "Betonrinne+manual+bowl", "Linie: Betonrinne, Manual und ab in den Bowl", 700)),
    "plaza": (lambda a: (a.pyramid(1350, 860, 160, 70, 20, "Brunnen-Pyramide"), a.rail_line(160, 1110, 340, "Neon-Rail")),
              ("combo", "Neon-Rail+manual+plaza", "Linie: Neon-Rail, Manual, Plaza-Kante", 700)),
    "kanal": (lambda a: (a.rail_line(820, 300, 160, "Böschungsrail"), a.gap_pair(800, 1130, 130, "Schleusen-Gap")),
              ("combo", "Rinnen-Gap+Böschungsrail", "Linie: Über die Rinne, dann die Böschungsrail", 750)),
    "dach": (lambda a: (a.rail_line(1000, 120, 320, "Antennen-Rail"), a.pyramid(1300, 1060, 150, 60, 18, "Lüftungsblock")),
             ("combo", "Gassen-Sprung+Antennen-Rail", "Linie: Gassen-Sprung und Antennen-Rail in einer Combo", 800)),
    "winter": (lambda a: (a.pyramid(400, 320, 160, 70, 20, "Schneehügel"), a.gap_pair(1000, 950, 140, "Eisbach-Gap")),
               ("combo", "Schneehügel+stamm+manual", "Linie: Schneehügel, Baumstamm, Manual", 800)),
    "giesserei": (lambda a: (a.rail_line(760, 230, 340, "Kranbahn"), a.pyramid(1500, 1080, 150, 60, 18, "Schlackehaufen")),
                  ("combo", "Kranbahn+manual+Lava-Sprung", "Linie: Kranbahn, Manual, Lava-Sprung", 900)),
}

if __name__ == "__main__":
    for lv, (build, goal) in LEVELS.items():
        apply(lv, build, goal)
