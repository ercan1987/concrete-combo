#!/usr/bin/env python3
"""Gemeinsamer Baukasten für die handgebauten Level (Godot-Szenen unter godot/scenes/levels/).

Jedes Level hat ein eigenes Skript tools/gen_<id>.py, das mit dieser Klasse Stück für Stück gebaut wird.
Koordinaten: x nach rechts, y nach unten (Draufsicht), Höhen in Pixeln über dem Boden.
"""
import math
import os

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "godot")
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


_BL = None


def _blacklist():
    """Gaps, die der automatische Sprungtest nicht schafft (werden beim Bauen weggelassen)."""
    global _BL
    if _BL is None:
        import json
        p = os.path.join(os.path.dirname(os.path.abspath(__file__)), "gap_blacklist.json")
        _BL = json.load(open(p)) if os.path.exists(p) else {}
    return _BL


class Level:
    def __init__(self, lid, node, display, theme, size, collect_name, collect_icon, wall_text="", wall_text_x=90):
        self.lid, self.node, self.display, self.theme, self.size = lid, node, display, theme, size
        self.collect_name, self.collect_icon, self.wall_text, self.wall_text_x = collect_name, collect_icon, wall_text, wall_text_x
        self.nodes, self.count, self.goals = [], {}, []

    def _n(self, base):
        self.count[base] = self.count.get(base, 0) + 1
        return "%s%d" % (base, self.count[base])

    off = (0, 0)

    def add(self, parent, base, script, props, name=None):
        ox, oy = self.off
        if ox or oy:
            props = dict(props)
            for k in ("position",):
                if k in props: props[k] = ("v2", props[k][1] + ox, props[k][2] + oy)
            for k in ("takeoff", "landing"):
                if k in props: props[k] = ("r2i", props[k][1] + ox, props[k][2] + oy, props[k][3], props[k][4])
            if "stash" in props and tuple(props["stash"][1:]) != (0, 0):
                props["stash"] = ("v2i", props["stash"][1] + ox, props["stash"][2] + oy)
        self.nodes.append((parent, name or self._n(base), script, props))

    # ---------- Boden ----------
    def zone(self, x, y, w, h, surface):
        self.add("Ground", "Zone_" + surface, "zone", {"position": ("v2", x, y), "size": ("v2i", w, h), "surface": surface})

    def paint(self, x, y, w, h, color="#f4f1e8", dashed=False):
        self.add("Ground", "Linie", "paint", {"position": ("v2", x, y), "size": ("v2i", w, h), "color": ("col", color), "dashed": dashed})

    def decal(self, x, y, kind, **kw):
        p = {"position": ("v2", x, y), "kind": kind}
        p.update(kw)
        self.add("Ground", "Deko", "decal", p)

    def base_floor(self, surface):
        """Bodenbelag über das ganze (erweiterte) Level – ganz unten, unter allen anderen Zonen."""
        WD, HT = self.size
        self.nodes.insert(0, ("Ground", "Zone_Grund", "zone", {"position": ("v2", 16, 16), "size": ("v2i", WD - 32, HT - 32), "surface": surface}))

    # ---------- Außenbereiche (unregelmäßiger Umriss) ----------
    def block(self, x, y, w, h, look="wall", face=True):
        """Nicht befahrbare Fläche (wirkt wie die Levelwand). look: wall, green, roofs, snow, none."""
        p = {"position": ("v2", x, y), "size": ("v2i", w, h), "look": look}
        if not face: p["face"] = False
        self.add("Ground", "Aussen", "block", p)

    def frame(self, ox, oy, W0, H0, opens=None, look="wall", thick=32):
        """Alte Außenwände eines verschobenen Altbereichs als Mauern (nur Seiten, die nicht am Levelrand liegen).
        opens: {"N": [(von, bis)], ...} in Weltkoordinaten entlang der Wand."""
        opens = opens or {}
        WD, HT = self.size
        save, self.off = self.off, (0, 0)
        def segs(a, b, op):
            cur = a
            for (o0, o1) in sorted(op):
                if o0 > cur: yield (cur, o0)
                cur = max(cur, o1)
            if cur < b: yield (cur, b)
        h = thick // 2
        out = []
        if oy > 0:
            for (a, b) in segs(ox, ox + W0, opens.get("N", ())): out.append((a, oy + 16 - thick, b - a, thick))
        if oy + H0 < HT:
            for (a, b) in segs(ox, ox + W0, opens.get("S", ())): out.append((a, oy + H0 - 16, b - a, thick))
        if ox > 0:
            for (a, b) in segs(oy + 16, oy + H0 - 16, opens.get("W", ())): out.append((ox + 16 - thick, a, thick, b - a))
        if ox + W0 < WD:
            for (a, b) in segs(oy + 16, oy + H0 - 16, opens.get("E", ())): out.append((ox + W0 - 16, a, thick, b - a))
        for r in out:
            self.block(*r, look)
        self.off = save
        return out

    def frame_auto(self, ox, oy, W0, H0, look="wall", thick=32, reach=24, pad=12):
        """Alte Außenwände nur dort stehen lassen, wo im Altbereich etwas direkt an der Wand steht
        (Quarterpipes, Decks, Kisten); alles andere bleibt offen. Liefert die gesetzten Mauerstücke."""
        WD, HT = self.size
        save, self.off = self.off, (0, 0)
        occ = {"N": [], "S": [], "W": [], "E": []}
        for (parent, name, script, props) in self.nodes:
            if script not in ("box", "ramp") or "position" not in props or "size" not in props:
                continue
            x, y = props["position"][1], props["position"][2]
            if script == "ramp" and props.get("sort_add"):
                y -= props["sort_add"]
            w, h = props["size"][1], props["size"][2]
            if not (ox - 4 <= x <= ox + W0 + 4 and oy - 4 <= y <= oy + H0 + 4):
                continue
            # nur Rampen, die zur Wand hin ansteigen, brauchen eine Rückwand (sonst wird die Kante einfach ein Drop)
            if script != "ramp":
                continue
            d = props.get("dir", "")
            if d == "N" and y <= oy + 16 + reach: occ["N"].append((x - pad, x + w + pad))
            if d == "S" and y + h >= oy + H0 - 16 - reach: occ["S"].append((x - pad, x + w + pad))
            if d == "W" and x <= ox + 16 + reach: occ["W"].append((y - pad, y + h + pad))
            if d == "E" and x + w >= ox + W0 - 16 - reach: occ["E"].append((y - pad, y + h + pad))
        def merge(iv, lo, hi):
            out = []
            for (a, b) in sorted(iv):
                a, b = max(a, lo), min(b, hi)
                if b <= a: continue
                if out and a <= out[-1][1] + 40:
                    out[-1] = (out[-1][0], max(out[-1][1], b))
                else:
                    out.append((a, b))
            return out
        res = []
        if oy > 0:
            for (a, b) in merge(occ["N"], ox, ox + W0): res.append((a, oy + 16 - thick, b - a, thick))
        if oy + H0 < HT:
            for (a, b) in merge(occ["S"], ox, ox + W0): res.append((a, oy + H0 - 16, b - a, thick))
        if ox > 0:
            for (a, b) in merge(occ["W"], oy + 16, oy + H0 - 16): res.append((ox + 16 - thick, a, thick, b - a))
        if ox + W0 < WD:
            for (a, b) in merge(occ["E"], oy + 16, oy + H0 - 16): res.append((ox + W0 - 16, a, thick, b - a))
        for r in res:
            self.block(*r, look)
        self.off = save
        return res

    def old_walls(self, W0, H0, east_open=(), south_open=(), look="wall", thick=32, east_to=None, south_to=None):
        """Alte Ost-/Südwand des ursprünglichen Levels als Mauer stehen lassen – mit Durchgängen (Listen von (von, bis))."""
        def segs(a, b, opens):
            cur = a
            for (o0, o1) in sorted(opens):
                if o0 > cur: yield (cur, o0)
                cur = max(cur, o1)
            if cur < b: yield (cur, b)
        for (y0, y1) in segs(16, east_to or H0 + thick // 2, east_open):
            self.block(W0 - 16, y0, thick, y1 - y0, look)
        for (x0, x1) in segs(16, south_to or W0 - 16, south_open):
            self.block(x0, H0 - 16, x1 - x0, thick, look)

    # ---------- Hindernisse ----------
    def box(self, x, y, w, h, height, kind, open_front=(), **kw):
        """open_front: Liste (x0, x1) in Weltkoordinaten – dort bleibt die Vorderseite offen (Treppe/Rampe schließt an)."""
        if open_front:
            kw["front_gaps"] = ("pia", [v - x for pair in open_front for v in pair])
        p = {"position": ("v2", x, y), "size": ("v2i", w, h), "height": height, "kind": kind}
        p.update(kw)
        self.add("Objects", kind.capitalize(), "box", p)

    def box_on(self, x, y, w, h, above, kind, on, **kw):
        """Kiste auf einer anderen Kiste: on=(Höhe der Unterlage, Unterkante der Unterlage)."""
        base, bottom = on
        kw["base_h"] = base
        sa = round(max(0, bottom - (y + h) + 0.3), 2)
        if sa: kw["sort_add"] = sa
        self.box(x, y, w, h, base + above, kind, **kw)

    def ramp(self, x, y, w, h, height, dir, kind="quarter", on=None, **kw):
        """on=(Höhe der Kiste, Unterkante der Kiste): Rampe steht auf einer Kiste (Dach, Deck)."""
        parent = "Ramps"
        if on:
            kw["base"] = on[0]
            kw["sort_add"] = round(on[1] - y + 0.2, 2)
            parent = "Objects"
        if "base" in kw: kw["base_h"] = kw.pop("base")
        sa = kw.get("sort_add", 0)
        p = {"position": ("v2", x, y + sa), "size": ("v2i", w, h), "dir": dir, "height": height, "kind": kind}
        p.update(kw)
        self.add(parent, kind.capitalize(), "ramp", p)

    def rail(self, x, y, ex, ey, height=12, kind="rail", tag="", **kw):
        sa = kw.pop("sort_add", 0)
        p = {"position": ("v2", x, y + sa), "end": ("v2i", ex, ey), "height": height, "kind": kind}
        if sa: p["sort_add"] = sa
        if tag: p["tag"] = tag
        p.update(kw)
        self.add("Objects", "Rail", "rail", p)

    def path(self, pts, kind="rail", tag="", post_base=None, sort_until=0):
        """Kurven-Rail aus Punkten (x, y, z); Segmente stoßen aneinander und werden beim Grinden verbunden."""
        for i in range(len(pts) - 1):
            (x0, y0, z0), (x1, y1, z1) = pts[i], pts[i + 1]
            kw = {"height2": z1} if z1 != z0 else {}
            pb = post_base(x0, y0) if callable(post_base) else (post_base or 0)
            if pb: kw["post_base"] = pb
            if sort_until and max(y0, y1) < sort_until:
                kw["sort_add"] = sort_until - y0
            self.rail(x0, y0, x1 - x0, y1 - y0, z0, kind, tag, **kw)

    def stairset(self, x, y, w, h, height, dir="N", rails=(), tag="", rail_h=12, base=0, rail_kind="rail"):
        """Treppe mit Handläufen. rails: Seiten 'l'/'r' (bezogen auf die Fahrtrichtung bergab)."""
        self.ramp(x, y, w, h, height, dir, "stairs", tag=tag, **({"base": base} if base else {}))
        b = base
        for side in rails:
            if dir == "N":      # steigt nach Norden: unten = Süden
                rx = x - 4 if side == "l" else x + w + 4
                self.rail(rx, y + h + 2, 0, -h - 2, b + rail_h, rail_kind, tag + "-Handlauf", height2=height + rail_h)
            elif dir == "S":
                rx = x - 4 if side == "l" else x + w + 4
                self.rail(rx, y - 2, 0, h + 2, b + rail_h, rail_kind, tag + "-Handlauf", height2=height + rail_h)
            elif dir == "W":    # steigt nach Westen: unten = Osten
                ry = y - 4 if side == "l" else y + h + 4
                self.rail(x + w + 2, ry, -w - 2, 0, b + rail_h, rail_kind, tag + "-Handlauf", height2=height + rail_h)
            else:
                ry = y - 4 if side == "l" else y + h + 4
                self.rail(x - 2, ry, w + 2, 0, b + rail_h, rail_kind, tag + "-Handlauf", height2=height + rail_h)

    def halfpipe(self, x, y, flat, length, height, depth, axis="x", mat="wood", tag="Halfpipe", deck=40, deck_kind="deck"):
        """Halfpipe: axis x = Rampen links/rechts (Fahrt quer), axis y = Rampen oben/unten."""
        if axis == "x":
            self.box(x, y, deck, length, height, deck_kind, tag=tag + "-Deck")
            self.ramp(x + deck, y, depth, length, height, "W", "quarter", mat=mat, tag=tag)
            self.ramp(x + deck + depth + flat, y, depth, length, height, "E", "quarter", mat=mat, tag=tag)
            self.box(x + deck + 2 * depth + flat, y, deck, length, height, deck_kind, tag=tag + "-Deck")
            return (x + deck + depth, y, flat, length)
        self.box(x, y, length, deck, height, deck_kind, tag=tag + "-Deck")
        self.ramp(x, y + deck, length, depth, height, "N", "quarter", mat=mat, tag=tag)
        self.ramp(x, y + deck + depth + flat, length, depth, height, "S", "quarter", mat=mat, tag=tag)
        self.box(x, y + deck + 2 * depth + flat, length, deck, height, deck_kind, tag=tag + "-Deck")
        return (x, y + deck + depth, length, flat)

    def decor(self, x, y, kind, on=None, **kw):
        """on=(Höhe, Unterkante des Decks): Deko steht auf einem Deck und wird davor sortiert."""
        if on:
            kw["elev"] = on[0]
            kw["sort_add"] = round(max(0, on[1] - y + 0.3), 2)
            y = y + kw["sort_add"]
        p = {"position": ("v2", x, y), "kind": kind}
        p.update(kw)
        self.add("Objects", kind.capitalize(), "decor", p)

    def light(self, x, y, radius=140, color="#ffd68c"):
        self.add("Lights", "Licht", "light", {"position": ("v2", x, y), "radius": radius, "color": ("col", color)})

    def switch(self, x, y, gate, stash=(0, 0), cash=8):
        self.add("Objects", "Schalter", "switch", {"position": ("v2", x, y), "gate_id": gate, "stash": ("v2i",) + tuple(stash), "stash_cash": cash})

    # ---------- Sammeln, Gaps, Ziele ----------
    def pickup(self, x, y, kind, z=24, letter=None):
        p = {"position": ("v2", x, y), "kind": kind, "z": z}
        if letter: p["letter"] = letter
        self.add("Pickups", {"letter": "Buchstabe", "collectible": "Sammel", "tape": "Geheim"}[kind], "pickup", p)

    def letters(self, spots):
        for (x, y, z), L in zip(spots, "GRIND"):
            self.pickup(x, y, "letter", z=z, letter=L)

    def collectibles(self, spots):
        for (x, y, z) in spots:
            self.pickup(x, y, "collectible", z=z)

    def gap(self, name, pts, a, b, both=False):
        if name in _blacklist().get(self.lid, ()):
            return
        self.add("Gaps", "Gap", "gap", {"gap_name": name, "points": pts, "takeoff": ("r2i",) + tuple(a), "landing": ("r2i",) + tuple(b), "both_ways": both})

    def goal(self, gid, typ, text, cash, value=0, tag=""):
        self.goals.append({"id": gid, "type": typ, "value": value, "tag": tag, "text": text, "cash": cash})

    # ---------- Schreiben ----------
    start_off = (0, 0)

    def write(self, start):
        start = (start[0] + self.start_off[0], start[1] + self.start_off[1], start[2])
        out = os.path.join(ROOT, "scenes", "levels", self.lid + ".tscn")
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
        L += ['[node name="%s" type="Node2D"]' % self.node, 'script = ExtResource("level")', 'level_id = "%s"' % self.lid,
              'display_name = "%s"' % self.display, 'theme = "%s"' % self.theme, "size = Vector2i(%d, %d)" % self.size]
        if self.wall_text:
            L += ['wall_text = "%s"' % self.wall_text, "wall_text_x = %d" % self.wall_text_x]
        L += ['collect_name = "%s"' % self.collect_name, 'collect_icon = "%s"' % self.collect_icon,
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
        with open(out, "w") as fh:
            fh.write("\n".join(L))
        print("%s.tscn" % self.lid, len(self.nodes), "Nodes")


N, S, E, W = "N", "S", "E", "W"
UP, DOWN, LEFT, RIGHT = -math.pi / 2, math.pi / 2, math.pi, 0.0
