#!/usr/bin/env python3
"""Pier 4 – Schwerpunkt GAPS & TRANSFERS: Hafenbecken mit Stegen, Schuten und einem Frachter.

Wahrzeichen: der Containerkran – zwei Kranbrücken in 128 px Höhe, die über das ganze Terminal grindbar sind.
Wasser ist überall: wer zu kurz springt, landet im Hafenbecken.
Linien:
  1. Südkai → Steg B → Gangway hoch auf den Frachter → Schiffs-Drop auf Steg A
  2. Steg A → Kicker → Schute → Steg B → Schute → Steg C → Leichter → Steg D (Inselhüpfen)
  3. Krantreppe → Kranhaus (Schalter!) → Kranbrücke grinden → Kran-Abgang
  4. Container-Kette: von Container zu Container springen, hoch und runter
"""
from lvlgen import Level, N, S, E, W, UP
import spots as sp

OFF = (2700, 0)


def build():
    m = Level("docks", "Docks", "Pier 4", "docks", (1800, 1200), "Rettungsringe", "ring", wall_text="PIER 4", wall_text_x=300)
    WD, HT = m.size
    W0, H0 = WD, HT
    m.off = OFF; m.start_off = OFF
    m.zone(16, 16, WD - 32, HT - 32, "concrete")
    WY0, WY1 = 300, 1000
    m.zone(16, WY0, WD - 32, WY1 - WY0, "water")
    piers = [(100, 260), (720, 880), (1320, 1480), (1640, 1784)]
    for (x0, x1) in piers:
        m.zone(x0, WY0, x1 - x0, WY1 - WY0, "planks")
    m.zone(16, WY1, WD - 32, HT - WY1 - 16, "pavers")
    for i, (x0, x1) in enumerate(piers):
        for y in range(WY0 + 40, WY1, 120):
            m.decor(x0 + 6, y, "bollard")
            if i == 3 or not 380 < y < 640:
                m.decor(x1 - 6, y, "bollard")
    for x in range(40, WD - 40, 90):
        if not any(a - 10 < x < b + 10 for a, b in piers):
            m.decor(x, WY0 - 4, "bollard")

    # ===== 1) Containerkran (Wahrzeichen) + Krantreppe + Kranhaus =====
    m.stairset(560, 40, 310, 60, 112, E, rails=("r",), tag="Krantreppe")
    m.box(870, 40, 90, 70, 112, "tower", tag="Kranhaus", ledge=True)
    m.switch(915, 70, "kuehlhaus", stash=(1650, 1110), cash=10)
    for (x, y) in [(962, 96), (962, 222), (1768, 96), (1768, 222)]:
        m.box(x, y, 16, 16, 140, "column", tag="Kranbein")
    m.rail(952, 108, 832, 0, 128, "girder", "Kranbrücke", post_base=140)
    m.rail(952, 214, 832, 0, 128, "girder", "Kranbrücke", post_base=140)
    m.gap("Kran-Abgang", 500, (952, 96, 832, 126), (952, 238, 832, 60))

    # ===== 2) Containerterminal (Container-Kette) =====
    hs = [30, 40, 52, 40, 30, 46]
    for i, h in enumerate(hs):
        m.box(1000 + i * 130, 120, 110, 56, h, "container", tag="Container", color=i % 5, open_front=[(1000, 1110)] if i == 0 else ())
    for i, h in enumerate([30, 30, 60, 30, 30]):
        m.box(1060 + i * 140, 236 - 0, 110, 50, h, "container", tag="Container", color=(i + 2) % 5)
    m.ramp(1000, 176, 110, 56, 30, N, "bank", mat="metal", tag="Container-Rampe")
    m.ramp(980, 236, 60, 50, 30, E, "kicker", tag="Container-Kicker")
    m.gap("Container-Kette", 400, (1000, 120, 110, 56), (1130, 120, 110, 56))
    m.gap("Container-Kette", 400, (1130, 120, 110, 56), (1260, 120, 110, 56))
    m.gap("Container-Kette", 400, (1390, 120, 110, 56), (1520, 120, 110, 56))

    # ===== 3) Nordkai: Lager, Gabelstapler, Kisten =====
    for (x, y, w, h, hh) in [(80, 210, 50, 40, 22), (140, 220, 40, 30, 16), (400, 200, 60, 40, 26)]:
        m.box(x, y, w, h, hh, "crate", tag="Kiste")
    m.decor(220, 260, "forklift")
    for (x, y, v) in [(470, 260, 0), (490, 262, 1), (510, 258, 2)]:
        m.decor(x, y, "barrel", variant=v)
    m.box(80, 120, 160, 20, 14, "ledge", tag="Kaimauer")

    # ===== 4) Schuten und Leichter (Inselhüpfen) =====
    m.box(330, 480, 320, 64, 14, "barge", tag="Schute")
    m.box(950, 560, 300, 64, 14, "barge", tag="Schute")
    m.box(1536, 420, 70, 64, 14, "barge", tag="Leichter")
    m.ramp(226, 486, 34, 52, 16, E, "kicker", tag="Steg-Kicker")
    m.ramp(846, 566, 34, 52, 16, E, "kicker", tag="Steg-Kicker")
    m.ramp(1446, 426, 34, 52, 16, E, "kicker", tag="Steg-Kicker")
    m.gap("Schuten-Sprung", 400, (200, 470, 60, 90), (330, 480, 320, 64))
    m.gap("Schuten-Sprung", 400, (330, 480, 320, 64), (720, 380, 160, 220))
    m.gap("Schuten-Sprung", 400, (820, 550, 60, 90), (950, 560, 300, 64))
    m.gap("Schuten-Sprung", 400, (950, 560, 300, 64), (1320, 460, 160, 260))
    m.gap("Leichter-Hüpfer", 500, (1420, 410, 60, 90), (1536, 420, 70, 64))
    m.gap("Leichter-Hüpfer", 500, (1536, 420, 70, 64), (1640, 340, 144, 200))

    # ===== 4b) Stege bekommen eigene Spots =====
    # Steg 1: langes Geländer und Fischkisten
    m.rail(180, 360, 0, 280, 10, "rail", "Steg-Geländer")
    m.box(120, 720, 120, 28, 12, "crate", tag="Fischkisten")
    m.box(130, 860, 60, 40, 22, "crate", tag="Netzkiste")
    # Steg 2: Netzrolle, Poller-Ledge, Manual-Pad
    m.box(740, 360, 70, 40, 18, "crate", tag="Netzrolle")
    m.box(745, 700, 110, 20, 8, "ledge", tag="Poller-Ledge")
    m.box(760, 820, 80, 40, 6, "ledge", tag="Manual-Pad")
    # Steg 3: Rail über die halbe Länge, Kistenstapel
    m.rail(1400, 600, 0, 300, 12, "rail", "Steg-Rail")
    m.box(1340, 340, 120, 30, 12, "crate", tag="Kistenreihe")
    # Steg 4: Fischerhütte mit Bank
    m.box(1660, 640, 104, 70, 30, "cabin", tag="Fischerhütte")
    m.ramp(1660, 710, 104, 46, 30, N, "bank", mat="wood", tag="Hütten-Bank")
    m.gap("Hütten-Drop", 300, (1660, 640, 104, 70), (1640, 360, 144, 280))

    # ===== 5) Frachter mit Gangway =====
    m.box(330, 760, 320, 180, 48, "ship", tag="Frachter", label="MS BETON")
    m.ramp(650, 860, 70, 50, 48, W, "bank", mat="metal", tag="Gangway")
    m.rail(722, 856, -74, 0, 10, "rail", "Gangway", height2=60)
    m.rail(722, 914, -74, 0, 10, "rail", "Gangway", height2=60)
    m.decor(600, 780, "flag", on=(48, 940), variant=1)
    m.decor(360, 780, "lamp", on=(48, 940))
    m.gap("Schiffs-Drop", 450, (330, 760, 90, 180), (100, 700, 160, 300))

    # ===== 6) Südkai: Fischmarkt, Laderampe, Kühlhaus (Geheimtor) =====
    for i, x in enumerate(range(260, 700, 110)):
        m.box(x, 1050, 80, 40, 30, "stall", tag="Marktstand", color=i % 5)
    m.box(960, 1080, 340, 100, 30, "platform", tag="Laderampe")
    m.stairset(900, 1080, 60, 100, 30, W, rails=("l",), tag="Rampentreppe")
    for (x, y) in [(1000, 1060), (1160, 1060)]:
        m.box(x, y, 60, 18, 10, "crate")
    m.box(1520, 1010, 264, 20, 50, "wall", ledge=False, label="KÜHLHAUS")
    m.box(1500, 1010, 20, 60, 50, "wall", ledge=False)
    m.zone(1520, 1030, 264, 154, "metal")
    m.box(1500, 1070, 20, 70, 50, "wall", ledge=False, gate_id="kuehlhaus", tag="Kühlhaustor")
    m.box(1500, 1140, 20, 44, 50, "wall", ledge=False)
    m.box(1580, 1060, 60, 40, 30, "crate")
    m.box(1700, 1120, 60, 50, 24, "crate")
    m.ramp(1720, 1030, 64, 70, 30, W, "quarter", mat="metal", tag="Kühlhaus-Quarter")
    # Südkai: Kaimauer-Rail und Bänke am Wasser
    m.rail(40, 1024, 200, 0, 12, "pipe", "Kaigeländer")
    m.rail(740, 1024, 120, 0, 12, "pipe", "Kaigeländer")
    m.box(60, 1110, 140, 22, 12, "bench", tag="Hafenbank")
    m.box(760, 1100, 120, 22, 12, "bench", tag="Hafenbank")
    for (x, y) in [(120, 1060), (760, 1150), (1380, 1050), (1440, 1150)]:
        m.decor(x, y, "lamp")
    for (x, y, v) in [(200, 1140, 0), (220, 1150, 2), (1400, 1100, 1)]:
        m.decor(x, y, "barrel", variant=v)
    m.decor(1300, 1040, "forklift")
    m.decal(500, 1130, "graffiti", text="PIER 4 CREW", color=3, scale_px=2, length=140)
    m.decal(800, 280, "manhole")

    expand(m, W0, H0)
    ox, oy = OFF
    m.letters([(1360 + ox, 108, 134), (295 + ox, 512, 40), (1620, 420, 40), (1250, 1345, 110), (3250, 1690, 60)])
    m.collectibles([(1100 + ox, 590, 28), (915 + ox, 70, 126), (400, 760, 30), (2310, 640, 30), (2300, 2700, 50)])
    m.pickup(1650 + ox, 1110, "tape", z=20)

    # ===== Ziele =====
    m.goal("high", "score", "Bronze-Score: 12.000", 250, 12000)
    m.goal("pro", "score", "Silber-Score: 35.000", 500, 35000)
    m.goal("sick", "score", "Gold-Score: 85.000", 1000, 85000)
    m.goal("skate", "skate", "Sammle G-R-I-N-D", 500)
    m.goal("items", "items", "Finde 5 Rettungsringe", 500)
    m.goal("tape", "tape", "Öffne das Kühlhaus (Schalter im Kranhaus)", 750)
    m.goal("x0", "grindtime", "Grinde 4 Sekunden auf der Kranbrücke", 500, 4, tag="Kranbrücke")
    m.goal("x1", "gap", "Gap: Leichter-Hüpfer", 500, tag="Leichter-Hüpfer")
    m.goal("x2", "gap", "Gap: Container-Kette", 400, tag="Container-Kette")
    m.goal("x3", "gap", "Gap: Hütten-Drop auf Steg 4", 400, tag="Hütten-Drop")
    m.goal("combo", "line", "Linie: Gangway grinden, dann Schiffs-Drop", 600, tag="Gangway+Schiffs-Drop")
    m.goal("x4", "gap", "Gap: Schuten-Sprung vom Westkai", 450, tag="Schuten-Sprung")
    m.goal("x5", "grindtime", "Grinde 5 Sekunden auf dem Portalkran", 600, 5, tag="Portalkran")
    m.goal("x6", "gap", "Gap: Trockendock-Drop", 450, tag="Trockendock-Drop")
    m.goal("x7", "gap", "Gap: Waggon-Sprung auf der Hafenbahn", 450, tag="Waggon-Sprung")
    m.goal("x8", "grind", "Grinde das Gleis der Hafenbahn", 350, tag="Gleis")
    m.goal("x9", "lip", "Lip Trick am Dock-Quarter", 400, tag="Dock-Quarter")
    m.goal("x10", "line", "Linie: Portalkran grinden, dann Portalkran-Abgang", 700, tag="Portalkran+Portalkran-Abgang")
    m.goal("x11", "score", "Platin-Score: 180.000", 1500, 180000)
    m.goal("h1", "race", "Gewinne das Stapler-Rennen (unter der Zielzeit)", 750)
    m.goal("h2", "smash", "Zerlege 8 Dinge", 400, 8)
    m.goal("h3", "bull", "Volltreffer: Lande mit der Kanone auf der Zielscheibe", 600)
    m.goal("h4", "bell", "Hau den Lukas: Läute die Glocke", 400)

    m.write((800, 1060, UP))


def expand(m, W0, H0):
    """Erweiterung: Hafenbecken nach Westen verlängert (Westkai, Schuten, Hafenbrücke), Fischmarkt (Nordwest),
    Containerterminal mit Portalkran (Südwest), Trockendock (Südost), Hafenbahn (Süd). Altbereich oben rechts."""
    m.size = (4500, 3000)
    WD, HT = m.size
    m.off = (0, 0)
    m.base_floor("concrete")
    ox, oy = OFF
    sp.free(m, ox - 16, 0, W0 + 16, H0 + 16, "Altbereich")
    m.frame_auto(ox, oy, W0, H0, look="wall")
    # ---- Umriss ----
    sp.steps(m, 16, 16, 700, 500, 3, "roofs", "NW")
    sp.block(m, 16, 1250, 300, 460, "roofs")
    sp.steps(m, 16, 2400, 900, 2984, 3, "roofs", "SW")
    sp.block(m, 3900, 2560, 584, 424, "roofs")
    sp.block(m, 1040, 1700, 380, 300, "roofs")                     # Lagerhalle (Insel)

    # ===== Hafenbecken West (verlängert) =====
    m.zone(1300, 300, 1420, 700, "water")
    m.zone(1290, 300, 10, 700, "concrete")
    sp.free(m, 1300, 300, 1384, 700, "Wasser")
    m.box(1900, 300, 150, 700, 8, "deck", tag="Hafenbrücke")
    m.rail(1896, 300, 0, 700, 20, "rail", "Brückengeländer", post_base=8)
    m.rail(2054, 300, 0, 700, 20, "rail", "Brückengeländer", post_base=8)
    m.box(1440, 520, 260, 120, 12, "barge", tag="Schute")
    m.box(2280, 640, 260, 120, 12, "barge", tag="Schute")
    for x in range(1320, 2700, 90):
        if not 1880 < x < 2070:
            m.decor(x, 296, "bollard")
    # Kicker am Westkai → auf die Schute
    sp.claim(m, 1500, 220, 140, 70, "Schuten-Kicker")
    m.ramp(1500, 236, 140, 40, 16, S, "kicker", mat="wood", tag="Schuten-Kicker")
    m.gap("Schuten-Sprung", 450, (1500, 236, 140, 40), (1440, 520, 260, 120))
    sp.claim(m, 2340, 1010, 140, 70, "Schuten-Kicker Süd")
    m.ramp(2340, 1012, 140, 40, 16, N, "kicker", mat="wood", tag="Schuten-Kicker")
    m.gap("Schuten-Sprung", 450, (2340, 1012, 140, 40), (2280, 640, 260, 120))

    # ===== Westkai Nord (x 1300–2700, y 16–300) =====
    sp.platform_transfer(m, 720, 40, "Container-Brücke", orient=E, w=160, gapl=110, H=40, plat="container")
    sp.drop(m, 1880, 30, "Kaimauer", orient=E, L=220, H=44)
    sp.kicker_gap(m, 2360, 60, "Poller-Kicker", orient=E, w=110, dist=100, over="hydrant")
    # ===== Fischmarkt (Nordwest) =====
    m.zone(700, 520, 590, 700, "pavers")
    sp.ledge_plaza(m, 720, 300, 560, 200, "Fischmarkt", variant=1, surface="pavers")
    for k, x in enumerate(range(330, 700, 90)):
        m.box(x, 560, 70, 50, 26, "stall", tag="Marktstand")
    sp.claim(m, 320, 550, 380, 70, "Marktstände")
    sp.stairs_gap(m, 20, 700, "Markttreppe", orient=E, H=32)
    sp.funbox(m, 400, 700, "Fischkisten-Box", orient=S, L=180, H=22, kind="crate")
    sp.kicker_gap(m, 760, 540, "Markt-Kicker", orient=S, w=120, dist=150, over="barrels")
    sp.rail_garden(m, 920, 760, "Fischmarkt", orient=S, L=360)
    sp.manual_pads(m, 360, 960, "Markt-Pads", n=3, orient=E)
    # ===== Südkai West (x 1300–2700, y 1000–1250) =====
    m.zone(1300, 1000, 1400, 200, "pavers")
    sp.ledge_plaza(m, 1320, 1020, 520, 170, "Südkai", variant=1, surface="pavers")
    sp.funbox(m, 1880, 1020, "Poller-Box", orient=E, L=140, H=20)

    # ===== Containerterminal (Südwest) =====
    m.zone(330, 1250, 2350, 1150, "asphalt")
    for x in range(400, 2600, 180):
        m.paint(x, 1250, 3, 1140, "#d8c060")
    # Portalkran: Treppe → Kranturm → Kranbahn (Girder) → Kranturm Ost
    sp.claim(m, 990, 1280, 1500, 110, "Portalkran")
    m.stairset(1000, 1300, 270, 60, 96, E, rails=("r",), tag="Krantreppe West")
    m.box(1270, 1290, 80, 80, 96, "tower", tag="Kranturm")
    m.box(2400, 1290, 80, 80, 96, "tower", tag="Kranturm")
    for x in (1600, 1900, 2200):
        m.box(x, 1322, 16, 16, 112, "column", tag="Kranbein")
    m.rail(1350, 1330, 1050, 0, 96, "girder", "Portalkran", post_base=112)
    m.gap("Portalkran-Abgang", 500, (2400, 1290, 80, 80), (2490, 1240, 220, 220))
    sp.platform_transfer(m, 360, 1810, "Container-Kette-Süd", orient=E, w=160, gapl=110, H=40, plat="container")
    sp.platform_transfer(m, 700, 1300, "Container-Sprung", orient=S, w=160, gapl=130, H=40, plat="container")
    sp.stairs_gap(m, 1500, 1460, "Lager-Treppe", orient=S, H=36)
    sp.drop(m, 1800, 1440, "Straddle-Carrier", orient=S, L=200, H=48, plat="container")
    sp.kicker_gap(m, 2060, 1440, "Terminal-Kicker", orient=S, w=120, dist=170, over="cones")
    sp.quarter_wall(m, 1420, 1790, "Lagerhallen-Quarter", orient=E, L=210, H=40, mat="wood")
    sp.rail_garden(m, 1680, 1960, "Terminal", orient=S, L=460)
    sp.spine(m, 2220, 1900, "Terminal-Spine", orient=S, L=220, H=32)
    sp.manual_pads(m, 360, 2020, "Terminal-Pads", n=4, orient=E)
    sp.funbox(m, 960, 2040, "Container-Box", orient=S, L=180, H=24, kind="container")

    # ===== Trockendock (Südost) =====
    sp.bowl(m, 2780, 1300, "Trockendock", w=880, h=500, H=52, pts=500)
    m.box(3060, 1530, 320, 110, 18, "barge", tag="Schiffsrumpf")
    sp.quarter_wall(m, WD - 16 - 194, 1260, "Dock-Quarter", orient=W, L=640, H=48, mat="wood")
    sp.stairs_gap(m, 3760, 1300, "Werfttreppe", orient=S, H=36, hubba=True)
    sp.ledge_plaza(m, 2780, 2060, 520, 300, "Werfthof", variant=2)
    sp.kicker_gap(m, 3360, 2040, "Werft-Kicker", orient=E, w=120, dist=160)
    sp.funbox(m, 3900, 1960, "Werft-Box", orient=E, L=160, H=24)
    sp.drop(m, 3340, 2200, "Werftkran", orient=E, L=200, H=48)

    # ===== Hafenbahn (Süd) =====
    m.zone(916, 2460, 2984, 500, "gravel")
    for y in (2600, 2640, 2800, 2840):
        m.paint(916, y, 2984, 3, "#8a8070")
    m.rail(930, 2620, 2950, 0, 6, "rail", "Gleis")
    m.rail(930, 2820, 2950, 0, 6, "rail", "Gleis")
    sp.claim(m, 916, 2600, 2984, 50, "Gleis 1"); sp.claim(m, 916, 2800, 2984, 50, "Gleis 2")
    sp.claim(m, 1000, 2660, 1600, 120, "Waggons")
    m.ramp(1000, 2680, 80, 80, 34, E, "bank", mat="wood", tag="Waggon-Rampe")
    for k in range(4):
        x = 1080 + k * 380
        m.box(x, 2670, 300, 100, 34, "train", tag="Waggon")
        if k < 3:
            m.gap("Waggon-Sprung", 450, (x + 220, 2670, 80, 100), (x + 380, 2670, 300, 100))
    sp.kicker_gap(m, 2760, 2470, "Gleis-Kicker", orient=E, w=110, dist=150, mat="wood")

    # Möbel und Deko
    DK = [("decor", "bollard"), ("decor", "barrel"), ("decor", "lamp"), ("box", "crate", 40, 40, 18, "Kiste"),
          ("box", "container", 160, 60, 40, "Container"), ("decor", "cone"), ("box", "bench", 70, 22, 10, "Bank")]
    m.decor(2620, 250, "crane"); m.decor(1150, 2300, "forklift"); m.decor(3700, 2450, "forklift")
    # Auffüllen: viele zusätzliche Spots in alle freien Flächen
    import highlights as HL
    HL.place(m, "docks", [(16, 16, 1300, 1240), (1300, 16, 2700, 1240), (16, 1240, 2700, 2984), (2700, 1220, 4484, 2984)], alt=(OFF[0], OFF[1], W0, H0))
    K = {'mat': 'wood', 'box': 'crate', 'table': 'crate', 'planter': 'crate', 'wall': 'container', 'deck': 'deck'}
    sp.autofill3(m, 16, 16, 1300, 1240, "Fischmarkt", seed=775, kit=K)
    sp.autofill3(m, 1300, 16, 2700, 1240, "Westkai", seed=776, kit=K)
    sp.autofill3(m, 16, 1240, 2700, 2984, "Terminal", seed=777, kit=K)
    sp.autofill3(m, 2700, 1220, 4484, 2984, "Werft", seed=778, kit=K)
    sp.scatter(m, 20, 520, 1290, 1240, 8, DK, seed=21)
    sp.scatter(m, 330, 1400, 2690, 2390, 16, DK, seed=22)
    sp.scatter(m, 2730, 1250, 4480, 2550, 10, DK, seed=23)
    for (x, y) in [(600, 1500), (2300, 2300), (3500, 2450), (1300, 1100)]:
        m.decal(x, y, "manhole")
    m.decal(1700, 2300, "graffiti", text="TERMINAL", color=1, scale_px=3, length=160)
    m.decal(3200, 2420, "graffiti", text="WERFT", color=3, scale_px=3, length=110)


if __name__ == "__main__":
    build()
