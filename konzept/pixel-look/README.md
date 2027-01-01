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
- **Was:** 1.248 Einzelbilder (78 Haltungen × 16 Ansichten), rund 62 px hoch. 12 gemalte Schlüsselposen, 3 Nebenposen
  (Mitfedern, Armrudern), 63 Zwischenbilder für 22 Übergänge. Erste Fassung waren 96 Bilder (12 × 8); Ercan fand sie
  „sehr hakelig“ und wollte doppelt so viele Bilder (01.01.2027).
- **Dateien:** `godot/assets/art/kai_modern.png` (Atlas mit Farbnummern: Rotwert / 7 = Nummer, 32 = Kontur, 2048 breit),
  `kai_modern.json` (Posen, Wege, je Bild x/y/b/h/Versatz), `godot/scripts/game/pixel_skater.gd`, eingehängt in `rig_canvas.gd`.
- **Ablauf:** Die Haltungen bilden ein Wegenetz. `_pick` sagt, wo die Figur sein soll (`_on("pop","kick",0.4)`), `_walk` läuft auf dem
  kürzesten Weg dorthin. Nie direkt auf eine Pose springen, sonst ruckelt es wieder. Fehlt ein Übergang, in `wege.py` ergänzen.
- **Board:** wird weiter aus der Board-Stellung des Skeletts gezeichnet, darum laufen alle 32 Flips mit passender Drehung.
- **Notlösung:** Grabs, Grinds, Manuals, Lip-Tricks und Stürze haben noch keine eigenen Bilder und nutzen die nächstliegende Pose.
  Zu Fuß (Zustand `walk`) wird noch die alte Figur gezeichnet.
- **Umschalten:** Optionen → „Kai im neuen Look (Probe)“ (`Save.d.px_look`).
- **Test:** `--pxtest <Ordner>` nimmt alle 8 Richtungen und eine Kurvenfahrt auf (je Spielbild ein Ausschnitt + `log.txt` mit gezeigtem Bild),
  `film2.py` macht daraus ein Video. `--pxtest <Ordner> 0 menu` zeigt die Menüs.

### So entstehen die Sprites (`probe/`)
1. `posen.py` rendert je Pose eine Gliederpuppe aus 16 Richtungen (`posen/`, `_b` = die acht Zwischen-Ansichten).
2. Canva „Bild erzeugen“ mit zwei Vorlagen: der Posenbogen und der gemalte Bogen „ride“ (MAHfXlwUK7k, damit die Figur gleich bleibt).
   Auftrag: Puppe durch Kai ersetzen, Anordnung, Pose und Blickrichtung exakt behalten, kein Board. Ergebnis: `gemalt/`.
   Canva-Arbeitsdatei DAHfXBpeSDo, Seiten 15–26 (erste acht Ansichten) und 27–40 (`_b`, dazu `push1_neu`, `flip_neu`, die die alten ersetzen).
3. `zwischen.py align` legt Kopf und Füße jeder Zeichnung auf die Puppe (`align16.json`).
4. `zwischen.py` erzeugt alle Bilder: Für ein Zwischenbild wird die gemalte Figur Glied für Glied in die Zwischenhaltung bewegt und dann
   gerastert (feste Farbstufen, Kontur, Augen). Dauer rund 3 Minuten. `reihe.py` zeigt Übergänge als Bilderreihe.
5. `packen.py` schreibt `kai_modern.png` und `kai_modern.json`, beide nach `godot/assets/art/` kopieren.

Neue Pose = Eintrag in `posen.py` und `wege.py`, zwei Canva-Bilder, Schritte 3 bis 5. Neuer Skater = Figurenblatt austauschen, Farbzuordnung in `classify` anpassen.

## Nächste Schritte
1. Rückmeldung von Ercan zur flüssigen Fassung abwarten.
2. Eigene Posen für Grabs (25), Grinds, Manuals, Lips, Stürze, Gehen.
3. Mila, Theo, Yuki, Bruno.
4. Level-Grafik an den Look anpassen.
