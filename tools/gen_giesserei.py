#!/usr/bin/env python3
"""Gießerei – Schwerpunkt GEFAHREN & INDUSTRIE-PARCOURS: Hallen mit Lava-Rinne, Förderbändern und Laufstegen.

Die glühende Gießrinne teilt die Halle in Nord und Süd – drüber geht es nur über Brücken, Rails oder per Sprung.
Wahrzeichen: die Gießpfanne in der Mitte unter dem Laufsteg; oben verbindet ein Stahlträger die beiden Laufstege.
Linien:
  1. Start (Süd) → Kicker → Lava-Sprung → Gießpfanne (Schalter!) → Laufsteg
  2. Laufsteg West → Geländer grinden → Stahlträger-Steg → Laufsteg Ost → Treppe runter
  3. Förderbänder (schieben dich mit) → Förderband-Kanten grinden → Hallenwand-Quarter
  4. Rinnen-Rails quer über die Lava
"""
from lvlgen import Level, N, S, E, W, UP

CW = 70     # Höhe der Laufstege


def build():
    m = Level("giesserei", "Giesserei", "Gießerei", "foundry", (1900, 1300), "Zahnräder", "gear")
    WD, HT = m.size
    m.zone(16, 16, WD - 32, HT - 32, "metal")
    m.zone(16, 680, WD - 32, 604, "concrete")

    # ===== 1) Gießrinne (Lava) mit Brücken und Rinnen-Rails =====
    m.zone(16, 600, WD - 32, 60, "lava")
    for x in (260, 1040, 1620):
        m.box(x, 596, 80, 68, 8, "catwalk", tag="Brücke")
    for x in (700, 1340):
        m.rail(x, 576, 0, 108, 14, "rail", "Rinnen-Rail", sort_add=109)
    m.ramp(820, 680, 100, 50, 18, N, "kicker", mat="steel", tag="Lava-Kicker")
    m.ramp(1460, 680, 100, 50, 18, N, "kicker", mat="steel", tag="Lava-Kicker")
    m.gap("Lava-Sprung", 600, (810, 670, 120, 70), (780, 470, 180, 125))
    m.gap("Lava-Sprung", 600, (1450, 670, 120, 70), (1420, 470, 180, 125))
    for x in range(120, WD - 100, 160):
        m.light(x, 630, 120, "#ff7a1a")

    # ===== 2) Gießpfanne (Wahrzeichen) + Hochöfen =====
    m.box(820, 300, 160, 120, 60, "crucible", tag="Gießpfanne")
    m.ramp(760, 300, 60, 120, 60, E, "bank", mat="steel", tag="Pfannen-Rampe")
    m.switch(940, 330, "kammer", stash=(1700, 1180), cash=10)
    for (x, y) in [(480, 420), (1320, 420), (300, 300), (1500, 300)]:
        m.decor(x, y, "furnace")

    # ===== 2b) Ofenhalle: Barren-Pads, Kranschienen, Schlackenhügel =====
    for x in (360, 560):
        m.box(x, 480, 140, 30, 6, "ledge", tag="Barren-Pad")
    m.rail(300, 540, 420, 0, 14, "rail", "Kranschiene")
    m.rail(1100, 540, 420, 0, 14, "rail", "Kranschiene")
    m.ramp(1120, 330, 70, 110, 28, E, "bank", mat="steel", tag="Schlackenhügel")
    m.ramp(1190, 330, 70, 110, 28, W, "bank", mat="steel", tag="Schlackenhügel")
    m.gap("Schlacken-Transfer", 350, (1140, 330, 50, 110), (1192, 300, 330, 170))
    m.gap("Schlacken-Transfer", 350, (1190, 330, 50, 110), (990, 300, 202, 170))

    # ===== 3) Laufstege (70) mit Geländer und Stahlträger-Steg =====
    m.box(100, 90, 600, 70, CW, "catwalk", tag="Laufsteg", open_front=[(100, 180)])
    m.box(1100, 90, 700, 70, CW, "catwalk", tag="Laufsteg", open_front=[(1720, 1800)])
    m.rail(100, 158, 600, 0, CW + 12, "rail", "Catwalk-Geländer", post_base=CW, sort_add=3)
    m.rail(1100, 158, 700, 0, CW + 12, "rail", "Catwalk-Geländer", post_base=CW, sort_add=3)
    m.rail(700, 124, 400, 0, CW + 8, "girder", "Laufsteg-Träger", post_base=0, sort_add=37)
    m.stairset(100, 160, 80, 300, CW, N, rails=("l",), tag="Stahltreppe")
    m.stairset(1720, 160, 80, 300, CW, N, rails=("r",), tag="Stahltreppe")
    m.gap("Laufsteg-Drop", 450, (100, 90, 600, 70), (200, 200, 500, 340))

    # ===== 4) Förderhalle (Süd): Förderbänder, Gussformen, Hallenwand-Quarters =====
    m.zone(200, 780, 700, 44, "convE")
    m.zone(1000, 1000, 460, 44, "convW")
    m.box(200, 880, 600, 40, 18, "carousel", tag="Förderband")
    m.box(1000, 1100, 460, 40, 18, "carousel", tag="Förderband")
    for (x, y, w, h, hh) in [(1000, 780, 80, 60, 30), (1120, 800, 60, 50, 22), (1240, 770, 90, 70, 36)]:
        m.box(x, y, w, h, hh, "crate", tag="Gussform")
    m.ramp(16, 720, 80, 520, 60, W, "quarter", mat="steel", tag="Hallenwand")
    m.ramp(1804, 720, 80, 320, 60, E, "quarter", mat="steel", tag="Hallenwand")
    m.box(400, 1000, 240, 22, 14, "ledge", tag="Schlackenkante")
    m.rail(700, 1060, 220, 0, 14, "rail", "Rohrleitung")
    m.rail(300, 1230, 500, 0, 12, "pipe", "Rohrbündel")
    m.box(320, 1150, 180, 24, 12, "ledge", tag="Formkante")
    m.decor(1400, 900, "forklift")
    for (x, y, v) in [(140, 700, 0), (160, 706, 1), (960, 1200, 2), (980, 1206, 0)]:
        m.decor(x, y, "barrel", variant=v)

    # ===== 5) Modellbau-Kammer (Geheimtor) =====
    m.box(1500, 1060, 120, 20, 56, "wall", ledge=False, label="MODELLBAU")
    m.box(1620, 1060, 70, 20, 56, "wall", ledge=False, gate_id="kammer", tag="Kammertor")
    m.box(1690, 1060, 194, 20, 56, "wall", ledge=False)
    m.box(1500, 1080, 20, 204, 56, "wall", ledge=False)
    m.zone(1520, 1080, 364, 204, "planks")
    m.ramp(1520, 1080, 60, 204, 36, W, "quarter", mat="wood", tag="Kammer-Quarter")

    # Bodendetails
    m.decal(1000, 1200, "graffiti", text="SCHICHT 3", color=1, scale_px=3, length=150)
    m.decal(280, 1180, "grate")
    m.decal(1300, 760, "grate")

    # ===== Sammelobjekte =====
    m.letters([(870, 590, 50), (900, 124, 82), (880, 340, 70), (500, 900, 28), (50, 900, 92)])
    m.collectibles([(150, 120, 80), (1750, 120, 80), (700, 630, 24), (1200, 1180, 20), (1840, 800, 70)])
    m.pickup(1700, 1180, "tape", z=20)

    # ===== Ziele =====
    m.goal("high", "score", "Bronze-Score: 20.000", 250, 20000)
    m.goal("pro", "score", "Silber-Score: 50.000", 500, 50000)
    m.goal("sick", "score", "Gold-Score: 120.000", 1000, 120000)
    m.goal("skate", "skate", "Sammle G-R-I-N-D", 500)
    m.goal("items", "items", "Finde 5 Zahnräder", 500)
    m.goal("tape", "tape", "Öffne die Modellbau-Kammer (Schalter auf der Gießpfanne)", 750)
    m.goal("x0", "gap", "Gap: Lava-Sprung", 500, tag="Lava-Sprung")
    m.goal("x1", "grindtime", "Grinde 3 Sek. über den Laufsteg-Träger", 500, 3, tag="Laufsteg-Träger")
    m.goal("x2", "grind", "Grinde eine Rinnen-Rail über die Lava", 400, tag="Rinnen-Rail")
    m.goal("x3", "clean", "Sauberer Lauf: 35.000 Punkte ohne Sturz", 700, 35000)
    m.goal("combo", "line", "Linie: Catwalk-Geländer, dann Laufsteg-Träger", 600, tag="Catwalk-Geländer+Laufsteg-Träger")

    m.write((950, 900, UP))


if __name__ == "__main__":
    build()
