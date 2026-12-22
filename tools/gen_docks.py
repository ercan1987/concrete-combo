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


def build():
    m = Level("docks", "Docks", "Pier 4", "docks", (1800, 1200), "Rettungsringe", "ring", wall_text="PIER 4", wall_text_x=300)
    WD, HT = m.size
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

    # ===== Sammelobjekte =====
    m.letters([(1360, 108, 134), (295, 512, 40), (500, 850, 60), (1430, 148, 74), (1508, 452, 40)])
    m.collectibles([(180, 400, 20), (1100, 590, 28), (915, 70, 126), (1130, 1110, 42), (1712, 320, 20)])
    m.pickup(1650, 1110, "tape", z=20)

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

    m.write((800, 1060, UP))


if __name__ == "__main__":
    build()
