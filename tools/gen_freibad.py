#!/usr/bin/env python3
"""Erzeugt das Startlevel „Freibad Süd“ (eigenes Design: leergelaufenes Freibad) als Godot-Szene.

  godot/scenes/levels/freibad.tscn

Aufruf: python3 tools/gen_freibad.py – danach im Godot-Editor frei bearbeitbar.

Linien, um die das Level gebaut ist:
  1. Eingang (Kassen-Podest) → Bank runter → Zaun-Rail an der Liegewiese → Kiosk-Ledge
  2. Kicker → Kabinendach → Kabinen-Hop → Handlauf-Rail
  3. Großes Becken: Wände rundum (Coping grindbar), Startblock-Funbox in der Mitte, tiefes Ende
  4. Sprungturm → Turmsprung ins Becken
  5. Kicker → über das Planschbecken (Wasser!) → Mini-Halfpipe
"""
import math
import os

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "godot")
OUT = os.path.join(ROOT, "scenes", "levels", "freibad.tscn")
SCRIPTS = ["level", "ramp", "box", "rail", "zone", "decor", "light", "paint", "decal", "pickup", "gap", "goal"]


def f(v):
    if isinstance(v, float):
        return ("%.4f" % v).rstrip("0").rstrip(".")
    return str(v)


def val(v):
    if isinstance(v, tuple):
        t = v[0]
        if t == "v2": return "Vector2(%s, %s)" % (f(v[1]), f(v[2]))
        if t == "v2i": return "Vector2i(%d, %d)" % (v[1], v[2])
        if t == "r2i": return "Rect2i(%d, %d, %d, %d)" % v[1:5]
        if t == "col":
            h = v[1].lstrip("#")
            return "Color(%s, %s, %s, 1)" % tuple(f(int(h[i:i + 2], 16) / 255) for i in (0, 2, 4))
    if isinstance(v, bool): return "true" if v else "false"
    if isinstance(v, str): return '"%s"' % v
    return f(v)


class Level:
    def __init__(self):
        self.nodes, self.count, self.goals = [], {}, []

    def _n(self, base):
        self.count[base] = self.count.get(base, 0) + 1
        return "%s%d" % (base, self.count[base])

    def add(self, parent, base, script, props, name=None):
        self.nodes.append((parent, name or self._n(base), script, props))

    def zone(self, x, y, w, h, surface):
        self.add("Ground", "Zone_" + surface, "zone", {"position": ("v2", x, y), "size": ("v2i", w, h), "surface": surface})

    def paint(self, x, y, w, h, color="#f4f1e8", dashed=False):
        self.add("Ground", "Linie", "paint", {"position": ("v2", x, y), "size": ("v2i", w, h), "color": ("col", color), "dashed": dashed})

    def decal(self, x, y, kind, **kw):
        p = {"position": ("v2", x, y), "kind": kind}
        p.update(kw)
        self.add("Ground", "Deko", "decal", p)

    def box(self, x, y, w, h, height, kind, **kw):
        p = {"position": ("v2", x, y), "size": ("v2i", w, h), "height": height, "kind": kind}
        p.update(kw)
        self.add("Objects", kind.capitalize(), "box", p)

    def ramp(self, x, y, w, h, height, dir, kind="quarter", **kw):
        p = {"position": ("v2", x, y), "size": ("v2i", w, h), "dir": dir, "height": height, "kind": kind}
        p.update(kw)
        self.add("Ramps", kind.capitalize(), "ramp", p)

    def rail(self, x, y, ex, ey, height=12, kind="rail", tag=""):
        p = {"position": ("v2", x, y), "end": ("v2i", ex, ey), "height": height, "kind": kind}
        if tag: p["tag"] = tag
        self.add("Objects", "Rail", "rail", p)

    def decor(self, x, y, kind, **kw):
        p = {"position": ("v2", x, y), "kind": kind}
        p.update(kw)
        self.add("Objects", kind.capitalize(), "decor", p)

    def pickup(self, x, y, kind, z=24, letter=None):
        p = {"position": ("v2", x, y), "kind": kind, "z": z}
        if letter: p["letter"] = letter
        self.add("Pickups", {"letter": "Buchstabe", "collectible": "Ring", "tape": "Geheim"}[kind], "pickup", p)

    def gap(self, name, pts, a, b, both=False):
        self.add("Gaps", "Gap", "gap", {"gap_name": name, "points": pts, "takeoff": ("r2i",) + a, "landing": ("r2i",) + b, "both_ways": both})

    def goal(self, gid, typ, text, cash, value=0, tag=""):
        self.goals.append({"id": gid, "type": typ, "value": value, "tag": tag, "text": text, "cash": cash})

    def write(self, start, size):
        L = ["[gd_scene format=3]", ""]
        for s in SCRIPTS:
            L.append('[ext_resource type="Script" path="res://scripts/level/%s.gd" id="%s"]' % (s, s))
        L.append("")
        for i, g in enumerate(self.goals):
            L += ['[sub_resource type="Resource" id="goal_%d"]' % (i + 1), 'script = ExtResource("goal")']
            for k in ("id", "type", "value", "tag", "text", "cash"):
                L.append("%s = %s" % (k, val(g[k])))
            L.append("")
        refs = ", ".join('SubResource("goal_%d")' % (i + 1) for i in range(len(self.goals)))
        L += ['[node name="Freibad" type="Node2D"]', 'script = ExtResource("level")', 'level_id = "freibad"',
              'display_name = "Freibad Süd"', 'theme = "park"', "size = Vector2i(%d, %d)" % size, 'wall_text = "FREIBAD SÜD"',
              'collect_name = "Rettungsring"', 'collect_icon = "ring"',
              'goals = Array[ExtResource("goal")]([%s])' % refs, "",
              '[node name="Start" type="Marker2D" parent="."]', "position = Vector2(%d, %d)" % start[:2], "rotation = %s" % f(start[2]), ""]
        for g in ["Ground", "Ramps", "Objects", "Lights", "Pickups", "Gaps"]:
            L.append('[node name="%s" type="Node2D" parent="."]' % g)
            if g in ("Objects", "Pickups"):
                L.append("y_sort_enabled = true")
            L.append("")
        for parent, name, script, props in self.nodes:
            L.append('[node name="%s" type="Node2D" parent="%s"]' % (name, parent))
            L.append('script = ExtResource("%s")' % script)
            for k, vv in props.items():
                L.append("%s = %s" % (k, val(vv)))
            L.append("")
        with open(OUT, "w") as fh:
            fh.write("\n".join(L))
        print("freibad.tscn", len(self.nodes), "Nodes")


def build():
    m = Level()
    W, H = 1840, 1280

    # ---------- Böden ----------
    m.zone(16, 16, W - 32, H - 32, "pavers")
    m.zone(16, 560, 470, H - 576, "grass")                 # Liegewiese
    m.zone(1300, 300, 500, 300, "tiles")                   # Planschbecken-Umrandung

    # ---------- 1) Eingang mit Kassen-Podest ----------
    m.box(30, 30, 300, 190, 22, "platform", tag="Kasse")
    m.ramp(90, 220, 180, 64, 22, "N", "stairs", tag="Eingangstreppe")
    m.ramp(330, 60, 60, 130, 22, "W", "bank", mat="concrete", tag="Eingangsbank")
    m.box(60, 70, 110, 44, 46, "kiosk", label="KASSE", ledge=False)
    m.decor(220, 120, "plant")
    m.decor(300, 60, "lamp")
    m.pickup(200, 180, "collectible", z=40)                # Ring 1: auf dem Podest

    # ---------- 2) Großes Becken (leer) ----------
    PX0, PX1, PY0, PY1 = 470, 1250, 16, 500
    m.zone(PX0 + 56, PY0 + 56, PX1 - PX0 - 112, PY1 - PY0 - 56, "tiles")
    m.box(PX0 - 50, PY0, 50, PY1 - PY0, 38, "platform", tag="Beckendeck")
    m.ramp(PX0, PY0 + 56, 56, PY1 - PY0 - 56, 38, "W", "quarter", mat="concrete", tag="Becken")
    m.ramp(PX0, PY0, PX1 - PX0, 56, 38, "N", "quarter", mat="concrete", tag="Becken")
    m.ramp(PX1 - 56, PY0 + 56, 56, PY1 - PY0 - 56, 38, "E", "quarter", mat="concrete", tag="Becken")
    m.box(PX1, PY0, 50, PY1 - PY0, 38, "platform", tag="Beckendeck")
    # Beckenrand Süd mit Einstieg in der Mitte
    m.box(PX0 + 56, PY1 - 20, 250, 20, 10, "ledge", tag="Beckenrand")
    m.box(PX1 - 56 - 250, PY1 - 20, 250, 20, 10, "ledge", tag="Beckenrand")
    # Bahnenmarkierung am Beckenboden
    for i in range(5):
        m.paint(PX0 + 120 + i * 130, PY0 + 90, 6, 330, "#3a5f9a")
    # Startblock-Funbox in der Mitte
    m.box(780, 250, 180, 70, 14, "funbox", tag="Startblock")
    m.ramp(740, 256, 40, 58, 14, "E", "kicker")
    m.ramp(960, 256, 40, 58, 14, "W", "kicker")
    m.ramp(800, 320, 140, 36, 14, "N", "kicker")
    m.pickup(870, 150, "letter", z=50, letter="R")         # R: hoch über dem tiefen Ende
    m.pickup(560, 300, "collectible", z=60)                 # Ring 2: Air an der Westwand

    # ---------- 3) Sprungturm ----------
    m.box(1320, 60, 100, 110, 66, "podium", tag="Sprungturm")
    m.ramp(1420, 70, 110, 90, 66, "W", "stairs", tag="Turmtreppe")
    m.pickup(1360, 110, "letter", z=80, letter="G")         # G: oben auf dem Turm
    m.gap("Turmsprung", 500, (1320, 60, 100, 110), (PX0 + 56, PY0 + 56, PX1 - PX0 - 112, PY1 - PY0 - 56))
    m.decor(1560, 40, "palm")

    # ---------- 4) Planschbecken (Wasser = Sturz) ----------
    m.zone(1400, 360, 300, 180, "water")
    m.rail(1390, 350, 320, 0, 10, "pipe", "Planschbecken-Rail")
    m.rail(1390, 552, 320, 0, 10, "pipe", "Planschbecken-Rail")
    m.ramp(1320, 410, 50, 80, 16, "E", "kicker", tag="Planschbecken-Kicker")
    m.pickup(1550, 450, "letter", z=40, letter="D")         # D: über dem Wasser
    m.gap("Über das Planschbecken", 400, (1300, 360, 100, 180), (1700, 330, 100, 260))

    # ---------- 5) Mini-Halfpipe ----------
    hx, hy, hl, hh = 1290, 680, 150, 32
    d = 48
    m.box(hx, hy, 40, hl, hh, "deck", tag="Mini-Deck")
    m.ramp(hx + 40, hy, d, hl, hh, "W", "quarter", mat="wood", tag="Mini")
    m.zone(hx + 40 + d, hy, 300, hl, "wood")
    m.ramp(hx + 40 + d + 300, hy, d, hl, hh, "E", "quarter", mat="wood", tag="Mini")
    m.box(hx + 40 + 2 * d + 300, hy, 40, hl, hh, "deck", tag="Mini-Deck")
    m.pickup(1530, 740, "collectible", z=70)                # Ring 3: Air in der Mini

    # ---------- 6) Liegewiese mit Zaun-Rail ----------
    m.rail(500, 600, 0, 600, 12, "pipe", "Zaun")
    m.pickup(500, 1140, "letter", z=34, letter="N")        # N: am Ende des Zauns
    for (x, y) in [(70, 640), (190, 700), (330, 640), (90, 900), (260, 980), (400, 1100), (120, 1180)]:
        m.decor(x, y, "tree")
    for i, (x, y) in enumerate([(70, 780), (180, 800), (300, 790), (110, 1060), (240, 1100)]):
        m.box(x, y, 70, 22, 8, "bench", tag="Liege")
    m.box(330, 880, 100, 50, 14, "table", tag="Picknick")
    m.pickup(40, 1220, "collectible", z=20)                 # Ring 4: hinten in der Wiesen-Ecke

    # ---------- 7) Kiosk mit Ledges ----------
    m.box(740, 640, 200, 80, 42, "kiosk", label="KIOSK", ledge=False)
    m.box(720, 720, 240, 22, 12, "ledge", tag="Kiosk-Ledge")
    m.ramp(680, 640, 60, 80, 42, "E", "bank", mat="concrete", tag="Kiosk-Bank")
    for (x, y) in [(620, 790), (1010, 790), (640, 860), (1000, 860)]:
        m.box(x, y, 60, 40, 12, "table", tag="Tisch")
    m.decor(980, 650, "bin")
    m.pickup(840, 660, "collectible", z=58)                 # Ring 5: auf dem Kioskdach

    # ---------- 8) Umkleiden mit Kabinen-Hop ----------
    m.box(600, 940, 280, 80, 30, "cabin", tag="Kabinen")
    m.box(990, 940, 280, 80, 30, "cabin", tag="Kabinen")
    m.ramp(640, 1020, 140, 56, 30, "N", "bank", mat="concrete", tag="Kabinen-Bank")
    m.ramp(1130, 1020, 120, 56, 30, "N", "bank", mat="concrete", tag="Kabinen-Bank")
    m.pickup(935, 960, "letter", z=56, letter="I")         # I: zwischen den Kabinen
    m.gap("Kabinen-Hop", 350, (780, 940, 100, 80), (990, 940, 120, 80), both=True)

    # ---------- 9) Handlauf + Manual-Pad im Süden ----------
    m.rail(560, 1180, 760, 0, 10, "rail", "Handlauf")
    m.box(1380, 1120, 180, 46, 6, "ledge", tag="Manual-Pad")
    m.box(1620, 1000, 160, 30, 16, "planter", tag="Blumenkasten")
    m.ramp(1580, 1100, 60, 100, 18, "E", "kicker")
    m.pickup(1790, 1240, "tape", z=16)                      # goldenes Kugellager: ganz hinten rechts

    # ---------- Deko ----------
    for (x, y) in [(420, 540), (1280, 540), (1260, 900), (560, 900), (1780, 640), (1780, 900)]:
        m.decor(x, y, "lamp")
    for (x, y) in [(1720, 220), (1640, 260), (1780, 1180), (1100, 600)]:
        m.decor(x, y, "palm")
    for (x, y) in [(560, 560), (1180, 560), (1700, 620)]:
        m.decor(x, y, "bin")
    m.decal(1000, 560, "graffiti", text="BETON BLEIBT", color=2, scale_px=3, length=150)
    m.decal(200, 1240, "flowers")
    m.decal(1450, 1000, "graffiti", text="DROP IN", color=1, scale_px=2, length=90)

    # ---------- Ziele ----------
    m.goal("high", "score", "Bronze-Score: 8.000", 250, 8000)
    m.goal("pro", "score", "Silber-Score: 25.000", 500, 25000)
    m.goal("sick", "score", "Gold-Score: 60.000", 1000, 60000)
    m.goal("skate", "skate", "Sammle G-R-I-N-D", 500)
    m.goal("items", "items", "Finde 5 Rettungsringe", 500)
    m.goal("tape", "tape", "Finde das goldene Kugellager", 750)
    m.goal("combo", "line", "Linie: Kabinen-Hop, dann den Handlauf grinden", 600, tag="Kabinen-Hop+Handlauf")
    m.goal("x0", "grind", "Grinde die Beckenkante", 400, tag="Becken")
    m.goal("x1", "gap", "Gap: Turmsprung", 400, tag="Turmsprung")
    m.goal("x2", "gap", "Gap: Über das Planschbecken", 500, tag="Über das Planschbecken")

    m.write((860, 590, -math.pi / 2), (W, H))


if __name__ == "__main__":
    build()
