# Neuer Pixel-Look: Konzeptphase

**Stand 01.01.2027: Look entschieden (Nr. 4 Modern), Kai ist komplett: jeder Trick hat eine eigene Haltung.** Mila, Theo, Yuki und Bruno kommen erst nach Ercans Rückmeldung.

Auftrag: Die jetzige Grafik, vor allem die Skater, gefällt nicht mehr. Ziel ist echte 2D-Pixel-Art mit sehr vielen
Sprites für alle Tricks und Ansichten. Zuerst wird nur der Look festgelegt.

Board mit allen Looks: https://claude.ai/artifact/Bbb2MpkE3gLhmhHWciHiGk (Artefakt „Concrete Combo – Pixel-Art-Looks“, privat)

| Nr. | Look | Kennzeichen | Spritehöhe | Farben | Canva-ID Figuren | Canva-ID Szene |
|---|---|---|---|---|---|---|
| 1 | Kompakt | großer Kopf, dunkelblaue Kontur | 48 px | 22 | MAHfXIg7xP8 | MAHfXAURJq0 |
| 2 | Graffiti | schwarze Kontur, weißer Sticker-Rand, Neon | 64 px | 24 | MAHfXBHjK_8 | MAHfXDkIL3Y |
| 3 | Cartoon | lange Arme und Beine, riesige Schuhe | 64 px | 20 | MAHfXKXBYtM | MAHfXKqEy-I |
| 4 | Modern | erwachsene Proportionen, warmes Licht | 64 px | 24 | MAHfXF2gq8Q | MAHfXDY-Jgk |
| 5 | Mini | ohne Kontur, doppelt so große Pixel | 24 px | 14 | MAHfXOtPOAk | MAHfXHpZHJU |
| 6 | Zine | sieben Farben, Punktraster | 64 px | 7 | MAHfXBk5Qxk | MAHfXBnXsfY |
| 7 | Arcade | nur Figurenbild | – | – | MAHfXKtnr6s | – |
| 8 | Anime | nur Figurenbild | – | – | MAHfXPFuvC8 | – |

## Ordner
- `bilder/` – Konzeptbilder (KI-generiert mit Canva; keine Sprites, kein sauberes Pixelraster). `_blatt` = Figuren, `_szene` = Level.
- `sprites/` – je Look vier echte Sprites in Originalgröße (push, ollie, grind, carve): festes Raster, feste Palette, harte Kanten.
- `vergleich/` – Kai auf dem jetzigen Spielboden, Fenster 1280 × 720 (`tile_heute.png` = jetziger Skater).
- `sprite.py` – Umrechnung Konzeptbild → Sprite. Erwartet die Bilder in `src/<look>_kai.png` / `_mila.png`
  (Ausschnitte der Figuren); die liegen nicht im Repo, lassen sich aus `bilder/<look>_blatt.jpg` neu schneiden.

Die Sprites sind Rohlinge: vor dem Einbau Pixel von Hand säubern (Augen, Hände, Board).

## Umfang danach
97 Tricks in `godot/scripts/game/trick_anims.gd` (32 Flips, 25 Grabs, 22 Grinds, 18 Lips) × Ansichten × Einzelbilder × 5 Skater.
Outfits über Palettentausch. Spielfenster 640 × 360, jetzige Skaterbilder rund 48 px hoch.

## Kai im Spiel
- **Was:** 7.808 Einzelbilder (488 Haltungen × 16 Ansichten), rund 62 px hoch: 102 Posen + Zwischenbilder. 12 Fahr-Posen und 40 Trick-Posen
  sind gemalt, der Rest ist daraus abgeleitet (Strecken beim langen Halten `_t`, Balance-Schwanken `_w`, verwandte Tricks).
- **Verlauf:** 96 Bilder → „sehr hakelig, doppelt so viele Bilder“ → 1.248 Bilder → „alle Tricks, überspitzter und cooler, damit man direkt
  sieht, um welchen Trick es sich handelt, und Steuerung flüssiger“ → diese Fassung (alles 01.01.2027).
- **Dateien:** `godot/assets/art/kai_modern_0..5.bin` (WebP verlustfrei, Graustufe = Farbnummer + 1, +64 = Bildpunkt liegt vor dem Board;
  Endung `.bin`, damit Godot sie nicht importiert, dafür `include_filter="*.bin"` in allen Export-Vorlagen), `kai_modern.json`
  (Posen, Wege, `box` = Seite/x/y/b/h/Versatz je Bild, `brd` = Board-Lage je Haltung, `blick`), `godot/scripts/game/pixel_skater.gd`, eingehängt in `rig_canvas.gd`.
- **Ablauf:** Die Haltungen bilden ein Wegenetz. `_pick` sagt, wo die Figur sein soll (`_on("pop","kick",0.4)`), `_walk` läuft auf dem
  kürzesten Weg dorthin. Nie direkt auf eine Pose springen, sonst ruckelt es wieder. Fehlt ein Übergang, in `wege.py` ergänzen.
- **Welcher Trick welche Pose zeigt:** Tabellen `FLIPP`, `GRABP`, `GRINDP`, `LIPP` oben in `pixel_skater.gd`.
- **Board:** gehört zur Haltung (`brd`: Mitte f/s/u + yaw/pitch/roll) und wird zwischen hintere und vordere Körperhälfte gezeichnet. Nur bei
  Flips kommt die Drehung aus dem Skelett (TrickAnims); Ausnahme Impossible: wickelt sich eng um den hinteren Fuß.
- **Erkennbarkeit:** Bei Grabs dreht sich die Figur so ein, dass Board und Griff zu sehen sind (`blick`, aus `blick.py`; der Method am weitesten, damit man immer die Unterseite des Boards sieht). Quer-Slides stehen bewusst
  nur rund 65° statt 90° quer. Flips ziehen einen Schweif, das Griptape hat einen farbigen Rand, der Trickname springt über dem Kopf auf
  (abschaltbar: Optionen → Barrierefreiheit → „Trickname über dem Skater“, `Save.d.trick_tag`).
- **Noch alt:** zu Fuß (Zustand `walk`) wird die alte Figur gezeichnet.
- **Umschalten:** Optionen → „Kai im neuen Look (Probe)“ (`Save.d.px_look`).

### Steuerung (gleiche Runde)
Lenken über Drehgeschwindigkeit statt fester Schritte, Entlanggleiten an Wänden, Flips und Drehungen werden vor der Landung zu Ende geführt
(Normal: bis ein Flip 36 Bilder nach dem Absprung), weiches Herangleiten an Rails (`vis_off`), kurze Zeitlupe statt Standbild, geglättete Kamera,
größere Eingabepuffer. Messen: `--headless --fixed-fps 60 -- --steuertest`.
| Messung (Normal) | vorher | nachher |
|---|---|---|
| Kehrtwende | 0,70 s | 0,60 s |
| Ruck beim Einlenken | 3,9° je Bild | 1,2° je Bild |
| Tempo nach Wand 45° / 70° (von 200) | 135 / 75 | 171 / 153 |
| letzter sicherer Kickflip nach Absprung | Bild 28 | Bild 36 |
| Drehung losgelassen bei 30° bis 330° | 4 von 11 Stürze | 0 |
| Sprung auf die Rail, größter Ruck | 16,7 px | 8,5 px |

### Ansehen und prüfen
- `--trickshow <Ordner> [ids] [Richtung 0–7] [--voll]` führt Tricks im echten Level vor und speichert jedes Bild; `probe/streifen.py` macht daraus Bilderreihen, `probe/film3.py` ein Video mit Namen.
  Sonder-ids: manual, nosemanual, sturz, sturz_hart, sturz_sitz, jubel, spin, wallride.
- `--pxtest <Ordner>` nimmt alle 8 Richtungen und eine Kurvenfahrt auf, `--pxtest <Ordner> 0 menu` die Menüs.

### So entstehen die Sprites (`probe/`)
1. `posen.py` (Fahr-Posen) und `tricks.py` (Trick-Posen) beschreiben eine Gliederpuppe; `vorschau.py` zeigt sie, die Vorlagen liegen in `posen/`
   (Tricks: `t_*.jpg`, ein Bogen mit allen 16 Ansichten, 1920 × 2400).
2. Canva „Bild erzeugen“ mit zwei Vorlagen: der Posenbogen und der gemalte Bogen „ride“ (MAHfXlwUK7k, damit die Figur gleich bleibt).
   Auftrag: Puppe durch Kai ersetzen, Anordnung, Pose und Blickrichtung exakt behalten, kein Board. Ergebnis: `gemalt/`.
   Canva-Arbeitsdatei DAHfXBpeSDo: Seiten 15–40 Fahr-Posen, 41–60 Trick-Posen (je Seite zwei Bögen).
3. `zwischen.py align` bzw. `zwischen.py align4` legt jede Zeichnung auf die Puppe (`align16.json`, `align4.json`).
4. `zwischen.py` erzeugt alle Bilder (rund 25 Minuten mit zwei Prozessen): Für ein Zwischenbild wird die gemalte Figur Glied für Glied in die
   Zwischenhaltung bewegt und dann gerastert (feste Farbstufen, Kontur, Augen, Maske „vor dem Board“). `test4.py` zeigt einzelne Bilder mit Board.
5. `blick.py` schreibt `blick.json`, `packen.py` die `.bin`-Seiten und `kai_modern.json`; alles nach `godot/assets/art/` kopieren.

Neue Pose = Eintrag in `tricks.py` und `wege.py`, ein Canva-Bild, Schritte 3 bis 5. Neuer Skater = Figurenblatt austauschen, Farbzuordnung in
`classify` anpassen, alle 52 Bögen neu malen lassen.

## Nächste Schritte
1. Rückmeldung von Ercan zu Tricks und Steuerung abwarten.
2. Gehen zu Fuß für Kai.
3. Mila, Theo, Yuki, Bruno.
4. Level-Grafik an den Look anpassen.
