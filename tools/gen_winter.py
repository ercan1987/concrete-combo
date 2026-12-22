#!/usr/bin/env python3
"""Winterpark – Schwerpunkt BIG AIR & SPINS: ein Snowpark mit Startturm, Big-Air-Kicker und Superpipe.

Wahrzeichen: die Big-Air-Linie – vom Startturm die Anlaufspur hinunter, über den riesigen Kicker,
über den Table und auf dem Landehügel landen (wer zu kurz springt, landet auf dem Table).
Linien:
  1. Startturm → Anlauf → Big Air (Spins!) → Landehügel → Auslauf
  2. Rail-Garten: Down-Rail, Kinked Rail, Rainbow Rail, Baumstamm-Rails
  3. Superpipe (64 px) mit Schnee-Decks
  4. Zugefrorener Teich mit Eis-Rail (rutschig!)
  5. Schalter oben auf dem Startturm → Skihütte öffnet sich
"""
from lvlgen import Level, N, S, E, W, RIGHT


def build():
    m = Level("winter", "Winter", "Winterpark", "winter", (1700, 1200), "Schneekristalle", "crystal")
    WD, HT = m.size
    m.zone(16, 16, WD - 32, HT - 32, "snow")

    # ===== 1) Big-Air-Linie (Wahrzeichen) =====
    m.box(30, 280, 120, 160, 110, "snowbox", tag="Startturm", open_front=[(40, 140)])
    m.stairset(40, 440, 100, 320, 110, N, rails=("r",), tag="Turmtreppe", rail_kind="log")
    m.switch(90, 320, "huette", stash=(1530, 150), cash=10)
    m.decor(60, 300, "flag", on=(110, 440), variant=1)
    m.decor(130, 300, "flag", on=(110, 440), variant=0)
    m.ramp(150, 300, 400, 120, 110, W, "kicker", mat="wood", tag="Anlauf")
    m.zone(550, 300, 90, 120, "ice")
    m.ramp(640, 300, 90, 120, 50, E, "kicker", mat="wood", tag="Big-Air-Kicker")
    m.box(730, 300, 230, 120, 50, "snowbox", tag="Table")
    m.ramp(960, 300, 260, 120, 50, W, "bank", mat="wood", tag="Landehügel")
    m.ramp(1560, 280, 80, 160, 56, E, "quarter", mat="wood", tag="Auslauf-Wall")
    m.gap("Big Air", 800, (630, 290, 110, 140), (960, 290, 270, 140))
    m.gap("Knuckle", 150, (630, 290, 110, 140), (730, 290, 230, 140))
    for x in range(200, 1500, 100):
        m.decor(x, 290, "cone") if x not in (600, 700, 800, 900) else None

    # ===== 2) Rail-Garten =====
    m.box(160, 610, 60, 60, 36, "snowbox", tag="Rail-Start")
    m.path([(222, 640, 40), (320, 640, 40), (420, 640, 14), (520, 640, 14)], "rail", "Kinked Rail")
    m.path([(620, 700, 12), (680, 700, 28), (740, 700, 36), (800, 700, 28), (860, 700, 12)], "rail", "Rainbow Rail")
    m.box(200, 860, 60, 60, 30, "snowbox", tag="Rail-Start")
    m.rail(262, 890, 210, 0, 36, "rail", "Down-Rail", height2=8)
    m.rail(920, 600, 180, 0, 12, "log", "Baumstamm")
    m.rail(920, 680, 180, 0, 18, "log", "Baumstamm")
    m.ramp(860, 590, 50, 40, 14, E, "kicker", mat="wood")

    # ===== 3) Superpipe =====
    fx, fy, fw, fl = m.halfpipe(1100, 680, 240, 400, 64, 70, axis="x", mat="wood", tag="Superpipe", deck=40, deck_kind="snowbox")
    m.ramp(1560, 900, 60, 120, 64, W, "bank", mat="wood", tag="Pipe-Zugang")
    m.ramp(1040, 900, 60, 120, 64, E, "bank", mat="wood", tag="Pipe-Zugang")

    # ===== 4) Zugefrorener Teich =====
    m.zone(520, 800, 360, 240, "ice")
    m.rail(540, 920, 320, 0, 12, "rail", "Eis-Rail")
    m.ramp(520, 1060, 140, 50, 30, N, "quarter", mat="wood", tag="Teich-Quarter")

    # ===== 5) Skihütte (Geheimtor) =====
    m.box(1380, 60, 20, 200, 56, "wall", ledge=False)
    m.box(1380, 40, 304, 20, 56, "wall", ledge=False, label="SKIHÜTTE")
    m.box(1400, 240, 90, 20, 56, "wall", ledge=False)
    m.box(1490, 240, 70, 20, 56, "wall", ledge=False, gate_id="huette", tag="Hüttentür")
    m.box(1560, 240, 124, 20, 56, "wall", ledge=False)
    m.zone(1400, 60, 284, 180, "planks")
    m.ramp(1600, 60, 84, 180, 40, E, "quarter", mat="wood", tag="Hütten-Quarter")
    m.box(1420, 80, 80, 30, 14, "bench", tag="Hüttenbank")

    # ===== 6) Jib-Linie im Norden: Box, Tube, Spine-Box, Baumstamm =====
    m.box(220, 170, 180, 30, 10, "snowbox", tag="Jib-Box")
    m.rail(460, 186, 200, 0, 14, "pipe", "Tube-Rail")
    m.box(720, 150, 160, 60, 24, "snowbox", tag="Spine-Box")
    m.ramp(680, 150, 40, 60, 24, E, "bank", mat="wood", tag="Spine-Box")
    m.ramp(880, 150, 40, 60, 24, W, "bank", mat="wood", tag="Spine-Box")
    m.rail(960, 186, 200, 0, 12, "log", "Baumstamm")
    m.gap("Spine-Box-Transfer", 300, (680, 140, 60, 80), (860, 140, 80, 80), both=True)

    # Deko: Tannen, Schneemänner, Laternen
    for (x, y) in [(60, 1100), (180, 1040), (340, 1130), (960, 1120), (1000, 820), (1650, 600), (1300, 560), (1250, 110),
                   (1010, 90), (420, 110), (300, 90), (590, 100)]:
        m.decor(x, y, "pine")
    for (x, y) in [(470, 520), (1000, 540), (400, 1000)]:
        m.decor(x, y, "snowman")
    for (x, y) in [(500, 470), (1260, 470), (900, 1100), (1650, 1120)]:
        m.decor(x, y, "lamp")

    # ===== Sammelobjekte =====
    m.letters([(850, 360, 120), (740, 700, 46), (1200, 880, 124), (367, 890, 30), (700, 960, 20)])
    m.collectibles([(90, 330, 122), (850, 400, 62), (520, 640, 24), (1120, 1060, 76), (1650, 300, 20)])
    m.pickup(1530, 150, "tape", z=20)

    # ===== Ziele =====
    m.goal("high", "score", "Bronze-Score: 15.000", 250, 15000)
    m.goal("pro", "score", "Silber-Score: 45.000", 500, 45000)
    m.goal("sick", "score", "Gold-Score: 110.000", 1000, 110000)
    m.goal("skate", "skate", "Sammle G-R-I-N-D", 500)
    m.goal("items", "items", "Finde 5 Schneekristalle", 500)
    m.goal("tape", "tape", "Öffne die Skihütte (Schalter oben auf dem Startturm)", 750)
    m.goal("x0", "gap", "Gap: Big Air", 600, tag="Big Air")
    m.goal("x1", "spin", "Spin 720° oder mehr", 600, 720)
    m.goal("x2", "grind", "Grinde die Rainbow Rail", 400, tag="Rainbow Rail")
    m.goal("x3", "gap", "Gap: Spine-Box-Transfer", 400, tag="Spine-Box-Transfer")
    m.goal("combo", "line", "Linie: Big Air, dann Superpipe-Lip", 600, tag="Big Air+Superpipe")

    m.write((300, 520, RIGHT))


if __name__ == "__main__":
    build()
