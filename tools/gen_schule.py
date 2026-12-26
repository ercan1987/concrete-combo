#!/usr/bin/env python3
"""Schulhof Nordstadt – Schwerpunkt STREET-TECHNIK: Treppen, Handläufe, Hubbas, Manual-Pads.

Wahrzeichen: die Große Treppe vor dem Haupteingang mit zwei Hubba-Ledges und Mittelhandlauf.
Linien:
  1. Start → Große Treppe: Hubba runter, Mittelhandlauf, oder die ganze Treppe ollien (Gap)
  2. Schulgarten-Terrasse → Altbautreppe (zwei schräge Handläufe) → Pausenmauer
  3. Manual-Kette: drei flache Pads hintereinander → Funbox mit Rail
  4. Lehrerparkplatz (Autodächer) → Tribüne am Basketballfeld → Tribünen-Drop
  5. Kicker → Schulbus-Dach → Turnhallendach (Schalter!) → Hausmeister-Schuppen öffnet sich
"""
from lvlgen import Level, N, S, E, W, UP
import spots as sp

OFF = (0, 1750)


def build():
    m = Level("schule", "Schule", "Schulhof Nordstadt", "school", (1700, 1150), "Hausaufgabenhefte", "book",
              wall_text="GESAMTSCHULE NORD", wall_text_x=760)
    WD, HT = m.size
    W0, H0 = WD, HT
    m.off = OFF; m.start_off = OFF
    m.zone(16, 16, WD - 32, HT - 32, "asphalt")
    # Wege und Markierungen
    m.zone(560, 16, 580, 300, "pavers")
    m.zone(30, 300, 330, 220, "pavers")
    m.zone(260, 820, 470, 314, "grass")
    m.zone(16, 560, 230, 120, "grass")
    m.zone(1240, 330, 400, 280, "court")
    for (x, y) in [(500, 760), (520, 790), (540, 820)]:
        pass
    m.paint(480, 700, 600, 3, "#e8e0c8", dashed=True)
    m.paint(1180, 330, 3, 500, "#e8e0c8", dashed=True)

    # ===== 1) Haupteingang mit der Großen Treppe (Wahrzeichen) =====
    m.box(560, 16, 580, 184, 40, "platform", tag="Eingangspodest", open_front=[(560, 1140)])
    m.stairset(700, 200, 300, 92, 40, N, tag="Große Treppe")
    m.rail(694, 294, 0, -94, 10, "hubba", "Große Hubba", height2=50)
    m.rail(1006, 294, 0, -94, 10, "hubba", "Große Hubba", height2=50)
    m.rail(850, 294, 0, -94, 14, "rail", "Mittelhandlauf", height2=54)
    m.ramp(560, 200, 128, 92, 40, N, "bank", mat="concrete", tag="Eingangsbank")
    m.ramp(1012, 200, 128, 92, 40, N, "bank", mat="concrete", tag="Eingangsbank")
    for x in (600, 1060):
        m.decor(x + 20, 110, "tree", on=(40, 200))
    for x in (760, 880):
        m.decor(x, 60, "plant", on=(40, 200))
    m.decor(1120, 40, "flag", on=(40, 200), variant=0)
    m.decor(580, 40, "flag", on=(40, 200), variant=2)
    m.gap("Große Treppe", 500, (700, 150, 300, 50), (680, 300, 340, 110))

    # ===== 2) Schulgarten-Terrasse + Altbautreppe (zwei Handläufe) =====
    m.box(30, 300, 330, 220, 28, "platform", tag="Schulgarten", open_front=[(30, 190)])
    m.stairset(360, 360, 84, 100, 28, W, rails=("l", "r"), tag="Altbautreppe")
    m.ramp(30, 520, 160, 56, 28, N, "bank", mat="concrete", tag="Gartenbank")
    for (x, y) in [(80, 380), (200, 360), (300, 470), (120, 480)]:
        m.decor(x, y, "bush", on=(28, 520))
    m.decor(250, 330, "tree", on=(28, 520))
    m.gap("Altbau-Sprung", 350, (290, 330, 70, 180), (446, 340, 140, 140))
    # Pausenmauer (Ziel der Linie)
    m.box(520, 430, 320, 18, 14, "ledge", tag="Pausenmauer")

    # ===== 3) Pausenhof: Manual-Kette + Funbox mit Rail =====
    for x in (520, 660, 800):
        m.box(x, 560, 90, 40, 6, "ledge", tag="Manual-Pad")
    m.box(980, 600, 160, 60, 16, "funbox", tag="Funbox", label="NORD")
    m.ramp(940, 606, 40, 48, 16, E, "kicker")
    m.ramp(1140, 606, 40, 48, 16, W, "kicker")
    m.rail(992, 630, 136, 0, 30, "rail", "Funbox-Rail", post_base=16, sort_add=31)
    for (x, y) in [(980, 430), (1080, 430)]:
        m.box(x, y, 70, 22, 10, "bench", tag="Bank")
    for (x, y) in [(470, 380), (1160, 380), (470, 680), (1160, 760), (300, 760)]:
        m.decor(x, y, "lamp")
    for (x, y) in [(460, 560), (940, 520), (1180, 560)]:
        m.decor(x, y, "bin")

    # ===== 4) Fahrradständer (kleine Rails) =====
    for y in (620, 650, 680):
        m.rail(60, y, 150, 0, 8, "rail", "Fahrradständer")

    # ===== 5) Basketball, Tribüne, Lehrerparkplatz =====
    m.decor(1252, 470, "hoop")
    m.decor(1628, 470, "hoop")
    m.box(1260, 280, 360, 44, 12, "terrace", tag="Tribüne", color=2)
    m.box(1260, 236, 360, 44, 24, "terrace", tag="Tribüne", color=3)
    m.box(1260, 192, 360, 44, 36, "terrace", tag="Tribüne", color=4)
    m.ramp(1200, 192, 60, 132, 36, E, "bank", mat="concrete", tag="Tribünenbank")
    m.gap("Tribünen-Drop", 300, (1260, 192, 360, 44), (1240, 280, 400, 330))
    for i, x in enumerate(range(1230, 1660, 70)):
        m.box(x, 40, 54, 100, 22, "car", tag="Auto", color=i % 5)
    m.paint(1220, 30, 2, 130, "#f4f1e8")
    for x in range(1290, 1660, 70):
        m.paint(x, 30, 2, 130, "#f4f1e8")

    # ===== 6) Schulbus, Bushaltestelle =====
    m.box(760, 960, 240, 60, 34, "bus", tag="Schulbus", color=1)
    m.ramp(700, 966, 50, 48, 16, E, "kicker", tag="Bus-Kicker")
    m.gap("Bus-Hop", 400, (700, 960, 60, 60), (760, 960, 240, 60))
    m.box(1040, 1040, 110, 22, 10, "bench", tag="Wartebank")
    m.paint(740, 1040, 300, 3, "#f0c440")

    # ===== 7) Turnhalle (Dach mit Schalter) =====
    m.box(1180, 860, 470, 260, 52, "roof", tag="Turnhallendach")
    for x in (1240, 1360, 1480):
        m.box_on(x, 1000, 80, 50, 8, "skylight", on=(52, 1120), tag="Oberlicht")
    m.box_on(1240, 900, 60, 40, 18, "ac", on=(52, 1120), tag="Lüfter")
    m.ramp(1110, 880, 70, 130, 52, E, "bank", mat="concrete", tag="Turnhallen-Rampe")
    m.switch(1600, 900, "schuppen", stash=(130, 1000), cash=10)
    m.gap("Turnhallen-Drop", 350, (1180, 860, 470, 80), (1180, 600, 470, 250))

    # ===== 8) Hausmeister-Schuppen (Geheimtor) =====
    m.box(30, 880, 220, 20, 50, "wall", ledge=False, label="HAUSMEISTER")
    m.box(230, 900, 20, 60, 50, "wall", ledge=False)
    m.box(230, 960, 20, 60, 50, "wall", ledge=False, gate_id="schuppen", tag="Schuppentor")
    m.box(230, 1020, 20, 114, 50, "wall", ledge=False)
    m.zone(30, 900, 200, 234, "concrete")
    m.ramp(30, 1060, 200, 74, 30, S, "quarter", mat="wood", tag="Schuppen-Quarter")
    m.box(60, 920, 40, 30, 20, "crate")
    m.box(150, 930, 30, 30, 16, "crate")

    # ===== 9) Müllecke (Nordwest): Container mit Bank davor =====
    m.box(40, 30, 130, 60, 30, "container", tag="Müllcontainer", color=1)
    m.ramp(40, 90, 130, 44, 30, N, "bank", mat="concrete", tag="Container-Bank")
    m.gap("Container-Drop", 300, (40, 30, 130, 60), (16, 140, 300, 140))

    # ===== 10) Pausenhof-Mitte: Flatbar und Picknicktisch =====
    m.rail(560, 740, 220, 0, 10, "rail", "Pausen-Rail")
    m.box(360, 690, 80, 40, 14, "table", tag="Picknicktisch")

    # ===== 11) Tischtennis (Ost, zwischen Feld und Turnhalle) =====
    m.rail(1260, 626, 360, 0, 10, "pipe", "Feldzaun")
    m.box(1300, 690, 90, 50, 12, "table", tag="Tischtennisplatte")
    m.box(1480, 690, 90, 50, 12, "table", tag="Tischtennisplatte")
    m.ramp(1236, 700, 40, 30, 14, E, "kicker", tag="Pingpong-Kicker")
    m.gap("Tischtennis-Hop", 300, (1236, 690, 50, 50), (1390, 680, 80, 70))
    m.box(1300, 790, 260, 30, 6, "ledge", tag="Manual-Pad")

    # ===== 12) Schulgarten (Süd): Weg mit Gartenmauer und Manual-Pad =====
    m.zone(260, 900, 470, 60, "pavers")
    m.box(300, 960, 200, 16, 12, "ledge", tag="Gartenmauer")
    m.box(560, 912, 120, 34, 6, "ledge", tag="Manual-Pad")

    # Schulgarten-Grün im Süden
    for (x, y) in [(300, 870), (440, 1060), (560, 880), (330, 1060), (650, 1090), (480, 1110)]:
        m.decor(x, y, "tree")
    for (x, y) in [(60, 600), (180, 660)]:
        m.decor(x, y, "bush")
    m.decal(860, 760, "graffiti", text="PAUSE!", color=1, scale_px=3, length=110)
    m.decal(620, 420, "manhole")

    # ===== Sammelobjekte =====
    expand(m, W0, H0)
    ox, oy = OFF
    m.letters([(694 + ox, 246 + oy, 34), (1050, 1170, 40), (2660, 260, 60), (3280, 1200, 50), (2230, 2400, 30)])
    m.collectibles([(60 + ox, 330 + oy, 38), (1060 + ox, 630 + oy, 40), (700, 100, 60), (3700, 1600, 40), (2700, 2700, 30)])
    m.pickup(130 + ox, 1000 + oy, "tape", z=22)

    # ===== Ziele =====
    m.goal("high", "score", "Bronze-Score: 10.000", 250, 10000)
    m.goal("pro", "score", "Silber-Score: 30.000", 500, 30000)
    m.goal("sick", "score", "Gold-Score: 75.000", 1000, 75000)
    m.goal("skate", "skate", "Sammle G-R-I-N-D", 500)
    m.goal("items", "items", "Finde 5 Hausaufgabenhefte", 500)
    m.goal("tape", "tape", "Knack den Hausmeister-Schuppen (Schalter auf dem Turnhallendach)", 750)
    m.goal("x0", "grind", "Grinde die Große Hubba", 400, tag="Große Hubba")
    m.goal("x1", "gap", "Gap: Große Treppe", 500, tag="Große Treppe")
    m.goal("x2", "manual", "Manual 4 Sekunden (Manual-Kette!)", 400, 4)
    m.goal("x3", "clean", "Sauberer Lauf: 15.000 Punkte ohne Sturz", 500, 15000)
    m.goal("combo", "line", "Linie: Altbautreppe-Handlauf, dann Pausenmauer", 600, tag="Altbautreppe-Handlauf+Pausenmauer")
    m.goal("x4", "gap", "Gap: Tribünen-Sprung auf die Laufbahn", 450, tag="Tribünen-Sprung")
    m.goal("x5", "grind", "Grinde eine Hürde auf der Laufbahn", 350, tag="Hürde")
    m.goal("x6", "gap", "Gap: Mensa-Dach-Drop", 450, tag="Mensa-Dach-Drop")
    m.goal("x7", "gap", "Gap: Haupteingang (Hubba-Treppe an der Schulstraße)", 450, tag="Haupteingang-Gap")
    m.goal("x8", "grind", "Grinde den Fahrradständer", 400, tag="Fahrradständer-Flat Bar")
    m.goal("x9", "gap", "Gap: Bus-Sprung über die Schulstraße", 500, tag="Bus-Sprung")
    m.goal("x10", "line", "Linie: Pausen-Spine-Transfer, dann Neubau-Treppe-Gap", 700, tag="Pausen-Spine-Transfer+Neubau-Treppe-Gap")
    m.goal("x11", "score", "Platin-Score: 160.000", 1500, 160000)
    m.goal("h1", "race", "Gewinne das Kart-Rennen (unter der Zielzeit)", 750)
    m.goal("h2", "smash", "Zerlege 8 Dinge", 400, 8)
    m.goal("h3", "bull", "Volltreffer: Lande mit der Kanone auf der Zielscheibe", 600)
    m.goal("h4", "bell", "Hau den Lukas: Läute die Glocke", 400)

    m.write((850, 400, UP))


def expand(m, W0, H0):
    """Erweiterung: Sportplatz mit Laufbahn und Hartplatz (Nord), Neubau-Pausenhof (Nordost), Schulstraße mit Bussen (Ost).
    Altbereich unten links. Umriss: Schulgarten-Hecken NW, Neubau-Treppenstufen NO, Turnhalle 2 Ost, Wiese SO."""
    m.size = (4250, 2900)
    WD, HT = m.size
    m.base_floor("asphalt")
    m.off = (0, 0)
    ox, oy = OFF
    sp.free(m, ox, oy - 16, W0 + 16, H0 + 16, "Altbereich")
    m.frame_auto(ox, oy, W0, H0, look="wall")

    # ---- Umriss ----
    sp.steps(m, 16, 16, 420, 328, 3, "green", "NW")
    sp.steps(m, 3300, 16, 4234, 922, 3, "roofs", "NE")
    sp.block(m, 3800, 1100, 434, 800, "roofs")                       # Turnhalle 2
    sp.steps(m, 3300, 2520, 4234, 2884, 2, "green", "SE")
    sp.block(m, 2560, 1000, 300, 240, "roofs")                       # Hausmeisterhaus

    # ===== Sportplatz (Nord) =====
    m.zone(200, 230, 1660, 1000, "court")
    m.zone(300, 330, 1460, 800, "asphalt")
    m.paint(300, 330, 1460, 3, "#f4f1e8"); m.paint(300, 1127, 1460, 3, "#f4f1e8")
    m.paint(300, 330, 3, 800, "#f4f1e8"); m.paint(1757, 330, 3, 800, "#f4f1e8")
    m.paint(1029, 330, 3, 800, "#f4f1e8")
    for k in range(1, 4):
        m.paint(200, 230 + k * 25, 1660, 1, "#f4f1e8"); m.paint(200, 1130 + k * 25, 1660, 1, "#f4f1e8")
    # Tribüne
    sp.claim(m, 560, 16, 840, 150, "Tribüne")
    m.box(560, 16, 840, 70, 40, "seats", tag="Tribüne")
    m.ramp(560, 86, 840, 64, 40, N, "stairs", tag="Tribünentreppe")
    for rx in (556, 1404):
        m.rail(rx, 152, 0, -66, 12, "rail", "Tribünen-Handlauf", height2=52)
    m.gap("Tribünen-Sprung", 450, (560, 60, 840, 26), (560, 170, 840, 160))
    # Hürden auf der Zielgeraden
    for x in (520, 820, 1120, 1420):
        m.rail(x, 1140, 0, 80, 10, "rail", "Hürde")
        sp.claim(m, x - 10, 1135, 20, 90, "Hürde")
    # Hartplatz in der Mitte
    sp.kicker_gap(m, 360, 380, "Hartplatz-Kicker", orient=E, w=110, dist=150, over="cones")
    sp.funbox(m, 860, 620, "Mittelkreis-Box", orient=S, L=200, H=20, label="SPORT")
    sp.kicker_gap(m, 1340, 960, "Torraum-Kicker", orient=W, w=110, dist=150)
    sp.manual_pads(m, 400, 820, "Hartplatz-Pads", n=3, orient=E)
    for (x, y) in [(316, 730), (1744, 730)]:
        m.decor(x, y, "hoop")
    # Fahrradständer / Weitsprung (zwischen Laufbahn und Altbereich)
    sp.rail_garden(m, 220, 1300, "Fahrradständer", orient=S, L=500)
    sp.kicker_gap(m, 800, 1300, "Weitsprung", orient=E, w=120, dist=170, mat="wood")
    sp.manual_pads(m, 1250, 1290, "Laufbahn-Pads", n=4, orient=E)
    sp.ledge_plaza(m, 880, 1460, 600, 250, "Pausenmauer-Ost", variant=0, surface="pavers")

    # ===== Neubau-Pausenhof (Nordost) =====
    m.zone(1880, 16, 1420, 1700, "pavers")
    sp.stairs_gap(m, 1920, 40, "Neubau-Treppe", orient=S, H=36)
    sp.spine(m, 2190, 40, "Pausen-Spine", orient=S, L=240, H=32)
    sp.drop(m, 2470, 40, "Mensa-Dach", orient=S, L=220, H=48, plat="terrace")
    sp.funbox(m, 2730, 60, "Mensa-Box", orient=S, L=180, H=22)
    sp.quarter_wall(m, 3612 - 194, 330, "Neubau-Quarter", orient=W, L=280, H=40, mat="wood")
    sp.ledge_plaza(m, 1920, 600, 560, 300, "Pausenhof B", variant=1)
    sp.rail_garden(m, 2730, 330, "Mensa", orient=S, L=420)
    sp.stairs_gap(m, 1920, 960, "Mensa-Treppe", orient=E, H=32)
    sp.platform_transfer(m, 2940, 960, "Container-Transfer", orient=S, w=160, gapl=120, H=32, plat="container")
    sp.kicker_gap(m, 3150, 940, "Mensa-Kicker", orient=S, w=120, dist=150, over="cones")
    sp.manual_pads(m, 2280, 1280, "Neubau-Pads", n=4, orient=E)
    sp.quarter_wall(m, 3800 - 194, 1120, "Turnhallen-Quarter", orient=W, L=640, H=44, mat="wood")
    sp.funbox(m, 3340, 1360, "Turnhallen-Box", orient=E, L=160, H=24)

    # ===== Schulstraße (Ost, unterhalb) =====
    m.zone(1716, 2300, 2100, 200, "asphalt")
    m.paint(1716, 2398, 2100, 4, "#e8e0c8", dashed=True)
    for x in (2440, 2470, 2500, 2530, 2560, 2590):
        m.paint(x, 2310, 14, 180, "#f4f1e8")
    for (x0, x1) in [(1716, 2650), (2830, 3800)]:
        m.box(x0, 2290, x1 - x0, 10, 6, "ledge", tag="Bordstein")
        m.box(x0, 2500, x1 - x0, 10, 6, "ledge", tag="Bordstein")
        sp.claim(m, x0, 2285, x1 - x0, 230, "Straße")
    # Busse am Straßenrand + Bus-Sprung über die Straße
    m.box(1780, 2320, 220, 60, 40, "bus", tag="Schulbus")
    m.box(3000, 2420, 220, 60, 40, "bus", tag="Schulbus")
    m.box(2100, 2420, 120, 50, 24, "car", tag="Auto", color=1)
    m.box(3400, 2320, 120, 50, 24, "car", tag="Auto", color=3)
    sp.kicker_gap(m, 2670, 2195, "Bus-Sprung", orient=S, w=140, dist=240, H=20, mat="wood", pts=500)
    # Nördlich der Straße
    sp.stairs_gap(m, 1760, 1790, "Haupteingang", orient=E, H=40, hubba=True, pts=450)
    sp.spine(m, 2120, 1800, "Schulhof-Spine", orient=E, L=200, H=28)
    sp.ledge_plaza(m, 2840, 1800, 460, 260, "Bushaltestelle", variant=2)
    sp.drop(m, 3330, 1800, "Wartehäuschen", orient=E, L=180, H=40, plat="canopy")
    # Südlich der Straße: Parkplatz
    m.zone(1716, 2520, 1560, 364, "asphalt")
    for x in range(1760, 2400, 90):
        m.paint(x, 2540, 3, 120, "#f4f1e8")
    sp.quarter_wall(m, 1720, HT - 16 - 194, "Parkplatz-Quarter", orient=N, L=520, H=40, mat="wood")
    sp.funbox(m, 2300, 2620, "Parkplatz-Box", orient=S, L=180, H=22)
    sp.rail_garden(m, 2850, 2560, "Parkplatz", orient=S, L=420)

    # Straßenmöbel
    SCH = sp.STREET + [("box", "car", 110, 50, 24, "Auto"), ("decor", "hydrant")]
    # Auffüllen: viele zusätzliche Spots in alle freien Flächen
    import highlights as HL
    HL.place(m, "schule", [(16, 16, 1880, 1740), (1880, 16, 4234, 1740), (1716, 1750, 4234, 2884)], alt=(OFF[0], OFF[1], W0, H0))
    K = {'mat': 'concrete', 'wood': 'wood'}
    sp.autofill3(m, 16, 16, 1880, 1740, "Sportplatz", seed=694, kit=K)
    sp.autofill3(m, 1880, 16, 4234, 1740, "Neubau", seed=695, kit=K)
    sp.autofill3(m, 1716, 1750, 4234, 2884, "Schulstraße", seed=696, kit=K)
    sp.scatter(m, 1890, 20, 3290, 1740, 26, sp.STREET, seed=11)
    sp.scatter(m, 3300, 930, 3790, 1740, 6, sp.STREET, seed=12)
    sp.scatter(m, 1716, 1770, 3800, 2280, 14, SCH, seed=13)
    sp.scatter(m, 1716, 2520, 3290, 2880, 10, SCH, seed=14)
    sp.scatter(m, 20, 1240, 1690, 1730, 8, sp.STREET, seed=15)
    for (x, y) in [(2000, 560), (3000, 1700), (1500, 1250), (2300, 2700)]:
        m.decal(x, y, "manhole")
    m.decal(2500, 1600, "graffiti", text="NEUBAU", color=2, scale_px=3, length=130)
    m.decal(1000, 1240, "graffiti", text="SPORT", color=0, scale_px=3, length=100)


if __name__ == "__main__":
    build()
