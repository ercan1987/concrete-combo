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

GH = 60          # Höhe des Obergeschosses


def build():
    m = Level("mall", "Mall", "Galleria", "mall", (1600, 1100), "Einkaufstüten", "bag")
    WD, HT = m.size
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

    # ===== Sammelobjekte =====
    m.letters([(696, 344, 46), (1000, 330, 46), (800, 550, 52), (1303, 620, 78), (800, 790, 48)])
    m.collectibles([(60, 60, 72), (150, 600, 72), (1450, 770, 24), (500, 880, 24), (1540, 680, 72)])
    m.pickup(100, 900, "tape", z=20)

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

    m.write((800, 920, UP))


if __name__ == "__main__":
    build()
