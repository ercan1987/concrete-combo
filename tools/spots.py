#!/usr/bin/env python3
"""Spot-Baukasten für die erweiterten Level: drehbare Vorlagen (Treppen-Gap, Funbox, Bowl, Spine, Kicker-Gap,
Rail-Garten, Ledge-Plaza, Quarter-Wand, Bank-Kanal, Pump-Track, Drop, Hubba …).

Jede Vorlage wird in einem lokalen Rahmen gebaut („Abfahrtsrichtung“ = lokal +y) und mit orient=S/N/E/W in die Welt gedreht.
Alle Vorlagen melden ihre Grundfläche an (claim); Überschneidungen brechen den Bau mit einer Meldung ab.
"""

N, S, E, W = "N", "S", "E", "W"
VEC = {N: (0, -1), S: (0, 1), E: (1, 0), W: (-1, 0)}


def _dir_of(v):
    for k, d in VEC.items():
        if d == v:
            return k
    raise ValueError(v)


def claim(m, x, y, w, h, name, margin=0):
    occ = m.__dict__.setdefault("occ", [])
    x0, y0, w0, h0 = x - margin, y - margin, w + 2 * margin, h + 2 * margin
    for (ox, oy, ow, oh, on) in occ:
        if x0 < ox + ow and ox < x0 + w0 and y0 < oy + oh and oy < y0 + h0:
            raise SystemExit("ÜBERLAPPUNG: %s %s mit %s %s" % (name, (x, y, w, h), on, (ox, oy, ow, oh)))
    occ.append((x, y, w, h, name))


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

    def __init__(self, m, x, y, LW, LH, orient=S, name="Spot", do_claim=True):
        self.m, self.x, self.y, self.LW, self.LH, self.o = m, x, y, LW, LH, orient
        if do_claim:
            wx, wy, ww, wh = self.rect(0, 0, LW, LH)
            claim(m, wx, wy, ww, wh, name)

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
        if front_open and self.o == S:
            kw["open_front"] = [(x + a, x + b) for (a, b) in front_open]
        self.m.box(x, y, w, h, H, kind, **kw)

    def ramp(self, lx, ly, lw, lh, H, ld, kind="bank", **kw):
        x, y, w, h = self.rect(lx, ly, lw, lh)
        self.m.ramp(x, y, w, h, H, self.d(ld), kind, **kw)

    def rail(self, lx0, ly0, lx1, ly1, z0, kind="rail", tag="", z1=None, **kw):
        x0, y0 = self.pt(lx0, ly0)
        x1, y1 = self.pt(lx1, ly1)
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
        self.m.gap(name, pts, self.rect(*a), self.rect(*b), both)

    def zone(self, lx, ly, lw, lh, surface):
        self.m.zone(*self.rect(lx, ly, lw, lh), surface)

    def decor(self, lx, ly, kind, **kw):
        x, y = self.pt(lx, ly)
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
        t.gap(tag + "-Sprung", pts, (60, 0, L, 60), (50, 160, L + 20, 60), both=True)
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


def _free_at(m, x, y, w, h, margin):
    for (ox, oy, ow, oh, on) in m.__dict__.get("occ", []):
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
