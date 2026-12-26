#!/usr/bin/env python3
"""Über den Dächern – Schwerpunkt HÖHE & DACH-GAPS: Flachdächer auf verschiedenen Höhen über der Häuserschlucht.

Wer zwischen den Dächern abstürzt, fängt am letzten sicheren Dach wieder an.
Wahrzeichen: das Hochhaus mit Wasserturm und die Seilrutsche – ein Stahlseil, das man vom Hochhaus
quer über die Stadt hinuntergrindet.
Rundweg:  Startdach → Kicker → Altbau → Kicker → Bürodach → (runter) Werkstatt → Planke → Lagerdach → Garage
          → Kicker hoch → Parkdeck → Kicker → Werbedach → Kicker → Turmdach → Feuertreppe → Hochhaus → Seilrutsche
Alle Dachkanten sind grindbar, Planken überbrücken einzelne Lücken.
"""
from lvlgen import Level, N, S, E, W, UP
import random
import spots as sp

OFF = (0, 1950)

ROOFS = {
    # Name: (x, y, w, h, Höhe)
    "Startdach": (40, 870, 430, 370, 40), "Altbau": (540, 870, 360, 370, 60), "Bürodach": (970, 870, 390, 370, 84),
    "Hochhaus": (1430, 470, 330, 770, 120),
    "Garage": (40, 490, 340, 310, 30), "Lagerdach": (450, 490, 430, 310, 48), "Werkstatt": (950, 490, 410, 310, 64),
    "Parkdeck": (40, 40, 430, 380, 50), "Werbedach": (540, 40, 420, 380, 72), "Turmdach": (1030, 40, 330, 380, 96),
    "Fabrikdach": (1430, 40, 330, 430, 60),
}


def build():
    m = Level("dach", "Dach", "Über den Dächern", "roof", (1800, 1300), "Taubenfedern", "feather")
    WD, HT = m.size
    W0, H0 = WD, HT
    m.off = OFF; m.start_off = OFF
    m.zone(16, 16, WD - 32, HT - 32, "void")
    for name, (x, y, w, h, hh) in ROOFS.items():
        m.box(x, y, w, h, hh, "roof", tag="Dachkante")
    R = {k: (v[4], v[1] + v[3]) for k, v in ROOFS.items()}     # on=(Höhe, Unterkante)

    # ===== Aufbauten: Oberlichter, Lüfter, Schornsteine =====
    for (roof, x, y, w, h, up, kind) in [
        ("Startdach", 80, 940, 90, 40, 8, "skylight"), ("Startdach", 260, 1120, 60, 40, 18, "ac"),
        ("Altbau", 600, 1100, 40, 40, 30, "column"), ("Altbau", 700, 930, 120, 40, 8, "skylight"),
        ("Bürodach", 1040, 1130, 80, 40, 18, "ac"), ("Bürodach", 1180, 940, 120, 40, 8, "skylight"),
        ("Lagerdach", 520, 700, 120, 40, 8, "skylight"), ("Werkstatt", 1220, 560, 60, 40, 18, "ac"),
        ("Fabrikdach", 1500, 100, 40, 40, 40, "column"), ("Turmdach", 1060, 320, 80, 40, 18, "ac"),
    ]:
        m.box_on(x, y, w, h, up, kind, on=R[roof], tag=kind.capitalize())
    # Dachgärten, Solarfelder, Geländer
    for (roof, x, y) in [("Startdach", 120, 1180), ("Altbau", 800, 1180), ("Garage", 100, 740), ("Werkstatt", 1000, 760),
                         ("Fabrikdach", 1700, 200), ("Bürodach", 1320, 1200)]:
        m.decor(x, y, "bush", on=R[roof])
        m.decor(x + 30, y - 6, "plant", on=R[roof])
    for (roof, x, y, w) in [("Lagerdach", 700, 540, 150), ("Turmdach", 1100, 120, 200), ("Fabrikdach", 1560, 140, 160)]:
        for i in range(0, w, 50):
            m.box_on(x + i, y, 44, 28, 6, "skylight", on=R[roof], tag="Solarfeld")
    for (roof, x, y, w) in [("Altbau", 560, 1220, 320), ("Werkstatt", 970, 780, 370), ("Garage", 60, 780, 300)]:
        m.rail(x, y, w, 0, R[roof][0] + 12, "pipe", "Dachgeländer", post_base=R[roof][0], sort_add=R[roof][1] - y + 1)

    # ===== Street-Spots auf den Dächern: Ledges, Manual-Pads, Flat-Rails =====
    for (roof, x, y, w, h, up, tg) in [
        ("Startdach", 110, 1040, 170, 24, 10, "Dach-Ledge"), ("Altbau", 610, 1010, 170, 24, 10, "Dach-Ledge"),
        ("Bürodach", 1030, 1010, 150, 32, 6, "Manual-Pad"), ("Garage", 100, 610, 160, 24, 10, "Dach-Ledge"),
        ("Werkstatt", 1000, 620, 170, 24, 10, "Dach-Ledge"), ("Turmdach", 1080, 200, 150, 32, 6, "Manual-Pad"),
        ("Hochhaus", 1470, 820, 180, 24, 12, "Dach-Ledge"), ("Lagerdach", 700, 640, 140, 32, 6, "Manual-Pad"),
    ]:
        m.box_on(x, y, w, h, up, "ledge", on=R[roof], tag=tg)
    for (roof, x, y, w) in [("Startdach", 230, 960, 170), ("Bürodach", 1180, 1070, 150), ("Lagerdach", 480, 600, 170),
                            ("Werbedach", 600, 270, 200), ("Hochhaus", 1480, 960, 220)]:
        m.rail(x, y, w, 0, R[roof][0] + 12, "rail", "Dach-Rail", post_base=R[roof][0], sort_add=R[roof][1] - y + 1)

    # Parkdeck mit Autos, Werbedach mit Plakatwand, Hochhaus mit Wasserturm
    for i, x in enumerate((90, 200, 310)):
        m.box_on(x, 100, 70, 110, 22, "car", on=R["Parkdeck"], tag="Auto", color=i + 1)
    for x in range(70, 460, 110):
        m.paint(x, 80, 2, 150, "#f4f1e8")
    m.box_on(620, 70, 260, 30, 56, "ad", on=R["Werbedach"], tag="Plakatwand", label="SKATE OR DIE")
    m.box_on(1600, 520, 100, 100, 110, "watertower", on=R["Hochhaus"], tag="Wasserturm")
    m.decor(1150, 900, "crane", on=R["Bürodach"])
    m.decor(1300, 520, "dish", on=R["Werkstatt"])
    m.decor(420, 500, "dish", on=R["Garage"])

    # ===== Kicker zwischen den Dächern (aufwärts) =====
    m.ramp(410, 1000, 60, 64, 56, E, "kicker", on=R["Startdach"], tag="Dach-Kicker")
    m.ramp(840, 1000, 60, 64, 78, E, "kicker", on=R["Altbau"], tag="Dach-Kicker")
    m.ramp(170, 490, 90, 50, 46, N, "kicker", on=R["Garage"], tag="Dach-Kicker")
    m.ramp(410, 200, 60, 64, 68, E, "kicker", on=R["Parkdeck"], tag="Dach-Kicker")
    m.ramp(900, 200, 60, 64, 92, E, "kicker", on=R["Werbedach"], tag="Dach-Kicker")
    # Feuertreppe: Fabrikdach → Hochhaus
    m.ramp(1450, 380, 250, 90, 120, E, "stairs", on=R["Fabrikdach"], tag="Feuertreppe")
    m.rail(1448, 376, 254, 0, 72, "rail", "Feuertreppe-Handlauf", height2=132, sort_add=95)

    # ===== Planken über einzelne Lücken =====
    m.rail(880, 650, 70, 0, 50, "board", "Planke", height2=66)
    m.rail(380, 640, 70, 0, 32, "board", "Planke", height2=50)
    m.rail(700, 800, 0, 70, 50, "board", "Planke", height2=62, sort_add=371)

    # ===== Seilrutsche (Wahrzeichen) =====
    m.rail(1440, 560, -570, 40, 128, "cable", "Seilrutsche", height2=56, sort_add=681)
    m.box_on(1450, 528, 16, 16, 20, "column", on=R["Hochhaus"], tag="Seilmast")

    # ===== Penthouse (Geheimtor) auf dem Hochhaus =====
    pr = R["Hochhaus"]
    m.box_on(1490, 1000, 250, 20, 40, "wall", on=pr, ledge=False, label="PENTHOUSE")
    m.box_on(1490, 1020, 20, 200, 40, "wall", on=pr, ledge=False)
    m.box_on(1720, 1020, 20, 200, 40, "wall", on=pr, ledge=False)
    m.box_on(1510, 1200, 70, 20, 40, "wall", on=pr, ledge=False)
    m.box_on(1580, 1200, 70, 20, 40, "wall", on=pr, ledge=False, gate_id="penthouse", tag="Penthouse-Tür")
    m.box_on(1650, 1200, 70, 20, 40, "wall", on=pr, ledge=False)
    m.ramp(1510, 1020, 210, 50, 150, N, "quarter", on=pr, mat="wood", tag="Penthouse-Quarter")
    m.switch(1340, 60, "penthouse", stash=(1620, 1120), cash=10)

    # ===== Gaps =====
    m.gap("Dachsprung", 400, (400, 870, 70, 370), (540, 870, 360, 370))
    m.gap("Dachsprung", 400, (830, 870, 70, 370), (970, 870, 390, 370))
    m.gap("Dachsprung", 400, (400, 40, 70, 380), (540, 40, 420, 380))
    m.gap("Dachsprung", 400, (890, 40, 70, 380), (1030, 40, 330, 380))
    m.gap("Hochsprung", 450, (100, 490, 200, 80), (40, 40, 430, 380))
    m.gap("Häuserschlucht", 500, (1290, 40, 70, 380), (1430, 40, 330, 430))
    m.gap("Seilrutschen-Abgang", 500, (860, 560, 60, 90), (450, 490, 430, 310))

    city = expand(m, W0, H0)
    ox, oy = OFF
    m.letters([(505 + ox, 1030 + oy, 70), (1150 + ox, 581 + oy, 96), city["L"][0], city["L"][1], city["L"][2]])
    m.collectibles([(305 + ox, 150 + oy, 74), (1700 + ox, 100 + oy, 72), city["C"][0], city["C"][1], city["C"][2]])
    m.pickup(1620 + ox, 1120 + oy, "tape", z=132)

    # ===== Ziele =====
    m.goal("high", "score", "Bronze-Score: 15.000", 250, 15000)
    m.goal("pro", "score", "Silber-Score: 45.000", 500, 45000)
    m.goal("sick", "score", "Gold-Score: 110.000", 1000, 110000)
    m.goal("skate", "skate", "Sammle G-R-I-N-D", 500)
    m.goal("items", "items", "Finde 5 Taubenfedern", 500)
    m.goal("tape", "tape", "Öffne das Penthouse (Schalter auf dem Turmdach)", 750)
    m.goal("x0", "grind", "Rutsch die Seilrutsche runter", 500, tag="Seilrutsche")
    m.goal("x1", "gap", "Gap: Häuserschlucht", 500, tag="Häuserschlucht")
    m.goal("x2", "gap", "Gap: Hochsprung", 400, tag="Hochsprung")
    m.goal("x3", "grind", "Grinde eine Dach-Rail", 400, tag="Dach-Rail")
    m.goal("combo", "line", "Linie: Planke grinden, dann Dachsprung", 600, tag="Planke+Dachsprung")
    m.goal("x4", "grind", "Rutsch die Fernsehturm-Seilbahn runter", 500, tag="Turm-Seilbahn")
    m.goal("x5", "gap", "Gap: Straßensprung über eine Gasse", 400, tag="Straßensprung")
    m.goal("x6", "lip", "Lip Trick im Stadiondach", 400, tag="Stadion-Quarter")
    m.goal("x7", "grindtime", "Grinde 3 Sekunden auf der Gerüstplanke", 500, 3, tag="Gerüstplanke")
    m.goal("x8", "gap", "Gap: Stadion-Drop", 450, tag="Stadion-Drop")
    m.goal("x9", "grind", "Grinde einen Steg zwischen zwei Dächern", 350, tag="Steg")
    m.goal("x10", "line", "Linie: Turm-Seilbahn, dann Straßensprung", 700, tag="Turm-Seilbahn+Straßensprung")
    m.goal("x11", "score", "Platin-Score: 220.000", 1500, 220000)
    m.goal("h1", "race", "Gewinne das Golfwagen-Rennen (unter der Zielzeit)", 750)
    m.goal("h2", "smash", "Zerlege 8 Dinge", 400, 8)
    m.goal("h3", "bull", "Volltreffer: Lande mit der Kanone auf der Zielscheibe", 600)
    m.goal("h4", "bell", "Hau den Lukas: Läute die Glocke", 400)

    m.write((240, 1060, UP))


def roof_city(m, rnd, cols, rows, skip=(), hfix=None, stagger=70):
    """Dächer im Raster – Spalten gegeneinander versetzt (keine durchgehenden Straßen), Kanten verschoben, Höhen gemischt."""
    hfix = hfix or {}
    roofs = {}
    for ci, (x0, x1) in enumerate(cols):
        sh = rnd.randint(-stagger, stagger)
        for ri, (y0, y1) in enumerate(rows):
            if (ci, ri) in skip:
                continue
            a = x0 + rnd.randint(0, 50); b = x1 - rnd.randint(0, 50)
            c = y0 + sh + rnd.randint(0, 40); d = y1 + sh - rnd.randint(0, 40)
            c = max(c, rows[0][0]); d = min(d, rows[-1][1])
            H = hfix.get((ci, ri), rnd.choice([32, 40, 48, 56, 64, 72, 80, 88]))
            roofs[(ci, ri)] = (a, c, b - a, d - c, H)
    return roofs


def place_roofs(m, roofs, rnd=None, used=None):
    """Dächer setzen; auf manchen ein höherer Aufbau (Treppenhaus/Penthouse) mit Rampe hoch."""
    for key, (a, c, w, h, H) in roofs.items():
        m.box(a, c, w, h, H, "roof", tag="Dachkante")
        if rnd and used is not None and w >= 300 and h >= 260 and rnd.random() < 0.55:
            aw, ah = int(w * rnd.uniform(0.35, 0.5)), int(h * rnd.uniform(0.35, 0.5))
            corner = rnd.choice(["nw", "ne", "sw", "se"])
            ax = a + 24 if corner in ("nw", "sw") else a + w - aw - 24
            ay = c + 24 if corner in ("nw", "ne") else c + h - ah - 40
            up = rnd.choice([16, 24])
            m.box_on(ax, ay, aw, ah, up, "roof", on=(H, c + h), tag="Dachaufbau")
            # Rampe hoch auf den Aufbau (zur Dachmitte hin)
            if corner in ("nw", "sw"):
                m.ramp(ax + aw, ay + ah // 2 - 35, 50, 70, H + up, W, "bank", on=(H, c + h), mat="metal", tag="Aufbau-Rampe")
                used.setdefault(key, []).append((ax, ay, aw + 60, ah))
            else:
                m.ramp(ax - 50, ay + ah // 2 - 35, 50, 70, H + up, E, "bank", on=(H, c + h), mat="metal", tag="Aufbau-Rampe")
                used.setdefault(key, []).append((ax - 60, ay, aw + 60, ah))


def connect(m, rnd, roofs, gaps_out, drop_p=0.3):
    """Stege/Rampen zwischen Nachbardächern; manche fehlen absichtlich → Straßensprung (vom höheren aufs tiefere Dach)."""
    for (ci, ri), A in list(roofs.items()):
        for (di, dj, horiz) in [(1, 0, True), (0, 1, False)]:
            B = roofs.get((ci + di, ri + dj))
            if not B:
                continue
            ax, ay, aw, ah, aH = A
            bx, by, bw, bh, bH = B
            if horiz:
                lo, hi = max(ay, by) + 30, min(ay + ah, by + bh) - 100
                if hi <= lo: continue
                py = rnd.randint(lo, hi)
                x0, x1 = ax + aw, bx
                g = x1 - x0
                if g <= 0: continue
                if rnd.random() < drop_p and abs(aH - bH) >= 8 and g <= 150:
                    hiR, loR = (A, B) if aH > bH else (B, A)
                    if hiR is A:
                        gaps_out.append(((ax + aw - 50, py - 30, 50, 130), (bx, py - 60, 160, 250)))
                    else:
                        gaps_out.append(((bx, py - 30, 50, 130), (ax + aw - 160, py - 60, 160, 250)))
                    continue
                if abs(aH - bH) <= 8:
                    m.box(x0, py, g, 70, min(aH, bH), "deck", tag="Steg")
                elif aH < bH:
                    m.ramp(x0, py, g, 70, bH, E, "bank", base=aH, mat="metal", tag="Dachrampe")
                else:
                    m.ramp(x0, py, g, 70, aH, W, "bank", base=bH, mat="metal", tag="Dachrampe")
            else:
                lo, hi = max(ax, bx) + 30, min(ax + aw, bx + bw) - 100
                if hi <= lo: continue
                px = rnd.randint(lo, hi)
                y0, y1 = ay + ah, by
                g = y1 - y0
                if g <= 0: continue
                if rnd.random() < drop_p and abs(aH - bH) >= 8 and g <= 150:
                    if aH > bH:
                        gaps_out.append(((px - 30, ay + ah - 50, 130, 50), (px - 60, by, 250, 160)))
                    else:
                        gaps_out.append(((px - 30, by, 130, 50), (px - 60, ay + ah - 160, 250, 160)))
                    continue
                if abs(aH - bH) <= 8:
                    m.box(px, y0, 70, g, min(aH, bH), "deck", tag="Steg")
                elif aH < bH:
                    m.ramp(px, y0, 70, g, bH, S, "bank", base=aH, mat="metal", tag="Dachrampe")
                else:
                    m.ramp(px, y0, 70, g, aH, N, "bank", base=bH, mat="metal", tag="Dachrampe")


def _hl_free(m, x, y, w, h):
    import highlights as HL
    return HL._free(m, x, y, w, h, 20)


def furnish(m, rnd, roofs, skip=(), taken=None, dense=False):
    """Auf jedes Dach Street-Spots: Ledges, Rails (quer und längs), Lüfter, Oberlichter, Manual-Pads, Kicker, Funboxen.
    dense=True (Erweiterung): Anzahl nach Dachfläche, 3–7 pro Dach."""
    taken = taken or {}
    for key, (a, c, w, h, H) in roofs.items():
        if key in skip or w < 200 or h < 200:
            continue
        on = (H, c + h)
        n = rnd.randint(1, 3) if not dense else max(3, min(7, (w * h) // 30000))
        used = list(taken.get(key, []))
        kinds = ["ledge", "rail", "ac", "skylight", "pad", "rail"]
        if dense:
            kinds += ["vrail", "kicker", "funbox", "ledge", "vrail", "kicker"]
        for k in range(n):
            kind = rnd.choice(kinds)
            for _ in range(14):
                if kind in ("ledge", "pad", "rail"):
                    ww = rnd.randint(120, min(220, w - 80)); hh = 24 if kind != "pad" else 34
                elif kind == "vrail":
                    ww, hh = 24, rnd.randint(100, max(100, min(200, h - 110)))
                elif kind == "kicker":
                    ww, hh = 70, 60
                elif kind == "funbox":
                    ww, hh = 150, 140
                else:
                    ww, hh = (60, 40) if kind == "ac" else (100, 40)
                if a + w - ww - 40 <= a + 40 or c + h - hh - 50 <= c + 40:
                    break
                x = rnd.randint(a + 40, a + w - ww - 40); y = rnd.randint(c + 40, c + h - hh - 50)
                pad = 30 if not dense else 26
                if any(x < ux + uw + pad and ux < x + ww + pad and y < uy + uh + pad and uy < y + hh + pad for (ux, uy, uw, uh) in used):
                    continue
                if dense and not _hl_free(m, x, y, ww, hh):
                    continue
                used.append((x, y, ww, hh))
                if kind == "ledge":
                    m.box_on(x, y, ww, hh, 10, "ledge", on=on, tag="Dach-Ledge")
                elif kind == "pad":
                    m.box_on(x, y, ww, hh, 6, "ledge", on=on, tag="Manual-Pad")
                elif kind == "rail":
                    m.rail(x, y + 12, ww, 0, H + 12, "rail", "Dach-Rail", post_base=H, sort_add=c + h - y - 11)
                elif kind == "vrail":
                    m.rail(x + 12, y, 0, hh, H + 12, rnd.choice(["rail", "pipe"]), "Dach-Rail", post_base=H, sort_add=c + h - (y + hh) - 1)
                elif kind == "kicker":
                    # immer zur Dachmitte hin abspringen, nie Richtung Kante/Abgrund
                    dx = (a + w / 2) - (x + ww / 2); dy = (c + h / 2) - (y + hh / 2)
                    d = (E if dx > 0 else W) if abs(dx) > abs(dy) else (S if dy > 0 else N)
                    m.ramp(x, y, ww, hh, H + 16, d, "bank", on=on, mat="metal", tag="Dach-Kicker")
                elif kind == "funbox":
                    # Funbox mit Kicker davor (Süden) und Ledge-Kante
                    m.box_on(x, y, ww, 80, 16, "funbox", on=on, tag="Dach-Box")
                    m.ramp(x + 40, y + 80, 70, 50, H + 16, N, "bank", on=on, mat="metal", tag="Dach-Box")
                elif kind == "ac":
                    m.box_on(x, y, ww, hh, 18, "ac", on=on, tag="Ac")
                else:
                    m.box_on(x, y, ww, hh, 8, "skylight", on=on, tag="Skylight")
                break


def expand(m, W0, H0):
    """Erweiterung: Die Stadt geht weiter – Dächer im Norden und Osten, verbunden über Stege und Dachrampen, mit absichtlichen
    Lücken (Straßensprung), Stadiondach mit Quarterpipes, Fernsehturm mit zweiter Seilbahn, Gerüstplanke über die Baustelle."""
    m.size = (4500, 3250)
    WD, HT = m.size
    m.off = (0, 0)
    m.base_floor("void")
    ox, oy = OFF
    rnd = random.Random(1987)
    cols = [(40, 520), (620, 960), (1060, 1470), (1560, 1960), (2060, 2480), (2580, 3000), (3090, 3600), (3700, 4040), (4140, 4460)]
    rows = [(40, 420), (520, 900), (1000, 1380), (1480, 1860)]
    # Stadion (Spalten 4–5, Reihen 1–2) und Baustelle (Spalte 6, Reihe 3) frei lassen
    skip = {(4, 1), (5, 1), (4, 2), (5, 2), (6, 3), (8, 0)}
    north = roof_city(m, rnd, cols, rows, skip=skip)
    ecols = [(1850, 2330), (2430, 2760), (2860, 3380), (3480, 3820), (3920, 4440)]
    erows = [(1960, 2340), (2440, 2820), (2920, 3200)]
    east = roof_city(m, rnd, ecols, erows, skip={(4, 2)})
    taken = {}
    place_roofs(m, north, rnd, taken); place_roofs(m, east, rnd, taken)
    gaps = []
    connect(m, rnd, north, gaps, drop_p=0.4); connect(m, rnd, east, gaps, drop_p=0.4)
    import highlights as HL
    for rects in taken.values():
        for (ux, uy, uw, uh) in rects:
            m.__dict__.setdefault("occ", []).append((ux - 10, uy - 10, uw + 20, uh + 20, "Dachaufbau", "solid", None))
    HL.roofs(m, "dach", list(north.values()) + list(east.values()), seed=11)
    furnish(m, rnd, north, taken=taken, dense=True); furnish(m, rnd, east, taken=taken, dense=True)
    # Verbindungen Altbereich ↔ neue Dächer (Stege nach Norden und Osten)
    old_top = [(40, 470, 50), (540, 960, 72), (1030, 1360, 96), (1430, 1760, 60)]
    for ci, (x0, x1, Ho) in enumerate(old_top):
        A = north.get((ci, 3))
        if not A: continue
        ax, ay, aw, ah, aH = A
        px = max(x0, ax) + 40
        y0, y1 = ay + ah, oy + 40
        if aH == Ho:
            m.box(px, y0, 70, y1 - y0, Ho, "deck", tag="Steg")
        elif aH < Ho:
            m.ramp(px, y0, 70, y1 - y0, Ho, S, "bank", base=aH, mat="metal", tag="Dachrampe")
        else:
            m.ramp(px, y0, 70, y1 - y0, aH, N, "bank", base=Ho, mat="metal", tag="Dachrampe")
    for (ri, y0, y1, Ho) in [(0, oy + 40, oy + 470, 60), (1, oy + 470, oy + 1240, 120)]:
        B = east.get((0, ri)) or east.get((0, ri + 1))
        if not B: continue
        bx, by, bw, bh, bH = B
        py = max(y0, by) + 60
        x0 = ox + 1760
        if abs(bH - Ho) <= 8:
            m.box(x0, py, bx - x0, 70, min(bH, Ho), "deck", tag="Steg")
        elif bH > Ho:
            m.ramp(x0, py, bx - x0, 70, bH, E, "bank", base=Ho, mat="metal", tag="Dachrampe")
        else:
            m.ramp(x0, py, bx - x0, 70, Ho, W, "bank", base=bH, mat="metal", tag="Dachrampe")
    for (a, b) in gaps:
        m.gap("Straßensprung", 400, a, b)

    # ===== Stadiondach (groß, mit Quarterpipes rundum) =====
    sx, sy, sw, sh, SH = 2070, 530, 920, 840, 40
    m.box(sx, sy, sw, sh, SH, "roof", tag="Stadiondach")
    on = (SH, sy + sh)
    m.ramp(sx + 40, sy + 40, sw - 80, 50, SH + 44, N, "quarter", on=on, mat="wood", tag="Stadion-Quarter")
    m.ramp(sx + 40, sy + 40 + 50, 50, sh - 220, SH + 44, W, "quarter", on=on, mat="wood", tag="Stadion-Quarter")
    m.ramp(sx + sw - 90, sy + 90, 50, sh - 220, SH + 44, E, "quarter", on=on, mat="wood", tag="Stadion-Quarter")
    m.box_on(sx + 300, sy + 360, 320, 140, 26, "funbox", on=on, tag="Stadion-Box", label="ARENA")
    m.rail(sx + 320, sy + 430, 280, 0, SH + 40, "rail", "Stadion-Rail", post_base=SH + 26, sort_add=71)
    m.box_on(sx + 360, sy + 650, 200, 120, 30, "platform", on=on, tag="Stadion-Podest")
    m.ramp(sx + 360, sy + 770, 200, 50, SH + 30, N, "bank", on=on, mat="wood", tag="Stadion-Podest")
    for (ci, ri) in [(3, 1), (3, 2), (6, 1), (6, 2)]:
        A = north.get((ci, ri))
        if not A: continue
        ax, ay, aw, ah, aH = A
        py = max(ay, sy) + 120
        if ci == 3:
            x0, x1 = ax + aw, sx
        else:
            x0, x1 = sx + sw, ax
        if x1 - x0 <= 0: continue
        if abs(aH - SH) <= 8:
            m.box(x0, py, x1 - x0, 70, SH, "deck", tag="Steg")
        elif ci == 3:
            m.ramp(x0, py, x1 - x0, 70, max(aH, SH), E if SH > aH else W, "bank", base=min(aH, SH), mat="metal", tag="Dachrampe")
        else:
            m.ramp(x0, py, x1 - x0, 70, max(aH, SH), W if SH > aH else E, "bank", base=min(aH, SH), mat="metal", tag="Dachrampe")
    # Stadion: Golfwagen-Rennen und Kanone
    import highlights as HL
    HL.gim(m, sx + 720, sy + 260, "car", size=(30, 18), param="golf", label="GOLFWAGEN-RENNEN", dir=3.1416, tint=4)
    HL.gim(m, sx + 200, sy + 720, "cannon", dir=3.1416, label="KANONE")
    HL.gim(m, sx + 700, sy + 640, "bell", label="HAU DEN LUKAS")
    # Stadion-Drop: von der Tribünenkante (Nordquarter-Deck) runter aufs Dach eines Nachbarn ist zu weit – Drop von der Podest-Kante
    m.gap("Stadion-Drop", 450, (sx + 360, sy + 650, 200, 40), (sx + 300, sy + 520, 320, 120))

    # ===== Baustelle mit Gerüstplanke (lange Planke über den Abgrund) =====
    A = north.get((5, 3)); B = north.get((7, 3))
    if A and B:
        ay = max(A[1], B[1]) + 150
        h0 = min(A[4], B[4])
        m.rail(A[0] + A[2] - 20, ay, B[0] - (A[0] + A[2]) + 40, 0, h0, "board", "Gerüstplanke", height2=h0)
        m.decor(3300, 1700, "crane")

    # ===== Fernsehturm mit zweiter Seilbahn =====
    T = east.get((3, 0))
    if T:
        tx, ty, tw, th, tH = T
        cx, cy = tx + tw // 2 - 70, ty + th // 2 - 70
        m.box_on(cx, cy, 140, 140, 90, "tower", on=(tH, ty + th), tag="Fernsehturm")
        m.ramp(cx - 160, cy, 160, 140, tH + 90, E, "stairs", on=(tH, ty + th), tag="Turmtreppe")
        tgt = east.get((1, 2)) or east.get((0, 2))
        ex, ey = tgt[0] + tgt[2] // 2, tgt[1] + 60
        m.rail(cx + 20, cy + 40, ex - (cx + 20), ey - (cy + 40), tH + 100, "cable", "Turm-Seilbahn", height2=tgt[4] + 24, sort_add=0)

    # Licht der Stadt (abends)
    L = [(n[0] + n[2] // 2, n[1] + n[3] // 2, n[4] + 40) for n in [north.get((1, 0)), north.get((7, 2)), east.get((2, 1))] if n]
    C = [(n[0] + n[2] // 2, n[1] + n[3] // 2, n[4] + 30) for n in [north.get((0, 1)), north.get((8, 2)), east.get((4, 1))] if n]
    return {"L": L, "C": C}


if __name__ == "__main__":
    build()
