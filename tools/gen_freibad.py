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

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "godot")
OUT = os.path.join(ROOT, "scenes", "levels", "freibad.tscn")
SCRIPTS = ["level", "ramp", "box", "rail", "zone", "decor", "light", "paint", "decal", "pickup", "gap", "goal", "switch"]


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

    def rail(self, x, y, ex, ey, height=12, kind="rail", tag="", **kw):
        sa = kw.pop("sort_add", 0)
        p = {"position": ("v2", x, y + sa), "end": ("v2i", ex, ey), "height": height, "kind": kind}
        if sa: p["sort_add"] = sa
        if tag: p["tag"] = tag
        p.update(kw)
        self.add("Objects", "Rail", "rail", p)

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

    def switch(self, x, y, gate, stash=(0, 0), cash=8):
        self.add("Objects", "Schalter", "switch", {"position": ("v2", x, y), "gate_id": gate, "stash": ("v2i",) + tuple(stash), "stash_cash": cash})

    def decor(self, x, y, kind, on=None, **kw):
        """on=(Höhe, Unterkante des Decks): Deko steht auf einem Deck und wird davor sortiert."""
        if on:
            kw["elev"] = on[0]
            kw["sort_add"] = round(max(0, on[1] - y + 0.3), 2)
            y = y + kw["sort_add"]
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
    m.pickup(1500, 100, "letter", z=134, letter="G")         # G: oben auf dem 5-m-Turm
    m.pickup(1270, 300, "letter", z=84, letter="R")          # R: Air am tiefen Ende
    m.pickup(1196, 78, "letter", z=84, letter="I")           # I: mitten auf der Rutsche
    m.pickup(447, 300, "letter", z=48, letter="N")           # N: auf dem Tribünen-Handlauf
    m.pickup(1712, 556, "letter", z=46, letter="D")          # D: über dem Planschbecken
    m.pickup(120, 60, "collectible", z=72)                   # Ring 1: Sonnendeck
    m.pickup(885, 200, "collectible", z=56)                  # Ring 2: Air über dem Startblock
    m.pickup(1570, 770, "collectible", z=72)                 # Ring 3: Air in der Mini
    m.pickup(800, 792, "collectible", z=58)                  # Ring 4: Kioskdach
    m.pickup(40, 1236, "collectible", z=20)                  # Ring 5: hinten in der Wiesen-Ecke
    m.pickup(1722, 170, "tape", z=22)                        # goldenes Kugellager: im Pumpenhaus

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

    m.write((960, 730, -math.pi / 2), (W, H))


if __name__ == "__main__":
    build()
