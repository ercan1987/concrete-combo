#!/usr/bin/env python3
"""Flutkanal – Schwerpunkt SPEED & LANGE LINIEN: ein Hochwasserkanal, der von Norden nach Süden abfällt.

Wahrzeichen: die Einlauf-Rinne – vom Einlaufbauwerk (90 px) geht es eine lange Betonrinne bergab,
danach durch den Kanal mit Böschungen zum Pumpen, über das Wehr hinunter bis zum Auffangbecken.
Linien:
  1. Start oben am Einlauf → Rinne runter (immer schneller) → Kanalrohr grinden → Wehr-Drop
  2. Böschungen rauf und runter pumpen, Pump-Wellen im Süden, Fußgängerstege grinden
  3. Ende des Kanals: Kicker → Becken-Sprung auf die Insel im Auffangbecken
  4. Wartungstreppe hoch (mit Handlauf) → zurück an den Start
  5. Schalter auf der Wartungsplattform → Pumpwerk im Osten öffnet sich
"""
from lvlgen import Level, N, S, E, W, DOWN


def build():
    m = Level("kanal", "Kanal", "Flutkanal", "canal", (1400, 1700), "Spraydosen", "spray")
    WD, HT = m.size
    m.zone(16, 16, WD - 32, HT - 32, "grass")
    m.zone(300, 16, 800, 1484, "concrete")
    m.zone(1110, 16, 274, 1668, "asphalt")
    m.zone(16, 1500, WD - 32, 184, "pavers")

    # ===== 1) Einlaufbauwerk + Rinne (Wahrzeichen) =====
    m.box(300, 16, 220, 104, 90, "platform", tag="Wartungsplattform", open_front=[(370, 440)])
    m.switch(360, 60, "pumpwerk", stash=(1260, 1350), cash=10)
    m.ramp(520, 16, 360, 584, 90, N, "kicker", mat="concrete", base=30, tag="Rinne")
    m.box(440, 120, 80, 480, 100, "platform", tag="Kanalmauer", ledge=False)
    m.box(880, 16, 80, 584, 100, "platform", tag="Kanalmauer", ledge=False)
    m.stairset(370, 120, 70, 500, 90, N, rails=("l",), tag="Wartungstreppe")

    # ===== 2) Mittlerer Kanal (Boden 30) mit Böschungen, Rohr und Steg =====
    m.box(520, 600, 360, 400, 30, "platform", tag="Kanalsohle", ledge=False)
    m.ramp(450, 600, 70, 400, 70, W, "bank", mat="concrete", base=30, tag="Böschung")
    m.ramp(880, 600, 70, 400, 70, E, "bank", mat="concrete", base=30, tag="Böschung")
    m.box(300, 620, 150, 380, 70, "platform", tag="Uferweg")
    m.box(950, 600, 150, 400, 70, "platform", tag="Uferweg")
    m.rail(700, 640, 0, 320, 42, "pipe", "Kanalrohr", post_base=30, sort_add=361)
    m.rail(300, 800, 800, 0, 84, "girder", "Fußgängersteg", post_base=70, sort_add=201)
    m.gap("Wehr-Drop", 500, (520, 930, 360, 70), (520, 1060, 360, 260))

    # ===== 3) Südlicher Kanal (Boden 0) mit Pump-Wellen =====
    m.ramp(450, 1000, 70, 500, 40, W, "bank", mat="concrete", tag="Böschung")
    m.ramp(880, 1000, 70, 500, 40, E, "bank", mat="concrete", tag="Böschung")
    m.box(300, 1000, 150, 500, 40, "platform", tag="Uferweg")
    m.box(950, 1000, 150, 500, 40, "platform", tag="Uferweg")
    for y in (1180, 1330):
        m.ramp(520, y, 360, 28, 14, S, "bank", mat="concrete", tag="Pump-Welle")
        m.ramp(520, y + 28, 360, 28, 14, N, "bank", mat="concrete", tag="Pump-Welle")
    m.rail(300, 1100, 800, 0, 54, "girder", "Fußgängersteg", post_base=40, sort_add=401)
    m.rail(455, 1020, 0, 460, 50, "pipe", "Uferrohr", post_base=40, sort_add=481)
    m.ramp(240, 1100, 60, 140, 40, E, "bank", mat="concrete", tag="Uferrampe")
    m.ramp(1100, 1300, 60, 140, 40, W, "bank", mat="concrete", tag="Uferrampe")
    for y in (1060, 1260, 1440):
        m.decal(700, y, "puddle")

    # ===== 4) Auffangbecken mit Insel =====
    m.zone(300, 1520, 800, 164, "water")
    m.ramp(620, 1444, 160, 50, 20, S, "kicker", mat="concrete", tag="Becken-Kicker")
    m.box(560, 1610, 280, 60, 12, "platform", tag="Insel")
    m.gap("Becken-Sprung", 500, (600, 1430, 200, 70), (560, 1610, 280, 60))
    for x in range(320, 1100, 80):
        m.decor(x, 1512, "bollard")

    # ===== 5) West: Kleingärten =====
    for (x, y) in [(60, 300), (250, 420), (60, 700), (250, 900), (60, 1320), (250, 1350)]:
        m.decor(x, y, "tree")
    for y in (360, 560, 760):
        m.rail(40, y, 220, 0, 10, "rail", "Gartenzaun")
    m.box(60, 1000, 140, 22, 12, "bench", tag="Bank")
    m.box(80, 1420, 120, 40, 16, "funbox", tag="Garten-Box", label="KANAL")

    # ===== 5b) Gartenweg durch die Kleingärten: Hochbeete als Ledges, Gartenhaus mit Bank =====
    m.zone(110, 16, 90, 1484, "pavers")
    for y in (200, 470, 650, 860):
        m.box(124, y, 62, 24, 12, "planter", tag="Hochbeet")
    m.box(20, 1110, 80, 90, 34, "cabin", tag="Gartenhaus")
    m.ramp(20, 1200, 80, 46, 34, N, "bank", mat="wood", tag="Gartenhaus-Bank")
    m.gap("Gartenhaus-Drop", 300, (20, 1110, 80, 90), (110, 1000, 140, 300))
    # Ufer-Plaza (Südwest)
    m.box(40, 1560, 200, 20, 12, "ledge", tag="Uferkante")
    m.rail(40, 1640, 220, 0, 10, "rail", "Ufergeländer")

    # ===== 6) Ost: Industrie, Rohrbrücke, Pumpwerk (Geheimtor) =====
    # Laderampe in der Nordost-Ecke
    m.box(1150, 30, 200, 70, 24, "platform", tag="Laderampe")
    m.ramp(1150, 100, 200, 40, 24, N, "bank", mat="concrete", tag="Laderampen-Bank")
    m.rail(1150, 26, 200, 0, 36, "rail", "Laderampen-Geländer", post_base=24, sort_add=75)
    m.rail(1120, 300, 250, 0, 60, "girder", "Rohrbrücke", post_base=0)
    m.rail(1120, 330, 250, 0, 60, "pipe", "Rohrbrücke", post_base=0)
    m.ramp(1180, 380, 140, 70, 60, N, "stairs", tag="Brückentreppe")
    for (x, y, c) in [(1140, 500, 0), (1260, 600, 2), (1140, 720, 3)]:
        m.box(x, y, 110, 50, 30, "container", tag="Container", color=c)
    m.ramp(1260, 690, 50, 40, 16, W, "kicker")
    m.box(1180, 1180, 204, 20, 56, "wall", ledge=False, label="PUMPWERK")
    m.box(1180, 1200, 20, 60, 56, "wall", ledge=False)
    m.box(1180, 1260, 20, 70, 56, "wall", ledge=False, gate_id="pumpwerk", tag="Pumpwerkstor")
    m.box(1180, 1330, 20, 170, 56, "wall", ledge=False)
    m.zone(1200, 1200, 184, 300, "metal")
    m.ramp(1300, 1200, 84, 300, 40, E, "quarter", mat="metal", tag="Pumpwerk-Quarter")
    for (x, y) in [(1240, 900), (1240, 160), (330, 1560), (1060, 1560)]:
        m.decor(x, y, "lamp")
    m.decal(1250, 1000, "graffiti", text="FLUT", color=3, scale_px=3, length=80)

    # ===== Sammelobjekte =====
    m.letters([(700, 400, 58), (700, 800, 46), (1000, 800, 88), (700, 1040, 34), (700, 1560, 40)])
    m.collectibles([(370, 60, 100), (370, 900, 80), (1250, 330, 70), (700, 1208, 26), (700, 1640, 24)])
    m.pickup(1250, 1350, "tape", z=20)

    # ===== Ziele =====
    m.goal("high", "score", "Bronze-Score: 15.000", 250, 15000)
    m.goal("pro", "score", "Silber-Score: 40.000", 500, 40000)
    m.goal("sick", "score", "Gold-Score: 100.000", 1000, 100000)
    m.goal("skate", "skate", "Sammle G-R-I-N-D", 500)
    m.goal("items", "items", "Finde 5 Spraydosen", 500)
    m.goal("tape", "tape", "Öffne das Pumpwerk (Schalter auf der Wartungsplattform)", 750)
    m.goal("x0", "grindtime", "Grinde 3 Sek. auf dem Kanalrohr", 500, 3, tag="Kanalrohr")
    m.goal("x1", "gap", "Gap: Wehr-Drop", 400, tag="Wehr-Drop")
    m.goal("x2", "gap", "Gap: Becken-Sprung", 500, tag="Becken-Sprung")
    m.goal("x3", "gap", "Gap: Gartenhaus-Drop", 400, tag="Gartenhaus-Drop")
    m.goal("combo", "line", "Linie: Kanalrohr grinden, dann Wehr-Drop", 600, tag="Kanalrohr+Wehr-Drop")

    m.write((700, 60, DOWN))


if __name__ == "__main__":
    build()
