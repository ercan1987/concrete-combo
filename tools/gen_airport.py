#!/usr/bin/env python3
"""Erzeugt den Adventure-Flughafen CCX (Großversion) als Godot-Szenen + Layout-Datei.

  godot/scenes/adventure/airport_eg.tscn    Erdgeschoss: Flugfeld (Bahn, Rollweg, Vorfeld), Terminal unten, Vorfahrt, Bahnhof,
                                            Parkplatz, Parkhaus, Hotel, Tankstelle, Skatepark
  godot/scenes/adventure/airport_og.tscn    Obergeschoss: Sicherheitskontrolle, Marktplatz/Duty Free, Food Court, Lounges, Gates, Skybar
  godot/scenes/adventure/airport_deck.tscn  Parkhaus-Dach
  godot/scripts/adventure/airport_layout.gd Positionen für Quests, Flugverkehr, Fahrzeuge, Menschenmengen

Aufruf: python3 tools/gen_airport.py   – danach im Godot-Editor frei bearbeitbar.
"""
import math
import os

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "godot")
OUT = os.path.join(ROOT, "scenes", "adventure")
SCRIPTS = ["level", "ramp", "box", "rail", "zone", "decor", "light", "paint", "decal", "pickup", "gap", "npc", "portal"]
LAYOUT = {"POINTS": {}, "ITEMS": {}, "ROUTES": {}, "RECTS": {}, "NPCS": {}, "LINKS": {}, "VEHICLES": {}, "CROWD": {}, "SPAWNS": {}}

SHOPS = ["PRESSE", "APOTHEKE", "SOUVENIRS", "BAECKEREI", "ELEKTRO", "MODE", "SPIELZEUG", "BUECHER", "SCHMUCK", "SPORT",
         "BRILLEN", "BLUMEN", "KOFFER", "PARFUM", "SUESSES", "KAFFEE", "BURGER", "SUSHI", "PIZZA", "SALATBAR", "BAR", "EIS"]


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
        if t == "c8": return "Color(%s, %s, %s, 1)" % tuple(f(c / 255) for c in v[1])
    if isinstance(v, bool): return "true" if v else "false"
    if isinstance(v, str): return '"%s"' % v
    return f(v)


class Map:
    def __init__(self, name, level_id, short, display, theme, w, h, wall_text=""):
        self.name, self.level_id, self.short, self.display, self.theme, self.w, self.h, self.wall_text = name, level_id, short, display, theme, w, h, wall_text
        self.nodes, self.count = [], {}
        self.groups = ["Ground", "Ground/Paint", "Ramps", "Objects", "Lights", "Pickups", "Gaps", "Spawns", "NPCs", "Portals"]

    def _n(self, base):
        self.count[base] = self.count.get(base, 0) + 1
        return "%s%d" % (base, self.count[base])

    def add(self, parent, base, script, props, typ="Node2D", name=None):
        self.nodes.append((parent, name or self._n(base), script, typ, props))

    def zone(self, x, y, w, h, surface):
        self.add("Ground", "Zone_" + surface, "zone", {"position": ("v2", x, y), "size": ("v2i", int(w), int(h)), "surface": surface})

    def paint(self, x, y, w, h, color="#e2b848", dashed=False, dots=0):
        p = {"position": ("v2", x, y), "size": ("v2i", int(w), int(h)), "color": ("col", color), "dashed": dashed}
        if dots: p["dots"] = dots
        self.add("Ground/Paint", "Linie", "paint", p)

    def furniture(self, x0, x1, y, step=320, seed=0):
        """Wartebereich: abwechselnd Bänke, Pflanzen, Mülleimer, Automaten, Werbesäulen, Gepäckwagen."""
        i = seed
        x = x0
        while x < x1:
            k = i % 6
            if k == 0: self.box(x, y, 150, 18, 14, "bench", tag="Bank")
            elif k == 1: self.decor(x + 20, y + 20, "plant")
            elif k == 2: self.box(x, y - 10, 34, 26, 44, "vending", color=i % 3, ledge=False, tag="Automat")
            elif k == 3: self.box(x, y - 6, 26, 26, 70, "ad", color=i % 5, ledge=False, tag="Werbung")
            elif k == 4: self.box(x, y, 90, 24, 18, "cart", ledge=False, tag="Gepäckwagen")
            else: self.decor(x + 10, y + 18, "bin")
            x += step
            i += 1

    def box(self, x, y, w, h, height, kind, **kw):
        p = {"position": ("v2", x, y), "size": ("v2i", int(w), int(h)), "height": int(height), "kind": kind}
        p.update(kw)
        self.add("Objects", kind.capitalize(), "box", p)

    def ramp(self, x, y, w, h, height, dir, kind="quarter", **kw):
        p = {"position": ("v2", x, y), "size": ("v2i", int(w), int(h)), "dir": dir, "height": int(height), "kind": kind}
        p.update(kw)
        self.add("Ramps", kind.capitalize(), "ramp", p)

    def rail(self, x, y, ex, ey, height=12, kind="rail", tag=""):
        p = {"position": ("v2", x, y), "end": ("v2i", int(ex), int(ey)), "height": height, "kind": kind}
        if tag: p["tag"] = tag
        self.add("Objects", "Rail", "rail", p)

    def decor(self, x, y, kind, **kw):
        p = {"position": ("v2", x, y), "kind": kind}
        p.update(kw)
        self.add("Objects", kind.capitalize(), "decor", p)

    def light(self, x, y, r=240, color=(255, 236, 200)):
        self.add("Lights", "Licht", "light", {"position": ("v2", x, y), "radius": r, "color": ("c8", color)})

    def pickup(self, x, y, name, z=24):
        self.add("Pickups", "", "pickup", {"position": ("v2", x, y), "kind": "collectible", "z": z}, name=name)

    def npc(self, x, y, npc_id, facing=90, patrol=(0, 0)):
        self.add("NPCs", "", "npc", {"position": ("v2", x, y), "npc_id": npc_id, "facing": facing, "patrol": ("v2i", patrol[0], patrol[1])}, name="NPC_" + npc_id)
        LAYOUT["NPCS"][npc_id] = (self.short, x, y)

    def portal(self, x, y, w, h, kind, label, target_area="", target_spawn="", group="", enter_dir="any"):
        self.add("Portals", "Portal_" + kind, "portal", {"position": ("v2", x, y), "size": ("v2i", int(w), int(h)), "kind": kind, "label": label,
                 "target_area": target_area, "target_spawn": target_spawn, "group": group, "enter_dir": enter_dir})

    def spawn(self, name, x, y, deg=0):
        self.add("Spawns", "", None, {"position": ("v2", x, y), "rotation": math.radians(deg)}, typ="Marker2D", name=name)

    def gap(self, name, pts, a, b, both=True):
        self.add("Gaps", "Gap", "gap", {"gap_name": name, "points": pts, "takeoff": ("r2i",) + tuple(int(v) for v in a),
                 "landing": ("r2i",) + tuple(int(v) for v in b), "both_ways": both})

    # ---------- größere Bausteine ----------
    def halfpipe(self, x, y, flat, length, height, name="Halfpipe", deck=48):
        """Halfpipe Ost-West: Deck + Quarter (Kante links), Flat, Quarter (Kante rechts) + Deck."""
        d = max(48, int(height * 0.9))
        self.box(x, y, deck, length, height, "deck", tag=name + "-Deck")
        self.ramp(x + deck, y, d, length, height, "W", "quarter", tag=name)
        self.zone(x + deck + d, y, flat, length, "wood")
        self.ramp(x + deck + d + flat, y, d, length, height, "E", "quarter", tag=name)
        self.box(x + deck + 2 * d + flat, y, deck, length, height, "deck", tag=name + "-Deck")
        return x + deck * 2 + d * 2 + flat

    def shops(self, x0, x1, y, depth=70, height=46, start=0, width=220):
        i, x = start, x0
        while x + width <= x1:
            self.box(x, y, width - 20, depth, height, "shopfront", label=SHOPS[i % len(SHOPS)], color=i % 5, tag="Geschäft")
            x += width
            i += 1
        return i

    def wc(self, x, y, w=440, h=380, label="WC"):
        """WC-Anlage: Außenwände mit Eingang unten, Kabinen, Waschbecken."""
        self.zone(x + 16, y + 16, w - 32, h - 32, "tiles")
        self.box(x, y, w, 16, 60, "wc", ledge=False, label=label)
        self.box(x, y + 16, 16, h - 16, 60, "wall", ledge=False)
        self.box(x + w - 16, y + 16, 16, h - 16, 60, "wall", ledge=False)
        door = 120
        left = (w - door) // 2 - 16
        self.box(x + 16, y + h - 16, left, 16, 60, "wall", ledge=False)
        self.box(x + 16 + left + door, y + h - 16, w - 32 - left - door, 16, 60, "wall", ledge=False)
        self.box(x + 30, y + 30, w - 60, 40, 40, "stall", ledge=False, tag="WC-Kabinen")
        self.box(x + 40, y + 130, w - 80, 26, 20, "sink", tag="Waschbecken")

    def counters(self, x, y, w, label="CHECK-IN"):
        self.box(x, y, w, 30, 20, "counter", tag="Check-in", label=label)
        self.rail(x + 20, y + 80, w - 40, 0, 9, "pipe", "Absperrung")
        self.rail(x + 20, y + 120, w - 40, 0, 9, "pipe", "Absperrung")

    def write(self, start):
        L = ["[gd_scene format=3]", ""]
        for s in SCRIPTS:
            L.append('[ext_resource type="Script" path="res://scripts/level/%s.gd" id="%s"]' % (s, s))
        L += ["", '[node name="%s" type="Node2D"]' % self.name, 'script = ExtResource("level")',
              'level_id = "%s"' % self.level_id, 'display_name = "%s"' % self.display, 'theme = "%s"' % self.theme,
              "size = Vector2i(%d, %d)" % (self.w, self.h), 'wall_text = "%s"' % self.wall_text,
              'collect_name = "Bordkarte"', 'collect_icon = "bag"', "",
              '[node name="Start" type="Marker2D" parent="."]', "position = Vector2(%d, %d)" % start[:2], "rotation = %s" % f(start[2]), ""]
        for g in self.groups:
            parent = "." if "/" not in g else g.rsplit("/", 1)[0]
            L.append('[node name="%s" type="Node2D" parent="%s"]' % (g.rsplit("/", 1)[-1], parent))
            if g in ("Objects", "Pickups", "NPCs"):
                L.append("y_sort_enabled = true")
            L.append("")
        for parent, name, script, typ, props in self.nodes:
            L.append('[node name="%s" type="%s" parent="%s"]' % (name, typ, parent))
            if script: L.append('script = ExtResource("%s")' % script)
            for k, vv in props.items():
                L.append("%s = %s" % (k, val(vv)))
            L.append("")
        os.makedirs(OUT, exist_ok=True)
        with open(os.path.join(OUT, self.name.lower() + ".tscn"), "w") as fh:
            fh.write("\n".join(L))
        print(self.name, len(self.nodes), "Nodes", self.w, "x", self.h)


def road(m, x, y, w, h, horiz=True, lanes=2):
    m.zone(x, y, w, h, "asphalt")
    if horiz:
        for i in range(1, lanes):
            m.paint(x + 20, y + h * i // lanes - 2, w - 40, 4, "#f2f2f2", True)
        m.paint(x, y + 2, w, 3, "#f2f2f2"); m.paint(x, y + h - 5, w, 3, "#f2f2f2")
    else:
        for i in range(1, lanes):
            m.paint(x + w * i // lanes - 2, y + 20, 4, h - 40, "#f2f2f2", True)


def parked_cars(m, x0, x1, y, rows, step=110, seed=0):
    k = seed
    for r in range(rows):
        yy = y + r * 180
        for x in range(x0, x1 - 60, step):
            m.paint(x - 8, yy - 10, 3, 70, "#f2f2f2")
            if (x * 7 + yy * 3 + k) % 5 != 0:
                m.box(x, yy, 76, 34, 22, "car", color=(x // step + r + k) % 5, ledge=False, tag="Auto")
        k += 3


# =====================================================================
# Erdgeschoss
# =====================================================================
def build_eg():
    W, H = 14000, 10400
    m = Map("Airport_EG", "airport_eg", "eg", "CCX Flughafen · Erdgeschoss", "airport", W, H, "CCX AIRPORT")
    T0, T1 = 1200, 12800          # Terminal x
    TY0, TY1 = 2800, 5300         # Terminal y
    RWY_Y, TAXI_Y = 620, 1260
    # ---------------- Flugfeld ----------------
    m.zone(16, 16, W - 32, TY0 - 32, "grass")
    m.zone(200, RWY_Y - 230, W - 400, 460, "asphalt")
    m.paint(500, RWY_Y - 3, W - 1000, 6, "#f2f2f2", True)
    m.paint(240, RWY_Y - 220, W - 480, 4, "#f2f2f2"); m.paint(240, RWY_Y + 216, W - 480, 4, "#f2f2f2")
    for end in (260, W - 380):
        for i in range(10):
            m.paint(end, RWY_Y - 200 + i * 42, 110, 20, "#f2f2f2")
    for x in range(1400, W - 1400, 900):
        m.paint(x, RWY_Y - 120, 160, 24, "#f2f2f2"); m.paint(x, RWY_Y + 96, 160, 24, "#f2f2f2")
    m.paint(220, RWY_Y - 236, W - 440, 4, "#f4f4ff", dots=140)
    m.paint(220, RWY_Y + 232, W - 440, 4, "#f4f4ff", dots=140)
    m.zone(200, TAXI_Y - 90, W - 400, 180, "asphalt")
    m.paint(220, TAXI_Y - 96, W - 440, 4, "#4a8bff", dots=120)
    m.paint(220, TAXI_Y + 92, W - 440, 4, "#4a8bff", dots=120)
    m.paint(300, TAXI_Y - 2, W - 600, 4, "#e2b848")
    for cx in (700, 7400, W - 700):
        m.zone(cx - 90, RWY_Y + 230, 180, TAXI_Y - RWY_Y - 320, "asphalt")
        m.paint(cx - 2, RWY_Y + 230, 4, TAXI_Y - RWY_Y - 320, "#e2b848")
    APRON_Y0 = TAXI_Y + 90
    m.zone(T0, APRON_Y0, T1 - T0, TY0 - APRON_Y0 - 120, "concrete")
    m.zone(T0, TY0 - 120, T1 - T0, 104, "asphalt")
    m.paint(T0 + 20, TY0 - 70, T1 - T0 - 40, 4, "#f2f2f2", True)
    stands = []
    x = T0 + 700
    while x < T1 - 500:
        stands.append((x, TY0 - 560))
        m.paint(x - 2, APRON_Y0 + 40, 4, TY0 - 560 - APRON_Y0 + 140, "#e2b848")
        m.paint(x - 60, TY0 - 400, 120, 6, "#e2b848")
        m.box(x - 34, TY0 - 400, 68, 280, 40, "jetbridge", tag="Fluggastbrücke")
        m.box(x + 150, TY0 - 640, 56, 30, 30, "stairtruck", ledge=False, tag="Treppenwagen")
        m.box(x - 260, TY0 - 520, 130, 26, 18, "cart", ledge=False, tag="Gepäckwagen")
        m.box(x + 200, TY0 - 470, 30, 24, 22, "ac", ledge=False, tag="Bodenstromgerät")
        for cx, cy in ((x - 200, TY0 - 820), (x + 200, TY0 - 820), (x - 230, TY0 - 300), (x + 240, TY0 - 300)):
            m.decor(cx, cy, "cone")
        x += 850
    LAYOUT["STANDS"] = stands
    LAYOUT["POINTS"]["apron_mid"] = (7000, TAXI_Y + 300)
    LAYOUT["RWY_Y"], LAYOUT["TAXI_Y"], LAYOUT["PUSH_Y"] = RWY_Y, TAXI_Y, APRON_Y0 + 230
    LAYOUT["HOLD_X"], LAYOUT["EXIT_X"], LAYOUT["TOUCH_X"], LAYOUT["LIFTOFF_X"], LAYOUT["W"] = 700, 7400, 1600, 5200, W
    # Westen: Wartung, Tower, Vorfeld-Halfpipe
    m.box(250, APRON_Y0 + 80, 780, 300, 130, "hangar", ledge=False, tag="Wartungshangar")
    m.box(450, TY0 - 900, 160, 160, 210, "tower", ledge=False, tag="Tower")
    m.halfpipe(150, TY0 - 420, 220, 260, 70, "Vorfeld-Halfpipe")
    # Osten: Feuerwache, Fracht
    m.box(T1 + 200, APRON_Y0 + 60, 700, 260, 90, "building", ledge=False, tag="Feuerwache")
    for i in range(6):
        m.box(T1 + 220 + (i % 3) * 230, APRON_Y0 + 480 + (i // 3) * 200, 160, 90, 50, "container", color=i % 5, tag="Frachtcontainer")
    m.ramp(T1 + 950, APRON_Y0 + 480, 70, 300, 40, "E", "bank", tag="Fracht-Bank")
    for i, (sx, sy) in enumerate(stands):
        gx = sx + 425
        if gx < T1 - 200:
            m.box(gx - 30, TY0 - 300, 60, 40, 28, "container", color=i % 5, tag="Gepäckcontainer")
            m.decor(gx, TY0 - 160, "cone")
    for x in range(T0 + 300, T1 - 200, 1400):
        m.decor(x, APRON_Y0 + 20, "lamp")
    # ---------------- Terminal Erdgeschoss ----------------
    def facade(y, doors):
        xx = T0
        for d0, d1 in doors + [(T1, T1)]:
            if d0 - xx > 0:
                m.box(xx, y, d0 - xx, 16, 66, "glasswall", ledge=False, tag="Glasfront")
            xx = d1
    facade(TY0, [(sx - 60, sx + 60) for sx, _ in stands[::2]])
    facade(TY1, [(xx, xx + 140) for xx in range(T0 + 900, T1 - 600, 1300)])
    m.box(T0, TY0 + 16, 16, TY1 - TY0 - 16, 66, "wall", ledge=False)
    m.box(T1 - 16, TY0 + 16, 16, TY1 - TY0 - 16, 66, "wall", ledge=False)
    for x in range(T0 + 400, T1 - 200, 600):
        for y in (TY0 + 700, TY0 + 1700):
            m.box(x, y, 30, 30, 100, "column", ledge=False)
    for x in range(T0 + 300, T1, 700):
        for y in (TY0 + 500, TY0 + 1300, TY0 + 2100):
            m.light(x, y, 300)
    m.zone(T0 + 16, TY0 + 16, 2700, TY1 - TY0 - 32, "smooth")
    m.zone(T0 + 6750, TY0 + 16, 1500, TY1 - TY0 - 32, "smooth")
    m.furniture(T0 + 200, T1 - 300, TY0 + 2180, 300, 0)
    m.furniture(T0 + 260, T1 - 300, TY0 + 2330, 340, 3)
    for x in range(T0 + 600, T1 - 400, 1500):
        m.box(x, TY0 + 560, 180, 14, 64, "fids", ledge=False, label="ABFLUG")
    # Check-in A
    A0 = T0 + 100
    for y in range(TY0 + 250, TY0 + 1700, 380):
        m.counters(A0 + 100, y, 900, "CHECK-IN A")
        m.counters(A0 + 1150, y, 900, "CHECK-IN A")
    LAYOUT["POINTS"]["checkin"] = (A0 + 600, TY0 + 330)
    m.box(A0 + 2300, TY0 + 1800, 220, 44, 22, "gatedesk", label="INFO", tag="Info-Schalter")
    m.npc(A0 + 2410, TY0 + 1880, "lena", 90)
    m.wc(A0 + 60, TY0 + 1900)
    LAYOUT["POINTS"]["wc_a"] = (A0 + 280, TY0 + 2240)
    m.npc(A0 + 900, TY0 + 1950, "okafor", 90)
    # Marktplatz mit Geschäften und Halfpipe
    M0, M1 = T0 + 2800, T0 + 6600
    m.shops(M0, M1, TY0 + 30, start=0)
    m.shops(M0, M1, TY1 - 100, start=8)
    m.halfpipe(M0 + 1200, TY0 + 900, 300, 460, 80, "Marktplatz-Halfpipe")
    LAYOUT["POINTS"]["mall_hp"] = (M0 + 1500, TY0 + 1100)
    m.box(M0 + 300, TY0 + 700, 200, 120, 30, "platform", tag="Sitzinsel")
    m.ramp(M0 + 240, TY0 + 700, 60, 120, 30, "E", "bank"); m.ramp(M0 + 500, TY0 + 700, 60, 120, 30, "W", "bank")
    m.box(M0 + 3000, TY0 + 700, 200, 100, 22, "fountain", tag="Brunnen")
    for i, (kx, lb) in enumerate(((M0 + 2100, "EIS"), (M0 + 2500, "PRESSE"), (M0 + 3500, "BLUMEN"), (M0 + 900, "SNACKS"))):
        m.box(kx, TY0 + 330, 160, 60, 34, "kiosk", label=lb, color=i + 1, tag="Kiosk")
    m.furniture(M0 + 100, M1 - 100, TY0 + 600, 260, 1)
    m.furniture(M0 + 100, M1 - 100, TY0 + 1750, 260, 4)
    for i in range(6):
        m.box(M0 + 300 + i * 70, TY0 + 1500, 46, 24, 14, "table", tag="Tisch")
    m.box(M0 + 200, TY0 + 1430, 160, 60, 34, "kiosk", label="CAFE", color=3, tag="Café")
    m.npc(M0 + 280, TY0 + 1530, "nele", 90)
    for x in range(M0 + 200, M1 - 200, 500):
        m.box(x, TY0 + 1950, 70, 70, 18, "planter")
        m.box(x + 150, TY0 + 1990, 160, 18, 14, "bench", tag="Bank")
    m.zone(M0 + 2300, TY0 + 1400, 260, 170, "ice")
    for (cx, cy) in ((M0 + 2290, TY0 + 1390), (M0 + 2570, TY0 + 1390), (M0 + 2290, TY0 + 1580), (M0 + 2570, TY0 + 1580)):
        m.decor(cx, cy, "cone")
    LAYOUT["RECTS"]["wetfloor"] = (M0 + 2300, TY0 + 1400, 260, 170)
    m.npc(M0 + 2250, TY0 + 1350, "guel", 90, (340, 0))
    # Rolltreppen + Aufzug zum OG
    for i, ex in enumerate((M0 + 600, M0 + 3200)):
        m.box(ex - 20, TY0 + 1050, 20, 220, 44, "wall", ledge=False)
        m.box(ex + 140, TY0 + 1050, 20, 220, 44, "wall", ledge=False)
        m.portal(ex, TY0 + 1060, 140, 200, "escalator", "Rolltreppe hoch: Abflug (OG)", "og", "esc_up%d" % (i + 1), enter_dir="N")
        m.spawn("esc_down%d" % (i + 1), ex + 70, TY0 + 1330, 90)
    LAYOUT["LINKS"].setdefault("eg", {})["og"] = (M0 + 670, TY0 + 1160)
    m.box(M1 - 300, TY0 + 2000, 70, 34, 64, "elevator", ledge=False, tag="Aufzug")
    m.portal(M1 - 300, TY0 + 2036, 70, 46, "elevator", "Aufzug ▸ Parkdeck", "deck", "lift_deck", group="main")
    m.spawn("lift_eg", M1 - 265, TY0 + 2120, 90)
    # Laufbänder
    # Laufband vor dem Aufzug unterbrochen, damit man davor stehen bleiben kann
    m.zone(M0, TY1 - 420, M1 - 330 - M0, 60, "convE")
    m.zone(M1 - 200, TY1 - 420, 1800, 60, "convE")
    m.zone(M0, TY1 - 340, M1 - M0 + 1600, 60, "convW")
    m.rail(M0, TY1 - 440, M1 - M0 + 1600, 0, 14, "rail", "Handlauf")
    m.rail(M0, TY1 - 270, M1 - M0 + 1600, 0, 14, "rail", "Handlauf")
    # Check-in B
    B0 = M1 + 150
    m.furniture(B0 + 100, B0 + 1400, TY0 + 1850, 280, 2)
    for y in range(TY0 + 250, TY0 + 1500, 380):
        m.counters(B0 + 100, y, 800, "CHECK-IN B")
    m.wc(B0 + 1000, TY0 + 1250)
    # Gepäckausgabe
    G0 = B0 + 1600
    m.zone(G0, TY0 + 100, T1 - G0 - 100, 1600, "carpetb")
    for cx in (G0 + 150, G0 + 1150):
        for y in (TY0 + 250, TY0 + 700, TY0 + 1150):
            m.box(cx, y, 800, 80, 14, "carousel", tag="Gepäckband")
            for k in range(3):
                m.box(cx + 120 + k * 260, y + 140, 22, 16, 18, "suitcase", color=(k + y) % 5, ledge=False, tag="Koffer")
    LAYOUT["POINTS"]["carousels"] = (G0 + 550, TY0 + 700)
    m.npc(G0 + 400, TY0 + 820, "timo", 0)
    m.box(T1 - 400, TY0 + 1500, 260, 44, 22, "gatedesk", label="GEPAECK", tag="Gepäckermittlung")
    m.npc(T1 - 270, TY0 + 1580, "brandt", 90)
    m.box(G0, TY0 + 1800, 1500, 16, 60, "wall", ledge=False)
    for i in range(4):
        m.box(G0 + 1600 + i * 240, TY0 + 1950, 200, 40, 22, "rental", color=i, label=["AUTO24", "MIETWAGEN", "CARGO", "E-RENT"][i], tag="Mietwagen")
    m.wc(T1 - 560, TY0 + 1950)
    m.furniture(G0 + 100, T1 - 200, TY0 + 1700, 300, 5)
    for x in range(G0 + 200, T1 - 400, 260):
        m.box(x, TY0 + 1620, 90, 24, 18, "cart", ledge=False, tag="Gepäckwagen")
    # ---------------- Landseite ----------------
    m.zone(16, TY1 + 16, W - 32, 200, "pavers")
    road(m, 16, TY1 + 216, W - 32, 360, True, 3)
    m.zone(16, TY1 + 576, W - 32, 60, "grass")
    for x in range(400, W - 400, 600):
        m.box(x, TY1 + 586, 120, 40, 16, "planter")
    road(m, 16, TY1 + 636, W - 32, 360, True, 3)
    m.zone(16, TY1 + 996, W - 32, 160, "pavers")
    road(m, 16, TY1 + 1156, 420, H - TY1 - 1172, False, 2)
    road(m, W - 436, TY1 + 1156, 420, H - TY1 - 1172, False, 2)
    road(m, 436, H - 560, W - 872, 360, True, 2)
    for cx in range(1600, W - 1200, 2400):
        for i in range(9):
            m.paint(cx + i * 14, TY1 + 220, 7, 770, "#f2f2f2")
    for x in range(300, W - 300, 700):
        m.decor(x, TY1 + 190, "lamp")
        m.decor(x + 350, TY1 + 1150, "lamp")
    for x in range(800, W - 800, 2600):
        m.box(x, TY1 + 1010, 200, 50, 40, "skylight", ledge=False, tag="Haltestelle")
        m.box(x + 20, TY1 + 1080, 160, 18, 14, "bench", tag="Bank")
    for x in range(500, W - 500, 320):
        m.decor(x, TY1 + 1140, "tree")
    for x in range(T0 + 200, T0 + 3000, 110):
        m.box(x, TY1 + 650, 76, 34, 22, "car", color=1, ledge=False, tag="taxi")
    LAYOUT["ROUTES"]["road_race"] = [(1200, TY1 + 120), (3600, TY1 + 1080), (6200, TY1 + 120), (8800, TY1 + 1080), (11000, TY1 + 120), (12600, TY1 + 1080)]
    m.npc(3000, TY1 + 140, "sami", 90)
    # Parkplatz P1
    PY = TY1 + 1300
    m.zone(500, PY, 3600, 2600, "asphalt")
    parked_cars(m, 600, 4000, PY + 150, 13, seed=1)
    for x in range(700, 4000, 900):
        m.decor(x, PY + 60, "lamp")
    # Parkhaus
    PH0 = 4400
    for i in range(2):
        for j in range(2):
            m.box(PH0 + i * 900, PY + j * 650, 880, 630, 120, "building", ledge=False, tag="Parkhaus")
    m.portal(PH0 + 700, PY + 1300, 400, 220, "ramp", "Rampe hoch: Parkdeck", "deck", "ramp_top")
    m.spawn("ramp_bottom", PH0 + 900, PY + 1600, 90)
    m.box(PH0 + 1820, PY + 500, 70, 34, 64, "elevator", ledge=False, tag="Aufzug")
    m.portal(PH0 + 1820, PY + 536, 70, 46, "elevator", "Aufzug ▸ Parkdeck", "deck", "lift_deck", group="main")
    m.spawn("lift_garage", PH0 + 1855, PY + 620, 90)
    LAYOUT["LINKS"]["eg"]["deck"] = (PH0 + 900, PY + 1410)
    # Bahnhof (Gleise quer über das Gelände)
    BX0, BX1 = 6600, 9000
    TRK = PY + 1800
    m.zone(16, TRK, W - 32, 360, "gravel")
    for yy in (TRK + 60, TRK + 100, TRK + 260, TRK + 300):
        m.paint(16, yy, W - 32, 4, "#8a8f9c")
    m.box(BX0, TRK - 120, BX1 - BX0, 110, 14, "platform", tag="Bahnsteig")
    m.box(BX0, TRK + 370, BX1 - BX0, 110, 14, "platform", tag="Bahnsteig")
    for x in range(BX0 + 200, BX1 - 200, 500):
        m.box(x, TRK - 100, 140, 40, 50, "skylight", ledge=False, tag="Wartehäuschen")
        m.box(x + 200, TRK + 400, 60, 30, 14, "bench", tag="Bank")
    m.box(BX0, PY + 900, BX1 - BX0, 400, 90, "building", ledge=False, tag="Bahnhof")
    m.rail(BX0 + 100, TRK - 130, BX1 - BX0 - 200, 0, 12, "rail", "Bahnsteig-Geländer")
    # Hotel, Tankstelle
    m.box(9400, PY + 100, 1200, 520, 150, "building", ledge=False, tag="Hotel")
    m.box(10900, PY + 200, 800, 300, 50, "canopy", ledge=False, tag="Tankstelle")
    for i in range(3):
        m.box(11000 + i * 220, PY + 560, 40, 24, 24, "ac", ledge=False, tag="Zapfsäule")
    # Skatepark
    SP0, SPY = 9300, PY + 800
    m.zone(SP0, SPY, 3900, 900, "smooth")
    m.halfpipe(SP0 + 200, SPY + 100, 320, 560, 96, "Skatepark-Halfpipe")
    m.box(SP0 + 1600, SPY + 150, 300, 140, 20, "funbox", label="CCX", tag="Skatepark-Funbox")
    m.ramp(SP0 + 1540, SPY + 150, 60, 140, 20, "E", "kicker"); m.ramp(SP0 + 1900, SPY + 150, 60, 140, 20, "W", "kicker")
    m.rail(SP0 + 2200, SPY + 220, 600, 0, 14, "rail", "Skatepark-Rail")
    m.box(SP0 + 2200, SPY + 450, 600, 24, 18, "ledge", tag="Skatepark-Ledge")
    m.ramp(SP0 + 3100, SPY + 60, 80, 780, 70, "E", "quarter", tag="Skatepark-QP")
    m.halfpipe(SP0 + 1500, SPY + 500, 260, 340, 70, "Mini-Ramp")
    m.npc(SP0 + 1250, SPY + 400, "rico2", 90)
    for x in range(SP0 + 200, SP0 + 3800, 700):
        m.decor(x, SPY + 880, "lamp")
    for x in range(700, 4000, 350):
        m.decor(x, PY + 2650, "tree")
    # Figuren draußen
    m.npc(stands[2][0] + 250, TY0 - 300, "wendt", 90)
    m.npc(stands[6][0] + 250, TY0 - 300, "jonas", 90)
    LAYOUT["ROUTES"]["apron_race"] = [(stands[0][0], TAXI_Y + 200), (stands[3][0], TY0 - 200), (stands[6][0], TAXI_Y + 200), (stands[9][0], TY0 - 200),
                                     (stands[11][0], TAXI_Y + 200), (stands[7][0] + 400, TY0 - 650)]
    # Sammelsachen
    bps = {"bp_eg1": (M0 + 1500, TY0 + 1000, 90), "bp_eg2": (G0 + 550, TY0 + 735, 30), "bp_eg3": (stands[4][0] + 430, TY0 - 330, 60),
           "bp_eg4": (300, TY0 - 300, 90), "bp_eg5": (SP0 + 400, SPY + 300, 110), "bp_eg6": (BX0 + 900, TRK - 70, 30),
           "bp_eg7": (12300, APRON_Y0 + 520, 70), "bp_eg8": (2000, PY + 2400, 20)}
    for nm, (x, y, z) in bps.items():
        m.pickup(x, y, nm, z)
    LAYOUT["ITEMS"]["bags"] = [("eg", G0 + 1700, TY0 + 1400), ("eg", stands[8][0] + 300, TY0 - 250), ("eg", BX0 + 1500, TRK + 420),
                               ("og", 0, 0), ("deck", 0, 0)]
    # Fahrzeuge
    sy = TY0 - 68
    veh = [
        ["tug", 44, 28, 20, 0, 80.0, [(T0 + 100, sy - 20), (T1 - 100, sy - 20), (T1 - 100, sy + 20), (T0 + 100, sy + 20)]],
        ["tug", 44, 28, 20, 0, 70.0, [(T1 - 100, sy + 20), (T0 + 100, sy + 20), (T0 + 100, sy - 20), (T1 - 100, sy - 20)]],
        ["fuel", 120, 40, 34, 0, 60.0, [(stands[1][0] + 425, APRON_Y0 + 100), (stands[1][0] + 425, TY0 - 180), (stands[5][0] + 425, TY0 - 180), (stands[5][0] + 425, APRON_Y0 + 100)]],
        ["catering", 110, 44, 44, 0, 55.0, [(stands[7][0] + 425, TY0 - 180), (stands[7][0] + 425, APRON_Y0 + 100), (stands[10][0] + 425, APRON_Y0 + 100), (stands[10][0] + 425, TY0 - 180)]],
        ["followme", 70, 34, 22, 0, 140.0, [(300, TAXI_Y + 40), (W - 300, TAXI_Y + 40), (W - 300, TAXI_Y - 40), (300, TAXI_Y - 40)]],
        ["bus", 210, 52, 34, 0, 90.0, [(stands[0][0] + 425, TY0 - 230), (stands[-1][0] - 425, TY0 - 230), (stands[-1][0] - 425, APRON_Y0 + 200), (stands[0][0] + 425, APRON_Y0 + 200)]],
    ]
    lanes = [TY1 + 276, TY1 + 396, TY1 + 516, TY1 + 696, TY1 + 816, TY1 + 936]
    for i, ly in enumerate(lanes):
        east = i % 2 == 0
        for k in range(3):
            kind = "bus" if (k == 2 and i % 3 != 2) else "car"
            L_, D_, H_ = (210, 52, 34) if kind == "bus" else (76, 34, 22)
            xs = 200 + ((k * 4300 + i * 1300) % (W - 400))
            pts = [(-300, ly), (W + 300, ly)] if east else [(W + 300, ly), (-300, ly)]
            veh.append([kind, L_, D_, H_, (i + k) % 5, 110.0 + 20 * k, pts, {"tp": True, "x0": xs}])
    veh.append(["car", 76, 34, 22, 2, 120.0, [(226, TY1 + 1200), (226, H - 380), (W - 226, H - 380), (W - 226, TY1 + 1200)]])
    veh.append(["bus", 210, 52, 34, 0, 90.0, [(W - 226, TY1 + 1200), (W - 226, H - 380), (226, H - 380), (226, TY1 + 1200)]])
    veh.append(["train", 900, 46, 40, 0, 220.0, [(-1200, TRK + 80), (BX0 + 1200, TRK + 80), (W + 1200, TRK + 80)], {"tp": True, "stop": {"1": 14.0}}])
    veh.append(["train", 900, 46, 40, 0, 200.0, [(W + 1200, TRK + 280), (BX0 + 1200, TRK + 280), (-1200, TRK + 280)], {"tp": True, "stop": {"1": 14.0}}])
    LAYOUT["VEHICLES"]["eg"] = veh
    LAYOUT["CROWD"]["eg"] = [[(T0 + 200, TY0 + 200, T1 - T0 - 400, TY1 - TY0 - 500), 70], [(300, TY1 + 30, W - 600, 160), 25],
                             [(BX0, TRK - 110, BX1 - BX0, 90), 10], [(BX0, TRK + 380, BX1 - BX0, 90), 8], [(600, PY + 100, 3400, 2400), 10],
                             [(SP0, SPY + 700, 3800, 150), 6]]
    m.spawn("start", 6400, TY1 + 120, -90)
    LAYOUT["SPAWNS"]["eg"] = "start"
    m.write((6400, TY1 + 120, -1.5708))


# =====================================================================
# Obergeschoss
# =====================================================================
def build_og():
    W, H = 11600, 3600
    m = Map("Airport_OG", "airport_og", "og", "CCX Flughafen · Abflug (OG)", "airport", W, H, "DEPARTURES")
    TX = W - 3200
    m.zone(16, 16, W - 32, 284, "grass")
    m.box(16, 300, TX + 2400 - 16, 16, 66, "glasswall", ledge=False)
    m.box(TX + 2560, 300, W - TX - 2576, 16, 66, "glasswall", ledge=False)
    # Skybar-Terrasse (außen) mit Halfpipe
    m.zone(TX, 16, 3000, 284, "planks")
    m.box(TX - 16, 16, 16, 284, 40, "wall", ledge=False)
    m.halfpipe(TX + 200, 40, 260, 230, 64, "Skybar-Halfpipe")
    m.box(TX + 1100, 90, 160, 90, 30, "platform", tag="Aussichtspodest")
    m.box(TX + 1500, 90, 160, 90, 30, "platform", tag="Aussichtspodest")
    m.ramp(TX + 1040, 90, 60, 90, 30, "E", "kicker"); m.ramp(TX + 1660, 90, 60, 90, 30, "W", "kicker")
    m.gap("Terrassen-Gap", 800, (TX + 1100, 90, 160, 90), (TX + 1500, 90, 160, 90))
    m.box(TX + 2000, 60, 300, 70, 40, "kiosk", label="SKYBAR", color=4, tag="Skybar")
    m.rail(TX + 40, 30, 2900, 0, 14, "rail", "Terrassengeländer")
    LAYOUT["RECTS"]["terrace"] = (TX, 16, 3000, 284)
    LAYOUT["POINTS"]["terrace"] = (TX + 1380, 140)
    m.npc(TX + 1300, 230, "mira", 90)
    m.npc(TX + 1900, 230, "ben", 90)
    # Gates
    gates, gx, g = [], 600, 1
    while gx < TX - 700:
        gates.append(gx)
        m.box(gx, 360, 220, 40, 22, "gatedesk", label="GATE B%d" % g, tag="Gate B%d" % g)
        for r in range(4):
            m.box(gx - 140, 520 + r * 140, 520, 18, 12, "seats", tag="Sitzreihe")
        m.box(gx + 260, 330, 200, 14, 64, "fids", ledge=False, label="GATE B%d" % g)
        m.decor(gx - 200, 1100, "plant")
        gx += 900
        g += 1
    m.zone(300, 320, TX - 600, 900, "carpetb")
    m.furniture(300, TX - 400, 1150, 280, 0)
    for gx2 in gates:
        m.box(gx2 + 300, 1080, 34, 26, 44, "vending", color=gx2 % 3, ledge=False, tag="Automat")
    m.npc(gates[6] + 110, 440, "berger", 90)
    LAYOUT["POINTS"]["gate_seats"] = (gates[4], 700)
    # Marktplatz / Duty Free
    MY = 1400
    m.shops(400, W - 400, MY, start=2, width=240)
    m.shops(400, W - 400, MY + 600, start=12, width=240)
    m.zone(2600, MY + 100, 3400, 480, "tiles")
    m.box(3200, MY + 220, 300, 30, 18, "ledge", tag="Duty-Free-Ledge")
    m.box(4000, MY + 220, 300, 30, 18, "ledge", tag="Duty-Free-Ledge")
    m.rail(3000, MY + 420, 1800, 0, 12, "rail", "Duty-Free-Rail")
    m.box(5000, MY + 200, 200, 140, 28, "fountain", tag="Brunnen")
    m.furniture(450, W - 450, MY + 520, 300, 2)
    for i, (kx, lb) in enumerate(((6200, "WEIN"), (6700, "UHREN"), (7400, "TECH"), (8400, "SNACKS"), (9400, "KAFFEE"))):
        m.box(kx, MY + 230, 180, 64, 34, "kiosk", label=lb, color=i, tag="Kiosk")
    LAYOUT["RECTS"]["dutyfree"] = (2600, MY + 100, 3400, 480)
    m.npc(3800, MY + 120, "aylin", 90)
    m.zone(400, MY + 100, 1600, 480, "wood")
    for i in range(6):
        for j in range(3):
            m.box(500 + i * 200, MY + 160 + j * 120, 60, 30, 14, "table", tag="Tisch")
    # Lounges & WCs
    m.wc(7200, MY + 80); m.wc(10000, MY + 80); m.wc(1800, 2600)
    m.zone(8016, MY + 116, 1184, 480, "carpet")
    m.box(8000, MY + 100, 16, 500, 60, "wall", ledge=False)
    m.box(8016, MY + 100, 1200, 16, 60, "wall", ledge=False)
    m.box(9200, MY + 100, 16, 360, 60, "wall", ledge=False)
    for i in range(4):
        m.box(8100 + i * 260, MY + 240, 160, 50, 16, "bench", tag="Lounge-Sofa")
    m.box(8600, MY + 450, 300, 40, 30, "kiosk", label="LOUNGE BAR", color=2, tag="Lounge")
    # Crew-Lounge
    m.box(10200, 2700, 16, 884, 50, "wall", ledge=False)
    m.box(10216, 2700, 400, 16, 50, "wall", ledge=False)
    m.box(10800, 2700, 784, 16, 50, "wall", ledge=False)
    m.box(10800, 3000, 300, 50, 16, "table", tag="Crew-Tisch")
    LAYOUT["ITEMS"]["pilotcase"] = [("og", 11000, 3250)]
    # Sicherheitskontrolle
    SY = 2700
    for x in range(3000, 9000, 420):
        m.box(x, SY, 160, 34, 28, "scanner", ledge=False, tag="Scanner")
        m.rail(x + 200, SY - 20, 0, 180, 10, "pipe", "Absperrung")
    m.box(3000, SY + 220, 6000, 16, 12, "ledge", tag="Ablagetisch")
    for x in range(3000, 9000, 300):
        m.rail(x, SY + 300, 220, 0, 9, "pipe", "Absperrung")
        m.rail(x, SY + 380, 220, 0, 9, "pipe", "Absperrung")
    LAYOUT["RECTS"]["security"] = (2900, SY - 60, 6300, 340)
    m.npc(2800, SY + 120, "kowalski", -90)
    # Rolltreppen runter, Aufzug
    for i, ex in enumerate((3400, 6000)):
        m.box(ex - 20, 3150, 20, 240, 44, "wall", ledge=False)
        m.box(ex + 140, 3150, 20, 240, 44, "wall", ledge=False)
        m.portal(ex, 3180, 140, 220, "escalator", "Rolltreppe runter: Ankunft (EG)", "eg", "esc_down%d" % (i + 1), enter_dir="S")
        m.spawn("esc_up%d" % (i + 1), ex + 70, 3080, -90)
    LAYOUT["LINKS"]["og"] = {"eg": (3470, 3300), "deck": (735, 3210)}
    m.box(700, 3150, 70, 34, 64, "elevator", ledge=False, tag="Aufzug")
    m.portal(700, 3186, 70, 46, "elevator", "Aufzug ▸ Terminal EG", "eg", "lift_eg", group="main")
    m.spawn("lift_og", 735, 3290, 90)
    m.zone(600, 1250, TX - 1200, 56, "convE")
    m.zone(600, 1320, TX - 1200, 56, "convW")
    for x in range(500, W - 300, 700):
        m.box(x, 2400, 30, 30, 100, "column", ledge=False)
        m.light(x, 900, 300); m.light(x, 2300, 280)
    for nm, (x, y, z) in {"bp_og1": (TX + 1380, 130, 70), "bp_og2": (gates[2], 660, 30), "bp_og3": (5100, MY + 270, 50),
                          "bp_og4": (8600, MY + 300, 30), "bp_og5": (TX + 450, 150, 90)}.items():
        m.pickup(x, y, nm, z)
    LAYOUT["ITEMS"]["bags"][3] = ("og", gates[-1], 800)
    LAYOUT["CROWD"]["og"] = [[(300, 450, TX - 600, 800), 40], [(400, MY + 100, W - 800, 480), 25], [(2800, 2800, 6400, 300), 15]]
    LAYOUT["SPAWNS"]["og"] = "esc_up1"
    m.write((3470, 3080, -1.5708))


# =====================================================================
# Parkdeck
# =====================================================================
def build_deck():
    W, H = 3600, 2800
    m = Map("Airport_Deck", "airport_deck", "deck", "CCX Parkhaus · Dach", "garage", W, H, "P4")
    for y in (300, 800, 1300, 1800):
        for x in range(300, W - 500, 80):
            m.paint(x, y, 3, 100, "#f2f2f2")
        m.paint(300, y + 100, W - 800, 3, "#f2f2f2")
    k = 0
    for y in (320, 820, 1320, 1820):
        for x in range(320, W - 560, 160):
            if (x // 80 + y // 100) % 3 != 0:
                m.box(x, y, 60, 34, 22, "car", color=k % 5, ledge=False, tag="Auto")
            k += 1
    m.halfpipe(600, 2200, 280, 420, 90, "Parkdeck-Halfpipe")
    m.box(1700, 1050, 300, 100, 18, "funbox", label="P4", tag="Parkdeck-Funbox")
    m.ramp(1640, 1050, 60, 100, 18, "E", "kicker"); m.ramp(2000, 1050, 60, 100, 18, "W", "kicker")
    LAYOUT["POINTS"]["deck_funbox"] = (1850, 1100)
    m.ramp(16, 16, 70, 900, 60, "W", "quarter", tag="Parkdeck-QP")
    m.ramp(W - 86, 700, 70, 900, 60, "E", "quarter", tag="Parkdeck-QP")
    m.rail(900, 1600, 600, 0, 14, "rail", "Parkdeck-Rail")
    m.box(2300, 1600, 400, 22, 18, "ledge", tag="Parkdeck-Ledge")
    m.box(2000, 2300, 260, 140, 34, "platform", tag="Treppenpodest")
    m.ramp(2260, 2300, 90, 140, 34, "W", "stairs")
    m.rail(2260, 2300, 90, 0, 46, "rail", "Treppengeländer")
    m.gap("Treppen-Gap", 900, (2000, 2300, 260, 140), (2360, 2270, 300, 200), False)
    LAYOUT["POINTS"]["stairgap"] = (2300, 2370)
    m.box(2900, 2300, 160, 90, 40, "kiosk", label="PARKEN", color=4, tag="Kassenhaus")
    m.npc(2980, 2420, "ede", 90)
    m.npc(1500, 1200, "rico", 90)
    for x in range(300, W, 500):
        m.decor(x, H - 40, "lamp")
    m.box(W - 300, 160, 70, 34, 64, "elevator", ledge=False, tag="Aufzug")
    m.portal(W - 300, 196, 70, 46, "elevator", "Aufzug ▸ Terminal EG", "eg", "lift_eg", group="main")
    m.spawn("lift_deck", W - 265, 290, 90)
    m.portal(16, H - 300, 240, 284, "ramp", "Rampe runter: Parkhaus (EG)", "eg", "ramp_bottom")
    m.spawn("ramp_top", 420, H - 400, -90)
    LAYOUT["LINKS"]["deck"] = {"eg": (130, H - 160), "og": (W - 265, 220)}
    for nm, (x, y, z) in {"bp_d1": (1850, 1080, 50), "bp_d2": (3400, 1200, 80), "bp_d3": (900, 2400, 100)}.items():
        m.pickup(x, y, nm, z)
    LAYOUT["ITEMS"]["bags"][4] = ("deck", 2600, 600)
    LAYOUT["VEHICLES"]["deck"] = [["car", 60, 34, 22, 2, 70.0, [(250, 700), (W - 600, 700), (W - 600, 1700), (250, 1700)]],
                                  ["car", 60, 34, 22, 4, 60.0, [(W - 600, 1200), (250, 1200), (250, 2050), (W - 600, 2050)]]]
    LAYOUT["CROWD"]["deck"] = [[(300, 400, W - 900, 1800), 8]]
    LAYOUT["SPAWNS"]["deck"] = "ramp_top"
    m.write((420, H - 400, -1.5708))


def write_layout():
    def v(p): return "Vector2(%s, %s)" % (f(float(p[0])), f(float(p[1])))
    L = ["class_name AirportLayout", "extends RefCounted", "## Automatisch erzeugt von tools/gen_airport.py – nicht von Hand ändern.", ""]
    for k in ("RWY_Y", "TAXI_Y", "PUSH_Y", "HOLD_X", "EXIT_X", "TOUCH_X", "LIFTOFF_X", "W"):
        L.append("const %s := %s" % (k, f(float(LAYOUT[k]))))
    L.append("const STANDS := [%s]" % ", ".join(v(s) for s in LAYOUT["STANDS"]))
    L.append("const POINTS := {%s}" % ", ".join('"%s": %s' % (k, v(p)) for k, p in LAYOUT["POINTS"].items()))
    L.append("const RECTS := {%s}" % ", ".join('"%s": Rect2(%d, %d, %d, %d)' % ((k,) + tuple(r)) for k, r in LAYOUT["RECTS"].items()))
    L.append("const ROUTES := {%s}" % ", ".join('"%s": [%s]' % (k, ", ".join(v(p) for p in pts)) for k, pts in LAYOUT["ROUTES"].items()))
    L.append("const ITEMS := {%s}" % ", ".join('"%s": [%s]' % (k, ", ".join('["%s", %d, %d]' % tuple(it) for it in its)) for k, its in LAYOUT["ITEMS"].items()))
    L.append("const NPCS := {%s}" % ", ".join('"%s": ["%s", %s]' % (k, a[0], v(a[1:])) for k, a in LAYOUT["NPCS"].items()))
    L.append("const LINKS := {%s}" % ", ".join('"%s": {%s}' % (a, ", ".join('"%s": %s' % (b, v(p)) for b, p in d.items())) for a, d in LAYOUT["LINKS"].items()))
    L.append("const SPAWNS := {%s}" % ", ".join('"%s": "%s"' % kv for kv in LAYOUT["SPAWNS"].items()))

    def veh(vd):
        opts = vd[7] if len(vd) > 7 else {}
        o = []
        if opts.get("tp"): o.append('"tp": true')
        if "stop" in opts: o.append('"stop": {%s}' % ", ".join('"%s": %s' % (a, f(b)) for a, b in opts["stop"].items()))
        if "x0" in opts: o.append('"x0": %s' % f(float(opts["x0"])))
        return '["%s", %d, %d, %d, %d, %s, [%s], {%s}]' % (vd[0], vd[1], vd[2], vd[3], vd[4], f(float(vd[5])), ", ".join(v(p) for p in vd[6]), ", ".join(o))
    L.append("const VEHICLES := {%s}" % ", ".join('"%s": [%s]' % (a, ", ".join(veh(x) for x in vs)) for a, vs in LAYOUT["VEHICLES"].items()))
    L.append("const CROWD := {%s}" % ", ".join('"%s": [%s]' % (a, ", ".join("[Rect2(%d, %d, %d, %d), %d]" % (tuple(r[0]) + (r[1],)) for r in rs)) for a, rs in LAYOUT["CROWD"].items()))
    with open(os.path.join(ROOT, "scripts", "adventure", "airport_layout.gd"), "w") as fh:
        fh.write("\n".join(L) + "\n")


if __name__ == "__main__":
    build_eg()
    build_og()
    build_deck()
    write_layout()
    print("ok")
