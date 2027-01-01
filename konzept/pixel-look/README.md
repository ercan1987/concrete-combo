# Neuer Pixel-Look: Konzeptphase

**Stand 01.01.2027: Look entschieden: Nr. 4 Modern.** Als Nächstes folgt die Probe mit Kai (Rollen, Ollie, Kickflip in allen Ansichten).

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

## Nächste Schritte
1. Look (oder Mischung) auswählen lassen.
2. Probe mit einem Skater: Rollen, Ollie, Kickflip in allen Ansichten, im Spiel ansehen.
3. Erst danach die restlichen Tricks, Skater und die Level-Grafik.
