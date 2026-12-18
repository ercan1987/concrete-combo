class_name AirportData
extends RefCounted
## Inhalte des Adventure-Modus „CCX Flughafen“: Bereiche, Aufzüge, Figuren, Dialoge und Quests.
## Neue Quests: einfach unten in QUESTS ergänzen (Schritt-Typen siehe Adv.gd).

const AREAS := {
	"eg": {"name": "Erdgeschoss · Ankunft & Vorfeld", "scene": "res://scenes/adventure/airport_eg.tscn"},
	"og": {"name": "Obergeschoss · Abflug & Gates", "scene": "res://scenes/adventure/airport_og.tscn"},
	"deck": {"name": "Parkhaus · Dach", "scene": "res://scenes/adventure/airport_deck.tscn"},
}

## Aufzug-Gruppen: Stockwerke [Bereich, Spawn, Anzeige]
const ELEVATORS := {
	"main": [["deck", "lift_deck", "Parkdeck (Dach)"], ["og", "lift_og", "OG · Abflug, Shops & Gates"], ["eg", "lift_eg", "EG · Terminal (Marktplatz)"], ["eg", "lift_garage", "EG · Parkhaus & Bahnhof"]],
}

## Figuren: Name, Rolle, Bereich + Position (für Wegweiser), Aussehen, Smalltalk
const NPCS := {
	"lena": {"name": "Lena", "role": "Info-Schalter", "area": "eg",
		"look": {"ci": 1, "hair": [90, 60, 40], "style": "bob", "jacket": [40, 70, 140], "shirt": [240, 240, 250], "pants": [40, 46, 70], "acc": [230, 180, 60]},
		"chat": ["Willkommen am CCX! Wenn du Hilfe brauchst – ich bin hier.", "Die Rolltreppe in der Mitte bringt dich zum Abflug.", "Mit dem Aufzug im Osten kommst du aufs Parkdeck."]},
	"brandt": {"name": "Herr Brandt", "role": "Gepäckermittlung", "area": "eg",
		"look": {"ci": 2, "hair": [120, 120, 130], "style": "short", "skin": [214, 170, 140], "jacket": [70, 70, 80], "shirt": [200, 220, 240], "pants": [50, 50, 60], "acc": [140, 40, 50], "k": 1.05},
		"chat": ["Jeden Tag verschwinden hier Koffer. Jeden. Tag.", "Wenn's ums Gepäck geht, bin ich Ihr Mann."]},
	"timo": {"name": "Timo", "role": "Kind", "area": "eg",
		"look": {"ci": 0, "hair": [230, 180, 60], "style": "spiky", "jacket": [220, 80, 60], "shirt": [250, 230, 120], "pants": [60, 90, 160], "acc": [60, 200, 120], "k": 0.82},
		"chat": ["Mama sagt, ich darf nicht aufs Gepäckband. Aber DU darfst!", "Wenn ich groß bin, werde ich Skater. Oder Pilot. Oder beides."]},
	"okafor": {"name": "Frau Okafor", "role": "Passagierin", "area": "eg",
		"look": {"ci": 2, "hair": [30, 24, 30], "style": "bob", "skin": [150, 100, 70], "jacket": [160, 60, 120], "shirt": [250, 240, 230], "pants": [40, 40, 60], "acc": [240, 200, 80]},
		"chat": ["Ich glaube, ich bin heute noch ein bisschen gestresst.", "Danke nochmal für vorhin!"]},
	"jonas": {"name": "Jonas", "role": "Vorfeld-Lotse", "area": "eg",
		"look": {"ci": 3, "hair": [60, 40, 30], "style": "cap", "jacket": [250, 150, 30], "shirt": [250, 250, 250], "pants": [50, 60, 80], "acc": [250, 150, 30]},
		"chat": ["Gehörschutz auf! Hier draußen ist es laut.", "Die Flieger rollen erst später – das Vorfeld gehört dir."]},
	"wendt": {"name": "Kapitänin Wendt", "role": "Pilotin", "area": "eg",
		"look": {"ci": 1, "hair": [200, 160, 90], "style": "long", "jacket": [30, 40, 80], "shirt": [250, 250, 255], "pants": [30, 40, 80], "acc": [230, 190, 70]},
		"chat": ["Abflug in zwei Stunden. Noch genug Zeit für einen Kaffee.", "Von oben sieht der Flughafen aus wie ein riesiger Skatepark."]},
	"guel": {"name": "Gül", "role": "Reinigung", "area": "eg",
		"look": {"ci": 4, "hair": [50, 30, 30], "style": "bob", "skin": [220, 170, 130], "jacket": [60, 130, 170], "shirt": [230, 240, 250], "pants": [60, 130, 170], "acc": [240, 220, 60]},
		"chat": ["Vorsicht, frisch gewischt!", "Ich hab schon Leute auf diesem Boden tanzen sehen. Aber skaten?"]},
	"sami": {"name": "Sami", "role": "Taxifahrer", "area": "eg",
		"look": {"ci": 2, "hair": [20, 20, 24], "style": "short", "skin": [180, 130, 90], "jacket": [230, 200, 60], "shirt": [40, 40, 50], "pants": [40, 40, 50], "acc": [230, 200, 60]},
		"chat": ["Taxi? Ach nee, du hast ja ein Board.", "Ich steh hier seit sechs Uhr früh."]},
	"berger": {"name": "Frau Berger", "role": "Gate B7", "area": "og",
		"look": {"ci": 1, "hair": [140, 60, 40], "style": "bob", "jacket": [120, 30, 50], "shirt": [250, 250, 250], "pants": [40, 30, 40], "acc": [230, 190, 80]},
		"chat": ["Gate B7, Flug CC 307 nach Lissabon. Boarding beginnt gleich.", "Bitte halten Sie Ihre Bordkarte bereit!"]},
	"kowalski": {"name": "Herr Kowalski", "role": "Sicherheit", "area": "og",
		"look": {"ci": 4, "hair": [70, 50, 40], "style": "cap", "jacket": [30, 30, 40], "shirt": [200, 200, 210], "pants": [30, 30, 40], "acc": [220, 60, 60], "k": 1.08},
		"chat": ["Flüssigkeiten bitte in den Beutel.", "Ich sehe alles. Auch deine Wheelies."]},
	"aylin": {"name": "Aylin", "role": "Duty Free", "area": "og",
		"look": {"ci": 1, "hair": [40, 30, 50], "style": "long", "jacket": [200, 60, 120], "shirt": [250, 230, 240], "pants": [40, 40, 60], "acc": [250, 210, 90]},
		"chat": ["Parfum? Schokolade? Oder einfach eine Combo?", "Die Ledges hier sind frisch poliert."]},
	"mira": {"name": "Mira", "role": "Fotografin", "area": "og",
		"look": {"ci": 3, "hair": [80, 200, 180], "style": "spiky", "jacket": [60, 60, 70], "shirt": [240, 120, 80], "pants": [70, 60, 50], "acc": [240, 120, 80]},
		"chat": ["Das Licht hier oben ist perfekt.", "Spring über den Gap, ich drück ab!"]},
	"rico": {"name": "Rico", "role": "Skater", "area": "deck",
		"look": {"ci": 0, "hair": [200, 60, 60], "style": "spiky", "jacket": [40, 120, 80], "shirt": [250, 250, 250], "pants": [60, 60, 70], "acc": [250, 200, 60], "board": true},
		"chat": ["Das Parkdeck ist der beste Spot der Stadt. Sag's keinem.", "Ich wohne quasi hier oben."]},
	"nele": {"name": "Nele", "role": "Café", "area": "eg",
		"look": {"ci": 1, "hair": [230, 140, 60], "style": "bob", "jacket": [90, 60, 40], "shirt": [250, 245, 235], "pants": [50, 40, 40], "acc": [200, 120, 60]},
		"chat": ["Kakao, Kaffee, Kekse – such dir was aus.", "Die Laufbänder sind meine Lieblingsstelle. Man steht und kommt trotzdem voran."]},
	"ben": {"name": "Ben", "role": "Planespotter", "area": "og",
		"look": {"ci": 3, "hair": [60, 50, 40], "style": "short", "jacket": [70, 110, 60], "shirt": [240, 200, 80], "pants": [80, 70, 60], "acc": [200, 60, 60]},
		"chat": ["Da! Ein A350! Oder … ein Vogel.", "Ich war schon auf 43 Flughäfen. Dieser hier hat die besten Kanten."]},
	"rico2": {"name": "Jule", "role": "Skaterin", "area": "eg",
		"look": {"ci": 1, "hair": [250, 200, 80], "style": "long", "jacket": [200, 60, 90], "shirt": [30, 30, 40], "pants": [60, 70, 110], "acc": [60, 220, 200], "board": true},
		"chat": ["Der Skatepark hinterm Hotel ist der beste am ganzen Flughafen.", "Wenn ein Zug vorbeifährt, wackelt die Halfpipe. Ehrlich."]},
	"ede": {"name": "Ede", "role": "Parkwächter", "area": "deck",
		"look": {"ci": 2, "hair": [180, 180, 180], "style": "cap", "skin": [230, 190, 160], "jacket": [80, 90, 60], "shirt": [220, 220, 200], "pants": [70, 70, 60], "acc": [60, 80, 60], "k": 1.02},
		"chat": ["Parken kostet. Skaten nicht. Noch nicht.", "Früher war hier oben nur Kies."]},
}

## Quests. Schritt-Typen:
##  talk {npc, lines}                       – mit jemandem reden
##  goto {area, pos, r}                     – an einen Ort fahren
##  collect {items: [[area, x, y], …]}      – Gegenstände einsammeln
##  grind {tag, secs}                       – an Kanten mit diesem Namen insgesamt X Sekunden grinden
##  combo {min, area, rect?}                – eine Combo mit mind. X Punkten landen (optional in einem Bereich)
##  manual {secs, area, rect}               – X Sekunden Manual am Stück im Bereich
##  air {min, area, rect?}                  – X Pixel hoch springen
##  gap {name}                              – einen Gap schaffen
##  score {min, secs, area}                 – X Punkte in Y Sekunden
##  race {area, pts, secs}                  – Checkpoints in Zeit abfahren
##  deliver {npc, secs, lines}              – zu jemandem bringen, mit Zeitlimit (secs 0 = ohne)
const QUESTS := {
	"welcome": {"name": "Willkommen am CCX", "giver": "lena",
		"intro": ["Hey, du bist neu hier, oder? Willkommen am CCX!", "Das Terminal ist riesig – und ehrlich gesagt ziemlich gut zum Skaten.", "Fahr doch mal rüber zur Check-in-Halle im Westen und grinde die Schalter. Keiner schaut hin, versprochen."],
		"steps": [
			{"t": "grind", "tag": "Check-in", "secs": 2.0, "text": "Grinde die Check-in-Schalter (2 Sek.)", "area": "eg", "pos": "checkin"},
			{"t": "talk", "npc": "lena", "text": "Zurück zu Lena", "lines": ["Ha! Das sah nach Spaß aus.", "Hier sind ein paar Leute, die Hilfe brauchen könnten – schau dich um. Wer ein „!“ über dem Kopf hat, hat einen Auftrag für dich."]}],
		"reward": {"cash": 150, "xp": 150}},
	"bags": {"name": "Verlorene Koffer", "giver": "brandt", "req": ["welcome"],
		"intro": ["Ach, ein Skater. Hören Sie, ich habe ein Problem.", "Fünf Koffer sind heute verschwunden. Einer liegt angeblich auf dem Vorfeld, einer oben bei den Gates, einer sogar auf dem Parkdeck!", "Sie sind schnell. Bringen Sie sie mir zurück?"],
		"steps": [
			{"t": "collect", "text": "Finde 5 verlorene Koffer", "items": "bags"},
			{"t": "talk", "npc": "brandt", "text": "Bring die Koffer zu Herrn Brandt", "lines": ["Alle fünf? Unglaublich.", "Wenn Sie mal einen Job suchen …"]}],
		"reward": {"cash": 600, "xp": 400}},
	"carousel": {"name": "Gepäckband-Grind", "giver": "timo",
		"intro": ["Psst! Kannst du auf dem Gepäckband grinden? So richtig lang?", "Vier Sekunden! Dann glaub ich dir, dass du ein Profi bist."],
		"steps": [
			{"t": "grind", "tag": "Gepäckband", "secs": 4.0, "text": "Grinde auf den Gepäckbändern (4 Sek.)", "area": "eg", "pos": "carousels"},
			{"t": "talk", "npc": "timo", "text": "Zeig's Timo", "lines": ["WOOOW! Das erzähl ich allen in der Schule!"]}],
		"reward": {"cash": 250, "xp": 200}},
	"lastcall": {"name": "Last Call", "giver": "okafor", "req": ["welcome"],
		"intro": ["Oh nein, oh nein. Meine Kollegin ist schon am Gate B7 – und ich habe ihre Bordkarte!", "Ich schaffe das nie rechtzeitig durch die Sicherheitskontrolle.", "Bitte, bring sie zu Frau Berger am Gate B7 oben. Schnell!"],
		"steps": [{"t": "deliver", "npc": "berger", "secs": 150, "text": "Bordkarte zu Gate B7 (OG) bringen", "lines": ["Die Bordkarte von Frau Okafor? In letzter Sekunde!", "Danke, damit kann der Flug pünktlich raus."]}],
		"reward": {"cash": 400, "xp": 300}},
	"apron": {"name": "Rollfeld-Rennen", "giver": "jonas",
		"intro": ["Ich muss gleich die Kontrollrunde fahren. Mit dem Schlepper dauert das ewig.", "Du fährst die Punkte ab – und zwar schneller als ich. Wetten?"],
		"steps": [{"t": "race", "area": "eg", "secs": 75, "text": "Fahre die Vorfeld-Runde",
			"pts": "apron_race"},
			{"t": "talk", "npc": "jonas", "text": "Zurück zu Jonas", "lines": ["Okay … das war schneller als der Schlepper. Respekt."]}],
		"reward": {"cash": 500, "xp": 350}},
	"pilot": {"name": "Der Pilotenkoffer", "giver": "wendt", "req": ["bags"],
		"intro": ["Sie sind doch der Koffer-Profi, von dem alle reden.", "Mein Pilotenkoffer steht noch in der Crew-Lounge oben im OG. Ohne den fliege ich nicht.", "Holen Sie ihn mir?"],
		"steps": [
			{"t": "collect", "text": "Hol den Pilotenkoffer aus der Crew-Lounge (OG)", "items": "pilotcase"},
			{"t": "deliver", "npc": "wendt", "secs": 0, "text": "Bring den Koffer zu Kapitänin Wendt (Vorfeld)", "lines": ["Perfekt. Dafür kriegen Sie einen Platz im Cockpit – irgendwann."]}],
		"reward": {"cash": 500, "xp": 400}},
	"dutyfree": {"name": "Duty-Free-Combo", "giver": "aylin",
		"intro": ["Mir ist sooo langweilig. Keine Kunden.", "Zeig mir eine richtig fette Combo hier im Duty Free – 8.000 Punkte!"],
		"steps": [{"t": "combo", "min": 8000, "area": "og", "rect": "dutyfree", "text": "Lande eine 8.000er-Combo im Duty Free"},
			{"t": "talk", "npc": "aylin", "text": "Zurück zu Aylin", "lines": ["DAS war besser als jede Werbung!"]}],
		"reward": {"cash": 400, "xp": 300}},
	"photo": {"name": "Das perfekte Foto", "giver": "mira",
		"intro": ["Ich brauche ein Foto für mein Magazin. Skater vor Flugzeug.", "Spring über den Terrassen-Gap zwischen den beiden Podesten!"],
		"steps": [{"t": "gap", "name": "Terrassen-Gap", "text": "Schaffe den Terrassen-Gap", "area": "og", "pos": "terrace"},
			{"t": "talk", "npc": "mira", "text": "Zeig Mira das Foto", "lines": ["Klick. Das ist das Cover!"]}],
		"reward": {"cash": 300, "xp": 250}},
	"security": {"name": "Sicherheitscheck", "giver": "kowalski",
		"intro": ["Ich muss die Kontrolle testen. Ganz offiziell.", "Fahr im Manual durch die Sicherheitsschleuse – drei Sekunden, ohne abzusetzen."],
		"steps": [{"t": "manual", "secs": 3.0, "area": "og", "rect": "security", "text": "3 Sek. Manual in der Sicherheitskontrolle"},
			{"t": "talk", "npc": "kowalski", "text": "Melde dich bei Herrn Kowalski", "lines": ["Kontrolle bestanden. Gute Balance, Bürger."]}],
		"reward": {"cash": 300, "xp": 250}},
	"wetfloor": {"name": "Glatte Sache", "giver": "guel",
		"intro": ["Ich hab gerade gewischt und alle laufen drüber!", "Na gut … wenn du drüber MUSST, dann wenigstens im Manual. Zwei Sekunden!"],
		"steps": [{"t": "manual", "secs": 2.0, "area": "eg", "rect": "wetfloor", "text": "2 Sek. Manual über den nassen Boden"},
			{"t": "talk", "npc": "guel", "text": "Zurück zu Gül", "lines": ["Keine einzige Spur! Du bist offiziell mein Lieblingskunde."]}],
		"reward": {"cash": 200, "xp": 150}},
	"parcel": {"name": "Express-Lieferung", "giver": "sami", "req": ["welcome"],
		"intro": ["Ein Fahrgast hat sein Paket liegen lassen. Es gehört Ede, dem Parkwächter oben auf dem Dach.", "Ich darf das Taxi nicht stehen lassen. In zweieinhalb Minuten schaffst du das!"],
		"steps": [{"t": "deliver", "npc": "ede", "secs": 150, "text": "Paket zu Ede aufs Parkdeck bringen", "lines": ["Mein Paket! Da sind meine Ersatz-Kassenrollen drin. Danke!"]}],
		"reward": {"cash": 400, "xp": 300}},
	"session": {"name": "Parkdeck-Session", "giver": "rico",
		"intro": ["Neu hier? Dann zeig mal, was du kannst.", "12.000 Punkte in einer Minute. Hier oben auf dem Deck."],
		"steps": [{"t": "score", "min": 12000, "secs": 60, "area": "deck", "text": "12.000 Punkte in 60 Sekunden"},
			{"t": "talk", "npc": "rico", "text": "Zurück zu Rico", "lines": ["Okay, okay. Du darfst wiederkommen. Jederzeit."]}],
		"reward": {"cash": 500, "xp": 400}},
	"coffee": {"name": "Heißer Kaffee", "giver": "nele", "req": ["welcome"],
		"intro": ["Herr Kowalski oben an der Sicherheitskontrolle hat einen Kaffee bestellt.", "Schwarz, heiß – und in zwei Minuten, sonst ist er kalt. Schaffst du das?"],
		"steps": [{"t": "deliver", "npc": "kowalski", "secs": 120, "text": "Kaffee zu Herrn Kowalski (OG) bringen", "lines": ["Noch heiß! Sie haben meinen Respekt, Bürger."]}],
		"reward": {"cash": 350, "xp": 250}},
	"spotter": {"name": "Der perfekte Blick", "giver": "ben",
		"intro": ["Von hier sieht man fast alles. Aber eben nur fast.", "Wenn du über den Podesten richtig hoch springst – 70 Pixel – kannst du mir sagen, ob da hinten ein A380 steht."],
		"steps": [{"t": "air", "min": 70, "area": "og", "rect": "terrace", "text": "Springe 70 px hoch auf der Terrasse", "pos": "terrace"},
			{"t": "talk", "npc": "ben", "text": "Erzähl Ben, was du gesehen hast", "lines": ["Ein A380? WIRKLICH? Das trag ich sofort in mein Buch ein!"]}],
		"reward": {"cash": 300, "xp": 250}},
	"seats": {"name": "Gate-Hopping", "giver": "berger", "req": ["lastcall"],
		"intro": ["Die Sitzreihen an den Gates sind leer, das Boarding ist durch.", "Ganz unter uns: Ich wollte schon immer sehen, wie jemand darauf grindet. Drei Sekunden?"],
		"steps": [{"t": "grind", "tag": "Sitzreihe", "secs": 3.0, "text": "Grinde an den Sitzreihen der Gates (3 Sek.)", "area": "og", "pos": "gate_seats"},
			{"t": "talk", "npc": "berger", "text": "Zurück zu Frau Berger", "lines": ["Das bleibt unter uns. Aber es sah großartig aus!"]}],
		"reward": {"cash": 350, "xp": 300}},
	"taxirace": {"name": "Taxi-Express", "giver": "sami", "req": ["parcel"],
		"intro": ["Du bist schneller als mein Taxi, das hab ich gesehen.", "Fahr die Vorfahrt einmal ab – durch den Verkehr! 60 Sekunden."],
		"steps": [{"t": "race", "area": "eg", "secs": 60, "text": "Fahre die Vorfahrt ab",
			"pts": "road_race"},
			{"t": "talk", "npc": "sami", "text": "Zurück zu Sami", "lines": ["Ohne Blinker, aber schnell. Ich nehm dich in meine Taxi-Gang auf."]}],
		"reward": {"cash": 450, "xp": 350}},
	"stairgap": {"name": "Treppen-Gap", "giver": "rico", "req": ["session"],
		"intro": ["Der Treppen-Gap unten am Deck – den hat noch keiner sauber gestanden.", "Vom Podest über die ganze Treppe. Zeig's mir."],
		"steps": [{"t": "gap", "name": "Treppen-Gap", "text": "Spring den Treppen-Gap (Parkdeck)", "area": "deck", "pos": "stairgap"},
			{"t": "talk", "npc": "rico", "text": "Zurück zu Rico", "lines": ["Okay. Ab heute heißt der Spot nach dir."]}],
		"reward": {"cash": 500, "xp": 400}},
	"notfall": {"name": "Notfall!", "giver": "okafor", "req": ["lastcall"],
		"intro": ["Mein Neffe muss GANZ dringend aufs Klo! Wo sind hier die Toiletten?", "Fahr vor und schau, ob das WC beim Check-in frei ist – schnell, 40 Sekunden!"],
		"steps": [{"t": "goto", "area": "eg", "pos": "wc_a", "r": 90, "secs": 40, "text": "Fahr zum WC beim Check-in A"},
			{"t": "talk", "npc": "okafor", "text": "Sag Frau Okafor Bescheid", "lines": ["Frei? Danke! Wir rennen!"]}],
		"reward": {"cash": 200, "xp": 150}},
	"jet": {"name": "Flugzeug-Sprung", "giver": "jonas", "req": ["apron"],
		"intro": ["Ich hab gesehen, wie du über die Gepäckwagen springst.", "Wenn ein Flieger zum Gate rollt: Spring drüber. Aber nur, wenn du dich traust."],
		"steps": [{"t": "trick", "name": "Flugzeug-Sprung", "text": "Spring über ein rollendes Flugzeug", "area": "eg", "pos": "apron_mid"},
			{"t": "talk", "npc": "jonas", "text": "Zurück zu Jonas", "lines": ["Du bist komplett verrückt. Ich lieb's."]}],
		"reward": {"cash": 800, "xp": 600}},
	"park": {"name": "Halfpipe-Session", "giver": "rico2",
		"intro": ["Neu im Skatepark? Die große Halfpipe ist meine.", "20.000 Punkte in 90 Sekunden – dann darfst du mitfahren."],
		"steps": [{"t": "score", "min": 20000, "secs": 90, "area": "eg", "text": "20.000 Punkte in 90 Sekunden"},
			{"t": "talk", "npc": "rico2", "text": "Zurück zu Jule", "lines": ["Okay, du gehörst zur Crew."]}],
		"reward": {"cash": 500, "xp": 400}},
	"legend": {"name": "Legende des CCX", "giver": "lena", "req_count": 10,
		"intro": ["Alle reden über dich! Die Kofferjagd, das Rennen auf dem Vorfeld …", "Die Flughafenleitung will dich ehren. Komm einmal ganz nach oben aufs Parkdeck – dort wartet die Überraschung."],
		"steps": [{"t": "goto", "area": "deck", "pos": "deck_funbox", "r": 70, "text": "Fahr zur Funbox auf dem Parkdeck"},
			{"t": "talk", "npc": "rico", "text": "Rico hat die Überraschung", "lines": ["Die Leitung hat mir das hier gegeben: dein eigener CCX-Pass.", "Lebenslang freies Skaten auf dem ganzen Flughafen. Legende!"]}],
		"reward": {"cash": 1000, "xp": 800}},
}

## Durchsagen (zufällig alle 40–70 s)
const ANNOUNCEMENTS := [
	"Letzter Aufruf für Flug CC 307 nach Lissabon – bitte sofort zu Gate B7.",
	"Bitte lassen Sie Ihr Gepäck nicht unbeaufsichtigt.",
	"Der Shuttlebus zum Parkhaus fährt alle zehn Minuten am Vorplatz.",
	"Flug CC 512 nach Barcelona: neues Gate B6.",
	"Herr Brandt, bitte zur Gepäckermittlung. Herr Brandt.",
	"Skateboarder auf dem Vorfeld: Bitte Gehörschutz tragen.",
	"Flug CC 218 aus Kopenhagen ist gelandet. Gepäck an Band 2.",
	"Das Café im Erdgeschoss hat jetzt geöffnet – Kakao gibt's heute gratis.",
	"Wir bitten um Ihre Aufmerksamkeit: Das Parkdeck ist heute für Skater reserviert.",
	"Flug CC 777 nach Tokio verspätet sich um 20 Minuten.",
]

## Anzeigetafel: [Flug, Ziel, Gate, Status]
const FLIGHTS := [["CC307", "LISSABON", "B7", "BOARDING"], ["CC512", "BARCELONA", "B6", "GATE NEU"], ["CC777", "TOKIO", "B5", "+20 MIN"],
	["CC118", "ISTANBUL", "B4", "PUENKTLICH"], ["CC090", "NEW YORK", "B3", "PUENKTLICH"], ["CC244", "BERLIN", "B2", "GESTRICHEN"]]

## Bereiche mit Überflügen (landende Flugzeuge werfen Schatten)
const FLYOVER := {"eg": true, "og": true, "deck": true}

## Sammelobjekte (Bordkarten) – Namen der Pickup-Nodes in den Karten
const COLLECTIBLES := ["bp_eg1", "bp_eg2", "bp_eg3", "bp_eg4", "bp_eg5", "bp_eg6", "bp_eg7", "bp_eg8", "bp_og1", "bp_og2", "bp_og3", "bp_og4", "bp_og5", "bp_d1", "bp_d2", "bp_d3"]
