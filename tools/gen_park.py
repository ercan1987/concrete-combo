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


def build():
    m = Level("park", "Park", "Betonwerk", "park", (1800, 1200), "Kugellager", "bearing")
    WD, HT = m.size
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

    # ===== Sammelobjekte =====
    m.letters([(770, 150, 120), (112, 260, 84), (820, 590, 70), (1590, 516, 40), (992, 920, 50)])
    m.collectibles([(1140, 150, 84), (520, 36, 60), (1070, 570, 36), (220, 770, 50), (1590, 1100, 20)])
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

    m.write((900, 400, UP))


if __name__ == "__main__":
    build()
