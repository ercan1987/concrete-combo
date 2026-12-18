#!/usr/bin/env python3
"""Level-Feinschliff: füllt leere Flächen der Karriere-Levels mit zusätzlichen Skate-Spots
(Ledges, Rails, Manual-Pads, Funboxen, Banks …) und dekoriert die Ränder passend zum Thema
(Bäume, Laternen, Kisten, Pflanzen …). Dazu Bodenmarkierungen und Graffiti.

Aufruf: python3 tools/level_polish.py [level …]
Mehrfach ausführbar – alte „P_“-Teile werden vorher entfernt. Platzierung ist pro Level fest (Seed).
"""
import os
import random
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from level_lines import ROOT, occupied, v2  # noqa: E402

CELL = 10


# ---------------------------------------------------------------- Belegung
class Grid:
    def __init__(self, W, H):
        self.W, self.H = int(W), int(H)
        self.gw, self.gh = self.W // CELL + 1, self.H // CELL + 1
        self.g = bytearray(self.gw * self.gh)

    def mark(self, x, y, w, h, m=0, v=1):
        x0 = max(0, int((x - m) // CELL)); y0 = max(0, int((y - m) // CELL))
        x1 = min(self.gw - 1, int((x + w + m) // CELL)); y1 = min(self.gh - 1, int((y + h + m) // CELL))
        for cy in range(y0, y1 + 1):
            row = cy * self.gw
            for cx in range(x0, x1 + 1):
                self.g[row + cx] = max(self.g[row + cx], v)

    def free(self, x, y, w, h, m=0):
        if x - m < 0 or y - m < 0 or x + w + m > self.W or y + h + m > self.H:
            return False
        x0 = int((x - m) // CELL); y0 = int((y - m) // CELL)
        x1 = int((x + w + m) // CELL); y1 = int((y + h + m) // CELL)
        for cy in range(y0, y1 + 1):
            row = cy * self.gw
            for cx in range(x0, x1 + 1):
                if self.g[row + cx]:
                    return False
        return True

    def largest(self, border):
        """Größtes freies Rechteck (Zellen) innerhalb des Randes → (x, y, w, h) in Welt-Pixeln."""
        b = border // CELL
        best = (0, None)
        hist = [0] * self.gw
        for cy in range(b, self.gh - b):
            row = cy * self.gw
            for cx in range(self.gw):
                inside = b <= cx < self.gw - b
                hist[cx] = hist[cx] + 1 if inside and not self.g[row + cx] else 0
            st = []
            for cx in range(self.gw + 1):
                hh = hist[cx] if cx < self.gw else 0
                start = cx
                while st and st[-1][1] >= hh:
                    s, sh = st.pop()
                    area = sh * (cx - s)
                    # Seitenverhältnis begrenzen, damit kein endloser Schlauch gewinnt
                    ww = cx - s
                    eff = min(ww, sh * 3) * min(sh, ww * 3)
                    if eff > best[0]:
                        best = (eff, (s * CELL, (cy - sh + 1) * CELL, ww * CELL, sh * CELL))
                    start = s
                st.append((start, hh))
        return best[1]


def parse(txt):
    """Vorhandene Teile: Rechtecke (Rampen, Boxen, Rails, Wasser/Lava), Deko-Punkte, Zonen."""
    occ = occupied(txt)
    deco, zones, pos = [], [], {}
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
        if kind in ("decor", "light", "pickup"):
            deco.append((g[0], g[1], kind))
        elif kind == "zone":
            surf = re.search(r'\nsurface = "(\w+)"', block)
            sz = re.search(r"\nsize = (Vector2i\([^)]*\))", block)
            if surf and sz:
                w, h = v2(sz.group(1))
                zones.append((g[0], g[1], w, h, surf.group(1)))
    return occ, deco, zones


# ---------------------------------------------------------------- Bauteile
class Polish:
    def __init__(self, lv, txt, seed):
        self.lv = lv
        self.rng = random.Random(seed)
        self.W, self.H = v2(re.search(r"\nsize = (Vector2i\([^)]*\))", txt).group(1))
        self.theme = re.search(r'\ntheme = "(\w+)"', txt).group(1)
        self.occ, self.deco, self.zones = parse(txt)
        self.grid = Grid(self.W, self.H)      # Skate-Spots: großzügiger Abstand
        self.dgrid = Grid(self.W, self.H)     # Deko: enger
        for (x, y, w, h, k) in self.occ:
            self.grid.mark(x, y, w, h, 46)
            self.dgrid.mark(x, y, w, h, 26 if not k.startswith("Ramps/") else 40)
        for (x, y, k) in self.deco:
            self.grid.mark(x - 10, y - 10, 20, 20, 50)
            self.dgrid.mark(x - 10, y - 10, 20, 20, 26)
        for (x, y, w, h, s) in self.zones:
            if s in ("water", "lava", "void", "ice", "grass", "court") or s.startswith("conv"):
                self.grid.mark(x, y, w, h, 40)
            if s in ("water", "lava", "void") or s.startswith("conv"):
                self.dgrid.mark(x, y, w, h, 20)
        # Gap-Absprung- und Landeflächen frei halten
        for m in re.finditer(r"\n(?:takeoff|landing) = Rect2i?\(([-\d.]+), ([-\d.]+), ([-\d.]+), ([-\d.]+)\)", txt):
            x, y, w, h = map(float, m.groups())
            self.grid.mark(x, y, w, h, 30)
            self.dgrid.mark(x, y, w, h, 10)
        self.nodes, self.n = [], 0
        self.centers = []
        self.ground = []

    # ---- Grundfunktionen
    def _node(self, parent, base, script, props):
        self.n += 1
        L = ['[node name="P_%s%d" type="Node2D" parent="%s"]' % (base, self.n, parent), 'script = ExtResource("%s")' % script]
        for k, v in props.items():
            L.append("%s = %s" % (k, v))
        self.nodes.append("\n".join(L))

    @staticmethod
    def _v(x, y, i=False):
        return ("Vector2i(%d, %d)" if i else "Vector2(%d, %d)") % (round(x), round(y))

    def box(self, x, y, w, h, height, kind, ledge=True, color=None, label=None):
        p = {"position": self._v(x, y), "size": self._v(w, h, True), "height": height, "kind": '"%s"' % kind}
        if not ledge:
            p["ledge"] = "false"
        if color is not None:
            p["color"] = color
        if label:
            p["label"] = '"%s"' % label
        self._node("Objects", "Box", "box", p)

    def ramp(self, x, y, w, h, height, d, kind, mat=""):
        p = {"position": self._v(x, y), "size": self._v(w, h, True), "dir": '"%s"' % d, "height": height, "kind": '"%s"' % kind}
        if mat:
            p["mat"] = '"%s"' % mat
        self._node("Ramps", "Ramp", "ramp", p)

    def rail(self, x, y, ex, ey, height=10, kind="rail"):
        self._node("Objects", "Rail", "rail", {"position": self._v(x, y), "end": self._v(ex, ey, True), "height": height, "kind": '"%s"' % kind})

    def decor(self, x, y, kind, variant=None, text=None):
        p = {"position": self._v(x, y), "kind": '"%s"' % kind}
        if variant is not None:
            p["variant"] = variant
        if text:
            p["text"] = '"%s"' % text
        self._node("Objects", "Deco", "decor", p)

    def light(self, x, y, r=140, col=None):
        p = {"position": self._v(x, y), "radius": r}
        if col:
            p["color"] = "Color(%.3f, %.3f, %.3f, 1)" % tuple(c / 255 for c in col)
        self._node("Lights", "Light", "light", p)

    def decal(self, x, y, kind, text=None, color=None, scale=None, length=None):
        p = {"position": self._v(x, y), "kind": '"%s"' % kind}
        if text:
            p["text"] = '"%s"' % text
        if color is not None:
            p["color"] = color
        if scale:
            p["scale_px"] = scale
        if length:
            p["length"] = length
        self._node("Ground", "Decal", "decal", p)

    def paint(self, x, y, w, h, col, dashed=False):
        p = {"position": self._v(x, y), "size": self._v(w, h, True), "color": 'Color("%s")' % col}
        if dashed:
            p["dashed"] = "true"
        self._node("Ground", "Paint", "paint", p)

    def zone(self, x, y, w, h, surface):
        self._node("Ground", "Zone", "zone", {"position": self._v(x, y), "size": self._v(w, h, True), "surface": '"%s"' % surface})

    # ---- Skate-Spots (Fußabdruck-Größe, Bau-Funktion)
    def spots(self):
        t = self.theme
        mat = {"docks": "wood", "foundry": "metal", "roof": "metal", "winter": "wood"}.get(t, "concrete")
        ledge_kind = {"docks": "crate", "winter": "snowbox", "mall": "planter"}.get(t, "ledge")
        rail_kind = {"winter": "log", "canal": "pipe", "foundry": "pipe"}.get(t, "rail")
        S = []

        def ledge_pair(x, y, w, h):
            L = min(w - 20, 220)
            self.box(x + (w - L) / 2, y + h / 2 - 36, L, 20, 12, "ledge")
            self.box(x + (w - L) / 2 + 30, y + h / 2 + 16, L - 60, 20, 8, "ledge")
        S.append(((200, 110), ledge_pair))

        def flat_rail(x, y, w, h):
            L = min(w - 20, 260)
            if h > w:
                L = min(h - 20, 260)
                self.rail(x + w / 2, y + (h - L) / 2, 0, L, 10, rail_kind)
            else:
                self.rail(x + (w - L) / 2, y + h / 2, L, 0, 10, rail_kind)
        S.append(((180, 60), flat_rail))

        def manual_pad(x, y, w, h):
            L = min(w - 10, 200)
            self.box(x + (w - L) / 2, y + h / 2 - 26, L, 52, 6, "ledge")
        S.append(((170, 70), manual_pad))

        def kicker_box(x, y, w, h):
            # Kicker → Funbox → Kicker
            L = min(w - 90, 140)
            bx = x + (w - L) / 2
            self.box(bx, y + h / 2 - 30, L, 60, 14, "funbox")
            self.ramp(bx - 40, y + h / 2 - 22, 40, 44, 14, "E", "kicker", mat)
            self.ramp(bx + L, y + h / 2 - 22, 40, 44, 14, "W", "kicker", mat)
        S.append(((240, 100), kicker_box))

        def pyramid(x, y, w, h):
            # Podest mit Banks auf allen vier Seiten
            d, pw, ph = 46, min(w - 92, 120), min(h - 92, 56)
            px, py = x + (w - pw) / 2, y + (h - ph) / 2
            self.ramp(px, py - d, pw, d, 16, "S", "bank", mat)
            self.ramp(px - d, py, d, ph, 16, "E", "bank", mat)
            self.box(px, py, pw, ph, 16, "platform")
            self.ramp(px + pw, py, d, ph, 16, "W", "bank", mat)
            self.ramp(px, py + ph, pw, d, 16, "N", "bank", mat)
        S.append(((200, 150), pyramid))

        def ledge_long(x, y, w, h):
            L = min(w - 20, 300)
            self.box(x + (w - L) / 2, y + h / 2 - 12, L, 24, 14, ledge_kind if ledge_kind != "planter" else "ledge")
        S.append(((260, 50), ledge_long))

        def hubba(x, y, w, h):
            # kleines Podest mit Treppe nach Süden und Handlauf
            pw = min(w - 40, 200)
            px = x + (w - pw) / 2
            self.box(px, y + 10, pw, 60, 20, "platform")
            self.ramp(px + 20, y + 70, pw - 70, 44, 20, "N", "stairs")
            self.rail(px + pw - 36, y + 66, 0, 52, 12, "rail")
        S.append(((240, 140), hubba))

        def planter_set(x, y, w, h):
            self.box(x + w / 2 - 70, y + h / 2 - 40, 60, 36, 14, "planter")
            self.box(x + w / 2 + 10, y + h / 2 + 4, 60, 36, 14, "planter")
        if t in ("mall", "school", "plaza", "park"):
            S.append(((160, 100), planter_set))

        # Themen-Kulissen (große Objekte, die Flächen gliedern – Kanten meist grindbar)
        def props(fn_list):
            for fp in fn_list:
                S.append(fp)
        if t == "docks":
            def stack(x, y, w, h):
                self.box(x + w / 2 - 80, y + h / 2 - 48, 160, 96, 32, "container", color=self.rng.randint(0, 4))
            def crates(x, y, w, h):
                for i, (dx, dy) in enumerate([(0, 0), (44, 0), (22, 44)]):
                    self.box(x + w / 2 - 42 + dx, y + h / 2 - 40 + dy, 40, 40, 36 if i < 2 else 18, "crate")
            props([((200, 130), stack), ((110, 110), crates)])
        elif t == "school":
            def bikes(x, y, w, h):
                for i in range(3):
                    self.rail(x + w / 2 - 70, y + h / 2 - 24 + i * 24, 140, 0, 8, "rail")
            def tables(x, y, w, h):
                self.box(x + w / 2 - 70, y + h / 2 - 20, 56, 40, 12, "table")
                self.box(x + w / 2 + 14, y + h / 2 - 20, 56, 40, 12, "table")
            props([((180, 100), bikes), ((170, 70), tables)])
        elif t == "mall":
            def kiosk(x, y, w, h):
                self.box(x + w / 2 - 55, y + h / 2 - 22, 110, 44, 46, "kiosk")
            def seating(x, y, w, h):
                self.box(x + w / 2 - 80, y + h / 2 - 7, 64, 14, 10, "bench")
                self.box(x + w / 2 + 16, y + h / 2 - 7, 64, 14, 10, "bench")
                self.decor(x + w / 2, y + h / 2 - 20, "plant")
            def fountain(x, y, w, h):
                self.box(x + w / 2 - 70, y + h / 2 - 45, 140, 90, 16, "fountain")
            props([((150, 80), kiosk), ((190, 70), seating), ((180, 130), fountain)])
        elif t == "plaza":
            def car(x, y, w, h):
                self.box(x + w / 2 - 45, y + h / 2 - 22, 90, 44, 20, "car", color=self.rng.randint(0, 4))
            def fountain(x, y, w, h):
                self.box(x + w / 2 - 80, y + h / 2 - 55, 160, 110, 18, "fountain")
            props([((130, 80), car), ((200, 150), fountain)])
        elif t == "roof":
            def ac(x, y, w, h):
                self.box(x + w / 2 - 66, y + h / 2 - 20, 60, 40, 16, "ac")
                self.box(x + w / 2 + 6, y + h / 2 - 20, 60, 40, 16, "ac")
            def sky(x, y, w, h):
                self.box(x + w / 2 - 70, y + h / 2 - 40, 140, 80, 10, "skylight")
            def tower(x, y, w, h):
                self.box(x + w / 2 - 40, y + h / 2 - 30, 80, 60, 60, "watertower")
            props([((160, 70), ac), ((180, 110), sky), ((120, 100), tower)])
        elif t == "winter":
            def cabin(x, y, w, h):
                self.box(x + w / 2 - 110, y + h / 2 - 35, 220, 70, 30, "cabin")
            def snowboxes(x, y, w, h):
                self.box(x + w / 2 - 80, y + h / 2 - 34, 160, 30, 14, "snowbox")
                self.box(x + w / 2 - 50, y + h / 2 + 10, 100, 30, 10, "snowbox")
            props([((260, 100), cabin), ((200, 100), snowboxes)])
        elif t == "foundry":
            def crucible(x, y, w, h):
                self.box(x + w / 2 - 40, y + h / 2 - 40, 80, 80, 24, "crucible")
            def container(x, y, w, h):
                self.box(x + w / 2 - 80, y + h / 2 - 48, 160, 96, 32, "container", color=self.rng.choice([0, 3]))
            props([((120, 120), crucible), ((200, 130), container)])
        elif t == "canal":
            def pipes(x, y, w, h):
                self.rail(x + w / 2 - 110, y + h / 2 - 14, 220, 0, 14, "pipe")
                self.rail(x + w / 2 - 90, y + h / 2 + 14, 180, 0, 8, "pipe")
            props([((240, 80), pipes)])
        elif t == "park":
            def benches(x, y, w, h):
                self.box(x + w / 2 - 70, y + h / 2 - 7, 64, 14, 10, "bench")
                self.box(x + w / 2 + 6, y + h / 2 - 7, 64, 14, 10, "bench")
            props([((170, 60), benches)])
        return S

    def place_spots(self, maxn, border=90, min_area=170 * 120):
        S = self.spots()
        placed = 0
        order = list(range(len(S)))
        self.rng.shuffle(order)
        k = 0
        fails = 0
        while placed < maxn and fails < 12:
            r = self.grid.largest(border)
            if not r:
                break
            x, y, w, h = r
            if w * h < min_area:
                break
            # passende Bauform suchen (rotierend, damit Abwechslung entsteht)
            done = False
            for j in range(len(S)):
                (fw, fh), fn = S[order[(k + j) % len(S)]]
                if fw <= w and fh <= h:
                    # Fußabdruck mittig ins Rechteck, mit etwas Zufall
                    cw, ch = min(w, max(fw, int(w * 0.6))), min(h, max(fh, int(h * 0.55)))
                    cw, ch = min(cw, fw + 80), min(ch, fh + 60)
                    ox = x + (w - cw) / 2 + self.rng.uniform(-0.15, 0.15) * (w - cw)
                    oy = y + (h - ch) / 2 + self.rng.uniform(-0.15, 0.15) * (h - ch)
                    fn(ox, oy, cw, ch)
                    self.grid.mark(ox, oy, cw, ch, 60)
                    self.centers.append((ox + cw / 2, oy + ch / 2))
                    self.dgrid.mark(ox, oy, cw, ch, 30)
                    k += j + 1
                    placed += 1
                    done = True
                    break
            if not done:
                self.grid.mark(x, y, w, h, 0)
                fails += 1
        return placed

    # ---- Deko am Rand
    DRESS = {
        "park": (["tree", "tree", "bush", "bin", "lamp", "bush"], 110),
        "school": (["tree", "bush", "bin", "bollard", "lamp", "bush"], 120),
        "docks": (["barrel", "barrel", "bollard", "cone", "lamp", "barrel"], 110),
        "mall": (["plant", "plant", "bin", "mannequin", "plant"], 120),
        "plaza": (["bin", "hydrant", "bollard", "palm", "lamp", "neon"], 120),
        "canal": (["bush", "bin", "bollard", "lamp", "cone", "bush"], 120),
        "roof": (["dish", "barrel", "cone", "bin", "dish"], 130),
        "winter": (["pine", "pine", "snowman", "lamp", "pine", "bush"], 100),
        "foundry": (["barrel", "barrel", "furnace", "cone", "forklift", "barrel"], 140),
    }

    def dress_edges(self, band=70, extra=0):
        kinds, step = self.DRESS.get(self.theme, (["bush", "bin"], 120))
        n = 0
        # Ränder ablaufen (oben, unten, links, rechts) – innerhalb des Rand-Streifens
        pts = []
        for x in range(60, int(self.W) - 40, step):
            pts.append((x + self.rng.uniform(-20, 20), self.rng.uniform(34, band)))
            pts.append((x + self.rng.uniform(-20, 20), self.H - self.rng.uniform(26, band - 10)))
        for y in range(80, int(self.H) - 40, step):
            pts.append((self.rng.uniform(28, band), y + self.rng.uniform(-20, 20)))
            pts.append((self.W - self.rng.uniform(28, band), y + self.rng.uniform(-20, 20)))
        self.rng.shuffle(pts)
        for (x, y) in pts:
            k = self.rng.choice(kinds)
            if not self.dgrid.free(x - 14, y - 12, 28, 24, 10):
                continue
            if k == "lamp" and self.rng.random() < 0.5:
                k = kinds[0]
            v = self.rng.randint(0, 2)
            if k == "neon":
                self.decor(x, y, k, text=self.rng.choice(["OPEN", "24/7", "BAR", "PIZZA", "SK8"]))
            elif k == "furnace" and not (y < 120):
                k = "barrel"; self.decor(x, y, k, v)
            else:
                self.decor(x, y, k, v)
            self.dgrid.mark(x - 14, y - 12, 28, 24, 18)
            self.grid.mark(x - 14, y - 12, 28, 24, 30)
            n += 1
        return n

    def scatter(self, kinds, count, region=None, m=30):
        """Deko frei im Level (z. B. Bäume auf Wiesen)."""
        n = 0
        x0, y0, x1, y1 = region or (40, 60, self.W - 40, self.H - 40)
        tries = 0
        while n < count and tries < count * 40:
            tries += 1
            x, y = self.rng.uniform(x0, x1), self.rng.uniform(y0, y1)
            if not self.dgrid.free(x - 12, y - 10, 24, 20, m):
                continue
            self.decor(x, y, self.rng.choice(kinds), self.rng.randint(0, 2))
            self.dgrid.mark(x - 12, y - 10, 24, 20, m)
            self.grid.mark(x - 12, y - 10, 24, 20, 40)
            n += 1
        return n

    def grass_trees(self):
        n = 0
        for (x, y, w, h, s) in self.zones:
            if s == "grass" and w * h > 40000:
                kinds = ["tree", "bush", "tree"] if self.theme != "winter" else ["pine", "pine", "bush"]
                n += self.scatter(kinds, int(w * h / 26000), (x + 20, y + 24, x + w - 20, y + h - 14), 34)
        return n

    def ground_art(self, count):
        """Graffiti, Gullys, Pfützen, Reifenspuren auf freiem Boden (nicht auf Wasser)."""
        n = 0
        words = {"school": ["SK8", "ABI 27", "PAUSE", "RAD"], "docks": ["PIER", "SALT", "HAFEN"], "park": ["BETON", "RIDE", "FLOW"],
                 "plaza": ["NEON", "NIGHT", "PLAZA"], "canal": ["FLUT", "DROP", "SK8"], "roof": ["HIGH", "SKY"], "mall": ["SALE", "-50%"],
                 "winter": ["FROST", "BRRR"], "foundry": ["HEISS", "STAHL"]}.get(self.theme, ["SK8"])
        kinds = ["graffiti", "manhole", "grate", "puddle", "tracks"]
        if self.theme in ("mall",):
            kinds = ["graffiti", "grate"]
        if self.theme in ("winter",):
            kinds = ["tracks", "graffiti", "tracks"]
        for _ in range(count * 30):
            if n >= count:
                break
            x, y = self.rng.uniform(80, self.W - 160), self.rng.uniform(100, self.H - 80)
            if not self.dgrid.free(x, y, 70, 30, 6):
                continue
            k = self.rng.choice(kinds)
            if k == "graffiti":
                self.decal(x, y, k, text=self.rng.choice(words), color=self.rng.randint(0, 4), scale=self.rng.choice([2, 3]))
            elif k == "tracks":
                self.decal(x, y, k, length=self.rng.randint(80, 200))
            else:
                self.decal(x, y, k)
            self.dgrid.mark(x, y, 70, 30, 0)
            n += 1
        return n


def remove_old(txt):
    return re.sub(r'\n\[node name="P_[^"]*"[^\n]*(?:\n(?!\[)[^\n]*)*', "", txt)


def apply(lv, plan):
    path = os.path.join(ROOT, lv + ".tscn")
    txt = remove_old(open(path).read())
    P = Polish(lv, txt, hash(lv) & 0xffff if False else sum(map(ord, lv)) * 7919)
    out = plan(P)
    txt = re.sub(r"\n{3,}", "\n\n", txt).rstrip("\n") + "\n\n" + "\n\n".join(P.nodes) + "\n"
    open(path, "w").write(txt)
    print("%-10s +%d Teile %s" % (lv, len(P.nodes), out))


def std(spots, dress=True, ground=6, grass=True, extra=None):
    def plan(P):
        r = {}
        if extra:
            r["extra"] = extra(P)
        r["spots"] = P.place_spots(spots)
        if P.theme in ("plaza", "foundry", "roof"):
            col = {"plaza": (190, 150, 255), "foundry": (255, 150, 70), "roof": (255, 200, 140)}[P.theme]
            for (cx, cy) in P.centers:
                P.light(cx, cy, 150, col)
        if grass:
            r["bäume"] = P.grass_trees()
        if dress:
            r["rand"] = P.dress_edges()
        r["boden"] = P.ground_art(ground)
        return r
    return plan


PLANS = {
    "freibad": std(8),
    "schule": std(12),
    "docks": std(12),
    "mall": std(12, ground=4),
    "park": std(12),
    "plaza": std(12),
    "kanal": std(12),
    "dach": std(10),
    "winter": std(12),
    "giesserei": std(10, ground=5),
}

if __name__ == "__main__":
    lvs = sys.argv[1:] or list(PLANS)
    for lv in lvs:
        apply(lv, PLANS[lv])
