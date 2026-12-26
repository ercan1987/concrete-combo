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
import spots as sp

OFF = (1400, 0)


def build():
    m = Level("kanal", "Kanal", "Flutkanal", "canal", (1400, 1700), "Spraydosen", "spray")
    WD, HT = m.size
    W0, H0 = WD, HT
    m.off = OFF; m.start_off = OFF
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
    expand(m, W0, H0)
    ox, oy = OFF
    m.letters([(700 + ox, 400, 58), (700 + ox, 1040, 34), (510, 1100, 40), (3400, 700, 50), (2300, 2350, 40)])
    m.collectibles([(370 + ox, 60, 100), (1250 + ox, 330, 70), (300, 1600, 40), (3700, 1500, 40), (1100, 2935, 30)])
    m.pickup(1250 + ox, 1350, "tape", z=20)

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
    m.goal("x4", "gap", "Gap: Schleusen-Sprung", 500, tag="Schleusen-Sprung")
    m.goal("x5", "grindtime", "Grinde 4 Sekunden auf der Fernwärmeleitung", 500, 4, tag="Fernwärmeleitung")
    m.goal("x6", "gap", "Gap: Kaskade (drei Stufen runter)", 450, tag="Kaskade")
    m.goal("x7", "gap", "Gap: Ruinen-Drop in der Brache", 450, tag="Ruine-Drop")
    m.goal("x8", "grind", "Grinde den Gartenzaun", 350, tag="Gartenzaun")
    m.goal("x9", "lip", "Lip Trick am Brachen-Quarter", 400, tag="Brachen-Quarter")
    m.goal("x10", "line", "Linie: Fernwärmeleitung, dann Kaskade", 700, tag="Fernwärmeleitung+Kaskade")
    m.goal("x11", "score", "Platin-Score: 200.000", 1500, 200000)
    m.goal("h1", "race", "Gewinne das Kart-Rennen (unter der Zielzeit)", 750)
    m.goal("h2", "smash", "Zerlege 8 Dinge", 400, 8)
    m.goal("h3", "bull", "Volltreffer: Lande mit der Kanone auf der Zielscheibe", 600)
    m.goal("h4", "bell", "Hau den Lukas: Läute die Glocke", 400)

    m.write((700, 60, DOWN))


def expand(m, W0, H0):
    """Erweiterung: Schrebergärten mit Hecken und Uferweg (West), Industriebrache mit Ruinen und Fernwärmeleitung (Ost),
    zweiter Kanalabschnitt mit Schleuse und Wehr-Kaskade (Süd). Altbereich (Flutkanal) oben in der Mitte."""
    m.size = (4200, 3400)
    WD, HT = m.size
    m.off = (0, 0)
    m.base_floor("smooth")
    ox, oy = OFF
    sp.free(m, ox - 16, 0, W0 + 32, H0 + 16, "Altbereich")
    m.frame_auto(ox, oy, W0, H0, look="wall")
    # ---- Umriss ----
    sp.steps(m, 16, 16, 700, 640, 3, "green", "NW")
    sp.block(m, 3600, 16, 584, 520, "roofs")
    sp.steps(m, 3300, 2900, 4184, 3384, 2, "green", "SE")
    sp.steps(m, 16, 2800, 800, 3384, 2, "green", "SW")
    # Schrebergärten: Hecken-Parzellen
    for (x, y, w, h) in [(760, 60, 300, 220), (420, 800, 280, 180), (820, 700, 240, 200), (60, 1180, 340, 240), (760, 1320, 260, 200)]:
        sp.block(m, x, y, w, h, "green")

    # ===== Schrebergärten & Uferweg (West, x 16–1400) =====
    m.zone(16, 340, 1368, 1350, "smooth")
    m.zone(1100, 16, 300, 1684, "pavers")
    sp.claim(m, 1120, 40, 30, 1640, "Uferweg-Zaun")
    m.rail(1135, 60, 0, 1600, 12, "rail", "Gartenzaun")
    sp.stairs_gap(m, 760, 300, "Laubentreppe", orient=S, H=30)
    sp.funbox(m, 60, 700, "Gartenbank-Box", orient=E, L=160, H=20, kind="planter")
    sp.rail_garden(m, 300, 440, "Schrebergarten", orient=E, L=340)
    sp.kicker_gap(m, 720, 1000, "Lauben-Kicker", orient=E, w=110, dist=150, over="barrels")
    sp.manual_pads(m, 440, 1000, "Garten-Pads", n=2, orient=S)
    sp.drop(m, 420, 1545, "Gartenhaus-Dach", orient=E, L=160, H=40, plat="cabin")
    for (x, y) in [(620, 680), (920, 1250), (300, 1060)]:
        m.box(x, y, 80, 60, 30, "cabin", tag="Laube")
        sp.claim(m, x, y, 80, 60, "Laube")

    # ===== Industriebrache (Ost, x 2800–4184) =====
    m.zone(2816, 16, 1368, 1700, "concrete")
    sp.claim(m, 2840, 560, 1340, 70, "Fernwärme")
    for x in range(2860, 4160, 260):
        m.box(x, 580, 20, 20, 40, "column", tag="Rohrstütze")
    m.rail(2850, 590, 1320, 0, 40, "pipe", "Fernwärmeleitung", post_base=40)
    m.ramp(2850, 640, 100, 60, 40, N, "bank", mat="concrete", tag="Fernwärme-Rampe")
    sp.claim(m, 2850, 640, 100, 60, "Fernwärme-Rampe")
    sp.drop(m, 2860, 40, "Ruine", orient=S, L=220, H=48, plat="building")
    sp.spine(m, 3120, 40, "Brachen-Spine", orient=S, L=220, H=32)
    sp.quarter_wall(m, 3600 - 194, 40, "Brachen-Quarter", orient=W, L=480, H=44, mat="concrete", deck="platform")
    sp.wall_ride(m, 3380, 760, "Brandmauer", orient=S, L=320)
    sp.stairs_gap(m, 2860, 760, "Fabriktreppe", orient=E, H=36, hubba=True)
    sp.funbox(m, 3760, 720, "Schutt-Box", orient=S, L=160, H=24, kind="crate")
    sp.bank_channel(m, 2860, 1100, "Abwassergraben", orient=E, L=800, gapw=160, H=30, waves=2)
    sp.kicker_gap(m, 3720, 1000, "Brachen-Kicker", orient=S, w=120, dist=150, over="cones")
    sp.ledge_plaza(m, 3720, 1400, 440, 280, "Fabrikhof", variant=2, surface="concrete")

    # ===== Zweiter Kanalabschnitt (Süd, y 1720–3384) =====
    # breite Rinne quer mit Schleuse (Wasser) und Wehr-Kaskade
    m.zone(16, 1720, 4168, 1180, "concrete")
    sp.bank_channel(m, 900, 1760, "Unterkanal", orient=E, L=2300, gapw=240, H=36, waves=4)
    # Schleuse: Wasserbecken mit Toren (Kicker drüber)
    sp.claim(m, 300, 2200, 640, 380, "Schleuse")
    m.zone(520, 2260, 220, 260, "water")
    m.box(500, 2240, 260, 20, 30, "wall", tag="Schleusentor", ledge=True)
    m.box(500, 2520, 260, 20, 30, "wall", tag="Schleusentor", ledge=True)
    m.ramp(420, 2300, 80, 160, 20, E, "kicker", mat="concrete", tag="Schleusen-Kicker")
    m.ramp(760, 2300, 80, 160, 20, W, "bank", mat="concrete", tag="Schleusen-Landung")
    m.gap("Schleusen-Sprung", 500, (420, 2300, 80, 160), (760, 2280, 100, 200))
    # Wehr-Kaskade: drei Stufen nach Osten herunter
    sp.claim(m, 1100, 2200, 900, 260, "Kaskade")
    m.ramp(1100, 2220, 100, 200, 60, E, "bank", mat="concrete", tag="Kaskaden-Auffahrt")
    m.box(1200, 2220, 200, 200, 60, "platform", tag="Wehrstufe")
    m.box(1440, 2220, 200, 200, 40, "platform", tag="Wehrstufe")
    m.box(1680, 2220, 200, 200, 20, "platform", tag="Wehrstufe")
    m.ramp(1880, 2220, 100, 200, 20, W, "bank", mat="concrete", tag="Kaskaden-Abfahrt")
    m.gap("Kaskade", 450, (1340, 2220, 60, 200), (1440, 2220, 200, 200))
    m.gap("Kaskade", 450, (1580, 2220, 60, 200), (1680, 2220, 200, 200))
    sp.stairs_gap(m, 2100, 2200, "Wehrtreppe", orient=S, H=36)
    sp.platform_transfer(m, 2420, 2200, "Brücken-Transfer", orient=E, w=160, gapl=120, H=32, plat="deck")
    sp.quarter_wall(m, WD - 16 - 194, 1760, "Kanal-Quarter", orient=W, L=600, H=44, mat="concrete")
    sp.rail_garden(m, 3200, 2440, "Uferpromenade", orient=S, L=460)
    sp.funbox(m, 2420, 2480, "Pumpen-Box", orient=S, L=180, H=22)
    sp.manual_pads(m, 1100, 2560, "Kanal-Pads", n=4, orient=E)
    sp.kicker_gap(m, 1700, 2560, "Ufer-Kicker", orient=E, w=110, dist=150)
    sp.drop(m, 2800, 2420, "Pumpenhaus", orient=S, L=200, H=44, plat="roof")
    sp.block(m, 900, 2980, 2300, 404, "green")
    m.zone(900, 2900, 2300, 80, "grass")

    KN = sp.STREET + [("decor", "barrel"), ("decor", "cone"), ("box", "crate", 40, 40, 18, "Kiste")]
    # Auffüllen: viele zusätzliche Spots in alle freien Flächen
    import highlights as HL
    HL.place(m, "kanal", [(16, 16, 1400, 1700), (2800, 16, 4184, 1700), (16, 1700, 4184, 3384)], alt=(OFF[0], OFF[1], W0, H0))
    K = {'mat': 'concrete', 'wood': 'wood'}
    sp.autofill3(m, 16, 16, 1400, 1700, "Garten", seed=519, kit=K)
    sp.autofill3(m, 2800, 16, 4184, 1700, "Brache", seed=520, kit=K)
    sp.autofill3(m, 16, 1700, 4184, 3384, "Unterkanal", seed=521, kit=K)
    sp.scatter(m, 20, 340, 1380, 1690, 10, sp.STREET, seed=51)
    sp.scatter(m, 2816, 16, 4180, 1700, 12, KN, seed=52)
    sp.scatter(m, 20, 1720, 4180, 2880, 18, KN, seed=53)
    for (x, y) in [(3000, 1500), (2000, 2700), (600, 2700)]:
        m.decal(x, y, "manhole")
    m.decal(3300, 400, "graffiti", text="BRACHE", color=1, scale_px=3, length=130)
    m.decal(2200, 2050, "graffiti", text="KANAL 2", color=2, scale_px=3, length=130)


if __name__ == "__main__":
    build()
