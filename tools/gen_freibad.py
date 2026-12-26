#!/usr/bin/env python3
"""Erzeugt das Startlevel „Freibad Süd“ (eigenes Design: leergelaufenes Freibad am letzten Sommerabend) als Godot-Szene.

  godot/scenes/levels/freibad.tscn

Aufruf: python3 tools/gen_freibad.py – danach im Godot-Editor frei bearbeitbar.

Wahrzeichen: der Sprungturm (3 m / 5 m) mit der gelben Wasserrutsche, die als lange Kurven-Rail ins leere Becken führt.

Ebenen: Boden (0) → Beckenumgang (48) → Tribüne/Sonnendeck (14–56) → Sprungturm (80 / 116); das Becken selbst liegt bei 0.

Linien, um die das Level gebaut ist:
  1. Start → Beckenbank hoch → Umgang → über die Flachstelle ins Becken → Startblock-Funbox → Tiefes Ende (Vert)
  2. Turmtreppe hoch → 5-m-Plattform → Rutsche (Kurven-Rail, bergab immer schneller) → Abgang ins Becken
  3. 3-/5-m-Brett grinden → Turmsprung ins Becken
  4. Tribünen-Handlauf → Sonnendeck → Terrassen-Transfer zum Umgang → Drop-in
  5. Beckenrand grinden → Deck-Drop über die Beckentreppe
  6. Kiosk-Dach (Schalter!) → Pumpenhaus-Tor öffnet sich → Mini-Bowl mit dem goldenen Kugellager
  7. Kicker → über das Planschbecken (Wasser!) ; Mini-Halfpipe ; Kabinen-Hop → Handlauf
"""
import math
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lvlgen import Level as _LB, N, S, E, W
import spots as sp

OFF = (1380, 0)

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "godot")
OUT = os.path.join(ROOT, "scenes", "levels", "freibad.tscn")
SCRIPTS = ["level", "ramp", "box", "rail", "zone", "decor", "light", "paint", "decal", "pickup", "gap", "goal", "switch", "block", "gimmick"]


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
        if t == "pia": return "PackedInt32Array(%s)" % ", ".join(str(int(a)) for a in v[1])
        if t == "col":
            h = v[1].lstrip("#")
            return "Color(%s, %s, %s, 1)" % tuple(f(int(h[i:i + 2], 16) / 255) for i in (0, 2, 4))
    if isinstance(v, bool): return "true" if v else "false"
    if isinstance(v, str): return '"%s"' % v
    return f(v)


class Level(_LB):
    def __init__(self):
        self.nodes, self.count, self.goals = [], {}, []
        self.lid = "freibad"
        self.size = (1840, 1280)

    def path(self, pts, kind="slide", tag="", post_base=None, sort_until=0):
        """Kurven-Rail aus Punkten (x, y, z); Segmente stoßen aneinander und werden beim Grinden verbunden."""
        for i in range(len(pts) - 1):
            (x0, y0, z0), (x1, y1, z1) = pts[i], pts[i + 1]
            kw = {"height2": z1}
            pb = post_base(x0, y0) if post_base else 0
            if pb: kw["post_base"] = pb
            if sort_until and max(y0, y1) < sort_until:
                kw["sort_add"] = sort_until - y0
            self.rail(x0, y0, x1 - x0, y1 - y0, z0, kind, tag, **kw)

    def write(self, start, size):
        start = (start[0] + self.start_off[0], start[1] + self.start_off[1], start[2])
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
              'display_name = "Freibad Süd"', 'theme = "pool"', "size = Vector2i(%d, %d)" % size, 'wall_text = "FREIBAD SÜD"',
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
    m.off = OFF; m.start_off = OFF
    DECK = 48

    # ================= Böden =================
    m.zone(16, 16, W - 32, H - 32, "pavers")
    m.zone(16, 700, 524, H - 716, "grass")                      # Liegewiese
    m.zone(600, 90, 700, 380, "tiles")                          # Beckenboden
    m.zone(1606, 474, 214, 170, "tiles")                        # Planschbecken-Umrandung
    m.zone(1630, 500, 166, 112, "water")                        # Planschbecken (Wasser = Sturz)

    # ================= 1) Schwimmerbecken (leer) =================
    pool = dict(mat="pool")
    m.ramp(544, 34, 816, 56, DECK, "N", "quarter", tag="Becken", **pool)
    m.ramp(544, 90, 56, 380, DECK, "W", "quarter", tag="Becken", **pool)
    m.ramp(1300, 90, 60, 380, DECK, "E", "quarter", tag="Tiefes Ende", **pool)
    m.ramp(544, 470, 340, 50, DECK, "S", "quarter", tag="Becken", **pool)
    m.ramp(884, 470, 140, 50, DECK, "S", "bank", tag="Flachstelle", **pool)      # Ausfahrt aus dem Becken
    m.ramp(1024, 470, 336, 50, DECK, "S", "quarter", tag="Becken", **pool)
    # Bahnen am Beckenboden
    for i in range(5):
        x = 690 + i * 120
        m.paint(x, 128, 6, 300, "#2f5fa8")
        m.paint(x - 9, 128, 24, 5, "#2f5fa8")
        m.paint(x - 9, 423, 24, 5, "#2f5fa8")
    m.decal(950, 455, "graffiti", text="BADESCHLUSS", color=2, scale_px=3, length=170)
    m.decal(1240, 120, "grate")
    # Reste vom letzten Badetag: Pfützen und Laub im Becken
    for (x, y) in [(1240, 160), (1180, 380), (700, 150)]:
        m.decal(x, y, "puddle")
    # Startblock-Funbox in der Mitte
    m.box(800, 230, 170, 64, 14, "funbox", tag="Startblock", label="START")
    m.ramp(760, 236, 40, 52, 14, "E", "kicker")
    m.ramp(970, 236, 40, 52, 14, "W", "kicker")

    # ================= 2) Beckenumgang (Deck, Höhe 48) =================
    dk = dict(tag="Beckendeck")
    m.box(480, 16, 1050, 18, DECK, "pooldeck", **dk)            # Nord
    m.box(480, 34, 64, 486, DECK, "pooldeck", **dk)             # West
    # Ost – um den Turm herum
    m.box(1360, 34, 170, 26, DECK, "pooldeck", **dk)
    m.box(1360, 60, 80, 120, DECK, "pooldeck", **dk)
    m.box(1360, 180, 40, 70, DECK, "pooldeck", **dk)
    m.box(1360, 250, 170, 270, DECK, "pooldeck", **dk)
    m.box(480, 520, 1050, 60, DECK, "pooldeck", tag="Beckenrand", front_gaps=("pia", [220, 340, 400, 550, 620, 740]))  # Süd (Beckenrand), durchgehend
    # Aufgänge vom Boden zum Umgang
    m.ramp(880, 580, 150, 70, DECK, "N", "bank", mat="concrete", tag="Beckenbank")
    m.ramp(700, 580, 120, 64, DECK, "N", "stairs", tag="Beckentreppe")
    m.ramp(1100, 580, 120, 64, DECK, "N", "stairs", tag="Beckentreppe")
    m.rail(696, 646, 0, -66, 12, "rail", "Treppen-Handlauf", height2=DECK + 12)
    m.rail(1224, 646, 0, -66, 12, "rail", "Treppen-Handlauf", height2=DECK + 12)
    m.ramp(420, 400, 60, 120, DECK, "E", "bank", mat="concrete", tag="Westbank")   # vom Boden auf den West-Umgang
    # Beckenleitern, Bademeister, Rettungsringe (stehen auf dem Umgang)
    for x in (650, 1250):
        m.decor(x, 524, "ladder", on=(DECK, 580))
    m.decor(520, 140, "ladder", on=(DECK, 520))
    m.decor(588, 560, "lifeguard", on=(DECK, 580))
    m.decor(512, 470, "buoy", on=(DECK, 520))
    m.decor(1380, 560, "buoy", on=(DECK, 580))

    # ================= 3) Sprungturm + Rutsche (Wahrzeichen) =================
    m.box(1440, 60, 150, 120, 116, "diveplat", tag="Sprungturm", label="5 m", ledge=True, front_gaps=("pia", [90, 150]))
    m.box(1400, 180, 130, 70, 80, "diveplat", tag="Sprungturm", label="3 m", ledge=True)
    m.ramp(1530, 180, 60, 280, 116, "N", "stairs", tag="Turmtreppe")
    m.rail(1595, 460, 0, -268, 12, "rail", "Turm-Handlauf", height2=124)
    # Sprungbretter (grindbar, ohne Stützen)
    m.rail(1400, 214, -104, 0, 80, "board", "3-Meter-Brett", post_base=DECK)
    m.rail(1440, 118, -146, 0, 116, "board", "5-Meter-Brett", post_base=DECK)
    m.decor(1586, 64, "flag", on=(116, 180), variant=0)
    # Rutsche: von der 5-m-Plattform in einer langen Kurve hinunter ins Becken
    slide = [(1476, 70, 114), (1456, 46, 110), (1420, 34, 105), (1370, 33, 99), (1310, 40, 92), (1250, 55, 85),
             (1196, 78, 78), (1150, 108, 70), (1114, 146, 62), (1090, 190, 54), (1078, 238, 46), (1074, 288, 38), (1076, 332, 31)]

    def slide_base(x, y):
        if 1440 <= x < 1590 and 60 <= y < 180: return 116
        if x >= 1360 or y < 34: return DECK
        if 544 <= x < 1360 and y < 90: return 0
        return 0
    m.path(slide, "slide", "Rutsche", post_base=slide_base, sort_until=182)

    # ================= 4) Tribüne + Sonnendeck (West) =================
    m.box(100, 330, 340, 70, 14, "terrace", tag="Tribüne", color=0)
    m.box(100, 260, 340, 70, 28, "terrace", tag="Tribüne", color=1)
    m.box(100, 190, 340, 70, 42, "terrace", tag="Tribüne", color=2)
    m.box(100, 34, 340, 156, 56, "pooldeck", tag="Sonnendeck")
    m.ramp(30, 34, 70, 366, 56, "N", "bank", mat="concrete", tag="Tribünenrampe")
    m.rail(447, 412, 0, -222, 12, "rail", "Tribünen-Handlauf", height2=68)
    for (x, y, v) in [(140, 92, 1), (196, 92, 0), (252, 92, 2), (150, 150, 0), (230, 150, 1)]:
        m.decor(x, y, "lounger", on=(56, 190), variant=v)
    m.decor(176, 74, "umbrella", on=(56, 190), variant=0)
    m.decor(300, 130, "umbrella", on=(56, 190), variant=1)
    m.decor(132, 46, "plant", on=(56, 190))
    m.decor(340, 46, "plant", on=(56, 190))

    # ================= 5) Planschbecken =================
    m.rail(1620, 492, 186, 0, 10, "pipe", "Planschbecken-Rail")
    m.rail(1620, 622, 186, 0, 10, "pipe", "Planschbecken-Rail")
    m.ramp(1672, 650, 90, 40, 16, "N", "kicker", tag="Planschbecken-Kicker")
    m.decor(1612, 470, "shower")
    m.decor(1806, 470, "shower")

    # ================= 6) Pumpenhaus (Geheimbereich, Tor öffnet der Schalter auf dem Kiosk) =================
    m.box(1600, 16, 20, 334, 64, "wall", ledge=False)
    m.box(1620, 330, 70, 20, 64, "wall", ledge=False, label="PUMPENHAUS")
    m.box(1690, 330, 60, 20, 64, "wall", ledge=False, gate_id="pumpe", tag="Pumpenhaus-Tor")
    m.box(1750, 330, 74, 20, 64, "wall", ledge=False)
    bw = dict(mat="concrete", tag="Pumpen-Bowl")
    m.ramp(1620, 16, 204, 40, 34, "N", "quarter", **bw)
    m.ramp(1620, 56, 40, 230, 34, "W", "quarter", **bw)
    m.ramp(1784, 56, 40, 230, 34, "E", "quarter", **bw)
    m.ramp(1660, 286, 30, 44, 34, "S", "quarter", **bw)
    m.ramp(1750, 286, 34, 44, 34, "S", "quarter", **bw)
    m.zone(1660, 56, 124, 274, "smooth")
    m.decal(1720, 120, "grate")

    # ================= 7) Kiosk „Pommes“ mit Schalter auf dem Dach =================
    m.box(740, 760, 200, 70, 42, "kiosk", label="POMMES", ledge=False)
    m.ramp(680, 760, 60, 70, 42, "E", "bank", mat="concrete", tag="Kiosk-Bank")
    m.box(720, 830, 240, 20, 12, "ledge", tag="Kiosk-Ledge")
    m.switch(900, 792, "pumpe", stash=(1720, 200), cash=10)
    for (x, y) in [(620, 880), (1010, 880), (640, 940), (990, 940)]:
        m.box(x, y, 60, 36, 12, "table", tag="Tisch")
    m.decor(980, 770, "bin")
    m.decor(700, 740, "umbrella", variant=2)

    # ================= 8) Umkleiden mit Kabinen-Hop =================
    m.box(600, 1000, 280, 80, 30, "cabin", tag="Kabinen")
    m.box(990, 1000, 280, 80, 30, "cabin", tag="Kabinen")
    m.ramp(640, 1080, 140, 56, 30, "N", "bank", mat="concrete", tag="Kabinen-Bank")
    m.ramp(1130, 1080, 120, 56, 30, "N", "bank", mat="concrete", tag="Kabinen-Bank")
    for x in (900, 930, 960):
        m.decor(x, 1060, "shower")

    # ================= 9) Handlauf, Manual-Pad, Kasse (Süd) =================
    m.rail(560, 1196, 760, 0, 10, "rail", "Handlauf")
    m.box(1380, 1110, 170, 44, 6, "ledge", tag="Manual-Pad")
    m.box(1600, 1150, 180, 60, 44, "kiosk", label="KASSE", ledge=False)
    m.ramp(1550, 1150, 50, 60, 44, "E", "bank", mat="concrete", tag="Kassen-Bank")
    for (x, v) in [(1630, 0), (1690, 1), (1750, 2)]:
        m.decor(x, 1138, "flag", variant=v)
    m.box(1640, 930, 150, 30, 16, "planter", tag="Blumenkasten")
    m.ramp(1590, 910, 50, 70, 18, "E", "kicker")

    # ================= 10) Mini-Halfpipe =================
    hx, hy, hl, hh = 1330, 712, 150, 32
    d = 48
    m.box(hx, hy, 40, hl, hh, "deck", tag="Mini-Deck")
    m.ramp(hx + 40, hy, d, hl, hh, "W", "quarter", mat="wood", tag="Mini")
    m.zone(hx + 40 + d, hy, 300, hl, "wood")
    m.ramp(hx + 40 + d + 300, hy, d, hl, hh, "E", "quarter", mat="wood", tag="Mini")
    m.box(hx + 40 + 2 * d + 300, hy, 40, hl, hh, "deck", tag="Mini-Deck")

    # ================= 11) Liegewiese mit Wiesenweg (eigene kleine Linie) =================
    # Weg von der Heckenlücke nach Süden, dann nach Westen: Bank-Hops → Eck-Kicker → lange Wiesen-Rail → Wandbank
    m.rail(540, 704, 0, 556, 12, "pipe", "Zaun")
    m.zone(220, 704, 90, 330, "pavers")
    m.zone(40, 1034, 470, 76, "pavers")
    m.box(232, 800, 66, 22, 12, "bench", tag="Parkbank")
    m.box(232, 910, 66, 22, 12, "bench", tag="Parkbank")
    m.rail(470, 1100, -400, 0, 10, "rail", "Wiesen-Rail")
    m.ramp(16, 1034, 30, 76, 26, "W", "bank", mat="concrete", tag="Wandbank")
    m.ramp(330, 1040, 40, 34, 14, "W", "kicker", tag="Wiesen-Kicker")
    m.box(200, 1040, 70, 34, 14, "table", tag="Picknick")
    m.gap("Picknick-Sprung", 300, (320, 1034, 60, 46), (60, 1030, 130, 70))
    for (x, y) in [(70, 760), (430, 770), (90, 930), (420, 940), (460, 1200), (60, 1220)]:
        m.decor(x, y, "tree")
    for (x, y, v) in [(80, 860, 1), (130, 860, 0), (360, 860, 2), (330, 1180, 1)]:
        m.decor(x, y, "lounger", variant=v)
    m.decor(105, 848, "umbrella", variant=1)
    m.decor(380, 1160, "umbrella", variant=0)
    for x in [x for x in range(40, 520, 34) if not 210 < x < 320]:   # Hecke zum Weg (mit Durchgang)
        m.decor(x, 694, "bush")
    m.decor(470, 640, "buoy")

    # ================= Deko =================
    for (x, y) in [(470, 660), (1320, 660), (1260, 960), (560, 960), (1800, 680), (1600, 880), (40, 600)]:
        m.decor(x, y, "lamp")
    for (x, y) in [(1800, 400), (1560, 640), (60, 470), (1500, 1060), (360, 620)]:
        m.decor(x, y, "palm")
    for (x, y) in [(560, 660), (1160, 670), (1580, 470)]:
        m.decor(x, y, "bin")
    m.decal(200, 1240, "flowers")
    m.decal(1460, 1010, "graffiti", text="DROP IN", color=1, scale_px=2, length=90)
    m.decal(250, 560, "graffiti", text="BETON BLEIBT", color=0, scale_px=2, length=130)

    # ================= Sammelobjekte =================
                        # goldenes Kugellager: im Pumpenhaus

    # ================= Gaps =================
    pool_floor = (600, 90, 700, 380)
    m.gap("Turmsprung", 600, (1286, 100, 26, 130), pool_floor)          # vom Brett-Ende
    m.gap("Turmsprung", 600, (1400, 60, 190, 190), pool_floor)          # von der Plattform
    m.gap("Rutschen-Abgang", 400, (1060, 300, 40, 50), pool_floor)
    m.gap("Terrassen-Transfer", 400, (360, 34, 80, 156), (480, 34, 320, 440))
    m.gap("Deck-Drop", 300, (600, 520, 700, 60), (640, 652, 640, 100))
    m.gap("Über das Planschbecken", 500, (1672, 650, 90, 40), (1600, 360, 224, 112))
    m.gap("Kabinen-Hop", 350, (780, 1000, 100, 80), (990, 1000, 120, 80), both=True)
    m.gap("Tribünen-Drop", 250, (100, 34, 340, 156), (16, 420, 520, 120))

    expand(m, W, H)
    ox, oy = OFF
    m.pickup(1500 + ox, 100, "letter", z=134, letter="G")         # G: oben auf dem 5-m-Turm
    m.pickup(1270 + ox, 300, "letter", z=84, letter="R")          # R: Air am tiefen Ende
    m.pickup(700, 520, "letter", z=50, letter="I")                # I: im Sportbecken
    m.pickup(3900, 900, "letter", z=40, letter="N")               # N: Spielplatz
    m.pickup(2300, 2300, "letter", z=40, letter="D")              # D: Eingang
    m.pickup(120 + ox, 60, "collectible", z=72)                   # Ring 1: Sonnendeck
    m.pickup(885 + ox, 200, "collectible", z=56)                  # Ring 2: Air über dem Startblock
    m.pickup(500, 1400, "collectible", z=60)                      # Ring 3: Rutschenpark
    m.pickup(4200, 1600, "collectible", z=40)                     # Ring 4: Liegewiese Ost
    m.pickup(1200, 2700, "collectible", z=40)                     # Ring 5: Parkplatz
    m.pickup(1722 + ox, 170, "tape", z=22)                        # goldenes Kugellager: im Pumpenhaus
    # ================= Ziele =================
    m.goal("high", "score", "Bronze-Score: 10.000", 250, 10000)
    m.goal("pro", "score", "Silber-Score: 30.000", 500, 30000)
    m.goal("sick", "score", "Gold-Score: 75.000", 1000, 75000)
    m.goal("skate", "skate", "Sammle G-R-I-N-D", 500)
    m.goal("items", "items", "Finde 5 Rettungsringe", 500)
    m.goal("tape", "tape", "Öffne das Pumpenhaus und finde das goldene Kugellager", 750)
    m.goal("x0", "grindtime", "Grinde die ganze Rutsche runter (3 Sek.)", 500, 3, tag="Rutsche")
    m.goal("x1", "gap", "Gap: Turmsprung", 500, tag="Turmsprung")
    m.goal("x2", "lip", "Lip Trick am tiefen Ende", 400, tag="Tiefes Ende")
    m.goal("x3", "gap", "Gap: Picknick-Sprung auf der Liegewiese", 400, tag="Picknick-Sprung")
    m.goal("combo", "line", "Linie: Beckenrand grinden, dann Deck-Drop", 600, tag="Beckenrand+Deck-Drop")
    m.goal("x4", "grindtime", "Rutsch 4 Sekunden die Riesenrutsche runter", 600, 4, tag="Riesenrutsche")
    m.goal("x5", "gap", "Gap: Sportbecken-Drop", 450, tag="Sportbecken-Drop")
    m.goal("x6", "lip", "Lip Trick im Sportbecken", 400, tag="Sportbecken")
    m.goal("x7", "gap", "Gap: Drehkreuz-Sprung am Eingang", 450, tag="Drehkreuz-Sprung")
    m.goal("x8", "grind", "Grinde das Beachvolleyball-Netz", 350, tag="Volleyballnetz")
    m.goal("x9", "gap", "Gap: Klettergerüst-Transfer", 450, tag="Klettergerüst-Transfer")
    m.goal("x10", "line", "Linie: Riesenrutsche, dann Sportbecken-Drop", 700, tag="Riesenrutsche+Sportbecken-Drop")
    m.goal("x11", "score", "Platin-Score: 160.000", 1500, 160000)
    m.goal("h1", "race", "Gewinne das Golfwagen-Rennen (unter der Zielzeit)", 750)
    m.goal("h2", "smash", "Zerlege 8 Dinge", 400, 8)
    m.goal("h3", "bull", "Volltreffer: Lande mit der Kanone auf der Zielscheibe", 600)
    m.goal("h4", "bell", "Hau den Lukas: Läute die Glocke", 400)

    m.write((960, 730, -math.pi / 2), m.size)


def expand(m, W0, H0):
    """Erweiterung: Sportbecken (50 m, leer) und Rutschenpark (West), Beachvolleyball, Spielplatz und Liegewiese (Ost),
    Eingang mit Drehkreuzen und Parkplatz (Süd). Das alte Freibad liegt oben in der Mitte."""
    m.size = (4600, 3200)
    WD, HT = m.size
    m.off = (0, 0)
    m.base_floor("pavers")
    ox, oy = OFF
    sp.free(m, ox - 16, 0, W0 + 32, H0 + 16, "Altbereich")
    m.frame_auto(ox, oy, W0, H0, look="green")
    # ---- Umriss: Hecken ----
    sp.steps(m, 16, 16, 560, 400, 2, "green", "NW")
    sp.steps(m, 3900, 16, 4584, 500, 2, "green", "NE")
    sp.steps(m, 16, 2600, 900, 3184, 3, "green", "SW")
    sp.steps(m, 3800, 2500, 4584, 3184, 3, "green", "SE")
    sp.block(m, 2900, 1700, 360, 260, "green")                      # Heckeninsel

    # ===== Sportbecken (West) =====
    sp.bowl(m, 60, 420, "Sportbecken", w=1000, h=340, H=48, pts=450)
    for k in range(1, 6):
        m.paint(150, 450 + k * 57, 820, 3, "#3a7bd5")
    # Rutschenpark: Turm mit Riesenrutsche (Kurven-Rail bergab)
    for r in [(60, 1020, 380, 180), (100, 1200, 150, 280), (250, 1400, 650, 130), (900, 1420, 420, 230)]:
        sp.claim(m, *r, "Rutschenpark")
    m.box(80, 1040, 140, 140, 110, "tower", tag="Rutschenturm")
    m.ramp(220, 1040, 200, 140, 110, W, "stairs", tag="Rutschenturm-Treppe")
    m.rail(216, 1036, 208, 0, 12, "rail", "Turmtreppe-Handlauf", height2=122, sort_add=145)
    pts = [(150, 1180, 116), (150, 1320, 96), (260, 1440, 80), (480, 1480, 64), (700, 1420, 50), (900, 1460, 38),
           (1050, 1560, 26), (1250, 1600, 14)]
    m.path(pts, kind="slide", tag="Riesenrutsche")
    sp.funbox(m, 520, 1100, "Bademeister-Box", orient=S, L=180, H=22, kind="pooldeck")
    sp.stairs_gap(m, 900, 1040, "Rutschen-Treppe", orient=S, H=32)
    sp.ledge_plaza(m, 40, 1740, 560, 300, "Sauna-Deck", variant=2, surface="planks")
    sp.rail_garden(m, 660, 1740, "Umkleiden", orient=S, L=440)
    sp.quarter_wall(m, 16, 2120, "Hecken-Quarter", orient=E, L=440, H=36, mat="pool")
    sp.manual_pads(m, 260, 2140, "Wiesen-Pads", n=3, orient=E)
    sp.kicker_gap(m, 760, 2100, "Sauna-Kicker", orient=E, w=110, dist=150, over="cones")

    # ===== Beachvolleyball, Spielplatz, Liegewiese (Ost) =====
    m.zone(3240, 520, 700, 420, "gravel")
    sp.claim(m, 3240, 520, 700, 420, "Beachfeld")
    m.rail(3590, 540, 0, 380, 26, "rubber", "Volleyballnetz")
    m.paint(3240, 520, 700, 2, "#f4f1e8"); m.paint(3240, 938, 700, 2, "#f4f1e8")
    # Spielplatz: Klettergerüst (zwei Podeste mit Lücke), Rutsche, Wippe
    sp.platform_transfer(m, 3260, 1000, "Klettergerüst-Transfer", orient=E, w=150, gapl=110, H=32, plat="deck", mat="wood")
    sp.funbox(m, 3880, 1040, "Spielturm", orient=S, L=160, H=24, kind="deck")
    sp.spine(m, 4000, 540, "Liegewiesen-Spine", orient=S, L=220, H=28)
    sp.quarter_wall(m, WD - 16 - 194, 1040, "Ost-Quarter", orient=W, L=600, H=44, mat="pool")
    m.zone(3240, 1260, 1150, 600, "grass")
    sp.ledge_plaza(m, 3260, 1300, 520, 300, "Liegewiese", variant=0, surface="pavers")
    sp.drop(m, 3820, 1280, "Kiosk-Ost", orient=S, L=180, H=40, plat="kiosk")
    m.zone(3300, 1680, 260, 140, "water")
    sp.claim(m, 3290, 1670, 280, 160, "Planschbecken")
    for (x, y) in [(3600, 1700), (3660, 1720), (3720, 1700)]:
        m.decor(x, y, "umbrella")

    # ===== Eingang & Parkplatz (Süd) =====
    m.zone(1100, 1980, 2700, 220, "pavers")
    sp.claim(m, 1700, 1980, 700, 220, "Eingang")
    m.box(1700, 1990, 260, 60, 40, "kiosk", tag="Kasse")
    m.box(2140, 1990, 260, 60, 40, "kiosk", tag="Kasse")
    for x in (1980, 2030, 2080):
        m.rail(x, 2010, 0, 60, 14, "rail", "Drehkreuz")
    m.ramp(1960, 2130, 180, 40, 16, N, "kicker", mat="wood", tag="Eingangs-Kicker")
    m.gap("Drehkreuz-Sprung", 450, (1960, 2130, 180, 40), (1940, 1880, 220, 100))
    m.zone(1100, 2220, 2700, 960, "asphalt")
    for x in range(1150, 3750, 100):
        m.paint(x, 2300, 3, 110, "#f4f1e8"); m.paint(x, 2600, 3, 110, "#f4f1e8")
    import random
    rnd = random.Random(5)
    for x in range(1160, 3700, 200):
        if rnd.random() < 0.6:
            m.box(x + 10, 2310, 70, 100, 24, "car", tag="Auto", color=rnd.randint(0, 4))
            sp.claim(m, x + 10, 2310, 70, 100, "Auto")
        if rnd.random() < 0.6:
            m.box(x + 10, 2610, 70, 100, 24, "car", tag="Auto", color=rnd.randint(0, 4))
            sp.claim(m, x + 10, 2610, 70, 100, "Auto")
    sp.stairs_gap(m, 1120, 2740, "Parkplatz-Treppe", orient=N, H=32)
    sp.funbox(m, 1700, 2780, "Parkplatz-Box", orient=S, L=180, H=22)
    sp.rail_garden(m, 2160, 2760, "Fahrradständer", orient=S, L=480)
    sp.kicker_gap(m, 2760, 2760, "Parkplatz-Kicker", orient=E, w=110, dist=150, over="cones")
    sp.manual_pads(m, 3220, 2760, "Parkplatz-Pads", n=3, orient=E)
    sp.wall_ride(m, 2560, 2020, "Eingangsmauer", orient=S, L=300)

    # ===== Mitte: Wellenbecken und Liegeterrasse =====
    sp.stairs_gap(m, 1180, 1680, "Terrassentreppe", orient=S, H=32)
    sp.bank_channel(m, 1460, 1330, "Wellenbecken", orient=E, L=880, gapw=200, H=30, waves=3)
    sp.funbox(m, 2440, 1330, "Liegestuhl-Box", orient=S, L=160, H=22, kind="pooldeck")
    sp.kicker_gap(m, 2400, 1600, "Handtuch-Kicker", orient=E, w=110, dist=150, over="cones")
    sp.manual_pads(m, 1500, 1700, "Terrassen-Pads", n=4, orient=E)
    FB = [("decor", "palm"), ("decor", "umbrella"), ("decor", "lounger"), ("decor", "lamp"), ("decor", "bin"),
          ("box", "bench", 70, 22, 10, "Bank"), ("decor", "shower")]
    # Auffüllen: viele zusätzliche Spots in alle freien Flächen
    import highlights as HL
    HL.place(m, "freibad", [(16, 16, 1380, 2600), (3220, 16, 4584, 2500), (1100, 1280, 3300, 2220), (1100, 2220, 3800, 3184)], alt=(OFF[0], OFF[1], W0, H0))
    K = {'mat': 'pool', 'wood': 'wood', 'box': 'pooldeck', 'plat': 'pooldeck', 'deck': 'pooldeck'}
    sp.autofill3(m, 16, 16, 1380, 2600, "Sportbad", seed=557, kit=K)
    sp.autofill3(m, 3220, 16, 4584, 2500, "Liegewiese", seed=558, kit=K)
    sp.autofill3(m, 1100, 1280, 3300, 2220, "Badmitte", seed=559, kit=K)
    sp.autofill3(m, 1100, 2220, 3800, 3184, "Badparkplatz", seed=560, kit=K)
    sp.scatter(m, 20, 400, 1360, 2580, 18, FB, seed=81)
    sp.scatter(m, 3240, 500, 4580, 2480, 14, FB, seed=82)
    sp.scatter(m, 1100, 1300, 3230, 1970, 14, FB, seed=83)
    sp.scatter(m, 1100, 2220, 3790, 3180, 8, sp.STREET, seed=84)
    m.decal(2200, 1700, "graffiti", text="BADESPASS", color=2, scale_px=3, length=170)


if __name__ == "__main__":
    build()
