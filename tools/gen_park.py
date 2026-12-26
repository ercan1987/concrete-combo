#!/usr/bin/env python3
"""Betonwerk – Schwerpunkt TRANSITION & VERT: Skatepark auf einem alten Betonwerk-Gelände.

Wahrzeichen: die Mega-Rampe (Holz-Halfpipe, 72 px hoch) – Drop-in vom Deck, große Airs, Lip Tricks.
Linien:
  1. Start → Mega-Rampe: Airs, Lip Tricks; Rampentreppe aufs Deck (Schalter!)
  2. Kidney-Bowl im Westen: Carven, Coping grinden, Bowl-Drop vom Deck
  3. Spine-Transfer → Pyramide mit Bänken auf allen Seiten
  4. Snake-Run im Osten: Bank-Kanal mit Pump-Wellen (Speed aufbauen ohne Anschieben)
  5. Street-Ecke an den Silos: Podest mit Hubba-Treppe, Flat Bar, Manual-Pad
"""
from lvlgen import Level, N, S, E, W, UP
import spots as sp


def build():
    m = Level("park", "Park", "Betonwerk", "park", (1800, 1200), "Kugellager", "bearing")
    WD, HT = m.size
    W0, H0 = WD, HT
    m.zone(16, 16, WD - 32, HT - 32, "smooth")
    m.zone(16, 560, 420, 624, "grass")

    # ===== 1) Mega-Rampe (Wahrzeichen) =====
    fx, fy, fw, fl = m.halfpipe(640, 40, 300, 220, 72, 70, axis="x", mat="wood", tag="Mega-Rampe", deck=40)
    m.zone(fx, fy, fw, fl, "wood")
    m.stairset(1160, 64, 200, 46, 72, W, rails=("r",), tag="Rampentreppe")
    m.switch(660, 150, "mischanlage", stash=(1300, 1060), cash=10)
    m.decor(660, 60, "flag", on=(72, 260), variant=1)
    m.decor(1140, 60, "flag", on=(72, 260), variant=2)

    # ===== 2) Kidney-Bowl (West) =====
    bw = dict(mat="concrete", tag="Bowl")
    m.ramp(60, 60, 440, 50, 48, N, "quarter", **bw)
    m.ramp(60, 110, 50, 300, 48, W, "quarter", **bw)
    m.ramp(450, 110, 50, 300, 48, E, "quarter", **bw)
    m.ramp(60, 410, 440, 50, 48, S, "quarter", **bw)
    m.zone(110, 110, 340, 300, "concrete")
    dk = dict(tag="Bowl-Deck")
    m.box(16, 16, 520, 44, 48, "platform", **dk)
    m.box(16, 60, 44, 400, 48, "platform", **dk)
    m.box(500, 60, 36, 400, 48, "platform", **dk)
    m.box(16, 460, 520, 50, 48, "platform", open_front=[(190, 350)], **dk)
    m.ramp(190, 510, 160, 60, 48, N, "bank", mat="concrete", tag="Bowl-Rampe")
    m.ramp(536, 200, 70, 120, 48, W, "bank", mat="concrete", tag="Bowl-Rampe")
    m.decal(280, 260, "graffiti", text="KIDNEY", color=4, scale_px=3, length=120)
    m.gap("Bowl-Drop", 400, (60, 460, 440, 50), (110, 110, 340, 300))

    # ===== 3) Spine + Pyramide =====
    m.ramp(760, 480, 60, 220, 40, E, "bank", mat="concrete", tag="Spine")
    m.ramp(820, 480, 60, 220, 40, W, "bank", mat="concrete", tag="Spine")
    m.gap("Spine-Transfer", 400, (780, 480, 40, 220), (822, 440, 640, 300))
    m.gap("Spine-Transfer", 400, (820, 480, 40, 220), (240, 440, 578, 300))
    m.box(1000, 520, 140, 100, 24, "funbox", tag="Pyramide", label="BETON")
    m.ramp(1000, 460, 140, 60, 24, S, "bank", mat="concrete", tag="Pyramide")
    m.ramp(1000, 620, 140, 60, 24, N, "bank", mat="concrete", tag="Pyramide")
    m.ramp(940, 520, 60, 100, 24, E, "bank", mat="concrete", tag="Pyramide")
    m.ramp(1140, 520, 60, 100, 24, W, "bank", mat="concrete", tag="Pyramide")
    m.gap("Pyramiden-Sprung", 300, (930, 520, 70, 100), (1140, 520, 70, 100), both=True)
    m.rail(1012, 570, 116, 0, 38, "rail", "Pyramiden-Rail", post_base=24, sort_add=51)

    # ===== 4) Snake-Run (Bank-Kanal mit Pump-Wellen) =====
    m.ramp(1420, 320, 60, 820, 36, W, "bank", mat="concrete", tag="Snake-Run")
    m.ramp(1700, 320, 60, 820, 36, E, "bank", mat="concrete", tag="Snake-Run")
    for y in (480, 700, 920):
        m.ramp(1480, y, 220, 30, 14, S, "bank", mat="concrete", tag="Pump-Welle")
        m.ramp(1480, y + 30, 220, 30, 14, N, "bank", mat="concrete", tag="Pump-Welle")
    m.rail(1590, 370, 0, 90, 14, "rail", "Kanal-Rail")
    m.box(1420, 290, 340, 30, 36, "platform", tag="Snake-Deck", open_front=[(1480, 1700)])
    m.ramp(1480, 230, 220, 60, 36, S, "bank", mat="concrete", tag="Snake-Einfahrt")
    m.ramp(1480, 320, 220, 60, 36, N, "bank", mat="concrete", tag="Snake-Einfahrt")

    # ===== 5) Street-Ecke an den Silos =====
    for x in (520, 640):
        m.box(x, 990, 90, 90, 130, "watertower", tag="Silo")
    m.rail(480, 900, 220, 0, 12, "rail", "Flat Bar")
    m.box(760, 860, 200, 120, 24, "platform", tag="Podest", open_front=[(760, 880)])
    m.stairset(960, 880, 64, 80, 24, W, rails=("l", "r"), tag="Hubba-Treppe", rail_kind="hubba", rail_h=8)
    m.ramp(760, 980, 120, 50, 24, N, "bank", mat="concrete", tag="Podest-Rampe")
    m.box(1030, 1020, 140, 40, 6, "ledge", tag="Manual-Pad")
    m.gap("Hubba-Gap", 350, (900, 870, 60, 100), (1030, 850, 140, 140))

    # ===== 6) Mini-Ramp (Südwest) =====
    mx, my, mw, ml = m.halfpipe(60, 700, 160, 140, 28, 40, axis="x", mat="wood", tag="Mini")
    m.zone(mx, my, mw, ml, "wood")

    # ===== 6b) Street-Plaza auf der Wiese: Granit-Ledges, Kinked Rail, Manual-Pad =====
    m.zone(60, 900, 360, 270, "concrete")
    m.box(100, 1040, 170, 24, 14, "ledge", tag="Granitledge")
    m.box(320, 930, 24, 170, 14, "ledge", tag="Granitledge")
    m.rail(90, 950, 150, 0, 12, "rail", "Kinked Rail")
    m.rail(240, 950, 60, 0, 12, "rail", "Kinked Rail", height2=4)
    m.box(110, 1110, 150, 36, 6, "ledge", tag="Manual-Pad")
    m.decor(380, 1140, "bin")

    # ===== 7) Mischanlage (Geheimtor) =====
    m.box(1200, 920, 20, 220, 56, "wall", ledge=False)
    m.box(1220, 920, 200, 20, 56, "wall", ledge=False, label="MISCHANLAGE")
    m.box(1400, 940, 20, 60, 56, "wall", ledge=False)
    m.box(1400, 1000, 20, 70, 56, "wall", ledge=False, gate_id="mischanlage", tag="Werkstor")
    m.box(1400, 1070, 20, 114, 56, "wall", ledge=False)
    m.zone(1220, 940, 180, 244, "concrete")
    m.ramp(1220, 940, 50, 244, 36, W, "quarter", mat="concrete", tag="Werk-Quarter")
    m.decor(1340, 980, "barrel")

    # Deko
    for (x, y) in [(560, 600), (1250, 420), (420, 1100), (40, 600), (1330, 760), (1780, 140)]:
        m.decor(x, y, "tree")
    for (x, y) in [(620, 420), (1220, 300), (720, 780), (1260, 720), (420, 640)]:
        m.decor(x, y, "lamp")
    for (x, y) in [(600, 760), (1180, 820)]:
        m.box(x, y, 70, 20, 10, "bench", tag="Bank")
    m.decor(1360, 160, "crane")
    m.decal(1000, 760, "graffiti", text="BETONWERK", color=0, scale_px=3, length=160)

    expand(m, W0, H0)

    # ===== Sammelobjekte =====
    m.letters([(820, 590, 70), (2380, 210, 40), (3020, 1360, 60), (670, 2300, 60), (1185, 1820, 90)])
    m.collectibles([(1140, 150, 84), (220, 770, 50), (3390, 520, 50), (2560, 2350, 56), (250, 1460, 30)])
    m.pickup(1310, 1060, "tape", z=20)

    # ===== Ziele =====
    m.goal("high", "score", "Bronze-Score: 15.000", 250, 15000)
    m.goal("pro", "score", "Silber-Score: 40.000", 500, 40000)
    m.goal("sick", "score", "Gold-Score: 100.000", 1000, 100000)
    m.goal("skate", "skate", "Sammle G-R-I-N-D", 500)
    m.goal("items", "items", "Finde 5 Kugellager", 500)
    m.goal("tape", "tape", "Öffne die Mischanlage (Schalter auf dem Mega-Deck)", 750)
    m.goal("x0", "air", "Air: 90 px hoch", 500, 90)
    m.goal("x1", "gap", "Gap: Spine-Transfer", 400, tag="Spine-Transfer")
    m.goal("x2", "lip", "Lip Trick auf der Mega-Rampe", 400, tag="Mega-Rampe")
    m.goal("x3", "grind", "Grinde die Kinked Rail auf der Wiesen-Plaza", 400, tag="Kinked Rail")
    m.goal("combo", "line", "Linie: Bowl-Drop, dann Bowl-Coping grinden", 600, tag="Bowl-Drop+Bowl")
    m.goal("x4", "gap", "Gap: Fluss-Sprung über das Wasser", 500, tag="Fluss-Sprung")
    m.goal("x5", "gap", "Gap: Kleeblatt-Drop in den großen Bowl", 400, tag="Kleeblatt-Drop")
    m.goal("x6", "grind", "Grinde das Förderband im Kieswerk", 400, tag="Förderband")
    m.goal("x7", "lip", "Lip Trick auf der Fluss-Halfpipe", 400, tag="Fluss-Halfpipe")
    m.goal("x8", "gap", "Gap: Contest-Hubba", 450, tag="Contest-Hubba-Gap")
    m.goal("x9", "gap", "Gap: Förderturm-Drop", 450, tag="Förderturm-Drop")
    m.goal("x10", "line", "Linie: Hochweg-Sprung, dann Contest-Spine-Transfer", 700, tag="Hochweg-Sprung+Contest-Spine-Transfer")
    m.goal("x11", "score", "Platin-Score: 200.000", 1500, 200000)
    m.goal("h1", "race", "Gewinne das Rasenmäher-Rennen (unter der Zielzeit)", 750)
    m.goal("h2", "smash", "Zerlege 8 Dinge", 400, 8)
    m.goal("h3", "bull", "Volltreffer: Lande mit der Kanone auf der Zielscheibe", 600)
    m.goal("h4", "bell", "Hau den Lukas: Läute die Glocke", 400)

    m.write((900, 400, UP))


def expand(m, W0, H0):
    """Erweiterung auf ~5-fache Fläche: Kieswerk (Ost), Flussufer mit Kleeblatt-Bowl (Süd), Contest-Street-Course (Südost).
    Umriss: Werkshallen im Nordosten, Stufen an der Ostseite, Wald im Südwesten, Wiese als Bucht im Süden."""
    m.size = (4500, 3000)
    WD, HT = m.size
    m.base_floor("smooth")
    sp.free(m, 0, 0, W0 + 16, H0 + 16, "Altbereich")
    # alte Wände mit Durchgängen
    m.frame_auto(0, 0, W0, H0)
    # ---- Außenbereiche (unregelmäßiger Umriss) ----
    sp.block(m, 3700, 16, 784, 690, "roofs")          # Werkshallen NO
    sp.block(m, 4200, 706, 284, 1000, "roofs")        # Stufe Ost
    sp.block(m, 16, 2400, 690, 584, "green")          # Wald SW
    sp.block(m, 2400, 2620, 620, 364, "green")        # Wiesen-Bucht Süd
    sp.block(m, 2470, 2480, 480, 140, "green")
    sp.steps(m, 3700, 706, 4200, 1180, 3, "roofs", "NE")   # schräger Hallenrand
    sp.block(m, 2620, 760, 420, 380, "roofs")         # Mischwerk-Halle (Insel)
    m.zone(560, 1400, 50, 1000, "grass"); m.zone(730, 1400, 40, 460, "grass"); m.zone(730, 1970, 40, 160, "grass")
    m.zone(16, 1830, 560, 80, "grass")

    # ===== Kieswerk (Ost, x 1816–3700) =====
    m.zone(W0 + 16, 16, 1884, 1200, "concrete")
    for k, x in enumerate(range(1900, 2560, 110)):
        m.box(x, 40, 80, 80, 150, "watertower", tag="Kiessilo")
    sp.free(m, 1890, 30, 680, 100, "Silos")
    m.rail(1880, 200, 700, 0, 22, "girder", "Förderband")
    sp.free(m, 1870, 190, 720, 20, "Förderband")
    sp.stairs_gap(m, 1900, 300, "Werkstreppe", orient=E, H=32)
    sp.rail_garden(m, 2300, 260, "Kieswerk", orient=S, L=420)
    sp.drop(m, 2800, 40, "Silodach", orient=S, L=260, H=48)
    sp.kicker_gap(m, 3150, 40, "Kies-Kicker", orient=S, w=120, dist=160, over="barrels")
    sp.quarter_wall(m, 3700 - 194, 40, "Hallen-Quarter", orient=W, L=600, H=44, mat="concrete", deck="platform")
    sp.funbox(m, 1900, 760, "Mischer-Box", orient=S, L=200, label="KIES")
    sp.manual_pads(m, 2240, 600, "Kieswerk-Pads", n=4, orient=E)
    sp.ledge_plaza(m, 3100, 780, 560, 300, "Werkhof", variant=1, surface="smooth")
    sp.drop(m, 3290, 300, "Förderturm", orient=S, L=200, H=56, pts=450)
    for (x, y) in [(2400, 1100), (3200, 700), (2000, 1140), (3600, 1150)]:
        m.decor(x, y, "lamp")
    for (x, y) in [(2700, 700), (3080, 1150), (2300, 1180)]:
        m.decor(x, y, "barrel")
    m.decor(3300, 600, "forklift")
    m.decor(2560, 1190, "crane")
    m.decal(2900, 600, "graffiti", text="KIESWERK", color=1, scale_px=3, length=160)

    # ===== Flussufer (Süd, x 16–1800) =====
    m.zone(610, 1400, 120, 1000, "water")
    m.zone(590, 1380, 160, 20, "concrete")
    sp.bowl(m, 60, 1300, "Kleeblatt", w=440, h=340, H=44)
    sp.quarter_wall(m, 16, 1920, "Ufer-Quarter", orient=E, L=460, H=36, mat="concrete", deck="platform")
    sp.ledge_plaza(m, 240, 1920, 340, 260, "Ufer-Plaza", variant=0)
    sp.kicker_gap(m, 400, 2240, "Fluss-Sprung", orient=W, w=120, dist=200, mat="wood", pts=500)
    m.box(610, 1880, 120, 70, 8, "deck", tag="Holzbrücke")
    m.rail(610, 1876, 120, 0, 20, "rail", "Brückengeländer", post_base=8, sort_add=75)
    m.rail(610, 1954, 120, 0, 20, "rail", "Brückengeländer", post_base=8)
    sp.free(m, 600, 1860, 140, 110, "Brücke")
    sp.drop(m, 900, 1260, "Pfeiler", orient=S, L=220, H=48)
    sp.spine(m, 1200, 1225, "Ufer-Spine", orient=S, L=240, H=32)
    sp.funbox(m, 1490, 1300, "Ufer-Box", orient=E, L=160, H=20)
    sp.stairs_gap(m, 790, 1740, "Ufertreppe", orient=S, H=28)
    hp = m.halfpipe(1132, 1720, 240, 200, 64, 64, axis="x", mat="wood", tag="Fluss-Halfpipe", deck=40)
    m.zone(hp[0], hp[1], hp[2], hp[3], "wood")
    sp.free(m, 1132, 1720, 468, 210, "Halfpipe")
    sp.rail_garden(m, 840, 2140, "Ufer", orient=S, L=420)
    sp.ledge_plaza(m, 1330, 2060, 420, 300, "Brückenplatz", variant=2)
    sp.platform_transfer(m, 760, 2480, "Pfeiler-Transfer", orient=E, w=160, gapl=120, H=32)
    sp.manual_pads(m, 1330, 2440, "Ufer-Pads", n=3, orient=E)
    sp.quarter_wall(m, 1720, HT - 16 - 194, "Südkurve", orient=N, L=640, H=40, mat="concrete", deck="platform")
    for (x, y) in [(40, 1260), (600, 1300), (780, 2440), (1700, 2420), (500, 1880), (1760, 1240)]:
        m.decor(x, y, "tree")
    for (x, y) in [(760, 1360), (760, 2200), (1100, 2100), (1300, 1680)]:
        m.decor(x, y, "lamp")
    m.decal(980, 1960, "graffiti", text="UFER", color=3, scale_px=3, length=90)

    # ===== Contest-Street-Course (Südost, x 1816–4200) =====
    m.zone(1816, 1216, 2384, 1400, "smooth")
    sp.stairs_gap(m, 1960, 1260, "Contest-Hubba", orient=S, H=32, hubba=True, pts=450)
    sp.spine(m, 2260, 1240, "Contest-Spine", orient=S, L=260, H=32)
    sp.funbox(m, 2600, 1240, "Contest-Pyramide", orient=S, L=200, H=28, label="CONTEST")
    sp.platform_transfer(m, 3080, 1200, "Contest-Transfer", orient=S, w=180, gapl=130, H=36)
    sp.quarter_wall(m, 4200 - 194, 1220, "Contest-Quarter", orient=W, L=460, H=44, mat="wood", deck="deck")
    sp.quarter_wall(m, WD - 16 - 194, 1740, "Ost-Quarter", orient=W, L=640, H=48, mat="wood", deck="deck")
    sp.drop(m, 2620, 1720, "Contest-Turm", orient=S, L=220, H=44)
    sp.ledge_plaza(m, 1900, 1860, 520, 300, "Contest-Plaza", variant=2)
    sp.stairs_gap(m, 2980, 1760, "Contest-Treppe", orient=E, H=32)
    sp.kicker_gap(m, 3440, 1780, "Contest-Kicker", orient=E, w=120, dist=180, over="cones")
    sp.rail_garden(m, 2980, 2140, "Contest", orient=S, L=520)
    sp.manual_pads(m, 3600, 2100, "Contest-Pads", n=3, orient=E)
    sp.bank_channel(m, 3080, 2580, "Contest-Kanal", orient=E, L=1180, gapw=180, H=32, waves=3)
    sp.pump_track(m, 1900, 2260, "Pumptrack", orient=S, w=300, rows=4)
    sp.funbox(m, 2250, 2190, "Hochweg", orient=S, L=560, H=32, kind="platform", pts=450)
    sp.wall_ride(m, 3560, 2300, "Contest-Wand", orient=S, L=300)
    for k in range(6):
        m.decor(2480 + k * 110, 2190, "flag", variant=k % 3)
    for (x, y) in [(2250, 1740), (3000, 2100), (3900, 2050), (2500, 2500), (3400, 1700)]:
        m.decor(x, y, "lamp")
    m.decal(3400, 2480, "graffiti", text="CONTEST", color=0, scale_px=3, length=150)

    # Auffüllen: viele zusätzliche Spots in alle freien Flächen
    import highlights as HL
    HL.place(m, "park", [(1816, 16, 3700, 1200), (16, 1216, 1800, 2984), (1816, 1216, 4484, 2984)], alt=((0, 0)[0], (0, 0)[1], W0, H0))
    K = {"mat": "concrete", "wood": "wood"}
    sp.autofill3(m, 1816, 16, 3700, 1200, "Kieswerk", seed=401, kit=K)
    sp.autofill3(m, 16, 1216, 1800, 2984, "Ufer", seed=402, kit=K)
    sp.autofill3(m, 1816, 1216, 4484, 2984, "Contest", seed=403, kit=K)
    # Straßenmöbel auf freie Flächen
    PARK = sp.STREET + [("decor", "barrel"), ("decor", "cone"), ("box", "crate", 40, 40, 18, "Kiste")]
    sp.scatter(m, 1830, 30, 3690, 1190, 22, PARK, seed=4)
    sp.scatter(m, 30, 1230, 1790, 2390, 22, sp.STREET, seed=5)
    sp.scatter(m, 1830, 1230, 4190, 2980, 30, PARK, seed=6)
    for (x, y) in [(2200, 700), (3000, 300), (1300, 2600), (3900, 2500), (2700, 2000)]:
        m.decal(x, y, "manhole")
    for (x, y) in [(2500, 900), (3800, 1500), (1100, 2900)]:
        m.decal(x, y, "puddle")


if __name__ == "__main__":
    build()
