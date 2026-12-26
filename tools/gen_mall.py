#!/usr/bin/env python3
"""Galleria – Schwerpunkt ETAGEN & ROLLTREPPEN: zweistöckiges Einkaufszentrum mit offenem Atrium.

Wahrzeichen: die Doppel-Rolltreppe ins Obergeschoss mit gläsernen Brüstungen, deren Handläufe man hochgrinden kann.
Linien:
  1. Start (Food-Court) → Rolltreppen-Handlauf hoch → Galerie-Geländer grinden → Galerie-Drop ins Atrium
  2. Westflügel → Rolltreppe West runter → über den Brunnen (Brunnen-Sprung) → Rolltreppe Ost hoch
  3. Obergeschoss-Runde: Nordgalerie → Ost-/Westflügel, Schalter ganz im Nordosten → Personalraum öffnet sich
  4. Erdgeschoss: Café-Insel, Infotheke, Ladenzeile mit Schaufenstern
"""
from lvlgen import Level, N, S, E, W, UP
import spots as sp

OFF = (1200, 850)

GH = 60          # Höhe des Obergeschosses


def build():
    m = Level("mall", "Mall", "Galleria", "mall", (1600, 1100), "Einkaufstüten", "bag")
    WD, HT = m.size
    W0, H0 = WD, HT
    m.off = OFF; m.start_off = OFF
    m.zone(16, 16, WD - 32, HT - 32, "tiles")
    m.zone(300, 260, 1000, 440, "smooth")              # Atrium (polierter Boden)
    m.zone(260, 740, 1080, 200, "carpet")              # Food-Court

    # ===== Obergeschoss (U-förmige Galerie) =====
    m.box(16, 16, WD - 32, 244, GH, "gallery", tag="Obergeschoss", open_front=[(700, 760), (840, 900)])
    m.box(16, 260, 284, 440, GH, "gallery", tag="Westflügel")
    m.box(1300, 260, 284, 440, GH, "gallery", tag="Ostflügel")
    # Glasbrüstungen (grindbar), Öffnungen an den Rolltreppen
    br = dict(post_base=GH)
    for (x0, x1) in [(300, 692), (904, 1300)]:
        m.rail(x0, 257, x1 - x0, 0, GH + 14, "rubber", "Galerie-Geländer", sort_add=4, **br)
    for (y0, y1) in [(262, 388), (452, 698)]:
        m.rail(297, y0, 0, y1 - y0, GH + 14, "rubber", "Galerie-Geländer", sort_add=702 - y0, **br)
    for (y0, y1) in [(262, 516), (572, 698)]:
        m.rail(1303, y0, 0, y1 - y0, GH + 14, "rubber", "Galerie-Geländer", sort_add=702 - y0, **br)
    m.rail(16, 697, 282, 0, GH + 14, "rubber", "Galerie-Geländer", sort_add=4, **br)
    m.rail(1302, 697, 282, 0, GH + 14, "rubber", "Galerie-Geländer", sort_add=4, **br)

    # ===== Rolltreppen (Wahrzeichen: Doppel-Rolltreppe Nord) =====
    for x in (700, 840):
        m.ramp(x, 260, 60, 164, GH, N, "stairs", mat="metal", tag="Rolltreppe")
        m.rail(x - 4, 426, 0, -166, 12, "rubber", "Rolltreppe-Handlauf", height2=GH + 12)
        m.rail(x + 64, 426, 0, -166, 12, "rubber", "Rolltreppe-Handlauf", height2=GH + 12)
    m.ramp(300, 396, 164, 48, GH, W, "stairs", mat="metal", tag="Rolltreppe")
    m.rail(466, 392, -166, 0, 12, "rubber", "Rolltreppe-Handlauf", height2=GH + 12)
    m.rail(466, 448, -166, 0, 12, "rubber", "Rolltreppe-Handlauf", height2=GH + 12)
    m.ramp(1136, 520, 164, 48, GH, E, "stairs", mat="metal", tag="Rolltreppe")
    m.rail(1134, 516, 166, 0, 12, "rubber", "Rolltreppe-Handlauf", height2=GH + 12)
    m.rail(1134, 572, 166, 0, 12, "rubber", "Rolltreppe-Handlauf", height2=GH + 12)
    m.gap("Galerie-Drop", 400, (300, 180, 1000, 80), (300, 300, 1000, 390))
    m.gap("Galerie-Drop", 400, (220, 270, 80, 420), (310, 270, 400, 420))
    m.gap("Galerie-Drop", 400, (1300, 270, 80, 420), (900, 270, 400, 420))
    m.gap("Rolltreppen-Sprung", 350, (230, 380, 70, 80), (470, 370, 120, 110))

    # ===== Atrium: Brunnen, Pflanzkübel, Panoramalift =====
    m.box(700, 500, 200, 100, 22, "fountain", tag="Brunnen")
    m.gap("Brunnen-Sprung", 350, (600, 500, 100, 100), (900, 500, 100, 100), both=True)
    for (x, y) in [(470, 560), (1040, 560)]:
        m.box(x, y, 80, 80, 16, "planter", tag="Pflanzkübel")
        m.decor(x + 40, y + 50, "palm", on=(16, y + 80))
    for (x, y) in [(640, 630), (900, 630), (640, 460), (900, 460)]:
        m.box(x, y, 60, 18, 10, "bench", tag="Bank")
    m.box(1180, 300, 70, 70, 100, "elevator", tag="Panoramalift")

    # ===== Erdgeschoss: Café-Insel, Infotheke, Food-Court, Ladenzeile =====
    m.box(720, 760, 160, 60, 36, "kiosk", label="CAFÉ", ledge=True, tag="Café")
    m.ramp(660, 760, 60, 60, 36, E, "bank", mat="metal", tag="Café-Bank")
    m.box(300, 760, 160, 40, 20, "counter", tag="Infotheke")
    for (x, y) in [(340, 860), (460, 860), (1000, 780), (1120, 780), (1000, 870), (1120, 870)]:
        m.box(x, y, 70, 40, 12, "table", tag="Tisch")
    shops = [(260, "SK8 SHOP", 0), (470, "MODE", 1), (680, "BURGER", 2), (890, "ELEKTRO", 3), (1100, "SPORT", 4)]
    for (x, lab, c) in shops:
        m.box(x, 1000, 190, 84, 50, "shopfront", label=lab, color=c, tag="Laden")
    for x in (300, 520, 1150):
        m.decor(x, 990, "mannequin", variant=x % 3)
    m.box(1340, 760, 230, 20, 14, "ledge", tag="Schaufenster-Ledge")
    m.box(1340, 860, 230, 20, 14, "ledge", tag="Schaufenster-Ledge")
    for (x, y) in [(1360, 820), (1520, 820)]:
        m.decor(x, y, "plant")

    # Personalraum (Geheimtor, Schalter ganz oben im Nordosten)
    m.box(16, 740, 200, 20, 54, "wall", ledge=False, label="NUR PERSONAL")
    m.box(216, 740, 20, 100, 54, "wall", ledge=False)
    m.box(216, 840, 20, 70, 54, "wall", ledge=False, gate_id="personal", tag="Personaltür")
    m.box(216, 910, 20, 174, 54, "wall", ledge=False)
    m.zone(16, 760, 200, 324, "concrete")
    m.ramp(16, 1010, 200, 74, 34, S, "quarter", mat="wood", tag="Lager-Quarter")
    m.box(40, 790, 50, 40, 26, "crate")
    m.switch(1550, 60, "personal", stash=(110, 900), cash=10)

    # Obergeschoss: Sitzbänke, Pflanzkübel und flache Rails
    for x in (380, 1080):
        m.box_on(x, 120, 120, 24, 10, "bench", on=(GH, 260), tag="Galerie-Bank")
    for x in (560, 900):
        m.box_on(x, 110, 80, 60, 16, "planter", on=(GH, 260), tag="Galerie-Kübel")
    m.rail(120, 200, 160, 0, GH + 12, "rail", "Galerie-Rail", post_base=GH, sort_add=61)
    m.rail(1320, 200, 160, 0, GH + 12, "rail", "Galerie-Rail", post_base=GH, sort_add=61)
    m.box_on(60, 400, 120, 40, 12, "ledge", on=(GH, 700), tag="Galerie-Ledge")
    m.box_on(1420, 400, 120, 40, 12, "ledge", on=(GH, 700), tag="Galerie-Ledge")

    # Galerie-Ausstattung: Kiosk oben, Getränkeautomaten in den Flügeln (alles abgrindbar)
    m.box_on(740, 40, 100, 50, 22, "kiosk", on=(GH, 260), tag="Galerie-Kiosk")
    m.box_on(24, 600, 56, 30, 22, "vending", on=(GH, 700), tag="Getränkeautomat")
    m.box_on(1520, 560, 56, 30, 22, "vending", on=(GH, 700), tag="Getränkeautomat")

    # Deko im Obergeschoss
    for (x, y) in [(120, 120), (420, 80), (1150, 80), (1460, 140), (150, 500), (1450, 480)]:
        m.decor(x, y, "plant", on=(GH, 260 if y < 260 else 700))
    for (x, y, v) in [(560, 60, 0), (600, 60, 1), (1000, 60, 2)]:
        m.decor(x, y, "mannequin", on=(GH, 260), variant=v)
    m.decor(260, 40, "neon", on=(GH, 260), text="SALE", neon_color=("col", "#ff4fd8"))
    m.decor(1320, 40, "neon", on=(GH, 260), text="KINO", neon_color=("col", "#58e0ff"))

    expand(m, W0, H0)
    ox, oy = OFF
    m.letters([(696 + ox, 344 + oy, 46), (1000 + ox, 330 + oy, 46), (1700, 300, 70), (600, 1500, 50), (3000, 2500, 40)])
    m.collectibles([(60 + ox, 60 + oy, 72), (1540 + ox, 680 + oy, 72), (2600, 250, 100), (3500, 1300, 50), (1000, 2500, 40)])
    m.pickup(100 + ox, 900 + oy, "tape", z=20)

    # ===== Ziele =====
    m.goal("high", "score", "Bronze-Score: 12.000", 250, 12000)
    m.goal("pro", "score", "Silber-Score: 35.000", 500, 35000)
    m.goal("sick", "score", "Gold-Score: 85.000", 1000, 85000)
    m.goal("skate", "skate", "Sammle G-R-I-N-D", 500)
    m.goal("items", "items", "Finde 5 Einkaufstüten", 500)
    m.goal("tape", "tape", "Öffne den Personalraum (Schalter im Obergeschoss)", 750)
    m.goal("x0", "grind", "Grinde einen Rolltreppen-Handlauf hoch", 400, tag="Rolltreppe-Handlauf")
    m.goal("x1", "gap", "Gap: Galerie-Drop", 400, tag="Galerie-Drop")
    m.goal("x2", "grindtime", "Grinde 3 Sek. am Galerie-Geländer", 500, 3, tag="Galerie-Geländer")
    m.goal("x3", "combo", "Combo über 6.000 Punkte", 500, 6000)
    m.goal("combo", "line", "Linie: Rolltreppen-Handlauf, dann Galerie-Drop", 600, tag="Rolltreppe-Handlauf+Galerie-Drop")
    m.goal("x4", "gap", "Gap: Parkdeck-Drop", 450, tag="Parkdeck-Drop")
    m.goal("x5", "gap", "Gap: Oberdeck-Drop im Parkhaus", 500, tag="Oberdeck-Drop")
    m.goal("x6", "gap", "Gap: Kinotreppe", 450, tag="Kinotreppe-Gap")
    m.goal("x7", "grind", "Grinde das Parkhaus-Geländer", 400, tag="Parkhaus-Geländer")
    m.goal("x8", "gap", "Gap: Laderampen-Transfer", 450, tag="Laderampen-Transfer")
    m.goal("x9", "gap", "Gap: Foodtruck-Sprung", 450, tag="Foodtruck-Sprung")
    m.goal("x10", "line", "Linie: Parkhaus-Geländer, dann Parkdeck-Drop", 700, tag="Parkhaus-Geländer+Parkdeck-Drop")
    m.goal("x11", "score", "Platin-Score: 180.000", 1500, 180000)
    m.goal("h1", "race", "Gewinne das Einkaufswagen-Rennen (unter der Zielzeit)", 750)
    m.goal("h2", "smash", "Zerlege 8 Dinge", 400, 8)
    m.goal("h3", "bull", "Volltreffer: Lande mit der Kanone auf der Zielscheibe", 600)
    m.goal("h4", "bell", "Hau den Lukas: Läute die Glocke", 400)

    m.write((800, 920, UP))


def expand(m, W0, H0):
    """Erweiterung: Die Galleria steht jetzt mitten im Viertel. Parkhaus mit zwei Decks (Nord), Kino-Vorplatz (West),
    Lieferzone mit Laderampen (Ost), Busbahnhof und Foodtrucks (Süd)."""
    m.size = (4000, 2800)
    WD, HT = m.size
    m.off = (0, 0)
    m.base_floor("asphalt")
    ox, oy = OFF
    sp.free(m, ox - 16, oy - 16, W0 + 32, H0 + 32, "Altbereich")
    m.frame_auto(ox, oy, W0, H0, look="roofs")
    # ---- Umriss ----
    sp.steps(m, 16, 16, 800, 600, 3, "roofs", "NW")
    sp.block(m, 3400, 16, 584, 480, "roofs")
    sp.steps(m, 16, 2200, 900, 2784, 2, "roofs", "SW")
    sp.block(m, 3300, 2300, 684, 484, "roofs")

    # ===== Parkhaus (Nord) =====
    sp.claim(m, 880, 90, 2040, 420, "Parkhaus")
    m.zone(1000, 100, 1800, 360, "concrete")
    m.box(1000, 100, 1800, 360, 44, "platform", tag="Parkdeck")
    m.ramp(880, 200, 120, 160, 44, E, "bank", mat="concrete", tag="Parkhaus-Auffahrt")
    m.ramp(2800, 200, 120, 160, 44, W, "bank", mat="concrete", tag="Parkhaus-Auffahrt")
    m.box_on(1400, 130, 700, 230, 40, "platform", on=(44, 460), tag="Oberdeck")
    m.ramp(2100, 180, 120, 140, 84, W, "bank", mat="concrete", tag="Oberdeck-Rampe", on=(44, 460))
    m.rail(1000, 456, 1800, 0, 58, "rail", "Parkhaus-Geländer", post_base=44, sort_add=5)
    for x in range(1050, 1380, 90):
        m.box_on(x, 380, 70, 50, 24, "car", on=(44, 460), tag="Auto", color=(x // 90) % 5)
    for x in range(2240, 2760, 110):
        m.box_on(x, 130, 70, 50, 24, "car", on=(44, 460), tag="Auto", color=(x // 110) % 5)
    for x in range(1060, 2800, 120):
        m.paint(x, 110, 3, 60, "#e8e0c8")
    m.gap("Parkdeck-Drop", 450, (1000, 420, 1800, 40), (1000, 490, 1800, 200))
    m.gap("Oberdeck-Drop", 500, (1400, 320, 700, 40), (1380, 365, 740, 320))
    sp.kicker_gap(m, 2980, 80, "Ausfahrt-Kicker", orient=S, w=120, dist=150)
    sp.stairs_gap(m, 3130, 520, "Parkhaus-Treppe", orient=S, H=36)
    sp.funbox(m, 1000, 560, "Parkplatz-Box", orient=S, L=180, H=22)
    sp.rail_garden(m, 1400, 520, "Einkaufswagen", orient=S, L=420)
    sp.manual_pads(m, 1900, 560, "Parkplatz-Pads", n=4, orient=E)

    # ===== Kino-Vorplatz (West) =====
    m.zone(16, 620, 1168, 1580, "pavers")
    sp.stairs_gap(m, 880, 860, "Kinotreppe", orient=S, H=40, hubba=True, pts=450)
    sp.ledge_plaza(m, 300, 640, 500, 300, "Kino-Plaza", variant=2, surface="pavers")
    sp.claim(m, 340, 1050, 300, 180, "Kino-Brunnen")
    m.box(390, 1090, 200, 100, 22, "fountain", tag="Kino-Brunnen")
    m.gap("Brunnen-Hüpfer", 350, (340, 1090, 50, 100), (590, 1090, 50, 100), both=True)
    sp.quarter_wall(m, 16, 1280, "Kino-Quarter", orient=E, L=520, H=40, mat="metal")
    sp.funbox(m, 640, 1000, "Popcorn-Box", orient=E, L=160, H=22)
    sp.kicker_gap(m, 240, 1830, "Plakat-Kicker", orient=E, w=110, dist=150, over="cones")
    sp.rail_garden(m, 680, 1420, "Kino", orient=S, L=440)
    m.decor(600, 650, "neon", text="KINO", neon_color=("col", "#58e0ff"))
    m.decor(260, 650, "neon", text="POPCORN", neon_color=("col", "#ffd166"))

    # ===== Lieferzone (Ost) =====
    m.zone(2816, 600, 1168, 1640, "concrete")
    sp.platform_transfer(m, 2880, 620, "Laderampen-Transfer", orient=S, w=170, gapl=120, H=32, plat="deck")
    sp.quarter_wall(m, WD - 16 - 194, 560, "Lieferzone-Quarter", orient=W, L=640, H=44, mat="metal")
    sp.drop(m, 3110, 860, "Laderampe", orient=S, L=200, H=40, plat="deck")
    sp.spine(m, 3340, 1220, "Paletten-Spine", orient=E, L=200, H=28)
    for (x, y) in [(2880, 1420), (2880, 1560)]:
        m.box(x, y, 300, 70, 40, "container", tag="Auflieger")
    sp.claim(m, 2870, 1410, 390, 230, "Auflieger")
    m.ramp(3180, 1420, 70, 70, 40, W, "bank", mat="metal", tag="Auflieger-Rampe")
    sp.funbox(m, 2880, 1720, "Paletten-Box", orient=S, L=180, H=22, kind="crate")
    sp.manual_pads(m, 3300, 1760, "Lieferzone-Pads", n=4, orient=E)

    # ===== Busbahnhof & Foodtrucks (Süd) =====
    m.zone(916, 1980, 2384, 300, "asphalt")
    m.paint(916, 2120, 2384, 4, "#e8e0c8", dashed=True)
    for x in (1300, 1900, 2500):
        m.box(x, 1990, 240, 60, 40, "bus", tag="Linienbus")
    sp.claim(m, 1290, 1985, 1460, 70, "Busse")
    sp.ledge_plaza(m, 940, 2300, 520, 260, "Busbahnhof", variant=0, surface="pavers")
    sp.claim(m, 1520, 2330, 1000, 110, "Foodtrucks")
    for k, x in enumerate((1540, 1880, 2220)):
        m.box(x, 2340, 180, 70, 32, "kiosk", tag="Foodtruck")
    m.ramp(1720, 2340, 50, 70, 16, E, "kicker", mat="wood", tag="Foodtruck-Kicker")
    m.gap("Foodtruck-Sprung", 450, (1720, 2340, 50, 70), (1880, 2340, 180, 70))
    sp.spine(m, 2560, 2240, "Bahnsteig-Spine", orient=S, L=220, H=30)
    sp.kicker_gap(m, 2900, 2000, "Taxi-Kicker", orient=E, w=110, dist=150)
    sp.rail_garden(m, 1520, 2460, "Busbahnhof", orient=S, L=500)

    MK = sp.STREET + [("box", "car", 110, 50, 24, "Auto"), ("decor", "hydrant"), ("box", "vending", 50, 30, 22, "Automat")]
    # Auffüllen: viele zusätzliche Spots in alle freien Flächen
    import highlights as HL
    HL.place(m, "mall", [(16, 16, 3984, 840), (16, 600, 1190, 2784), (2810, 600, 3984, 2784), (900, 1960, 3300, 2784)], alt=(OFF[0], OFF[1], W0, H0))
    K = {'mat': 'concrete', 'wood': 'metal'}
    sp.autofill3(m, 16, 16, 3984, 840, "Parkhaus", seed=568, kit=K)
    sp.autofill3(m, 16, 600, 1190, 2784, "Kinoplatz", seed=569, kit=K)
    sp.autofill3(m, 2810, 600, 3984, 2784, "Lieferzone", seed=570, kit=K)
    sp.autofill3(m, 900, 1960, 3300, 2784, "Busbahnhof", seed=571, kit=K)
    sp.scatter(m, 820, 520, 3390, 840, 10, MK, seed=31)
    sp.scatter(m, 20, 620, 1180, 2190, 10, sp.STREET, seed=32)
    sp.scatter(m, 2816, 600, 3780, 2290, 10, MK, seed=33)
    sp.scatter(m, 916, 2060, 3290, 2780, 10, MK, seed=34)
    for (x, y) in [(1200, 700), (3000, 1900), (2200, 2700)]:
        m.decal(x, y, "manhole")
    m.decal(2100, 760, "graffiti", text="PARKHAUS", color=4, scale_px=3, length=170)


if __name__ == "__main__":
    build()
