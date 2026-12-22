#!/usr/bin/env python3
"""Spot-Baukasten für die erweiterten Level: drehbare Vorlagen (Treppen-Gap, Funbox, Bowl, Spine, Kicker-Gap,
Rail-Garten, Ledge-Plaza, Quarter-Wand, Bank-Kanal, Pump-Track, Drop, Hubba …).

Jede Vorlage wird in einem lokalen Rahmen gebaut („Abfahrtsrichtung“ = lokal +y) und mit orient=S/N/E/W in die Welt gedreht.
Alle Vorlagen melden ihre Grundfläche an (claim); Überschneidungen brechen den Bau mit einer Meldung ab.
"""

N, S, E, W = "N", "S", "E", "W"
FILL_MARGIN = 0     # Abstand zwischen Hindernissen verschiedener Spots (beim Auffüllen größer)
VEC = {N: (0, -1), S: (0, 1), E: (1, 0), W: (-1, 0)}


def _dir_of(v):
    for k, d in VEC.items():
        if d == v:
            return k
    raise ValueError(v)


def claim(m, x, y, w, h, name, margin=0, kind="solid", owner=None):
    """Fläche anmelden. kind "solid" = Hindernis, "clear" = Lande-/Auslauffläche (darf sich mit anderen Landeflächen
    überschneiden, aber nicht mit Hindernissen). Teile mit gleichem owner dürfen sich überlappen."""
    occ = m.__dict__.setdefault("occ", [])
    x0, y0, w0, h0 = x - margin, y - margin, w + 2 * margin, h + 2 * margin
    for e in occ:
        ox, oy, ow, oh, on = e[:5]
        ok = e[5] if len(e) > 5 else "solid"
        oo = e[6] if len(e) > 6 else None
        if owner is not None and oo == owner:
            continue
        if kind == "clear" and ok == "clear":
            continue
        if x0 < ox + ow and ox < x0 + w0 and y0 < oy + oh and oy < y0 + h0:
            raise SystemExit("ÜBERLAPPUNG: %s %s mit %s %s" % (name, (x, y, w, h), on, (ox, oy, ow, oh)))
    occ.append((x, y, w, h, name, kind, owner))


def free(m, x, y, w, h, name="frei"):
    """Fläche nur reservieren (z. B. Altbereich, Wege, Anlauf)."""
    claim(m, x, y, w, h, name)


def block(m, x, y, w, h, look="wall", face=True):
    claim(m, x, y, w, h, "Außenbereich")
    m.block(x, y, w, h, look, face)


def steps(m, x0, y0, x1, y1, n, look="wall", corner="SE", face=True):
    """Füllt eine Ecke des Rechtecks (x0,y0)-(x1,y1) treppenartig mit n Blöcken (schräger Rand).
    corner = Ecke, an der der Block am breitesten ist (NE, NW, SE, SW)."""
    W, H = x1 - x0, y1 - y0
    for k in range(n):
        if corner in ("SE", "SW"):
            by0 = y0 + H * k // n; by1 = y0 + H * (k + 1) // n; bw = W * (k + 1) // n
        else:
            by0 = y0 + H * k // n; by1 = y0 + H * (k + 1) // n; bw = W * (n - k) // n
        bx = x1 - bw if corner in ("SE", "NE") else x0
        block(m, bx, by0, bw, by1 - by0, look, face)


class T:
    """Lokaler Rahmen (LW x LH) an Weltposition (x, y), gedreht nach orient (lokal +y zeigt in diese Richtung)."""

    _ids = 0

    def __init__(self, m, x, y, LW, LH, orient=S, name="Spot", do_claim=True):
        self.m, self.x, self.y, self.LW, self.LH, self.o = m, x, y, LW, LH, orient
        T._ids += 1
        self.owner = "%s#%d" % (name, T._ids)
        self.name = name
        self.do_claim = do_claim
        WD, HT = m.size
        wx, wy, ww, wh = self.rect(0, 0, LW, LH)
        if wx < 16 or wy < 16 or wx + ww > WD - 16 or wy + wh > HT - 16:
            raise SystemExit("AUSSERHALB: %s %s" % (name, (wx, wy, ww, wh)))

    def _solid(self, r, margin=None):
        if self.do_claim:
            claim(self.m, r[0], r[1], r[2], r[3], self.name, margin=FILL_MARGIN if margin is None else min(margin, FILL_MARGIN), owner=self.owner)

    def clear(self, lx, ly, lw, lh):
        """Lande-/Auslauffläche dieses Spots freihalten."""
        if self.do_claim:
            r = self.rect(lx, ly, lw, lh)
            claim(self.m, r[0], r[1], r[2], r[3], self.name, kind="clear", owner=self.owner)

    def rect(self, lx, ly, lw, lh):
        x, y, LW, LH, o = self.x, self.y, self.LW, self.LH, self.o
        if o == S: return (x + lx, y + ly, lw, lh)
        if o == N: return (x + LW - lx - lw, y + LH - ly - lh, lw, lh)
        if o == E: return (x + ly, y + lx, lh, lw)
        return (x + LH - ly - lh, y + lx, lh, lw)

    def pt(self, lx, ly):
        x, y, LW, LH, o = self.x, self.y, self.LW, self.LH, self.o
        if o == S: return (x + lx, y + ly)
        if o == N: return (x + LW - lx, y + LH - ly)
        if o == E: return (x + ly, y + lx)
        return (x + LH - ly, y + lx)

    def d(self, ld):
        vx, vy = VEC[ld]
        o = self.o
        if o == S: return _dir_of((vx, vy))
        if o == N: return _dir_of((-vx, -vy))
        if o == E: return _dir_of((vy, vx))
        return _dir_of((-vy, vx))

    # --- Bausteine im lokalen Rahmen ---
    def box(self, lx, ly, lw, lh, H, kind, front_open=(), **kw):
        x, y, w, h = self.rect(lx, ly, lw, lh)
        self._solid((x, y, w, h))
        if front_open and self.o == S:
            kw["open_front"] = [(x + a, x + b) for (a, b) in front_open]
        self.m.box(x, y, w, h, H, kind, **kw)

    def ramp(self, lx, ly, lw, lh, H, ld, kind="bank", **kw):
        x, y, w, h = self.rect(lx, ly, lw, lh)
        self._solid((x, y, w, h))
        self.m.ramp(x, y, w, h, H, self.d(ld), kind, **kw)

    def rail(self, lx0, ly0, lx1, ly1, z0, kind="rail", tag="", z1=None, **kw):
        x0, y0 = self.pt(lx0, ly0)
        x1, y1 = self.pt(lx1, ly1)
        self._solid((min(x0, x1) - 6, min(y0, y1) - 6, abs(x1 - x0) + 12, abs(y1 - y0) + 12))
        if z1 is not None and z1 != z0:
            kw["height2"] = z1
        self.m.rail(x0, y0, x1 - x0, y1 - y0, z0, kind, tag, **kw)

    def rail_on(self, lx0, ly0, lx1, ly1, base, up, kind="rail", tag="", box_bottom_l=None):
        """Rail auf einer Kiste (Höhe base): richtige Tiefensortierung über sort_add."""
        x0, y0 = self.pt(lx0, ly0)
        x1, y1 = self.pt(lx1, ly1)
        kw = {"post_base": base}
        if box_bottom_l is not None:
            bx, by, bw, bh = self.rect(*box_bottom_l)
            kw["sort_add"] = max(0, by + bh - min(y0, y1) + 1)
        if y1 < y0:
            x0, y0, x1, y1 = x1, y1, x0, y0
        self.m.rail(x0, y0, x1 - x0, y1 - y0, base + up, kind, tag, **kw)

    def stairs(self, lx, ly, lw, lh, H, tag, rails=True, rail_kind="rail", rail_h=12):
        """Treppe, die lokal nach Norden ansteigt (oben = ly), mit Handläufen links/rechts."""
        self.ramp(lx, ly, lw, lh, H, N, "stairs", tag=tag)
        if rails:
            for rx in (lx - 4, lx + lw + 4):
                self.rail(rx, ly + lh + 2, rx, ly - 2, rail_h, rail_kind, tag + "-Handlauf", z1=H + rail_h)

    def gap(self, name, pts, a, b, both=False):
        self.clear(*b)
        if both:
            self.clear(*a)
        self.m.gap(name, pts, self.rect(*a), self.rect(*b), both)

    def zone(self, lx, ly, lw, lh, surface):
        self.m.zone(*self.rect(lx, ly, lw, lh), surface)

    def decor(self, lx, ly, kind, **kw):
        x, y = self.pt(lx, ly)
        self._solid((x - 10, y - 20, 20, 24), margin=2)
        self.m.decor(x, y, kind, **kw)


# ======================= Vorlagen =======================

def stairs_gap(m, x, y, tag, orient=S, H=32, mat="concrete", plat="platform", gap=None, pts=350, rail_kind="rail", hubba=False):
    """Podest mit Treppe (Handläufe) und Auffahrts-Bank; Gap von der Podestkante über die Treppe. Lokal 230 x ~330."""
    sl = max(44, int(H * 1.6))
    bl = int(H * 2.3)
    pd = 80
    LW, LH = 230, pd + max(sl, bl) + 150
    t = T(m, x, y, LW, LH, orient, tag)
    t.box(0, 0, LW, pd, H, plat, front_open=[(20, 124), (150, 214)], tag=tag + "-Podest")
    if hubba:
        t.ramp(20 + 14, pd, 76, sl, H, N, "stairs", tag=tag)
        for hx in (20, 110):
            t.rail(hx + 7, pd + sl + 2, hx + 7, pd - 2, 8, "hubba", tag + "-Hubba", z1=H + 8)
            t.box(hx, pd + sl - 6, 14, 6, 6, "ledge", ledge=False, tag="Sockel")
    else:
        t.stairs(20, pd, 104, sl, H, tag, rail_kind=rail_kind)
    t.ramp(150, pd, 64, bl, H, N, "bank", mat=mat, tag=tag + "-Auffahrt")
    t.gap(gap or (tag + "-Gap"), pts, (20, pd - 26, 104, 28), (0, pd + sl + 10, 140, 130))
    return t


def funbox(m, x, y, tag, orient=S, L=180, H=24, mat="concrete", kind="funbox", label="", rail=True, pts=300):
    """Funbox mit Bänken auf allen Seiten und Rail oben. Lokal (L+120) x 220."""
    LW, LH = L + 120, 220
    t = T(m, x, y, LW, LH, orient, tag)
    t.box(60, 60, L, 100, H, kind, tag=tag, **({"label": label} if label else {}))
    t.ramp(60, 0, L, 60, H, S, "bank", mat=mat, tag=tag)
    t.ramp(60, 160, L, 60, H, N, "bank", mat=mat, tag=tag)
    t.ramp(0, 60, 60, 100, H, E, "bank", mat=mat, tag=tag)
    t.ramp(60 + L, 60, 60, 100, H, W, "bank", mat=mat, tag=tag)
    if rail:
        t.rail_on(72, 110, 60 + L - 12, 110, H, 14, "rail", tag + "-Rail", box_bottom_l=(60, 60, L, 100))
    if L <= 210:
        t.gap(tag + "-Sprung", pts, (0, 60, 60, 100), (60 + L, 50, 60, 120), both=True)
    else:
        t.gap(tag + "-Sprung", pts, (60, 0, L, 60), (50, 160, L + 20, 80), both=True)
    return t


def kicker_gap(m, x, y, tag, orient=S, w=120, dist=150, H=16, mat="wood", over=None, pts=300):
    """Kicker (Anfahrt lokal von oben) → Flug über dist → Landebank. Lokal w x (40+dist+60+110)."""
    LH = 40 + dist + 60 + 110
    t = T(m, x, y, w, LH, orient, tag)
    t.ramp(0, 0, w, 40, H, S, "kicker", mat=mat, tag=tag + "-Kicker")
    t.ramp(0, 40 + dist, w, 60, H, N, "bank", mat=mat, tag=tag + "-Landung")
    if over == "barrels":
        for k in range(3):
            t.decor(w / 2 - 30 + k * 30, 40 + dist / 2, "barrel")
    elif over == "cones":
        for k in range(4):
            t.decor(10 + k * (w - 20) / 3, 40 + dist / 2, "cone")
    elif over == "hydrant":
        t.decor(w / 2, 40 + dist / 2, "hydrant")
    t.gap(tag, pts, (0, 0, w, 40), (-10, 40 + dist - 10, w + 20, 60 + 110))
    return t


def spine(m, x, y, tag, orient=S, L=220, H=32, mat="concrete", pts=350):
    """Zwei Bänke Rücken an Rücken; Transfer-Gap in beide Richtungen. Lokal L x 480."""
    LH = 480
    t = T(m, x, y, L, LH, orient, tag)
    t.ramp(0, 190, L, 50, H, S, "bank", mat=mat, tag=tag)
    t.ramp(0, 240, L, 50, H, N, "bank", mat=mat, tag=tag)
    t.gap(tag + "-Transfer", pts, (0, 200, L, 40), (0, 292, L, 180))
    t.gap(tag + "-Transfer", pts, (0, 240, L, 40), (0, 8, L, 180))
    return t


def quarter_wall(m, x, y, tag, orient=S, L=300, H=40, mat="wood", deck="deck", depth=44, lip=True):
    """Quarterpipes vor einer Wand/einem Deck (Deck lokal oben, Rampe fällt nach lokal +y ab). Lokal L x (30+depth+120)."""
    LH = 30 + depth + 120
    t = T(m, x, y, L, LH, orient, tag)
    t.box(0, 0, L, 30, H, deck, tag=tag + "-Deck")
    t.ramp(0, 30, L, depth, H, N, "quarter", mat=mat, tag=tag)
    t.clear(0, 30 + depth, L, 120)
    return t


def bowl(m, x, y, tag, w=360, h=280, H=44, mat="concrete", pts=400):
    """Bowl mit Deck rundum, Einfahrt über eine Bank im Süden. Welt-Ausrichtung fest. Fläche (w+60) x (h+60+90)."""
    D = 30
    q = 48
    claim(m, x, y, w + 2 * D, h + 2 * D + 90, tag)
    m.box(x, y, w + 2 * D, D, H, "platform", tag=tag + "-Deck")
    m.box(x, y + D, D, h, H, "platform", tag=tag + "-Deck")
    m.box(x + D + w, y + D, D, h, H, "platform", tag=tag + "-Deck")
    ox = x + D + w // 2 - 80
    m.box(x, y + D + h, w + 2 * D, D, H, "platform", tag=tag + "-Deck", open_front=[(ox, ox + 160)])
    m.ramp(ox, y + 2 * D + h, 160, 90, H, N, "bank", mat=mat, tag=tag + "-Einfahrt")
    bx, by = x + D, y + D
    m.ramp(bx, by, w, q, H, N, "quarter", mat=mat, tag=tag)
    m.ramp(bx, by + h - q, w, q, H, S, "quarter", mat=mat, tag=tag)
    m.ramp(bx, by + q, q, h - 2 * q, H, W, "quarter", mat=mat, tag=tag)
    m.ramp(bx + w - q, by + q, q, h - 2 * q, H, E, "quarter", mat=mat, tag=tag)
    m.zone(bx + q, by + q, w - 2 * q, h - 2 * q, "concrete")
    m.gap(tag + "-Drop", pts, (x, y + D + h, w + 2 * D, D), (bx + q, by + q, w - 2 * q, h - 2 * q))
    return (x, y, w + 2 * D, h + 2 * D + 90)


def bank_channel(m, x, y, tag, orient=S, L=600, gapw=200, H=32, mat="concrete", waves=2):
    """Snake-Run: zwei Bänke gegenüber, dazwischen Pump-Wellen. Lokal (gapw+120) x L, Fahrt entlang lokal y."""
    LW = gapw + 120
    t = T(m, x, y, LW, L, orient, tag)
    t.ramp(0, 0, 60, L, H, W, "bank", mat=mat, tag=tag)
    t.ramp(60 + gapw, 0, 60, L, H, E, "bank", mat=mat, tag=tag)
    for k in range(waves):
        wy = int(L * (k + 1) / (waves + 1)) - 30
        t.ramp(60, wy, gapw, 30, 12, S, "bank", mat=mat, tag="Pump-Welle")
        t.ramp(60, wy + 30, gapw, 30, 12, N, "bank", mat=mat, tag="Pump-Welle")
    return t


def pump_track(m, x, y, tag, orient=S, w=260, rows=4, mat="concrete"):
    """Reihen kleiner Wellen (Rollers). Lokal w x rows*110."""
    LH = rows * 110
    t = T(m, x, y, w, LH, orient, tag)
    for k in range(rows):
        t.ramp(0, k * 110 + 25, w, 30, 10, S, "bank", mat=mat, tag=tag)
        t.ramp(0, k * 110 + 55, w, 30, 10, N, "bank", mat=mat, tag=tag)
    return t


def drop(m, x, y, tag, orient=S, L=200, H=40, plat="platform", mat="concrete", pts=350):
    """Hohes Podest: Auffahrt über eine Bank (lokal oben), Drop über die Vorderkante mit Gap. Lokal L x 470."""
    LH = 470
    t = T(m, x, y, L, LH, orient, tag)
    t.ramp(0, 0, L, 90, H, S, "bank", mat=mat, tag=tag + "-Auffahrt")
    t.box(0, 90, L, 80, H, plat, tag=tag)
    t.gap(tag + "-Drop", pts, (0, 140, L, 30), (-10, 176, L + 20, 290))
    return t


def ledge_plaza(m, x, y, w, h, tag, variant=0, surface="pavers", ledge="ledge", bench="bench", rail=True):
    """Granit-Platz: Ledges, Bänke, Manual-Pad, Flat Bar – Anordnung je variant. Welt-Ausrichtung."""
    claim(m, x, y, w, h, tag)
    m.zone(x, y, w, h, surface)
    cx, cy = x + w // 2, y + h // 2
    if variant % 3 == 0:
        m.box(x + 40, y + 50, w - 80, 22, 14, ledge, tag=tag + "-Ledge")
        m.box(x + 40, y + h - 80, (w - 120) // 2, 22, 14, ledge, tag=tag + "-Ledge")
        m.box(x + w // 2 + 20, y + h - 80, (w - 120) // 2, 22, 8, ledge, tag="Manual-Pad")
        if rail:
            m.rail(x + 60, cy, w - 120, 0, 12, "rail", tag + "-Flat Bar")
    elif variant % 3 == 1:
        m.box(x + 40, y + 40, 22, h - 80, 14, ledge, tag=tag + "-Ledge")
        m.box(x + w - 62, y + 40, 22, h - 80, 14, ledge, tag=tag + "-Ledge")
        m.box(cx - 60, cy - 20, 120, 40, 8, ledge, tag="Manual-Pad")
        if rail:
            m.rail(x + 100, y + 40, w - 200, 0, 12, "rail", tag + "-Flat Bar")
            m.rail(x + 100, y + h - 40, w - 200, 0, 12, "rail", tag + "-Flat Bar")
    else:
        m.box(x + 40, y + 40, (w - 100) // 2, 22, 14, ledge, tag=tag + "-Ledge")
        m.box(x + w // 2 + 10, y + 40, (w - 100) // 2, 22, 20, ledge, tag=tag + "-Ledge")
        m.box(x + 60, y + h - 70, 90, 30, 10, bench, tag="Bank")
        m.box(x + w - 150, y + h - 70, 90, 30, 10, bench, tag="Bank")
        if rail:
            m.rail(x + 60, cy, (w - 120) // 2, 0, 12, "rail", tag + "-Kinked Rail")
            m.rail(x + 60 + (w - 120) // 2, cy, (w - 120) // 2, 0, 12, "rail", tag + "-Kinked Rail", height2=4)
    return (x, y, w, h)


def rail_garden(m, x, y, tag, orient=S, L=420, mat="concrete"):
    """Flat Bar, Down Rail an einer Bank, Kinked Rail und Rundrohr. Lokal L x 300."""
    t = T(m, x, y, L, 300, orient, tag)
    t.rail(20, 40, L - 20, 40, 12, "rail", tag + "-Flat Bar")
    t.ramp(20, 100, 120, 60, 20, W, "bank", mat=mat, tag=tag + "-Bank")
    t.rail(30, 150, 140 + 120, 150, 24, "rail", tag + "-Down Rail", z1=8)
    t.rail(L - 220, 220, L - 100, 220, 12, "pipe", tag + "-Kinked Rail")
    t.rail(L - 100, 220, L - 20, 220, 12, "pipe", tag + "-Kinked Rail", z1=4)
    return t


def manual_pads(m, x, y, tag, n=3, orient=S, kind="ledge"):
    """Reihe flacher Manual-Pads mit Abstand (Manual-Linie). Lokal 140 x n*110."""
    t = T(m, x, y, 140, n * 110, orient, tag)
    for k in range(n):
        t.box(10, k * 110 + 20, 120, 50, 7, kind, tag="Manual-Pad")
    return t


def wall_ride(m, x, y, tag, orient=S, L=220, H=56, kind="wall"):
    """Wand zum Wallriden mit Bank davor. Lokal L x 140."""
    t = T(m, x, y, L, 140, orient, tag)
    t.box(0, 0, L, 16, H, kind, ledge=False, tag=tag)
    t.clear(0, 16, L, 54)
    t.ramp(20, 70, L - 40, 40, 14, N, "bank", mat="concrete", tag=tag + "-Bank")
    return t


def platform_transfer(m, x, y, tag, orient=S, w=160, gapl=120, H=32, plat="platform", mat="concrete", pts=350):
    """Zwei Plattformen mit Lücke dazwischen (Transfer), Auffahrt-Bank an der ersten. Lokal w x (80+120+gapl+120+40)."""
    LH = 80 + 120 + gapl + 120 + 40
    t = T(m, x, y, w, LH, orient, tag)
    t.ramp(0, 0, w, 80, H, S, "bank", mat=mat, tag=tag + "-Auffahrt")
    t.box(0, 80, w, 120, H, plat, tag=tag + "-A")
    t.box(0, 200 + gapl, w, 120, H - 8, plat, tag=tag + "-B")
    t.ramp(0, 320 + gapl, w, 40, H - 8, N, "bank", mat=mat, tag=tag + "-Abfahrt")
    t.gap(tag, pts, (0, 160, w, 40), (0, 200 + gapl, w, 120))
    return t


# ======================= Deko =======================

def row(m, x0, y0, x1, y1, n, kind, **kw):
    for k in range(n):
        f = k / max(1, n - 1)
        m.decor(round(x0 + (x1 - x0) * f), round(y0 + (y1 - y0) * f), kind, **kw)


def lamps(m, pts, kind="lamp", light=None):
    for (x, y) in pts:
        m.decor(x, y, kind)
        if light:
            m.light(x, y - 30, 150, light)


def _free_at(m, x, y, w, h, margin, solid_only=False):
    for e in m.__dict__.get("occ", []):
        ox, oy, ow, oh = e[:4]
        if solid_only and len(e) > 5 and e[5] == "clear":
            continue
        if x - margin < ox + ow and ox < x + w + margin and y - margin < oy + oh and oy < y + h + margin:
            return False
    return True


def scatter(m, x0, y0, x1, y1, n, items, seed=1, margin=34):
    """Verteilt Straßenmöbel/Deko zufällig auf freie Flächen (meidet alle angemeldeten Spots samt Anlauf).
    items: Liste von ("decor", kind) oder ("box", kind, w, h, height, tag)."""
    import random
    rnd = random.Random(seed)
    placed = 0
    tries = 0
    while placed < n and tries < n * 60:
        tries += 1
        it = items[rnd.randrange(len(items))]
        if it[0] == "decor":
            w, h = 24, 24
        else:
            w, h = it[2], it[3]
            if rnd.random() < 0.5 and it[1] in ("bench", "ledge", "planter", "crate", "container"):
                w, h = h, w
        x = rnd.randrange(int(x0), int(max(x0 + 1, x1 - w)))
        y = rnd.randrange(int(y0), int(max(y0 + 1, y1 - h)))
        if not _free_at(m, x, y, w, h, margin):
            continue
        if it[0] == "decor":
            m.decor(x + 12, y + 20, it[1], **(it[2] if len(it) > 2 else {}))
            claim(m, x, y, w, h, "Deko")
        else:
            m.box(x, y, w, h, it[4], it[1], tag=it[5])
            claim(m, x, y, w, h, it[5])
        placed += 1
    return placed


STREET = [("decor", "lamp"), ("decor", "bin"), ("decor", "tree"), ("box", "bench", 70, 22, 10, "Bank"),
          ("box", "planter", 64, 64, 14, "Pflanzkübel"), ("decor", "bollard"), ("box", "ledge", 110, 22, 12, "Bordstein-Ledge")]


# ======================= Kleine Spots (für das Auffüllen) =======================

def a_frame(m, x, y, tag, orient=S, L=160, H=24, mat="concrete", pts=250):
    """A-Frame: zwei Bänke Rücken an Rücken mit Rail auf dem Grat. Lokal L x 300."""
    t = T(m, x, y, L, 300, orient, tag)
    t.ramp(0, 100, L, 50, H, S, "bank", mat=mat, tag=tag)
    t.ramp(0, 150, L, 50, H, N, "bank", mat=mat, tag=tag)
    t.rail(10, 150, L - 10, 150, H + 10, "rail", tag + "-Rail")
    t.gap(tag + "-Sprung", pts, (0, 105, L, 40), (0, 205, L, 90))
    return t


def ledge_set(m, x, y, tag, orient=S, L=260, kind="ledge"):
    """Drei parallele Ledges in verschiedenen Höhen. Lokal L x 200."""
    t = T(m, x, y, L, 200, orient, tag)
    for k, (yy, hh) in enumerate([(20, 8), (85, 14), (150, 20)]):
        t.box(0, yy, L - k * 30, 24, hh, kind, tag=tag)
    return t


def bump_to_bar(m, x, y, tag, orient=S, L=140, H=18, mat="concrete"):
    """Bank mit Rail über die Kante (Bump to Bar). Lokal 120 x (L+120)."""
    t = T(m, x, y, 120, L + 120, orient, tag)
    t.ramp(20, 0, 80, 60, H, S, "bank", mat=mat, tag=tag + "-Bank")
    t.rail(60, 10, 60, L + 60, H + 8, "rail", tag + "-Rail", z1=10)
    t.clear(20, L + 66, 80, 54)
    return t


def mini_ramp(m, x, y, tag, orient=S, L=160, H=28, mat="wood"):
    """Mini-Halfpipe (zwei Quarter ohne Decks). Lokal L x 230."""
    t = T(m, x, y, L, 230, orient, tag)
    t.ramp(0, 0, L, 50, H, N, "quarter", mat=mat, tag=tag)
    t.ramp(0, 180, L, 50, H, S, "quarter", mat=mat, tag=tag)
    t.clear(0, 50, L, 130)
    t.zone(0, 50, L, 130, "wood" if mat == "wood" else "concrete")
    return t


def picnic(m, x, y, tag, orient=S, kind="table", bench="bench"):
    """Picknick-Ecke: Tisch mit zwei Bänken (alles grindbar). Lokal 140 x 120."""
    t = T(m, x, y, 140, 120, orient, tag)
    t.box(10, 40, 120, 40, 14, kind, tag=tag)
    t.box(10, 10, 120, 20, 9, bench, tag="Bank")
    t.box(10, 90, 120, 20, 9, bench, tag="Bank")
    return t


def planter_gap(m, x, y, tag, orient=S, kind="planter", H=16, pts=250):
    """Zwei Pflanzkübel mit Lücke: von Kübel zu Kübel springen. Lokal 100 x 300."""
    t = T(m, x, y, 100, 300, orient, tag)
    t.box(10, 20, 80, 80, H, kind, tag=tag)
    t.box(10, 200, 80, 80, H, kind, tag=tag)
    t.gap(tag + "-Gap", pts, (10, 20, 80, 80), (10, 200, 80, 80), both=True)
    return t


def wedge(m, x, y, tag, orient=S, L=160, H=18, kind="ledge", mat="concrete"):
    """Bank, die auf einen Block führt (Wedge to Ledge). Lokal L x 190."""
    t = T(m, x, y, L, 190, orient, tag)
    t.ramp(0, 0, L, 70, H, S, "bank", mat=mat, tag=tag + "-Bank")
    t.box(0, 70, L, 60, H, kind, tag=tag)
    return t


def c_rail(m, x, y, tag, orient=S, R=110, H=12, kind="rail"):
    """Halbrund gebogene Rail. Lokal (2R+40) x (R+60)."""
    import math
    t = T(m, x, y, 2 * R + 40, R + 60, orient, tag)
    pts = []
    for k in range(7):
        a = math.pi * k / 6
        pts.append(t.pt(20 + R - math.cos(a) * R, 30 + math.sin(a) * R) + (H,))
    xs = [p[0] for p in pts]; ys = [p[1] for p in pts]
    t._solid((min(xs) - 6, min(ys) - 6, max(xs) - min(xs) + 12, max(ys) - min(ys) + 12))
    m.path(pts, kind=kind, tag=tag)
    return t


def kinked(m, x, y, tag, orient=S, L=260, H=14, drop=10):
    """Kinked Rail auf einer kleinen Treppe (oben flach, dann runter). Lokal 90 x L."""
    t = T(m, x, y, 90, L, orient, tag)
    t.box(0, 0, 90, L // 3, drop, "platform", tag=tag + "-Podest")
    t.ramp(0, L // 3, 90, L // 3, drop, N, "stairs", tag=tag + "-Treppe")
    t.rail(45, 10, 45, L // 3, H + drop, "rail", tag, z1=H + drop)
    t.rail(45, L // 3, 45, 2 * L // 3, H + drop, "rail", tag, z1=H)
    t.rail(45, 2 * L // 3, 45, L - 10, H, "rail", tag, z1=H)
    return t


def launch(m, x, y, tag, orient=S, w=100, H=14, mat="wood", over=None):
    """Einzelner Kicker mit freier Landefläche. Lokal w x 260."""
    t = T(m, x, y, w, 260, orient, tag)
    t.ramp(0, 0, w, 40, H, S, "kicker", mat=mat, tag=tag)
    t.clear(0, 40, w, 220)
    if over:
        t.decor(w / 2, 120, over)
    return t


def flat_bar(m, x, y, tag, orient=S, L=300, H=12, kind="rail"):
    """Lange Flat Bar mit Anfahrt. Lokal 60 x L."""
    t = T(m, x, y, 60, L, orient, tag)
    t.rail(30, 10, 30, L - 10, H, kind, tag)
    return t


def hubba_block(m, x, y, tag, orient=S, H=24):
    """Kleine Treppe mit Hubba-Ledges links und rechts. Lokal 150 x 230."""
    t = T(m, x, y, 150, 230, orient, tag)
    t.box(0, 0, 150, 60, H, "platform", tag=tag + "-Podest")
    t.ramp(20, 60, 110, 50, H, N, "stairs", tag=tag)
    t.rail(10, 112, 10, 58, 8, "hubba", tag + "-Hubba", z1=H + 8)
    t.rail(140, 112, 140, 58, 8, "hubba", tag + "-Hubba", z1=H + 8)
    t.gap(tag + "-Gap", 300, (20, 30, 110, 30), (0, 120, 150, 110))
    return t


def bank_pair(m, x, y, tag, orient=S, L=200, H=20, mat="concrete", pts=250):
    """Bank-to-Bank: zwei Bänke gegenüber mit Lücke. Lokal L x 320."""
    t = T(m, x, y, L, 320, orient, tag)
    t.ramp(0, 0, L, 60, H, N, "bank", mat=mat, tag=tag)
    t.ramp(0, 260, L, 60, H, S, "bank", mat=mat, tag=tag)
    t.gap(tag + "-Transfer", pts, (0, 0, L, 50), (0, 260, L, 60), both=True)
    return t


def roof_spot(m, x, y, tag, orient=S, L=340, D=240, H=40, plat="platform", mat="concrete", pts=400):
    """Kleines Gebäude mit Auffahrt aufs Dach, Rail und Lüfter oben, Drop über die Vorderkante. Lokal L x (90+D+220)."""
    LH = 90 + D + 220
    t = T(m, x, y, L, LH, orient, tag)
    t.ramp(0, 0, 140, 90, H, S, "bank", mat=mat, tag=tag + "-Auffahrt")
    t.box(0, 90, L, D, H, plat, tag=tag)
    bx, by, bw, bh = t.rect(0, 90, L, D)
    t.rail_on(170, 130, L - 30, 130, H, 14, "rail", tag + "-Dachrail", box_bottom_l=(0, 90, L, D))
    ax, ay, aw, ah = t.rect(40, 170, 80, 50)
    m.box_on(ax, ay, aw, ah, 16, "ac", on=(H, by + bh), tag="Lüfter")
    lx, ly, lw, lh = t.rect(170, 200, L - 200, 26)
    m.box_on(lx, ly, lw, lh, 10, "ledge", on=(H, by + bh), tag=tag + "-Dachledge")
    t.gap(tag + "-Drop", pts, (0, 90 + D - 34, L, 34), (-10, 90 + D + 8, L + 20, 210))
    return t


def double_set(m, x, y, tag, orient=S, Wd=200, pts=450, rail_kind="rail"):
    """Doppel-Treppe mit Zwischenpodest und Handläufen; Gap über beide Sets. Lokal Wd x 420."""
    t = T(m, x, y, Wd, 420, orient, tag)
    t.box(0, 0, Wd, 70, 40, "platform", tag=tag + "-Podest", front_open=[(30, 150)])
    t.ramp(30, 70, 120, 50, 40, N, "stairs", tag=tag, base=20)
    t.box(0, 120, Wd, 60, 20, "platform", tag=tag + "-Zwischenpodest", front_open=[(30, 150)])
    t.ramp(30, 180, 120, 40, 20, N, "stairs", tag=tag)
    for rx in (26, 154):
        t.rail(rx, 222, rx, 178, 12, rail_kind, tag + "-Handlauf", z1=32)
        t.rail(rx, 122, rx, 68, 32, rail_kind, tag + "-Handlauf", z1=52)
    t.gap(tag + "-Doppelset", pts, (30, 40, 120, 30), (0, 230, Wd, 180))
    return t


def mini_bowl(m, x, y, tag, orient=S, w=300, h=240, H=32, mat="concrete"):
    """Kleiner Bowl mit drei Wänden (vorne offen). Lokal w x h."""
    t = T(m, x, y, w, h, orient, tag)
    q = 44
    t.ramp(0, 0, w, q, H, N, "quarter", mat=mat, tag=tag)
    t.ramp(0, q, q, h - q, H, W, "quarter", mat=mat, tag=tag)
    t.ramp(w - q, q, q, h - q, H, E, "quarter", mat=mat, tag=tag)
    t.zone(q, q, w - 2 * q, h - q, "concrete")
    t.clear(q, q, w - 2 * q, h - q)
    return t


# ======================= Auffüllen =======================

FILL = [
    ("funbox", 3), ("kicker_gap", 3), ("a_frame", 3), ("ledge_set", 3), ("bump_to_bar", 2), ("mini_ramp", 2),
    ("picnic", 2), ("planter_gap", 2), ("wedge", 3), ("c_rail", 2), ("kinked", 2), ("launch", 2), ("flat_bar", 3),
    ("hubba_block", 2), ("bank_pair", 2), ("manual_pads", 2), ("stairs_gap", 2), ("drop", 1), ("spine", 1),
    ("rail_garden", 1), ("platform_transfer", 1), ("quarter_wall", 1), ("wall_ride", 1),
]
NAMES = {"roof_spot": "Dachhaus", "double_set": "Doppelset", "mini_bowl": "Bowl", "funbox": "Box", "kicker_gap": "Kicker", "a_frame": "A-Frame", "ledge_set": "Ledges", "bump_to_bar": "Bump",
         "mini_ramp": "Mini", "picnic": "Picknick", "planter_gap": "Kübel", "wedge": "Wedge", "c_rail": "C-Rail",
         "kinked": "Kinked", "launch": "Launch", "flat_bar": "Flat Bar", "hubba_block": "Hubba", "bank_pair": "Bank",
         "manual_pads": "Pads", "stairs_gap": "Treppe", "drop": "Drop", "spine": "Spine", "rail_garden": "Rails",
         "platform_transfer": "Transfer", "quarter_wall": "Quarter", "wall_ride": "Wand"}


def _hazards_claimed(m):
    if m.__dict__.get("_haz_done"):
        return
    m._haz_done = True
    occ = m.__dict__.setdefault("occ", [])
    # alles, was schon steht (auch ohne Anmeldung gesetzte Bänke, Laternen, Rails), als Hindernis eintragen
    for (parent, name, script, props) in m.nodes:
        if "position" not in props:
            continue
        x, y = props["position"][1], props["position"][2]
        if script in ("box", "ramp") and "size" in props:
            if script == "ramp" and props.get("sort_add"):
                y -= props["sort_add"]
            occ.append((x, y, props["size"][1], props["size"][2], "Bestand", "solid", None))
        elif script == "decor":
            occ.append((x - 14, y - 24, 28, 30, "Bestand", "solid", None))
        elif script == "rail" and "end" in props:
            y0 = y - props.get("sort_add", 0)
            ex, ey = props["end"][1], props["end"][2]
            occ.append((min(x, x + ex) - 6, min(y0, y0 + ey) - 6, abs(ex) + 12, abs(ey) + 12, "Bestand", "solid", None))
    for (parent, name, script, props) in m.nodes:
        if script == "zone" and props.get("surface") in ("water", "lava", "void", "ice"):
            x, y = props["position"][1], props["position"][2]
            w, h = props["size"][1], props["size"][2]
            WD, HT = m.size
            if w * h > WD * HT * 0.5:
                continue
            m.__dict__.setdefault("occ", []).append((x - 10, y - 10, w + 20, h + 20, "Gefahr"))


BIG = [("roof_spot", 3), ("double_set", 2), ("mini_bowl", 2), ("rail_garden", 1), ("drop", 1), ("spine", 1)]
SMALL = [("flat_bar", 3), ("picnic", 2), ("ledge_set", 2), ("wedge", 2), ("c_rail", 2), ("launch", 2), ("planter_gap", 2),
         ("manual_pads", 1), ("bump_to_bar", 2), ("kinked", 2), ("hubba_block", 2), ("a_frame", 1)]


def autofill3(m, x0, y0, x1, y1, prefix, seed=1, kit=None, big=8):
    """Drei Durchgänge: erst große Signature-Spots, dann die normale Mischung, zuletzt kleine Spots in die Lücken."""
    a = autofill(m, x0, y0, x1, y1, prefix, seed=seed, n=big, kit=kit, weights=BIG, tries=3000, margin=24)
    b = autofill(m, x0, y0, x1, y1, prefix, seed=seed + 1, n=90, kit=kit)
    c = autofill(m, x0, y0, x1, y1, prefix, seed=seed + 2, n=90, kit=kit, weights=SMALL, tries=6000, margin=12)
    return a + b + c


def autofill(m, x0, y0, x1, y1, prefix, seed=1, n=40, kit=None, tries=6000, margin=18, weights=None):
    """Füllt das Rechteck mit zufälligen Spots (zufällige Lage und Drehung), bis n gesetzt oder kein Platz mehr ist."""
    import random
    kit = kit or {}
    rnd = random.Random(seed)
    _hazards_claimed(m)
    pool = []
    for (k, w) in (weights or FILL):
        pool += [k] * w
    mat = kit.get("mat", "concrete")
    ledge = kit.get("ledge", "ledge")
    plat = kit.get("plat", "platform")
    count = {}
    placed = 0
    global FILL_MARGIN
    FILL_MARGIN = 16
    for _ in range(tries):
        if placed >= n:
            break
        k = rnd.choice(pool)
        o = rnd.choice([S, N, E, W])
        x = rnd.randint(int(x0), int(x1)); y = rnd.randint(int(y0), int(y1))
        count[k] = count.get(k, 0) + 1
        tag = "%s-%s-%d" % (prefix, NAMES[k], count[k])
        before = len(m.nodes)
        occ = m.__dict__.setdefault("occ", [])
        nocc = len(occ)
        # Platz mit Rand vorher prüfen (Probe-Rechteck)
        probe = {"roof_spot": (340, 550), "double_set": (200, 420), "mini_bowl": (300, 240), "funbox": (330, 220), "kicker_gap": (120, 400), "a_frame": (180, 300), "ledge_set": (260, 200),
                 "bump_to_bar": (120, 260), "mini_ramp": (160, 230), "picnic": (140, 120), "planter_gap": (100, 300),
                 "wedge": (160, 190), "c_rail": (260, 170), "kinked": (90, 260), "launch": (100, 260), "flat_bar": (60, 300),
                 "hubba_block": (150, 230), "bank_pair": (200, 320), "manual_pads": (140, 330), "stairs_gap": (230, 330),
                 "drop": (200, 470), "spine": (200, 480), "rail_garden": (420, 300), "platform_transfer": (160, 470),
                 "quarter_wall": (260, 194), "wall_ride": (220, 140)}[k]
        pw, ph = probe if o in (S, N) else (probe[1], probe[0])
        if x + pw > x1 or y + ph > y1:
            continue
        if not _free_at(m, x, y, pw, ph, margin, solid_only=True):
            continue
        try:
            if k == "roof_spot": roof_spot(m, x, y, tag, orient=o, L=rnd.choice([300, 340, 380]), D=rnd.choice([200, 240]), H=rnd.choice([36, 40, 44]), plat=plat, mat=mat)
            elif k == "double_set": double_set(m, x, y, tag, orient=o)
            elif k == "mini_bowl": mini_bowl(m, x, y, tag, orient=o, H=rnd.choice([28, 32, 36]), mat=mat)
            elif k == "funbox": funbox(m, x, y, tag, orient=o, L=rnd.choice([150, 180, 210]), H=rnd.choice([18, 22, 26]), mat=mat, kind=kit.get("box", "funbox"))
            elif k == "kicker_gap": kicker_gap(m, x, y, tag, orient=o, w=120, dist=rnd.choice([130, 150, 170]), H=rnd.choice([14, 16, 18]), mat=kit.get("wood", "wood"), over=rnd.choice([None, "cones", "barrels", "hydrant"]))
            elif k == "a_frame": a_frame(m, x, y, tag, orient=o, L=rnd.choice([140, 180]), H=rnd.choice([20, 24]), mat=mat)
            elif k == "ledge_set": ledge_set(m, x, y, tag, orient=o, L=260, kind=ledge)
            elif k == "bump_to_bar": bump_to_bar(m, x, y, tag, orient=o, L=140, mat=mat)
            elif k == "mini_ramp": mini_ramp(m, x, y, tag, orient=o, L=160, H=rnd.choice([24, 28, 32]), mat=kit.get("wood", "wood"))
            elif k == "picnic": picnic(m, x, y, tag, orient=o, kind=kit.get("table", "table"))
            elif k == "planter_gap": planter_gap(m, x, y, tag, orient=o, kind=kit.get("planter", "planter"))
            elif k == "wedge": wedge(m, x, y, tag, orient=o, L=160, kind=ledge, mat=mat)
            elif k == "c_rail": c_rail(m, x, y, tag, orient=o, R=110)
            elif k == "kinked": kinked(m, x, y, tag, orient=o, L=260)
            elif k == "launch": launch(m, x, y, tag, orient=o, mat=kit.get("wood", "wood"), over=rnd.choice([None, "cone", "barrel"]))
            elif k == "flat_bar": flat_bar(m, x, y, tag, orient=o, L=300, kind=rnd.choice(["rail", "pipe", "rail"]))
            elif k == "hubba_block": hubba_block(m, x, y, tag, orient=o)
            elif k == "bank_pair": bank_pair(m, x, y, tag, orient=o, mat=mat)
            elif k == "manual_pads": manual_pads(m, x, y, tag, n=3, orient=o, kind=ledge)
            elif k == "stairs_gap": stairs_gap(m, x, y, tag, orient=o, H=rnd.choice([28, 32]), mat=mat, plat=plat, hubba=rnd.random() < 0.3)
            elif k == "drop": drop(m, x, y, tag, orient=o, L=200, H=rnd.choice([40, 44]), plat=plat, mat=mat)
            elif k == "spine": spine(m, x, y, tag, orient=o, L=200, H=28, mat=mat)
            elif k == "rail_garden": rail_garden(m, x, y, tag, orient=o, L=420, mat=mat)
            elif k == "platform_transfer": platform_transfer(m, x, y, tag, orient=o, w=160, gapl=110, H=32, plat=plat, mat=mat)
            elif k == "quarter_wall": quarter_wall(m, x, y, tag, orient=o, L=260, H=36, mat=kit.get("wood", "wood"), deck=kit.get("deck", "deck"))
            elif k == "wall_ride": wall_ride(m, x, y, tag, orient=o, L=220, kind=kit.get("wall", "wall"))
            placed += 1
        except SystemExit:
            del m.nodes[before:]
            del occ[nocc:]
    FILL_MARGIN = 0
    return placed
