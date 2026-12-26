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
import random
import spots as sp

OFF = (1300, 1850)

CW = 70     # Höhe der Laufstege


def build():
    m = Level("giesserei", "Giesserei", "Gießerei", "foundry", (1900, 1300), "Zahnräder", "gear")
    WD, HT = m.size
    W0, H0 = WD, HT
    m.off = OFF; m.start_off = OFF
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
    expand(m, W0, H0)
    ox, oy = OFF
    m.letters([(870 + ox, 590 + oy, 50), (900 + ox, 124 + oy, 82), (900, 500, 60), (3300, 900, 60), (500, 2600, 40)])
    m.collectibles([(150 + ox, 120 + oy, 80), (1750 + ox, 120 + oy, 80), (1700, 1300, 40), (3500, 320, 50), (3900, 2700, 40)])
    m.pickup(1700 + ox, 1180 + oy, "tape", z=20)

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
    m.goal("x4", "gap", "Gap: Hochofen-Drop", 500, tag="Hochofen-Drop")
    m.goal("x5", "gap", "Gap: Schlackenbach-Sprung im Walzwerk", 450, tag="Schlackenbach-Sprung")
    m.goal("x6", "grindtime", "Grinde 4 Sekunden auf dem Walzwerk-Träger", 500, 4, tag="Walzwerk-Träger")
    m.goal("x7", "gap", "Gap: Schrottberg-Sprung", 450, tag="Schrottberg-Sprung")
    m.goal("x8", "gap", "Gap: Erzwagen-Hüpfer", 450, tag="Erzwagen-Hüpfer")
    m.goal("x9", "grind", "Grinde das Erzgleis", 350, tag="Erzgleis")
    m.goal("x10", "line", "Linie: Walzwerk-Träger, dann Schlackenbach-Sprung", 700, tag="Walzwerk-Träger+Schlackenbach-Sprung")
    m.goal("x11", "score", "Platin-Score: 240.000", 1500, 240000)
    m.goal("h1", "race", "Gewinne das Stapler-Rennen (unter der Zielzeit)", 750)
    m.goal("h2", "smash", "Zerlege 8 Dinge", 400, 8)
    m.goal("h3", "bull", "Volltreffer: Lande mit der Kanone auf der Zielscheibe", 600)
    m.goal("h4", "bell", "Hau den Lukas: Läute die Glocke", 400)

    m.write((950, 900, UP))


def expand(m, W0, H0):
    """Erweiterung: Schrottplatz mit Schrottberg (Nordwest), Walzwerk mit Förderstraße, Schlackenbach und Hochofen (Nordost),
    Erzbahnhof (Südwest), Verladung (Südost). Die alte Gießhalle steht unten in der Mitte."""
    m.size = (4500, 3150)
    WD, HT = m.size
    m.off = (0, 0)
    m.base_floor("concrete")
    ox, oy = OFF
    sp.free(m, ox - 16, oy - 16, W0 + 32, H0 + 16, "Altbereich")
    m.frame_auto(ox, oy, W0, H0, look="roofs")
    # ---- Umriss ----
    sp.steps(m, 16, 16, 700, 640, 3, "roofs", "NW")
    sp.block(m, 3700, 16, 784, 420, "roofs")
    sp.steps(m, 16, 2700, 900, 3134, 2, "roofs", "SW")
    sp.steps(m, 3800, 2600, 4484, 3134, 2, "roofs", "SE")
    sp.block(m, 1500, 900, 380, 320, "roofs")                       # Lagerhalle (Insel)

    # ===== Schrottplatz (Nordwest, x 16–2200) =====
    m.zone(700, 16, 1500, 1800, "gravel")
    m.zone(16, 640, 690, 1180, "concrete")
    m.zone(760, 300, 1400, 560, "concrete")
    sp.funbox(m, 900, 60, "Schrottberg", orient=S, L=200, H=32, kind="crate", pts=450)
    sp.claim(m, 1260, 40, 440, 220, "Schrottpresse")
    m.box(1300, 60, 160, 120, 48, "crucible", tag="Schrottpresse")
    m.ramp(1460, 60, 80, 120, 48, W, "bank", mat="steel", tag="Pressen-Rampe")
    sp.drop(m, 1760, 40, "Magnetkran", orient=S, L=200, H=48, plat="tower")
    for (x, y) in [(800, 320), (1000, 360), (1180, 330)]:
        m.box(x, y, 110, 50, 24, "car", tag="Autowrack", color=(x // 100) % 5)
        sp.claim(m, x, y, 110, 50, "Wrack")
    sp.kicker_gap(m, 1360, 320, "Wrack-Kicker", orient=E, w=110, dist=160, over="barrels")
    sp.rail_garden(m, 60, 680, "Schrott", orient=E, L=360, mat="steel")
    sp.stairs_gap(m, 420, 700, "Schrotttreppe", orient=S, H=32)
    sp.platform_transfer(m, 760, 940, "Container-Transfer", orient=E, w=160, gapl=110, H=36, plat="container", mat="steel")
    sp.quarter_wall(m, 16, 1200, "Schrott-Quarter", orient=E, L=520, H=44, mat="steel")
    sp.manual_pads(m, 300, 1300, "Schrott-Pads", n=3, orient=E, kind="ledge")
    sp.spine(m, 1940, 1240, "Schrott-Spine", orient=S, L=200, H=30, mat="steel")
    sp.funbox(m, 760, 1360, "Brammen-Box", orient=S, L=180, H=22, kind="crate")

    # ===== Walzwerk (Nordost, x 2200–4484) =====
    m.zone(2216, 16, 2268, 1800, "metal")
    # Förderstraße
    for k, x in enumerate(range(2300, 3600, 330)):
        m.zone(x, 120, 300, 70, "convE" if k % 2 == 0 else "convW")
    sp.claim(m, 2290, 110, 1320, 90, "Förderstraße")
    for x in range(2320, 3600, 330):
        m.box(x, 230, 20, 20, 60, "column", tag="Trägerstütze")
    m.rail(2300, 240, 1300, 0, 60, "girder", "Walzwerk-Träger", post_base=60)
    sp.claim(m, 2210, 220, 1420, 110, "Träger")
    m.ramp(2210, 230, 90, 80, 60, E, "stairs", tag="Träger-Treppe")
    # Schlackenbach (Lava) mit Brücken und Sprungkicker
    m.zone(2216, 560, 1460, 70, "lava")
    sp.claim(m, 2216, 520, 1460, 150, "Schlackenbach")
    for x in (2400, 3100):
        m.box(x, 556, 90, 78, 8, "catwalk", tag="Schlackenbrücke")
    m.ramp(2700, 480, 160, 40, 18, S, "kicker", mat="steel", tag="Schlacken-Kicker")
    m.gap("Schlackenbach-Sprung", 450, (2700, 480, 160, 40), (2680, 640, 200, 160))
    for x in range(2240, 3680, 160):
        m.light(x, 595, 110, "#ff7a1a")
    # Hochofen: Treppe hoch, Drop runter
    sp.claim(m, 3700, 460, 600, 520, "Hochofen")
    m.box(3900, 480, 200, 200, 100, "tower", tag="Hochofen")
    m.ramp(3720, 520, 180, 120, 100, E, "stairs", tag="Hochofen-Treppe")
    m.rail(3716, 516, 184, 0, 12, "rail", "Hochofen-Handlauf", height2=112)
    m.gap("Hochofen-Drop", 500, (3900, 640, 200, 40), (3860, 690, 280, 280))
    sp.stairs_gap(m, 2240, 820, "Walzwerk-Treppe", orient=S, H=36, rail_kind="rail")
    sp.funbox(m, 2560, 860, "Coil-Box", orient=S, L=180, H=24, kind="crate")
    sp.drop(m, 2960, 820, "Kühlbett", orient=S, L=220, H=44, plat="catwalk")
    sp.bank_channel(m, 3240, 980, "Kühlrinne", orient=E, L=600, gapw=160, H=30, waves=2)
    sp.quarter_wall(m, WD - 16 - 194, 1000, "Walzwerk-Quarter", orient=W, L=620, H=48, mat="steel")
    sp.rail_garden(m, 2240, 1340, "Walzwerk", orient=S, L=460, mat="steel")
    sp.kicker_gap(m, 2780, 1320, "Brammen-Kicker", orient=E, w=110, dist=160, over="cones")
    sp.ledge_plaza(m, 3240, 1380, 520, 300, "Werkshof", variant=1, surface="concrete")

    # ===== Erzbahnhof (Südwest, x 16–1300) =====
    m.zone(16, 1850, 1268, 850, "gravel")
    for y in (2000, 2040, 2300, 2340):
        m.paint(16, y, 1268, 3, "#7a7068")
    m.rail(30, 2020, 1240, 0, 6, "rail", "Erzgleis")
    m.rail(30, 2320, 1240, 0, 6, "rail", "Erzgleis")
    sp.claim(m, 16, 2000, 1268, 50, "Gleis"); sp.claim(m, 16, 2300, 1268, 50, "Gleis")
    sp.claim(m, 60, 2080, 1200, 110, "Erzwagen")
    m.ramp(60, 2090, 70, 90, 32, E, "bank", mat="steel", tag="Erzwagen-Rampe")
    for k in range(4):
        x = 130 + k * 280
        m.box(x, 2090, 220, 90, 32, "train", tag="Erzwagen")
        if k < 3:
            m.gap("Erzwagen-Hüpfer", 450, (x + 160, 2090, 60, 90), (x + 280, 2090, 220, 90))
    sp.kicker_gap(m, 60, 2380, "Gleis-Kicker", orient=E, w=110, dist=150)
    sp.funbox(m, 480, 2380, "Erz-Box", orient=S, L=160, H=24, kind="crate")

    # ===== Verladung (Südost, x 3200–4484) =====
    m.zone(3216, 1850, 1268, 760, "concrete")
    sp.platform_transfer(m, 3260, 1880, "Verlade-Transfer", orient=E, w=160, gapl=120, H=32, plat="deck", mat="steel")
    sp.spine(m, 3780, 1870, "Verlade-Spine", orient=S, L=220, H=30, mat="steel")
    sp.funbox(m, 3260, 2120, "Kisten-Box", orient=S, L=180, H=22, kind="crate")
    sp.manual_pads(m, 3260, 2380, "Verlade-Pads", n=3, orient=E)

    # Möbel, Deko, Licht
    GI = [("decor", "barrel"), ("decor", "barrel"), ("box", "crate", 40, 40, 18, "Kiste"), ("decor", "cone"),
          ("box", "container", 160, 60, 40, "Container"), ("decor", "forklift")]
    m.decor(1600, 480, "crane"); m.decor(2600, 1290, "crane")
    # Auffüllen: viele zusätzliche Spots in alle freien Flächen
    import highlights as HL
    HL.place(m, "giesserei", [(16, 16, 2216, 1840), (2216, 16, 4484, 1840), (16, 1850, 1300, 3134), (3200, 1850, 4484, 3134)], alt=(OFF[0], OFF[1], W0, H0))
    K = {'mat': 'steel', 'wood': 'steel', 'box': 'crate', 'plat': 'deck', 'table': 'crate', 'planter': 'crate', 'deck': 'deck'}
    sp.autofill3(m, 16, 16, 2216, 1840, "Schrott", seed=870, kit=K)
    sp.autofill3(m, 2216, 16, 4484, 1840, "Walzwerk", seed=871, kit=K)
    sp.autofill3(m, 16, 1850, 1300, 3134, "Erzbahnhof", seed=872, kit=K)
    sp.autofill3(m, 3200, 1850, 4484, 3134, "Verladung", seed=873, kit=K)
    sp.scatter(m, 700, 16, 2200, 1820, 16, GI, seed=71)
    sp.scatter(m, 2216, 16, 4480, 1820, 14, GI, seed=72)
    sp.scatter(m, 16, 1850, 1290, 2700, 8, GI, seed=73)
    sp.scatter(m, 3216, 1850, 4480, 2600, 8, GI, seed=74)
    rnd = random.Random(9)
    for (x0, y0, x1, y1) in [(40, 40, 2190, 1800), (2230, 40, 4470, 1800), (40, 1860, 1280, 2690), (3230, 1860, 4470, 2590)]:
        for y in range(y0 + 120, y1, 380):
            for x in range(x0 + 120, x1, 420):
                m.light(x + rnd.randint(-60, 60), y + rnd.randint(-50, 50), 180, "#ffcf8a" if rnd.random() < 0.7 else "#ff9a4a")
    m.decal(1200, 1600, "graffiti", text="SCHROTT", color=1, scale_px=3, length=140)
    m.decal(3000, 1700, "graffiti", text="WALZWERK", color=0, scale_px=3, length=160)


if __name__ == "__main__":
    build()
