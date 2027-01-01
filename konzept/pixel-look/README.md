# Neuer Pixel-Look: Konzeptphase

**Stand 01.01.2027: Look entschieden (Nr. 4 Modern), Probe mit Kai ist im Spiel.** Ob es so weitergeht, entscheidet Ercan nach dem Anspielen.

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

## Probe mit Kai (im Spiel)
- **Was:** 96 gezeichnete Sprites (12 Posen × 8 Ansichten): Fahren, 4 × Anschieben, Aufladen, Absprung, Beine angezogen,
  Kick, Flip, Fallen, Landen. Rund 62 px hoch, Raster 104 × 112, Anker (52, 88).
- **Dateien:** `godot/assets/art/kai_modern.png` (Atlas mit Farbnummern: Rotwert / 7 = Nummer, 32 = Kontur),
  `godot/scripts/game/pixel_skater.gd` (Zustand → Pose/Ansicht, Board, Outfit-Farben), eingehängt in `rig_canvas.gd`.
- **Board:** wird weiter aus der Board-Stellung des Skeletts gezeichnet, mit Deck, Achsen und Rollen in echten Pixeln.
  Darum laufen alle 32 Flips schon jetzt mit passender Board-Drehung.
- **Notlösung:** Grabs, Grinds, Manuals, Lip-Tricks und Stürze haben noch keine eigenen Bilder und nutzen die nächstliegende Pose.
  Zu Fuß (Zustand `walk`) wird noch die alte Figur gezeichnet.
- **Umschalten:** Optionen → „Kai im neuen Look (Probe)“ (`Save.d.px_look`).
- **Test:** `--pxtest <Ordner>` nimmt alle 8 Richtungen auf, `--pxtest <Ordner> 0 menu` die Menüs.

### So entstehen die Sprites (`probe/`)
1. `posen.py` rendert je Pose eine Gliederpuppe aus 8 Richtungen (`posen/`), gleiche Projektion wie im Spiel (Tiefe × 0,75).
2. Canva „Bild erzeugen“ mit zwei Vorlagen: der Posenbogen und das Figurenblatt Modern (MAHfXF2gq8Q).
   Auftrag: Puppe durch Kai ersetzen, Anordnung, Pose und Blickrichtung exakt behalten, kein Board. Ergebnis: `gemalt/`.
   Seiten 15–26 der Canva-Arbeitsdatei DAHfXBpeSDo (Reihenfolge wie in `posen.POSE`).
3. `bauen.py` richtet die Figuren auf die Puppe aus (Füße zählen am meisten).
4. `sprites.py` rastert mit festen Farbstufen je Werkstoff, setzt Kontur und Augen → `kai_index.png` (ins Spiel kopieren) und `kai.png`.

Neue Pose = Eintrag in `posen.py`, ein Canva-Bild, Schritte 3 und 4. Neuer Skater = Figurenblatt austauschen, Farbzuordnung in `classify` anpassen.

## Nächste Schritte
1. Rückmeldung von Ercan zur Probe abwarten (Größe, Tempo der Bewegungen, Gesicht).
2. Eigene Posen für Grabs (25), Grinds, Manuals, Lips, Stürze, Gehen.
3. Mila, Theo, Yuki, Bruno.
4. Level-Grafik an den Look anpassen.
