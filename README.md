# Concrete Combo

Top-Down-Pixel-Skateboardspiel, gebaut mit der **Godot Engine 4.7** und als Web-Version (HTML5/WebAssembly) spielbar.

**Spielen:** https://ercan1987.github.io/concrete-combo/

## Inhalt
- Ein eigener Skater aus dem Baukasten „Mein Skater“: männlich oder weiblich, Gesicht, Frisur, Bart, Mütze, Brille, Kleidung, Muster, Farben, Rückenteile; 5 Fahrstile, Boards
- 10 Level (stark erweitert) mit je über 20 Zielen, Geld und Freischaltungen
- Über 90 Tricks (Flips, Grabs, Grinds, Lip Tricks, Specials) – im Shop kaufen und im Trickset auf Tasten legen
- 3 Schwierigkeitsstufen (Einsteiger / Normal / Profi)
- Jukebox mit 10 Tracks (je ca. 3 Min, 3 Sek Pause dazwischen)
- Steuerung: Tastatur, Gamepad und Touch (Analog-Joystick + Buttons)
- Prozedurale Pixel-Skater: alle 8 Blickrichtungen, eigene Pose für jeden Flip, Grab, Grind und Lip Trick, Push-, Lande- und Sturz-Animationen
- Effekte: Perfekte Landung, Hitstop, Kamera-Kick, Schockwellen, Speed-Lines, Konfetti
- Tages-Challenge (für alle gleich, mit Online-Bestenliste und Ghost des Tagesbesten)
- Spielmodi: Combo-Jagd, Graffiti, Checkpoint-Rennen – mit eigenem Ghost
- Skater-Level mit XP, 31 Erfolge, 4 Sponsoren mit Aufträgen und Sponsor-Boards
- Lebendige Level: Passanten (Hürdenlauf!), Gold-Kanten, doppelte Punkte, Geldregen
- **Highlights in jedem Level** (seit Dez. 2026, nach dem Vorbild von Depot 9): Fahrzeug mit Tore-Rennen (Golfwagen, Kart, Gabelstapler, Einkaufswagen, Rasenmäher, Schlitten), Kanonen mit Zielscheibe, Rohrpost-Stationen quer durchs Level, Trampoline, Turbo-Lüfter, Drehscheiben, Flipper-Bumper, Hau den Lukas, Zünder (Mondschwerkraft, Turbo, Feuerwerk, Geldregen), zerbrechliche Dinge und Tauben zum Aufscheuchen
- **Online** mit eigenen Räumen (bis 8 Spieler), Raumliste, Challenges mit Bereit-Check und Chat
- **Adventure-Modus**: großer Open-World-Flughafen mit startenden und landenden Flugzeugen, Geschäften, WCs, Bahnhof, Verkehr, Figuren und Aufträgen
- Vollbild-Button (auch Taste F)
- **Park-Editor im Spiel:** eigene Parks bauen, als Link teilen (`?park=CC1-…`), Probefahrt und Score-Lauf

## Adventure: CCX Flughafen (Open World)
Hauptmenü → **Adventure**. Ein großer Flughafen in drei Bereichen (Erdgeschoss 14 000 × 10 400 px):
- **Erdgeschoss / Vorfeld & Landseite** – Start- und Landebahn mit Befeuerung, Rollweg, Vorfeld mit 13 Positionen (Fluggastbrücken, Treppenwagen, Gepäckwagen), Tower, Hangar, Feuerwache, Fracht. **Flugzeuge landen, rollen zur Position, werden zurückgeschoben und starten.** Dazu Schlepper, Tankwagen, Catering, Follow-me. Terminal mit zwei Check-in-Hallen, Marktplatz mit vielen Geschäften und **Halfpipe**, Gepäckausgabe mit 6 Bändern, Autovermietung, mehreren WCs. Landseite mit Straßen und Verkehr, Taxis, Bussen, Bahnhof mit fahrendem Zug, Parkplatz, Parkhaus, Hotel, Tankstelle und **Skatepark mit Halfpipes**.
- **Obergeschoss** – Sicherheitskontrolle, Duty-Free-Mall, Food Court, Lounge, Crew-Lounge, WCs, Gates B1–B9, Skybar-Terrasse mit **Halfpipe**.
- **Parkdeck** – Dach des Parkhauses mit Halfpipe, Funbox, Quarterpipes, Rails, Treppen-Gap.

Wechsel per **Aufzug** (Stockwerk wählen), **Rolltreppe** und **Parkhaus-Rampe**. 17 Figuren, die man ansprechen kann (**Enter/E**, Handy: „Reden“), 21 Aufträge, 16 versteckte Bordkarten, viele Reisende mit Rollkoffern, Durchsagen, Anzeigetafeln. Minikarte rechts oben, **große Karte mit N** (Handy: Minikarte antippen), Zielpfeil, Auftragsbuch im Pausemenü. Der Spielstand wird automatisch gespeichert. Damit die riesige Karte flüssig bleibt, wird nur die Umgebung um den Spieler gezeichnet.

- Inhalte (Figuren, Texte, Quests, Fahrzeuge): `godot/scripts/adventure/airport_data.gd`
- Logik: `godot/scripts/adventure/adv.gd`, Oberfläche: `godot/scripts/ui/adv_ui.gd`
- Karten: `godot/scenes/adventure/*.tscn` – erzeugt mit `python3 tools/gen_airport.py`, danach im Godot-Editor frei bearbeitbar (Figuren = `SkateNPC`, Übergänge = `SkatePortal`, Spawnpunkte = Marker unter „Spawns“)

## Online: Räume, Challenges & Chat
Hauptmenü → **Online**:
- **Offene Räume** – Liste aller öffentlichen Räume (Name, Level, Modus, Spieler x/8). Antippen/Enter = beitreten.
- **Raum erstellen** – du bist Host: Name, Level, Modus (Free Skate, Highscore, Combo-Jagd, Graffiti, Checkpoint-Rennen), privat (nur per Code) oder öffentlich. Bis zu **8 Spieler**.
- **Mit Code beitreten** – 5-stelliger Raum-Code.
- **Schnell-Session** – Free Skate mit allen, die gerade im Level sind (bis 6).

Challenges: Alle außer dem Host drücken **Bereit**. Der Host kann erst starten, wenn **mindestens 2 Spieler** da und **alle bereit** sind. Dann laden alle dasselbe Level, Countdown 3-2-1, Live-Rangliste rechts oben, am Ende Ergebnisliste (Sieger +300 $). Der Host holt alle zurück in den Raum. Verlässt der Host den Raum, wird automatisch der nächste Spieler Host. Free-Skate-Sessions: Wer später kommt, steigt direkt ein.

- Mitspieler mit ihrem selbst gebauten Skater, Board, Namensschild und Trick-Animationen; Pfeile am Bildrand zeigen, wo die anderen sind.
- Chat: **Enter** oder **T** (Handy: Sprechblase). Filter für Schimpfwörter und Links, Stummschalten im Raum oder Pausemenü. Nichts wird gespeichert.
- Technik: Supabase Realtime (Presence + Broadcast) direkt aus Godot (`scripts/autoload/mp.gd`, Oberfläche `scripts/ui/online_ui.gd`). Raumliste = Presence im Kanal `cc-lobby`. Gratis-Tarif: 200 Verbindungen, 100 Nachrichten/s, 2 Mio./Monat – die Senderate passt sich der Raumgröße an.
- Lokaler Test ohne Internet: `python3 tools/mock_realtime.py`, dann Instanzen mit `-- --mptest2=A` … `D --mp=ws://127.0.0.1:8765`.

## Park-Editor
Hauptmenü → **Park-Editor**. Unten wählst du das Bauteil, oben gehts zu Testen und Menü.

| Taste | Aktion |
|---|---|
| Maus / Pfeile / WASD | Cursor bewegen (Maus am Rand schiebt die Ansicht) |
| Linksklick / Leertaste | Bauteil setzen |
| Rechtsklick / Entf / Backspace | Bauteil unter dem Cursor löschen |
| Q / E (oder J / K) | Bauteil wechseln |
| R (oder L) | Drehen |
| + / − | Länge ändern |
| T | Probefahrt |
| C / V | Link kopieren / Code laden |
| Esc | Editor-Menü (Theme, Größe, Name, Teilen, Laden, Leeren) |

Auf dem Handy: einmal tippen setzt den Cursor, nochmal tippen setzt das Teil. Der Park wird automatisch gespeichert.

## Steuerung
Nach einer Landung rückwärts (Fakie) dreht sich der Skater automatisch wieder nach vorne – mit laufender Combo gibt das einen „Revert“.

| Taste | Gamepad | Aktion |
|---|---|---|
| Pfeile / WASD | Stick / Steuerkreuz | fahren & lenken |
| Leertaste | A | Ollie |
| J / K / L (+ Richtung) | X / Y / B | Flip / Grab (halten) / Grind & Lip |
| ← → in der Luft | | Drehen (loslassen = Drehung wird sauber zu Ende gebracht) |
| Flip/Grab beim Ollie-Laden | | wird beim Absprung ausgeführt; zweiter Druck in der Luft = Trick anhängen |
| ↑↓ oder ↓↑ schnell | | Manual / Nose Manual |
| Special-Balken voll | | J J · K K · L L = Special-Tricks |
| P / Esc | Start | Pause & Ziele |
| N | | große Karte (Adventure) |
| M / R | | Ton aus / Neustart |

## Im Godot-Editor bearbeiten
1. **Godot 4.7** von https://godotengine.org/download herunterladen (Standard-Version, nicht .NET).
2. Dieses Repository herunterladen (grüner Button „Code" → „Download ZIP" oder per GitHub Desktop klonen).
3. In Godot „Importieren" → den Ordner `godot/` wählen → `project.godot` öffnen.
4. **F5** startet das ganze Spiel. Eine Level-Szene öffnen und **F6** drücken startet direkt dieses Level.

### Level bauen
Die Level liegen in `godot/scenes/levels/`. Jedes Teil ist ein eigener Node und wird im Editor sofort gezeichnet:

| Node | Was es ist | Wichtige Eigenschaften |
|---|---|---|
| `SkateRamp` | Quarterpipe, Bank, Kicker, Treppe | `size`, `dir` (N/W/E), `height`, `kind` |
| `SkateBox` | Kante, Kiste, Plattform, Auto, Container … | `size`, `height`, `kind`, `tag`, `ledge` |
| `SkateRail` | Rail, Rohr, Baumstamm | `end`, `height`, `kind`, `tag` |
| `SkateZone` | Bodenfläche (Gras, Eis, Wasser, Lava …) | `size`, `surface` |
| `SkateDecor` | Bäume, Laternen, Fässer, Neonschilder … | `kind`, `variant`, `text` |
| `SkateLight` | Lichtkegel | `radius`, `color` |
| `SkatePaint` / `SkateDecal` | Markierungen, Graffiti, Gitter … | |
| `SkatePickup` | G-R-I-N-D-Buchstaben, Sammelobjekte, goldenes Kugellager | `kind`, `letter`, `z` (Höhe) |
| `SkateGap` | Gap mit Absprung- und Landefläche | `takeoff`, `landing`, `points`, `both_ways` |

- Neues Teil: Rechtsklick auf `Objects` (bzw. `Ramps`, `Ground`) → „Child Node hinzufügen" → z. B. `SkateBox` suchen.
- Teile verschieben: in der Szene auswählen und ziehen, oder `position` im Inspektor ändern.
- Startpunkt: Node `Start` (Position + Drehung).
- Ziele: im Level-Node unter „Ziele" (`SkateGoal`-Einträge: Typ, Wert, Tag, Text, Belohnung).
- Wasser, Lava und Abgrund (`void`) sind gefährlich – dort stürzt man und startet neu.
- Neues Level: eine vorhandene Level-Szene duplizieren, umbauen und in `godot/scripts/autoload/data.gd` bei `LEVELS` eintragen.

### Highlights (Gimmicks)
- Knoten `SkateGimmick` (`godot/scripts/level/gimmick.gd`, zeichnet sich selbst): `kind` = tramp, fan, spin, bumper, smash, birds, bell, fuse, tube, cannon, car; dazu `size`, `param` (z. B. Fahrzeugart, Zünder-Ereignis, Lüfterhöhe), `dir`, `target` (Ziel der Rohrpost), `label`.
- Logik: `godot/scripts/game/gimmicks.gd` (Fahrten setzen den Spieler in den Zustand `ride`).
- Verteilung in den Leveln: `tools/highlights.py`, aufgerufen in jedem `tools/gen_<level>.py` vor dem Auffüllen.
- Rennstrecken werden vorberechnet: `Godot --headless --path godot -- --courses` schreibt `godot/scripts/game/courses_data.gd` (nach jeder Level-Änderung neu ausführen; sonst rechnet das Spiel die Strecke beim ersten Einsteigen selbst, das dauert ein paar Sekunden).
- Test: `Godot --headless --path godot --fixed-fps 60 -- --gimtest [level] [art]` probiert jedes Objekt aus und fährt das Rennen mit einem Autopiloten ab.
- Geräusche: `python3 tools/sfx_gim.py`, englische Texte: `tools/i18n_gim.py` (danach `python3 tools/i18n_en.py`).

### Weitere Stellen
- **Tricks, Preise, Skater, Boards, Schwierigkeit:** `godot/scripts/autoload/data.gd`
- **Musik:** `.ogg`-Dateien in `godot/assets/music/` legen und in `data.gd` bei `TRACKS` eintragen
- **Skater-Grafik und Baukasten:** `godot/scripts/figur/look.gd`, `godot/assets/figur/` – Anleitung in `konzept/pixel-look/README.md`, Abschnitt „Baukasten“ (`skater_atlas.png` zeichnet nur noch Passanten)
- **Bodentexturen:** `godot/assets/art/materials/*.png` (kachelbar, frei übermalbar)
- **Physik & Tricklogik:** `godot/scripts/game/game.gd`, Menüs & HUD: `godot/scripts/ui/ui.gd`

## Veröffentlichen
Wird etwas im Ordner `godot/` geändert und auf GitHub hochgeladen, baut **GitHub Actions** die Web-Version automatisch neu
(`.github/workflows/web-build.yml`) und legt sie im Hauptordner ab. GitHub Pages zeigt sie dann unter der Spiel-Adresse an.

Manuell geht es auch: in Godot „Projekt → Exportieren → Web" mit Ziel `build/index.html`, danach die `index.*`-Dateien in den Hauptordner kopieren.

## Ordner
- `godot/` – Godot-Projekt (Quellcode, Szenen, Grafiken, Musik)
- `index.*` – exportierte Web-Version (wird automatisch erzeugt)
- `tools/` – Hilfsskripte (Level-Generatoren, Musik/Sounds aus der eigenen Synth-Engine in `tools/synth/` rendern, Bodentexturen erzeugen)
- `konzept/pixel-look/` – neuer 2D-Pixel-Look „Modern“: Stand, Konzeptbilder und Herstellung der Sprites, siehe README dort

## Ranglisten & Cloud-Spielstand
- Ergebnisse werden über die Server-Funktion `submit_score` eingetragen (Supabase). Sie prüft Obergrenzen je Modus, Mindest-Laufzeit, Punkte pro Sekunde und begrenzt auf einen Eintrag alle 20 s bzw. 80 pro Tag. Direktes Schreiben in die Tabelle ist gesperrt.
- Jeder Spieler hat eine anonyme Kennung und einen geheimen **Übertragungscode** (Optionen → Cloud-Spielstand). Damit lässt sich der Spielstand online sichern (`save_put`) und auf einem anderen Gerät laden (`save_get`).

### Datenbank
Supabase-Projekt **„games“** (Organisation „Games“, früher „concrete-combo“; Adresse und Schlüssel sind gleich geblieben). Seit 24.12.2026 hat jedes Spiel dort einen eigenen Bereich:
- Schema `concrete_combo`: `scores`, `players`, `saves`, `play_events`, `parks`, `park_likes`
- Schema `lumora_saga`: Tabellen von Lumora Saga
- `public`: nur die Schnittstelle – Funktionen, die die Spiele aufrufen, und die lesbare Ansicht `scores`. Neue Tabellen gehören immer in das Schema ihres Spiels.
- Crew Brawl nutzt nur die Live-Verbindung (Realtime, Kanäle `cb-…`; Concrete Combo: `cc-…`) und hat keine Tabellen.

## Lizenzen
Alle Level, Figuren, Namen, Musik und Sounds sind eigene Inhalte. Fremd-Komponenten (Godot Engine, Schriften) und ihre Lizenzen: [LIZENZEN.md](LIZENZEN.md) – im Spiel unter **Optionen → Credits & Lizenzen**.
