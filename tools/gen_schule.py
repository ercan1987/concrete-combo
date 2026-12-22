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


def build():
    m = Level("schule", "Schule", "Schulhof Nordstadt", "school", (1700, 1150), "Hausaufgabenhefte", "book",
              wall_text="GESAMTSCHULE NORD", wall_text_x=760)
    WD, HT = m.size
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
    m.letters([(694, 246, 34), (402, 410, 52), (880, 990, 44), (1440, 214, 46), (1420, 1000, 62)])
    m.collectibles([(60, 330, 38), (1060, 630, 40), (1440, 470, 34), (1300, 90, 32), (1100, 40, 50)])
    m.pickup(130, 1000, "tape", z=22)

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

    m.write((850, 400, UP))


if __name__ == "__main__":
    build()
