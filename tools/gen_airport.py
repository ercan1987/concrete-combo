#!/usr/bin/env python3
"""Erzeugt die Adventure-Karten des Flughafens (CCX) als Godot-Szenen.

Bereiche:
  airport_eg.tscn   – Erdgeschoss: Vorfeld (außen), Terminal-Halle (Check-in, Gepäckbänder), Vorplatz mit Straße (außen)
  airport_og.tscn   – Obergeschoss: Sicherheitskontrolle, Duty Free, Food Court, Gates, Aussichtsterrasse, Crew-Lounge
  airport_deck.tscn – Parkhaus-Dach (außen)

Aufruf:  python3 tools/gen_airport.py   (schreibt nach godot/scenes/adventure/)
Die Szenen lassen sich danach ganz normal im Godot-Editor weiterbearbeiten.
"""
import os

OUT = os.path.join(os.path.dirname(__file__), "..", "godot", "scenes", "adventure")
SCRIPTS = ["level", "ramp", "box", "rail", "zone", "decor", "light", "paint", "decal", "pickup", "gap", "npc", "portal"]


def f(v):
    if isinstance(v, float):
        return ("%.3f" % v).rstrip("0").rstrip(".")
    return str(v)


class Map:
    def __init__(self, name, level_id, display, theme, w, h, wall_text=""):
        self.name, self.level_id, self.display, self.theme, self.w, self.h = name, level_id, display, theme, w, h
        self.wall_text = wall_text
        self.nodes = []      # (parent, name, script|None, type, props)
        self.count = {}
        self.groups = ["Ground", "Ground/Paint", "Ramps", "Objects", "Lights", "Pickups", "Gaps", "Spawns", "NPCs", "Portals"]

    def _n(self, base):
        self.count[base] = self.count.get(base, 0) + 1
        return "%s%d" % (base, self.count[base])

    def add(self, parent, base, script, props, typ="Node2D"):
        self.nodes.append((parent, self._n(base), script, typ, props))

    # Bausteine
    def zone(self, x, y, w, h, surface):
        self.add("Ground", "Zone_" + surface, "zone", {"position": ("v2", x, y), "size": ("v2i", w, h), "surface": surface})

    def paint(self, x, y, w, h, color="#e2b848", dashed=False):
        self.add("Ground/Paint", "Linie", "paint", {"position": ("v2", x, y), "size": ("v2i", w, h), "color": ("col", color), "dashed": dashed})

    def decal(self, x, y, kind, **kw):
        p = {"position": ("v2", x, y), "kind": kind}
        p.update(kw)
        self.add("Ground", "Decal", "decal", p)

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
        if tag:
            p["tag"] = tag
        self.add("Objects", "Rail", "rail", p)

    def decor(self, x, y, kind, **kw):
        p = {"position": ("v2", x, y), "kind": kind}
        p.update(kw)
        self.add("Objects", kind.capitalize(), "decor", p)

    def light(self, x, y, r=200, color=(255, 236, 200)):
        self.add("Lights", "Licht", "light", {"position": ("v2", x, y), "radius": r, "color": ("c8", color)})

    def pickup(self, x, y, kind="collectible", z=20, name=None):
        if name:
            self.nodes.append(("Pickups", name, "pickup", "Node2D", {"position": ("v2", x, y), "kind": kind, "z": z}))
        else:
            self.add("Pickups", "Item", "pickup", {"position": ("v2", x, y), "kind": kind, "z": z})

    def npc(self, x, y, npc_id, facing=90, patrol=(0, 0)):
        self.nodes.append(("NPCs", "NPC_" + npc_id, "npc", "Node2D", {"position": ("v2", x, y), "npc_id": npc_id, "facing": facing, "patrol": ("v2i", patrol[0], patrol[1])}))

    def portal(self, x, y, w, h, kind, label, target_area="", target_spawn="", group="", enter_dir="any"):
        self.add("Portals", "Portal_" + kind, "portal", {"position": ("v2", x, y), "size": ("v2i", w, h), "kind": kind, "label": label,
                 "target_area": target_area, "target_spawn": target_spawn, "group": group, "enter_dir": enter_dir})

    def spawn(self, name, x, y, deg=0):
        import math
        self.nodes.append(("Spawns", name, None, "Marker2D", {"position": ("v2", x, y), "rotation": math.radians(deg)}))

    def gap(self, name, pts, a, b, both=True):
        self.add("Gaps", "Gap", "gap", {"gap_name": name, "points": pts, "takeoff": ("r2i",) + tuple(a), "landing": ("r2i",) + tuple(b), "both_ways": both})

    def write(self, start):
        lines = ["[gd_scene format=3]", ""]
        for s in SCRIPTS:
            lines.append('[ext_resource type="Script" path="res://scripts/level/%s.gd" id="%s"]' % (s, s))
        lines.append("")
        lines.append('[node name="%s" type="Node2D"]' % self.name)
        lines.append('script = ExtResource("level")')
        lines += ['level_id = "%s"' % self.level_id, 'display_name = "%s"' % self.display, 'theme = "%s"' % self.theme,
                  "size = Vector2i(%d, %d)" % (self.w, self.h), 'wall_text = "%s"' % self.wall_text,
                  'collect_name = "Bordkarte"', 'collect_icon = "bag"', ""]
        lines += ['[node name="Start" type="Marker2D" parent="."]', "position = Vector2(%d, %d)" % start[:2], "rotation = %s" % f(start[2]), ""]
        for g in self.groups:
            parent = "." if "/" not in g else g.rsplit("/", 1)[0]
            nm = g.rsplit("/", 1)[-1]
            lines.append('[node name="%s" type="Node2D" parent="%s"]' % (nm, parent))
            if g in ("Objects", "Pickups", "NPCs"):
                lines.append("y_sort_enabled = true")
            lines.append("")
        for parent, name, script, typ, props in self.nodes:
            lines.append('[node name="%s" type="%s" parent="%s"]' % (name, typ, parent))
            if script:
                lines.append('script = ExtResource("%s")' % script)
            for k, v in props.items():
                lines.append("%s = %s" % (k, val(v)))
            lines.append("")
        os.makedirs(OUT, exist_ok=True)
        with open(os.path.join(OUT, self.name.lower() + ".tscn"), "w") as fh:
            fh.write("\n".join(lines))


def val(v):
    if isinstance(v, tuple):
        t = v[0]
        if t == "v2":
            return "Vector2(%s, %s)" % (f(v[1]), f(v[2]))
        if t == "v2i":
            return "Vector2i(%d, %d)" % (v[1], v[2])
        if t == "r2i":
            return "Rect2i(%d, %d, %d, %d)" % v[1:5]
        if t == "col":
            h = v[1].lstrip("#")
            r, g, b = int(h[0:2], 16) / 255, int(h[2:4], 16) / 255, int(h[4:6], 16) / 255
            return "Color(%s, %s, %s, 1)" % (f(r), f(g), f(b))
        if t == "c8":
            r, g, b = v[1]
            return "Color(%s, %s, %s, 1)" % (f(r / 255), f(g / 255), f(b / 255))
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, str):
        return '"%s"' % v
    return f(v)


def plane(m, x, y, s=1.0, col=0):
    """Verkehrsflugzeug (Nase zeigt nach rechts). x,y = Rumpf links oben."""
    L, T = int(480 * s), int(64 * s)
    m.box(x, y, L, T, int(40 * s), "fuselage", tag="Flugzeug")
    wx = x + int(L * 0.42)
    m.box(wx, y - int(230 * s), int(96 * s), int(230 * s), int(18 * s), "wing", side="n", tag="Tragfläche")
    m.box(wx, y + T, int(96 * s), int(230 * s), int(18 * s), "wing", side="s", tag="Tragfläche")
    m.box(x, y - int(48 * s), int(44 * s), int(48 * s), int(16 * s), "tail", side="n", tag="Leitwerk")
    m.box(x, y + T, int(44 * s), int(48 * s), int(16 * s), "tail", side="s", tag="Leitwerk")


# =====================================================================
# Erdgeschoss
# =====================================================================
def build_eg():
    W, H = 4000, 2800
    m = Map("Airport_EG", "airport_eg", "CCX Flughafen · Erdgeschoss", "airport", W, H, "CCX AIRPORT")
    # --- Böden ---
    m.zone(16, 16, W - 32, 744, "asphalt")                     # Vorfeld
    m.zone(16, 2136, W - 32, 210, "pavers")                    # Gehweg vor dem Terminal
    m.zone(16, 2346, W - 32, 250, "asphalt")                   # Straße
    m.zone(16, 2596, W - 32, 188, "pavers")                    # Gehweg / Parkhaus-Zufahrt
    m.zone(1350, 1880, 1300, 50, "convE")                      # Laufbänder
    m.zone(1350, 1960, 1300, 50, "convW")
    m.zone(1480, 1480, 240, 160, "ice")                        # frisch gewischt!
    m.zone(2800, 900, 1000, 900, "carpetb")                     # Gepäckausgabe
    # Vorfeld-Markierungen
    for x in range(120, W - 200, 120):
        m.paint(x, 700, 60, 3, "#e2b848")
    for y in (120, 420):
        m.paint(200, y, W - 400, 3, "#e2b848", True)
    for x in range(400, W - 300, 700):
        m.paint(x, 120, 3, 300, "#e2b848", True)
    # Straße: Mittellinie + Zebrastreifen
    m.paint(40, 2470, W - 80, 4, "#f2f2f2", True)
    for cx in (700, 1960, 3200):
        for i in range(8):
            m.paint(cx + i * 12, 2350, 6, 244, "#f2f2f2")
    # --- Fassaden (Glas) mit Türen ---
    def facade(y, doors):
        x = 16
        for d0, d1 in doors + [(W - 16, W - 16)]:
            if d0 - x > 0:
                m.box(x, y, d0 - x, 16, 64, "glasswall", ledge=False, tag="Glasfront")
            x = d1
    facade(760, [(880, 980), (1980, 2100), (3080, 3180)])
    facade(2120, [(690, 800), (1940, 2060), (3190, 3300)])
    # Säulen in der Halle
    for x in range(1400, 2700, 220):
        for y in (980, 1560):
            m.box(x, y, 28, 28, 96, "column", ledge=False)
    # --- Check-in (West) ---
    for row, y in enumerate((980, 1180, 1380, 1580)):
        for x0 in (160, 640):
            m.box(x0, y, 380, 26, 20, "counter", tag="Check-in")
        # Absperrbänder vor den Schaltern = Grind-Linien
        m.rail(170, y + 70, 360, 0, 9, "pipe", "Absperrung")
        m.rail(650, y + 70, 360, 0, 9, "pipe", "Absperrung")
    m.box(1080, 1800, 160, 40, 22, "gatedesk", tag="Info-Schalter", label="INFO")
    m.decor(1060, 1830, "plant"); m.decor(1260, 1830, "plant")
    # --- Halle Mitte ---
    m.box(2440, 1220, 140, 70, 34, "kiosk", label="CAFE", color=3, tag="Café")
    for i in range(5):
        m.box(2300 + i * 60, 1330, 40, 20, 14, "table", tag="Tisch")
    m.box(1500, 1200, 200, 120, 24, "platform", tag="Sitzinsel")       # skatebare Insel
    m.ramp(1450, 1200, 50, 120, 24, "E", "bank")
    m.ramp(1700, 1200, 50, 120, 24, "W", "bank")
    m.box(1550, 1700, 160, 18, 14, "bench", tag="Bank")
    m.box(2250, 1700, 160, 18, 14, "bench", tag="Bank")
    m.box(1780, 1720, 70, 70, 18, "planter")
    m.box(2120, 1720, 70, 70, 18, "planter")
    m.rail(1500, 1820, 1150, 0, 14, "rail", "Handlauf")              # Handlauf an den Laufbändern
    m.rail(1500, 2040, 1150, 0, 14, "rail", "Handlauf")
    # Rolltreppe nach oben + Treppe als Deko
    m.box(1860, 1080, 20, 160, 40, "wall", ledge=False)
    m.box(2000, 1080, 20, 160, 40, "wall", ledge=False)
    m.portal(1880, 1090, 120, 140, "escalator", "Rolltreppe hoch: Abflug (OG)", "og", "esc_up", enter_dir="N")
    m.spawn("esc_down", 1940, 1290, 90)
    # Wischzone mit Hütchen
    for x, y in ((1470, 1470), (1730, 1470), (1470, 1650), (1730, 1650)):
        m.decor(x, y, "cone")
    # --- Gepäckausgabe (Ost) ---
    for y in (1000, 1300, 1600):
        m.box(2900, y, 360, 64, 14, "carousel", tag="Gepäckband")
    for i, (x, y) in enumerate(((3330, 1020), (3380, 1350), (3300, 1680), (2860, 1110), (3500, 1450))):
        m.box(x, y, 22, 16, 18, "suitcase", color=i % 5, ledge=False, tag="Koffer")
    m.box(3540, 1860, 180, 40, 22, "gatedesk", label="GEPAECK", tag="Gepäckermittlung")
    m.box(3600, 1960, 64, 32, 60, "elevator", ledge=False, tag="Aufzug")
    m.portal(3600, 1994, 64, 44, "elevator", "Aufzug", group="main")
    m.spawn("lift_eg", 3632, 2070, 90)
    m.box(3800, 900, 30, 1180, 40, "wall", ledge=False)
    # --- Vorfeld (Nord, außen) ---
    plane(m, 560, 330, 1.0)
    plane(m, 2500, 330, 1.0)
    m.box(1000, 470, 70, 290, 40, "jetbridge", tag="Fluggastbrücke")
    m.box(2940, 470, 70, 290, 40, "jetbridge", tag="Fluggastbrücke")
    m.box(1700, 560, 210, 50, 30, "bus", ledge=False, tag="Vorfeldbus")
    for i, (x, y) in enumerate(((1350, 620), (1450, 620), (3600, 560), (3700, 560))):
        m.box(x, y, 60, 40, 28, "container", color=i % 5, tag="Gepäckcontainer")
    m.box(1300, 520, 44, 30, 20, "tug", ledge=False, tag="Gepäckschlepper")
    m.box(3500, 640, 44, 30, 20, "tug", ledge=False, tag="Gepäckschlepper")
    for x in range(300, 3800, 500):
        m.decor(x, 720, "cone")
    m.ramp(1800, 16, 700, 70, 34, "N", "bank", tag="Lärmschutzwall")   # Bank an der Nordkante
    m.ramp(3200, 16, 600, 70, 34, "N", "bank", tag="Lärmschutzwall")
    m.ramp(16, 120, 70, 500, 40, "W", "bank", tag="Lärmschutzwall")
    m.box(2150, 200, 120, 60, 20, "platform", tag="Wartungsrampe")
    m.ramp(2090, 200, 60, 60, 20, "E", "kicker")
    # --- Vorplatz & Straße (Süd, außen) ---
    for i, x in enumerate(range(300, 3800, 330)):
        m.box(x, 2380, 76, 34, 22, "car", color=i % 5, ledge=False, tag="taxi" if i % 2 == 0 else "Auto")
    m.box(2400, 2500, 220, 54, 34, "bus", ledge=False, tag="Shuttlebus")
    for x in range(200, 3800, 400):
        m.box(x, 2180, 90, 40, 18, "planter", tag="Pflanzkübel")
        m.decor(x + 170, 2230, "lamp")
    for x in (900, 2700):
        m.box(x, 2270, 140, 18, 14, "bench", tag="Bank")
    m.box(1200, 2640, 300, 22, 16, "ledge", tag="Bordstein-Ledge")
    m.rail(1600, 2680, 300, 0, 12, "rail", "Geländer")
    m.decor(3000, 2700, "bin")
    # Parkhaus-Zufahrt
    m.box(16, 2600, 160, 184, 60, "wall", ledge=False)
    m.portal(176, 2610, 170, 150, "ramp", "Rampe hoch: Parkdeck", "deck", "ramp_top")
    m.spawn("ramp_bottom", 460, 2560, 0)
    # --- Licht ---
    for x in range(300, W, 600):
        for y in (1100, 1700):
            m.light(x, y, 260)
    # --- Bordkarten (Sammelobjekte) ---
    for nm, (x, y, z) in {"bp_eg1": (1600, 1260, 44), "bp_eg2": (3080, 1330, 30), "bp_eg3": (1040, 600, 60),
                          "bp_eg4": (2210, 230, 40), "bp_eg5": (1330, 2650, 30), "bp_eg6": (3880, 2700, 20)}.items():
        m.pickup(x, y, "collectible", z, nm)
    # --- Figuren ---
    m.npc(1160, 1870, "lena", 90)
    m.npc(3630, 1920, "brandt", 90)
    m.npc(2860, 1390, "timo", 0)
    m.npc(820, 1820, "okafor", 90)
    m.npc(2300, 660, "jonas", 90)
    m.npc(720, 660, "wendt", 90)
    m.npc(1460, 1440, "guel", 90, (300, 0))
    m.npc(1300, 2290, "sami", 90)
    m.npc(2500, 1320, "nele", 90)
    m.box(2200, 830, 260, 14, 70, "fids", ledge=False, label="ABFLUG")
    m.box(1180, 830, 200, 14, 70, "fids", ledge=False, label="ANKUNFT")
    m.box(3300, 830, 240, 14, 70, "fids", ledge=False, label="GEPAECKBAND")
    m.spawn("start", 2000, 2300, -90)
    m.write((2000, 2300, -1.5708))
    return m


# =====================================================================
# Obergeschoss
# =====================================================================
def build_og():
    W, H = 3600, 1800
    m = Map("Airport_OG", "airport_og", "CCX Flughafen · Abflug (OG)", "airport", W, H, "DEPARTURES")
    m.zone(200, 16, 960, 300, "planks")                 # Aussichtsterrasse (außen)
    m.zone(2500, 360, 1084, 1000, "carpetb")             # Gate-Bereich
    m.zone(2400, 1440, 1000, 50, "convE")
    m.zone(2400, 1500, 1000, 50, "convW")
    # Fassade Nord (Fenster zum Vorfeld) mit Tür zur Terrasse
    m.box(16, 316, 560, 16, 64, "glasswall", ledge=False)
    m.box(680, 316, W - 696, 16, 64, "glasswall", ledge=False)
    m.box(1160, 16, 16, 300, 30, "wall", ledge=False)
    # Terrasse: Geländer, Plattformen mit Gap, Kicker
    m.rail(220, 40, 920, 0, 14, "rail", "Terrassengeländer")
    m.box(300, 120, 140, 90, 30, "platform", tag="Aussichtspodest")
    m.box(640, 120, 140, 90, 30, "platform", tag="Aussichtspodest")
    m.ramp(240, 120, 60, 90, 30, "E", "kicker")
    m.ramp(780, 120, 60, 90, 30, "W", "kicker")
    m.gap("Terrassen-Gap", 800, (300, 120, 140, 90), (640, 120, 140, 90))
    m.decor(980, 200, "plant"); m.decor(1080, 200, "plant")
    # Sicherheitskontrolle
    for i, x in enumerate(range(1150, 2500, 240)):
        m.box(x, 1300, 130, 30, 26, "scanner", ledge=False, tag="Scanner")
        m.rail(x + 150, 1290, 0, 120, 10, "pipe", "Absperrung")
    m.box(1100, 1450, 1400, 14, 12, "ledge", tag="Ablagetisch")
    # Duty Free & Shops
    for i, (x, y, w, lb) in enumerate(((1300, 760, 260, "DUTY FREE"), (1640, 760, 200, "PARFUM"), (1920, 760, 200, "SWEETS"),
                                       (1300, 1040, 160, "TECH"), (2100, 1040, 200, "BOOKS"))):
        m.box(x, y, w, 70, 44, "shopfront", label=lb, color=i, tag="Shop")
    m.box(1600, 980, 240, 24, 16, "ledge", tag="Duty-Free-Ledge")
    m.rail(1560, 1180, 420, 0, 12, "rail", "Duty-Free-Rail")
    # Food Court
    for i, (x, lb) in enumerate(((240, "BURGER"), (480, "PIZZA"), (720, "SUSHI"))):
        m.box(x, 440, 180, 70, 40, "kiosk", label=lb, color=i + 1, tag="Imbiss")
    for x in range(260, 1000, 110):
        for y in (650, 790, 930):
            m.box(x, y, 60, 28, 14, "table", tag="Tisch")
    m.box(240, 1080, 700, 20, 16, "bench", tag="Sitzbank")
    # Gates
    for y in (460, 640, 820, 1000, 1180):
        m.box(2620, y, 260, 18, 12, "seats", tag="Sitzreihe")
        m.box(3060, y, 260, 18, 12, "seats", tag="Sitzreihe")
    m.box(3240, 340, 200, 36, 22, "gatedesk", label="GATE B7", tag="Gate B7")
    m.box(2620, 340, 200, 36, 22, "gatedesk", label="GATE B6", tag="Gate B6")
    m.decor(2950, 380, "plant")
    for x, y in ((2560, 560), (3500, 560), (2560, 920), (3500, 920), (2560, 1280), (3500, 1280)):
        m.decor(x, y, "plant")
    for x in (2950, 2950):
        m.decor(x, 1300, "bin")
    m.box(2560, 1320, 40, 40, 30, "column", ledge=False)
    m.rail(2620, 1240, 700, 0, 12, "rail", "Gate-Rail")
    # Crew-Lounge (Raum mit Tür)
    m.box(2900, 1580, 16, 204, 50, "wall", ledge=False)
    m.box(2916, 1580, 220, 16, 50, "wall", ledge=False)
    m.box(3236, 1580, 348, 16, 50, "wall", ledge=False)
    m.box(3100, 1680, 120, 40, 16, "table", tag="Crew-Tisch")
    m.decor(3500, 1700, "plant")
    # Rolltreppe nach unten, Aufzug
    m.box(1640, 1560, 20, 180, 40, "wall", ledge=False)
    m.box(1780, 1560, 20, 180, 40, "wall", ledge=False)
    m.portal(1660, 1600, 120, 150, "escalator", "Rolltreppe runter: Ankunft (EG)", "eg", "esc_down", enter_dir="S")
    m.spawn("esc_up", 1720, 1520, -90)
    m.box(260, 1480, 64, 32, 60, "elevator", ledge=False, tag="Aufzug")
    m.portal(260, 1514, 64, 44, "elevator", "Aufzug", group="main")
    m.spawn("lift_og", 292, 1600, 90)
    # Säulen
    for x in range(400, 3400, 400):
        m.box(x, 560 if x > 1100 else 1300, 28, 28, 96, "column", ledge=False)
    for x in range(300, W, 600):
        m.light(x, 900, 280)
    for nm, (x, y, z) in {"bp_og1": (710, 160, 60), "bp_og2": (2750, 560, 30), "bp_og3": (1700, 1000, 40), "bp_og4": (600, 1050, 30)}.items():
        m.pickup(x, y, "collectible", z, nm)
    m.npc(3330, 400, "berger", 90)
    m.npc(1240, 1480, "kowalski", -90)
    m.npc(1780, 1200, "aylin", 90)
    m.npc(620, 260, "mira", 90)
    m.npc(1000, 240, "ben", 90)
    m.box(2900, 345, 220, 14, 64, "fids", ledge=False, label="GATES B2-B7")
    m.box(1500, 1520, 200, 14, 60, "fids", ledge=False, label="ABFLUG")
    m.write((1720, 1520, -1.5708))
    return m


# =====================================================================
# Parkdeck
# =====================================================================
def build_deck():
    W, H = 2400, 1600
    m = Map("Airport_Deck", "airport_deck", "CCX Parkhaus · Dach", "garage", W, H, "P4")
    for y in (260, 700, 1140):
        for x in range(200, 2200, 70):
            m.paint(x, y, 3, 100, "#f2f2f2")
        m.paint(200, y + 100, 1960, 3, "#f2f2f2")
    for i, (x, y) in enumerate(((220, 280), (430, 280), (780, 280), (1270, 720), (1550, 720), (300, 1160), (900, 1160), (1900, 1160), (1690, 280))):
        m.box(x, y, 60, 34, 22, "car", color=i % 5, ledge=False, tag="Auto")
    # Skate-Spots
    m.box(1000, 560, 260, 90, 18, "funbox", label="P4", tag="Parkdeck-Funbox")
    m.ramp(940, 560, 60, 90, 18, "E", "kicker"); m.ramp(1260, 560, 60, 90, 18, "W", "kicker")
    m.ramp(16, 16, 60, 500, 56, "W", "quarter", tag="Parkdeck-QP")
    m.ramp(W - 76, 400, 60, 600, 56, "E", "quarter", tag="Parkdeck-QP")
    m.ramp(400, 16, 900, 60, 40, "N", "bank", tag="Parkdeck-Bank")
    m.rail(500, 940, 500, 0, 14, "rail", "Parkdeck-Rail")
    m.rail(1400, 940, 0, 160, 14, "pipe", "Parkdeck-Rohr")
    m.box(1600, 900, 300, 20, 18, "ledge", tag="Parkdeck-Ledge")
    m.box(700, 1400, 240, 120, 32, "platform", tag="Treppenpodest")
    m.ramp(940, 1400, 80, 120, 32, "W", "stairs")
    m.rail(940, 1400, 80, 0, 44, "rail", "Treppengeländer")
    m.gap("Treppen-Gap", 900, (700, 1400, 240, 120), (1030, 1380, 260, 180), False)
    m.box(1950, 1260, 120, 70, 40, "kiosk", label="PARKEN", color=4, tag="Kassenhaus")
    for x in range(200, 2300, 500):
        m.decor(x, 1560, "lamp")
    m.box(2100, 160, 64, 32, 60, "elevator", ledge=False, tag="Aufzug")
    m.portal(2100, 194, 64, 44, "elevator", "Aufzug", group="main")
    m.spawn("lift_deck", 2132, 280, 90)
    m.portal(16, 1420, 170, 164, "ramp", "Rampe runter: Vorplatz (EG)", "eg", "ramp_bottom")
    m.spawn("ramp_top", 320, 1380, -90)
    for nm, (x, y, z) in {"bp_d1": (1130, 600, 50), "bp_d2": (2300, 700, 70)}.items():
        m.pickup(x, y, "collectible", z, nm)
    m.npc(1200, 820, "rico", 90)
    m.npc(2000, 1360, "ede", 90)
    m.write((320, 1380, -1.5708))
    return m


if __name__ == "__main__":
    build_eg()
    build_og()
    build_deck()
    print("ok")
