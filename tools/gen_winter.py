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
import spots as sp

OFF = (1250, 0)


def build():
    m = Level("winter", "Winter", "Winterpark", "winter", (1700, 1200), "Schneekristalle", "crystal")
    WD, HT = m.size
    W0, H0 = WD, HT
    m.off = OFF; m.start_off = OFF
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
    expand(m, W0, H0)
    ox, oy = OFF
    m.letters([(850 + ox, 360, 120), (740 + ox, 700, 46), (500, 700, 40), (3500, 520, 70), (2100, 2300, 40)])
    m.collectibles([(90 + ox, 330, 122), (850 + ox, 400, 62), (300, 1400, 40), (3900, 1400, 50), (1200, 2700, 40)])
    m.pickup(1530 + ox, 150, "tape", z=20)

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
    m.goal("x4", "gap", "Gap: Slopestyle-Kicker 3 (der große)", 500, tag="Slope-Kicker 3")
    m.goal("x5", "grindtime", "Grinde 4 Sekunden am Sessellift-Seil", 600, 4, tag="Liftseil")
    m.goal("x6", "grind", "Grinde die Eis-Rail auf dem See", 400, tag="See-Rail")
    m.goal("x7", "lip", "Lip Trick in der Talpipe", 400, tag="Talpipe")
    m.goal("x8", "gap", "Gap: Hüttendach-Drop", 450, tag="Hüttendach-Drop")
    m.goal("x9", "air", "Air: 110 px hoch", 600, 110)
    m.goal("x10", "line", "Linie: Slope-Kicker 2, dann Slope-Kicker 3", 700, tag="Slope-Kicker 2+Slope-Kicker 3")
    m.goal("x11", "score", "Platin-Score: 220.000", 1500, 220000)
    m.goal("h1", "race", "Gewinne das Schlitten-Rennen (unter der Zielzeit)", 750)
    m.goal("h2", "smash", "Zerlege 8 Dinge", 400, 8)
    m.goal("h3", "bull", "Volltreffer: Lande mit der Kanone auf der Zielscheibe", 600)
    m.goal("h4", "bell", "Hau den Lukas: Läute die Glocke", 400)

    m.write((300, 520, RIGHT))


def expand(m, W0, H0):
    """Erweiterung: Hüttendorf im Bergwald (West), Slopestyle-Kurs mit Kicker-Linie (Ost),
    zugefrorener See mit Eis-Rails, Sessellift mit grindbarem Seil, Talpipe (Süd). Altbereich oben in der Mitte."""
    m.size = (4250, 3000)
    WD, HT = m.size
    m.off = (0, 0)
    m.base_floor("snow")
    ox, oy = OFF
    sp.free(m, ox - 16, 0, W0 + 32, H0 + 16, "Altbereich")
    m.frame_auto(ox, oy, W0, H0, look="snow")
    # ---- Umriss: verschneiter Wald ----
    sp.steps(m, 16, 16, 760, 560, 3, "snow", "NW")
    sp.steps(m, 3500, 16, 4234, 600, 2, "snow", "NE")
    sp.steps(m, 16, 2300, 1000, 2984, 3, "snow", "SW")
    sp.steps(m, 3300, 2400, 4234, 2984, 2, "snow", "SE")
    sp.block(m, 2300, 1500, 420, 300, "snow")                      # Waldinsel
    sp.block(m, 1600, 2640, 600, 344, "snow")

    # ===== Hüttendorf im Bergwald (West) =====
    for (x, y) in [(860, 120), (120, 760), (560, 980), (900, 1440), (120, 1700)]:
        m.box(x, y, 120, 90, 34, "cabin", tag="Hütte")
        sp.claim(m, x, y, 120, 90, "Hütte")
    sp.drop(m, 840, 300, "Hüttendach", orient=S, L=200, H=44, plat="cabin")
    sp.rail_garden(m, 300, 600, "Holzfäller", orient=E, L=340, mat="wood")
    m.rail(120, 1150, 500, 0, 10, "log", "Baumstamm-Rail")
    m.rail(700, 1240, 400, 0, 10, "log", "Baumstamm-Rail")
    sp.claim(m, 110, 1140, 1000, 110, "Baumstämme")
    sp.bank_channel(m, 60, 1300, "Rodelbahn", orient=E, L=780, gapw=180, H=30, waves=3)
    sp.kicker_gap(m, 300, 1620, "Hütten-Kicker", orient=E, w=110, dist=150, mat="wood")
    sp.funbox(m, 360, 1760, "Iglu", orient=S, L=160, H=24, kind="snowbox")

    # ===== Slopestyle-Kurs (Ost) =====
    sp.claim(m, 2980, 40, 500, 1600, "Slopestyle")
    m.box(2990, 40, 480, 120, 90, "snowbox", tag="Slope-Start")
    m.ramp(2990, 160, 480, 60, 90, N, "bank", mat="wood", tag="Slope-Start")
    # drei Kicker hintereinander, immer größer
    y = 260
    for k, (H, dist) in enumerate([(14, 130), (18, 160), (24, 200)]):
        m.ramp(3060, y, 340, 40, H, S, "kicker", mat="wood", tag="Slope-Kicker")
        m.ramp(3060, y + 40 + dist, 340, 60, H, N, "bank", mat="wood", tag="Slope-Landung")
        m.gap("Slope-Kicker %d" % (k + 1), 350 + k * 100, (3060, y, 340, 40), (3040, y + 40 + dist - 10, 380, 170))
        y += 40 + dist + 60 + 120
    # Rail-Sektion neben dem Kurs
    sp.claim(m, 3540, 640, 640, 1000, "Rail-Sektion")
    m.rail(3600, 700, 0, 300, 12, "rail", "Slope-Down-Rail")
    m.rail(3720, 700, 0, 200, 12, "rail", "Slope-Kinked")
    m.rail(3720, 900, 0, 120, 12, "rail", "Slope-Kinked", height2=4)
    m.path([(3840, 1000, 8), (3880, 900, 22), (3960, 860, 30), (4040, 900, 22), (4080, 1000, 8)], kind="rail", tag="Rainbow Rail 2")
    m.box(3600, 1180, 500, 60, 20, "snowbox", tag="Jib-Box")
    m.ramp(3540, 1180, 60, 60, 20, E, "bank", mat="wood", tag="Jib-Box")
    m.ramp(4100, 1180, 60, 60, 20, W, "bank", mat="wood", tag="Jib-Box")
    m.box(3600, 1400, 500, 18, 56, "wall", ledge=False, tag="Eiswand")
    m.ramp(3640, 1480, 420, 40, 14, N, "bank", mat="wood", tag="Eiswand-Bank")
    sp.quarter_wall(m, 2980, 1660, "Slope-Quarter", orient=S, L=500, H=44, mat="wood", deck="snowbox")

    # ===== Zugefrorener See + Sessellift + Talpipe (Süd) =====
    m.zone(1060, 1260, 1180, 700, "ice")
    sp.claim(m, 1060, 1260, 1180, 700, "See")
    m.rail(1160, 1420, 900, 0, 10, "rail", "See-Rail")
    m.rail(1160, 1760, 600, 0, 10, "rail", "See-Rail")
    m.rail(1860, 1600, 300, 0, 10, "pipe", "See-Rail", height2=24)
    m.box(1300, 1540, 300, 60, 12, "snowbox", tag="Eisscholle")
    # Sessellift: Masten mit Seil von Süd nach Nord (Turm am Talende, hoch zur Bergstation)
    sp.claim(m, 2780, 1700, 160, 1200, "Sessellift")
    m.box(2800, 2700, 120, 120, 100, "tower", tag="Talstation")
    m.ramp(2800, 2820, 120, 70, 100, N, "stairs", tag="Lifttreppe")
    for y in (2400, 2100, 1800):
        m.box(2850, y, 20, 20, 120, "column", tag="Liftmast")
    m.rail(2860, 2700, 0, -980, 110, "cable", "Liftseil", height2=70, sort_add=0)
    hp = m.halfpipe(1100, 2100, 280, 300, 64, 64, axis="x", mat="wood", tag="Talpipe", deck=40)
    m.zone(hp[0], hp[1], hp[2], hp[3], "snow")
    sp.claim(m, 1090, 2090, 520, 320, "Talpipe")
    sp.stairs_gap(m, 1700, 2040, "Talstation-Treppe", orient=S, H=36, rail_kind="log")
    sp.kicker_gap(m, 2000, 2060, "Tal-Kicker", orient=S, w=140, dist=180, mat="wood")
    sp.platform_transfer(m, 3000, 1960, "Pisten-Transfer", orient=E, w=160, gapl=120, H=32, plat="snowbox", mat="wood")
    sp.funbox(m, 3000, 2160, "Schneemann-Box", orient=S, L=180, H=24, kind="snowbox")
    sp.manual_pads(m, 1100, 2480, "Pisten-Pads", n=4, orient=E, kind="snowbox")

    WN = [("decor", "pine"), ("decor", "pine"), ("decor", "snowman"), ("box", "snowbox", 80, 40, 16, "Schneehaufen"),
          ("decor", "lamp"), ("box", "bench", 70, 22, 10, "Bank")]
    # Auffüllen: viele zusätzliche Spots in alle freien Flächen
    import highlights as HL
    HL.place(m, "winter", [(16, 16, 1250, 2300), (2950, 16, 4234, 2400), (16, 1200, 4234, 2984)], alt=(OFF[0], OFF[1], W0, H0))
    K = {'mat': 'wood', 'wood': 'wood', 'box': 'snowbox', 'ledge': 'snowbox', 'plat': 'snowbox', 'planter': 'snowbox', 'deck': 'snowbox'}
    sp.autofill3(m, 16, 16, 1250, 2300, "Bergwald", seed=891, kit=K)
    sp.autofill3(m, 2950, 16, 4234, 2400, "Slope", seed=892, kit=K)
    sp.autofill3(m, 16, 1200, 4234, 2984, "Tal", seed=893, kit=K)
    sp.scatter(m, 20, 560, 1230, 2280, 22, WN, seed=61)
    sp.scatter(m, 2960, 1650, 4230, 2390, 10, WN, seed=62)
    sp.scatter(m, 1000, 2000, 3290, 2980, 16, WN, seed=63)
    sp.scatter(m, 2960, 16, 4230, 640, 6, WN, seed=64)
    m.decal(2000, 1900, "graffiti", text="SEE", color=3, scale_px=3, length=70)


if __name__ == "__main__":
    build()
