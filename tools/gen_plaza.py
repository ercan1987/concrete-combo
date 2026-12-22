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


def build():
    m = Level("plaza", "Plaza", "Neon Plaza", "plaza", (1800, 1200), "Neonröhren", "neon")
    WD, HT = m.size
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
    m.letters([(900, 600, 84), (1020, 1010, 18), (295, 640, 34), (796, 232, 30), (1690, 600, 92)])
    m.collectibles([(80, 100, 36), (900, 390, 28), (530, 1010, 18), (1700, 100, 36), (900, 735, 30)])
    m.pickup(1600, 300, "tape", z=20)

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

    m.write((900, 320, UP + 3.14159))


if __name__ == "__main__":
    build()
