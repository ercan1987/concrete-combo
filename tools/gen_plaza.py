#!/usr/bin/env python3
"""Neon Plaza – Schwerpunkt COMBOS & FLOW: dichter Granit-Platz in der Nacht, alles ist miteinander verbindbar.

Wahrzeichen: die Neon-Pyramide – drei Granitstufen übereinander, rundherum vier lange Ledges.
Linien:
  1. Arkaden → Arkaden-Hubba runter → Pyramide hoch → Pyramiden-Drop
  2. Combo-Meile im Süden: Ledge → Manual → Ledge → Rail → Manual → Kicker → Pflanzbeet-Gap → Ledge
  3. Taxi-Hopping über die Taxireihe im Westen
  4. Neon-Quarter an der Werbewand im Osten (Wallrides, große Airs)
  5. Schalter oben auf der Pyramide → Club-Keller öffnet sich
"""
from lvlgen import Level, N, S, E, W, UP
import spots as sp

OFF = (2700, 1800)


def build():
    m = Level("plaza", "Plaza", "Neon Plaza", "plaza", (1800, 1200), "Neonröhren", "neon")
    WD, HT = m.size
    W0, H0 = WD, HT
    m.off = OFF; m.start_off = OFF
    m.zone(16, 16, WD - 32, HT - 32, "pavers")
    m.zone(560, 330, 680, 560, "smooth")
    m.zone(16, 520, 380, 300, "asphalt")
    m.paint(40, 520, 340, 3, "#f0c440")
    m.paint(40, 816, 340, 3, "#f0c440")

    # ===== 1) Neon-Pyramide (Wahrzeichen) + Granit-Ledges =====
    m.box(700, 450, 400, 300, 14, "platform", tag="Pyramide")
    m.box_on(760, 500, 280, 200, 14, "platform", on=(14, 750), tag="Pyramide")
    m.box_on(820, 550, 160, 100, 14, "platform", on=(28, 750), tag="Pyramide")
    m.decor(900, 600, "neon", on=(42, 750), text="NEON", neon_color=("col", "#ff4fd8"))
    m.switch(860, 580, "club", stash=(1560, 300), cash=10)
    for (x, y, w, h) in [(700, 380, 400, 20), (700, 800, 400, 20), (620, 450, 20, 300), (1160, 450, 20, 300)]:
        m.box(x, y, w, h, 16, "ledge", tag="Granit-Ledge")
    m.gap("Pyramiden-Drop", 450, (820, 550, 160, 100), (600, 760, 600, 140))
    for (x, y, c) in [(640, 400, "#58e0ff"), (1160, 400, "#ff4fd8"), (640, 840, "#ffd166"), (1160, 840, "#3ddc97")]:
        m.light(x, y, 160, c)

    # ===== 2) Arkaden im Norden mit Hubba-Treppe =====
    m.box(16, 16, 1768, 184, 24, "platform", tag="Arkaden", open_front=[(300, 460), (800, 1000), (1200, 1360)])
    for x in range(120, 1700, 220):
        if not 700 < x < 1060:
            m.box_on(x, 150, 24, 24, 70, "column", on=(24, 200), tag="Säule")
    m.stairset(800, 200, 200, 64, 24, N, rails=("l", "r"), tag="Arkaden", rail_kind="hubba", rail_h=8)
    m.ramp(300, 200, 160, 60, 24, N, "bank", mat="concrete", tag="Arkaden-Rampe")
    m.ramp(1200, 200, 160, 60, 24, N, "bank", mat="concrete", tag="Arkaden-Rampe")
    m.gap("Arkaden-Sprung", 400, (800, 140, 200, 60), (780, 270, 240, 100))
    for (x, t, c) in [(200, "BAR", "#ff4fd8"), (560, "24/7", "#58e0ff"), (1240, "KINO", "#ffd166"), (1600, "SUSHI", "#3ddc97")]:
        m.decor(x, 40, "neon", on=(24, 200), text=t, neon_color=("col", c))

    # ===== 3) Taxireihe (West) =====
    for i, y in enumerate(range(560, 800, 60)):
        m.box(80, y, 110, 46, 22, "car", tag="taxi", color=1)
        m.box(240, y, 110, 46, 22, "car", tag="taxi", color=1)
    m.ramp(20, 566, 60, 40, 14, E, "kicker", tag="Taxi-Kicker")
    m.gap("Taxi-Hopping", 400, (80, 560, 110, 230), (240, 560, 110, 230), both=True)
    for (x, y) in [(420, 540), (420, 800)]:
        m.decor(x, y, "hydrant")

    # ===== 4) Neon-Quarter an der Werbewand (Ost) =====
    m.ramp(1700, 380, 84, 460, 52, E, "quarter", mat="metal", tag="Neon-Quarter")
    m.decor(1740, 370, "neon", text="SK8 OR DIE", neon_color=("col", "#ff4fd8"))
    m.box(1440, 500, 160, 22, 16, "ledge", tag="Granit-Ledge")
    m.box(1440, 700, 160, 22, 16, "ledge", tag="Granit-Ledge")
    m.rail(1300, 600, 260, 0, 16, "rail", "Neon-Rail")

    # ===== 5) Combo-Meile (Süd) =====
    m.box(160, 1000, 220, 20, 14, "ledge", tag="Combo-Ledge")
    m.box(470, 990, 120, 40, 6, "ledge", tag="Manual-Pad")
    m.box(660, 1000, 200, 20, 14, "ledge", tag="Combo-Ledge")
    m.rail(920, 1010, 200, 0, 14, "rail", "Combo-Rail")
    m.box(1180, 990, 120, 40, 6, "ledge", tag="Manual-Pad")
    m.ramp(1330, 990, 50, 44, 16, E, "kicker", tag="Combo-Kicker")
    m.box(1400, 970, 80, 84, 18, "planter", tag="Pflanzbeet")
    m.box(1500, 1000, 180, 20, 14, "ledge", tag="Combo-Ledge")
    m.gap("Pflanzbeet-Gap", 400, (1320, 980, 70, 70), (1490, 960, 200, 100))
    m.paint(150, 960, 1550, 2, "#ff4fd8", dashed=True)

    # ===== 6) Club-Keller (Geheimtor) =====
    m.box(1440, 216, 20, 40, 56, "wall", ledge=False)
    m.box(1440, 256, 20, 60, 56, "wall", ledge=False, gate_id="club", tag="Clubtür")
    m.box(1440, 316, 20, 40, 56, "wall", ledge=False)
    m.box(1440, 356, 250, 20, 56, "wall", ledge=False, label="CLUB")
    m.zone(1460, 216, 240, 140, "carpetb")
    m.box(1560, 230, 60, 30, 16, "funbox", tag="DJ-Pult", label="DJ")

    # Deko: Laternen, Bäume in Beeten, Bänke
    for (x, y) in [(500, 360), (1300, 360), (500, 900), (1300, 900), (120, 900), (1640, 260)]:
        m.decor(x, y, "lamp")
    for (x, y) in [(480, 460), (1260, 460), (480, 720), (1260, 720)]:
        m.box(x, y, 60, 60, 16, "planter", tag="Beet")
        m.decor(x + 30, y + 40, "tree", on=(16, y + 60))
    for (x, y) in [(980, 880), (720, 880)]:
        m.box(x, y, 80, 20, 10, "bench", tag="Bank")
    m.decal(900, 940, "graffiti", text="FLOW", color=2, scale_px=3, length=90)

    # ===== Sammelobjekte =====
    expand(m, W0, H0)
    ox, oy = OFF
    m.letters([(900 + ox, 600 + oy, 84), (1020 + ox, 1010 + oy, 18), (3600, 470, 70), (1300, 1300, 40), (900, 2300, 40)])
    m.collectibles([(900 + ox, 390 + oy, 28), (1700 + ox, 100 + oy, 36), (700, 500, 50), (2200, 2500, 40), (3900, 1300, 40)])
    m.pickup(1600 + ox, 300 + oy, "tape", z=20)

    # ===== Ziele =====
    m.goal("high", "score", "Bronze-Score: 15.000", 250, 15000)
    m.goal("pro", "score", "Silber-Score: 40.000", 500, 40000)
    m.goal("sick", "score", "Gold-Score: 100.000", 1000, 100000)
    m.goal("skate", "skate", "Sammle G-R-I-N-D", 500)
    m.goal("items", "items", "Finde 5 Neonröhren", 500)
    m.goal("tape", "tape", "Öffne den Club-Keller (Schalter oben auf der Pyramide)", 750)
    m.goal("x0", "combo", "Combo über 8.000 Punkte", 600, 8000)
    m.goal("x1", "grind", "Grinde eine Granit-Ledge", 300, tag="Granit-Ledge")
    m.goal("x2", "gap", "Gap: Taxi-Hopping", 400, tag="Taxi-Hopping")
    m.goal("x3", "clean", "Sauberer Lauf: 25.000 Punkte ohne Sturz", 600, 25000)
    m.goal("combo", "line", "Linie: Arkaden-Hubba, dann Pyramiden-Drop", 600, tag="Arkaden-Handlauf+Pyramiden-Drop")
    m.goal("x4", "gap", "Gap: Rathaustreppe", 500, tag="Rathaustreppe-Gap")
    m.goal("x5", "grind", "Grinde den Rathaus-Mittelhandlauf", 450, tag="Rathaus-Mittelhandlauf")
    m.goal("x6", "grindtime", "Grinde 4 Sekunden auf dem Tramgleis", 500, 4, tag="Tramgleis")
    m.goal("x7", "gap", "Gap: Hinterhof-Drop", 450, tag="Hinterhof-Drop")
    m.goal("x8", "gap", "Gap: Museums-Treppe", 450, tag="Museums-Treppe-Gap")
    m.goal("x9", "gap", "Gap: Tram-Sprung über den Boulevard", 500, tag="Tram-Sprung")
    m.goal("x10", "line", "Linie: Rathaus-Mittelhandlauf, dann Rathaustreppe-Gap", 700, tag="Rathaus-Mittelhandlauf+Rathaustreppe-Gap")
    m.goal("x11", "score", "Platin-Score: 200.000", 1500, 200000)
    m.goal("h1", "race", "Gewinne das Kart-Rennen (unter der Zielzeit)", 750)
    m.goal("h2", "smash", "Zerlege 8 Dinge", 400, 8)
    m.goal("h3", "bull", "Volltreffer: Lande mit der Kanone auf der Zielscheibe", 600)
    m.goal("h4", "bell", "Hau den Lukas: Läute die Glocke", 400)

    m.write((900, 320, UP + 3.14159))


NEON = ["#ff4fd8", "#58e0ff", "#ffd166", "#7cf3ff", "#b28dff", "#3ddc97"]


def expand(m, W0, H0):
    """Erweiterung: Rathausplatz mit Riesentreppe (Nordost), Boulevard mit Tramgleisen (Mitte), Kunstplatz am Museum (Nordwest),
    verwinkelte Hinterhöfe mit Gassen (Südwest). Altbereich (die Neon Plaza) unten rechts."""
    m.size = (4500, 3000)
    WD, HT = m.size
    m.off = (0, 0)
    m.base_floor("pavers")
    ox, oy = OFF
    sp.free(m, ox - 16, oy - 16, W0 + 16, H0 + 16, "Altbereich")
    m.frame_auto(ox, oy, W0, H0, look="roofs")
    # ---- Umriss ----
    sp.block(m, 3000, 16, 1200, 280, "roofs")                        # Rathaus
    sp.claim(m, 2880, 296, 1320, 104, "Rathaus-Terrasse")
    m.box(3000, 296, 1200, 104, 48, "terrace", tag="Rathaus-Terrasse")
    m.ramp(2880, 296, 120, 104, 48, E, "bank", mat="concrete", tag="Terrassen-Auffahrt")
    sp.steps(m, 4200, 16, 4484, 900, 2, "roofs", "NE")
    sp.steps(m, 16, 16, 600, 420, 2, "roofs", "NW")
    # Hinterhöfe: Häuserblöcke mit Gassen
    for (x, y, w, h) in [(16, 1580, 420, 360), (560, 1580, 340, 220), (1040, 1660, 300, 240), (1480, 1640, 420, 240),
                         (16, 2080, 300, 400), (440, 1940, 260, 300), (840, 2020, 380, 260), (1360, 2020, 260, 420),
                         (16, 2620, 560, 364), (720, 2420, 300, 260), (1760, 2040, 300, 300),
                         (2200, 2560, 484, 424), (1160, 2580, 420, 404)]:
        sp.block(m, x, y, w, h, "roofs")

    # ===== Rathausplatz (Nordost) =====
    m.zone(2716, 400, 1768, 1380, "smooth")
    sp.claim(m, 3000, 400, 1200, 156, "Rathaustreppe")
    m.ramp(3000, 400, 1200, 110, 48, N, "stairs", tag="Rathaustreppe")
    for rx in (2996, 3400, 3800, 4204):
        m.rail(rx, 512, 0, -114, 12, "rail", "Rathaus-Mittelhandlauf" if rx in (3400, 3800) else "Rathaus-Handlauf", height2=60)
    m.gap("Rathaustreppe-Gap", 500, (3000, 360, 1200, 38), (3000, 520, 1200, 160))
    sp.funbox(m, 3380, 760, "Brunnen-Box", orient=S, L=200, H=24, kind="fountain")
    sp.ledge_plaza(m, 2760, 600, 520, 300, "Rathaus-Ledges", variant=1, surface="smooth")
    sp.stairs_gap(m, 3960, 980, "Rathaus-Seitentreppe", orient=S, H=36, hubba=True)
    sp.kicker_gap(m, 2780, 1000, "Brunnen-Kicker", orient=E, w=110, dist=160, over="cones")
    sp.manual_pads(m, 3300, 1100, "Rathaus-Pads", n=4, orient=E)
    for x in (3400, 3700, 4000):
        m.box(x, 700, 20, 20, 60, "column", tag="Statue")
    sp.claim(m, 3390, 690, 640, 40, "Statuen")

    # ===== Boulevard mit Tram (Mitte, quer) =====
    m.zone(16, 1200, 2684, 360, "asphalt")
    for y in (1290, 1330, 1430, 1470):
        m.paint(16, y, 2684, 2, "#8a8a9a")
    m.rail(30, 1310, 2650, 0, 4, "rail", "Tramgleis")
    m.rail(30, 1450, 2650, 0, 4, "rail", "Tramgleis")
    m.paint(16, 1378, 2684, 4, "#f0c440", dashed=True)
    for (x0, x1) in [(16, 1100), (1300, 2700)]:
        m.box(x0, 1190, x1 - x0, 10, 6, "ledge", tag="Bordstein")
        m.box(x0, 1560, x1 - x0, 10, 6, "ledge", tag="Bordstein")
        sp.claim(m, x0, 1185, x1 - x0, 390, "Boulevard")
    for x in (1140, 1170, 1200, 1230, 1260):
        m.paint(x, 1205, 14, 350, "#f4f1e8")
    for (x, c) in [(200, 0), (420, 2), (1500, 4), (1950, 1), (2400, 3)]:
        m.box(x, 1215, 110, 50, 24, "car", tag="Taxi" if c == 1 else "Auto", color=c)
    m.box(700, 1300, 300, 70, 44, "train", tag="Tram")
    sp.claim(m, 1110, 1200, 170, 360, "Tram-Sprung")
    m.ramp(1120, 1205, 150, 40, 18, S, "kicker", mat="wood", tag="Tram-Kicker")
    m.ramp(1120, 1495, 150, 50, 18, N, "bank", mat="wood", tag="Tram-Landung")
    m.gap("Tram-Sprung", 500, (1120, 1205, 150, 40), (1100, 1480, 190, 120))

    # ===== Kunstplatz am Museum (Nordwest) =====
    m.zone(620, 16, 2080, 1170, "smooth")
    sp.stairs_gap(m, 700, 40, "Museums-Treppe", orient=S, H=44, pts=450)
    sp.funbox(m, 1000, 60, "Skulptur", orient=S, L=200, H=28, label="KUNST")
    sp.spine(m, 1360, 40, "Kunst-Spine", orient=S, L=240, H=32)
    sp.drop(m, 1660, 40, "Museumsdach", orient=S, L=220, H=48, plat="terrace")
    sp.rail_garden(m, 1940, 60, "Kunstplatz", orient=S, L=440)
    sp.ledge_plaza(m, 40, 480, 520, 280, "Museums-Ledges", variant=0, surface="smooth")
    sp.kicker_gap(m, 640, 600, "Kunst-Kicker", orient=E, w=110, dist=150)
    sp.platform_transfer(m, 1060, 560, "Sockel-Transfer", orient=E, w=150, gapl=110, H=30)
    sp.wall_ride(m, 1600, 600, "Graffitiwand", orient=S, L=320)
    sp.bank_channel(m, 2000, 560, "Kunstgraben", orient=E, L=600, gapw=160, H=28, waves=2)
    sp.manual_pads(m, 40, 860, "Museums-Pads", n=4, orient=E)
    sp.funbox(m, 560, 880, "Granit-Block", orient=S, L=180, H=20)

    # ===== Hinterhöfe (Südwest) =====
    sp.drop(m, 2220, 1600, "Hinterhof", orient=S, L=200, H=44, plat="roof")
    sp.stairs_gap(m, 2440, 1600, "Hinterhof-Treppe", orient=S, H=32)
    sp.rail_garden(m, 2220, 2100, "Gassen", orient=S, L=440)
    sp.kicker_gap(m, 1660, 2380, "Gassen-Kicker", orient=E, w=110, dist=140, over="barrels")
    for (x, y) in [(470, 1830), (960, 1850), (340, 2540), (1060, 2330), (1660, 1900), (2120, 2420)]:
        m.box(x, y, 60, 40, 26, "container", tag="Müllcontainer")
        sp.claim(m, x, y, 60, 40, "Müllcontainer")
    m.decal(600, 2350, "graffiti", text="HINTERHOF", color=0, scale_px=2, length=110)

    # Licht und Neon (Nachtlevel)
    import random
    rnd = random.Random(7)
    for (x0, y0, x1, y1) in [(40, 440, 2680, 1180), (40, 1200, 2680, 1560), (2720, 520, 4460, 1770), (40, 1580, 2680, 2960)]:
        for y in range(y0 + 60, y1, 330):
            for x in range(x0 + 80, x1, 360):
                jx, jy = x + rnd.randint(-60, 60), y + rnd.randint(-40, 40)
                if sp._free_at(m, jx - 8, jy - 8, 16, 16, 6):
                    m.decor(jx, jy, "lamp")
                    sp.claim(m, jx - 8, jy - 8, 16, 16, "Laterne")
                m.light(jx, jy - 30, 170, "#ffd68c")
    for k, (x, y, t) in enumerate([(760, 30, "MUSEUM"), (2300, 1580, "BAR"), (900, 1590, "24/7"), (3100, 30, "RATHAUS"),
                                   (1500, 1600, "RAMEN"), (2650, 1590, "HOTEL"), (400, 1590, "ARCADE")]):
        m.decor(x, y, "neon", text=t, neon_color=("col", NEON[k % len(NEON)]))
        m.light(x, y + 20, 140, NEON[k % len(NEON)])
    PL = sp.STREET + [("box", "car", 110, 50, 24, "Auto"), ("decor", "hydrant"), ("box", "vending", 50, 30, 22, "Automat")]
    # Auffüllen: viele zusätzliche Spots in alle freien Flächen
    import highlights as HL
    HL.place(m, "plaza", [(16, 16, 2700, 1190), (2700, 16, 4484, 1790), (16, 1580, 2700, 2984)], alt=(OFF[0], OFF[1], W0, H0))
    K = {'mat': 'concrete', 'wood': 'wood'}
    sp.autofill3(m, 16, 16, 2700, 1190, "Kunstplatz", seed=842, kit=K)
    sp.autofill3(m, 2700, 16, 4484, 1790, "Rathausplatz", seed=843, kit=K)
    sp.autofill3(m, 16, 1580, 2700, 2984, "Hinterhof", seed=844, kit=K)
    sp.scatter(m, 620, 20, 2690, 1170, 10, PL, seed=41)
    sp.scatter(m, 2720, 520, 4480, 1780, 8, PL, seed=42)
    sp.scatter(m, 20, 1580, 2690, 2980, 12, PL, seed=43)


if __name__ == "__main__":
    build()
