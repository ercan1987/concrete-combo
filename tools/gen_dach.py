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

    # ===== Sammelobjekte =====
    m.letters([(505, 1030, 70), (1150, 581, 96), (915, 650, 64), (750, 110, 84), (1500, 700, 132)])
    m.collectibles([(100, 560, 40), (305, 150, 74), (1200, 100, 108), (1320, 900, 96), (1700, 100, 72)])
    m.pickup(1620, 1120, "tape", z=132)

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

    m.write((240, 1060, UP))


if __name__ == "__main__":
    build()
