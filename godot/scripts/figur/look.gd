class_name Look
extends RefCounted
## Baukasten für die Spielfigur: was es gibt, was angezogen ist, und wie daraus Farben werden.
##
## Ein Aussehen ist ein Dictionary {Teil: Wert} (Schlüssel siehe FELDER). Teile werden mit ihrer Kennung gespeichert ("haar": "locs"),
## Farben als Nummer in FARBEN bzw. HAUT. code()/lesen() packen das Ganze in eine kurze Zeichenkette (Online, Teilen).
##
## Körper: Die Sprites tragen keine Farben, sondern ihre Stelle am Körper (Glied, Länge t, Seite φ). kleid() malt daraus ein kleines
## Schnittmuster (256 × 8 Punkte: x = Glied × 16 + t, y = φ), in dem je Stelle Farbplatz und Schattierung stehen. Ein neues Kleidungsstück
## oder Muster braucht darum nur ein paar Zeilen in _oberteil/_hose/_muster, keine neuen Bilder.
##   Glieder: 1 Oberschenkel 2 Unterschenkel 3 Schuh (vorderes Bein), 4-6 dasselbe hinten, 7 Rumpf, 8 Oberarm 9 Unterarm 10 Hand (vorne), 11-13 hinten, 14 Hals, 15 Saum/Bund
##   t: 0 = Hüfte/Schulter/Knie … 15 = Brust/Ellbogen/Handgelenk/Knöchel   Schuh: 0 Obermaterial 1 Akzent 2 Sohle 3 Schnürung 4 Hosensaum
##   φ: Rumpf 0 = Brust, 4 = Rücken, 2/6 = Seiten; Arme 0 = außen, 2 = vorne; Beine 0 = Knie, 2 = außen, 4 = Wade
## Kopf: fertige Teile (Gesicht, Haare, Mütze …) aus assets/figur/teile, die das Spiel nach Tiefe übereinanderlegt.

const B1 := [1, 4]
const B2 := [2, 5]
const SCH := [3, 6]
const ARM := [8, 9, 11, 12]
const A1 := [8, 11]
const A2 := [9, 12]
const HA := [10, 13]
const ALLE := [0, 1, 2, 3, 4, 5, 6, 7]
const VORN := [7, 0, 1]
const HINTEN := [3, 4, 5]

# Farbplätze am Körper
enum { HAUT_, TOP_A, TOP_B, TOP_C, HOSE_A, HOSE_B, SCHUH_A, SCHUH_B, SOCKE, PAD, HANDSCH, BAND, TATTOO, WEISS, GOLD, DUNKEL, GURT }

const HAUT := ["#ffe0c8", "#f6c9a4", "#eba982", "#d9935f", "#c07a4a", "#a5643c", "#854c2c", "#653822", "#4a2819", "#f3b9a0", "#8fd36a", "#6ab7e8", "#b58be6", "#e0655a", "#9aa3b2", "#f2e8dc"]
const FARBEN := [
	"#f4f2ee", "#c4c8d4", "#8a90a4", "#565b70", "#33354a", "#1f1d2b",
	"#8e1722", "#d02a30", "#ff5a50", "#ff8f86", "#ffc2c9", "#ec3f93",
	"#ff86bd", "#b81f6c", "#7a2fb8", "#a15cf0", "#cda6ff", "#4a2390",
	"#1d2f7c", "#2f55c8", "#3f8cff", "#8cc4ff", "#168a8c", "#35d0c8",
	"#43e0ea", "#0f5a4a", "#1f8a4c", "#4fc25a", "#a6e04a", "#5f6d40",
	"#8d9a52", "#f2d12e", "#ffe98a", "#f5a51e", "#ee6c1c", "#a8441a",
	"#5a2f1a", "#8a5a34", "#c09060", "#e6cfa0"]

## Feld → [Art, mögliche Werte]. "id" = Kennung aus der Liste, "farbe"/"haut" = Nummer, "ja" = 0/1. Reihenfolge nie ändern (code()), Neues hinten anhängen.
const FELDER := [
	["k", "id", ["m", "w"]], ["haut", "haut"], ["gesicht", "id", ["normal", "grinsen", "cool", "muede", "staunen"]], ["iris", "farbe"],
	["haar", "id", ["", "stachel", "struppig", "kurz", "scheitel", "buzz", "iro", "vokuhila", "pilz", "afro", "locs", "bob", "wellen", "lang", "pferd", "zopf", "zoepfe", "dutt", "ohren"]], ["haar1", "farbe"], ["haar2", "farbe"],
	["bart", "id", ["", "stoppel", "schnurr", "kinn", "voll", "lang", "kotelett"]], ["bart1", "farbe"],
	["hut", "id", ["", "cap", "caph", "trucker", "beanie", "pudel", "bucket", "helm", "kapuze", "bandana", "stirnband", "kopfhoerer", "cowboy", "zylinder", "wikinger", "party", "krone", "hase", "katze", "hoerner", "schein"]], ["hut1", "farbe"], ["hut2", "farbe"],
	["brille", "id", ["", "brille", "sonne", "schmal", "herz", "ski", "skiauf", "cyber", "klappe", "maske", "bandit"]], ["brille1", "farbe"], ["brille2", "farbe"],
	["hals", "id", ["", "kopfhoerer", "kette", "tuch", "schal", "kragen", "kapuze"]], ["hals1", "farbe"], ["hals2", "farbe"],
	["ruecken", "id", ["", "rucksack", "umhang", "fluegel", "fleder", "jetpack", "gitarre"]], ["ruecken1", "farbe"], ["ruecken2", "farbe"],
	["top", "id", ["hoodie", "tshirt", "langarm", "tank", "bauchfrei", "sport", "flanell", "bomber", "training", "weste", "trikot", "parka", "frei"]], ["topm", "id", ["", "ringel", "brust", "karo", "block", "batik", "punkte", "camo", "flammen", "blitz", "halb", "nummer"]], ["top1", "farbe"], ["top2", "farbe"], ["top3", "farbe"],
	["hose", "id", ["jeans", "baggy", "cargo", "jogger", "slim", "legging", "dreiviertel", "shorts", "kurz", "zerrissen", "latz"]], ["hosem", "id", ["", "camo", "karo", "flammen", "batik", "nadel"]], ["hose1", "farbe"], ["hose2", "farbe"],
	["schuh", "id", ["sneaker", "canvas", "high", "slipper", "boots"]], ["schuh1", "farbe"], ["schuh2", "farbe"],
	["socke", "id", ["kurz", "mittel", "hoch", "ringel"]], ["socke1", "farbe"],
	["knie", "ja"], ["ellbogen", "ja"], ["handschuh", "ja"], ["band", "ja"], ["uhr", "ja"], ["tattoo", "ja"], ["gurt", "ja"], ["extra1", "farbe"], ["extra2", "farbe"],
]
const START := {"k": "m", "haut": 2, "gesicht": "normal", "iris": 20, "haar": "struppig", "haar1": 36, "haar2": 37, "bart": "", "bart1": 36, "hut": "", "hut1": 7, "hut2": 0,
	"brille": "", "brille1": 5, "brille2": 24, "hals": "", "hals1": 4, "hals2": 1, "ruecken": "", "ruecken1": 19, "ruecken2": 31, "top": "tshirt", "topm": "", "top1": 7, "top2": 0, "top3": 0,
	"hose": "jeans", "hosem": "", "hose1": 18, "hose2": 20, "schuh": "sneaker", "schuh1": 0, "schuh2": 33, "socke": "mittel", "socke1": 0,
	"knie": 0, "ellbogen": 0, "handschuh": 0, "band": 0, "uhr": 0, "tattoo": 0, "gurt": 0, "extra1": 4, "extra2": 7}
## Die Crew, zugleich Vorlagen im Baukasten
const VORLAGEN := {
	"kai": {"haut": 2, "haar": "stachel", "haar1": 20, "haar2": 24, "hals": "kopfhoerer", "hals1": 4, "hals2": 1, "top": "hoodie", "top1": 7, "top3": 0, "hose": "jeans", "hose1": 18, "schuh": "sneaker", "schuh1": 0, "schuh2": 33},
	"mila": {"k": "w", "haut": 1, "iris": 22, "haar": "pferd", "haar1": 11, "haar2": 0, "top": "bomber", "top1": 22, "top2": 23, "top3": 0, "hose": "cargo", "hose1": 4, "hose2": 3, "schuh": "high", "schuh1": 31, "schuh2": 5, "knie": 1, "extra1": 4},
	"theo": {"haut": 6, "iris": 36, "haar": "locs", "haar1": 36, "haar2": 37, "hut": "stirnband", "hut1": 34, "top": "flanell", "topm": "karo", "top1": 26, "top2": 25, "top3": 0, "hose": "baggy", "hose1": 38, "schuh": "canvas", "schuh1": 0, "schuh2": 34, "ruecken": "rucksack", "ruecken1": 36, "ruecken2": 38},
	"yuki": {"k": "w", "haut": 0, "iris": 19, "gesicht": "grinsen", "haar": "bob", "haar1": 0, "haar2": 21, "brille": "ski", "brille1": 4, "brille2": 24, "hals": "kragen", "hals1": 14, "hals2": 24, "top": "training", "top1": 14, "top2": 0, "hose": "jogger", "hose1": 17, "hose2": 24, "schuh": "sneaker", "schuh1": 24, "schuh2": 0},
	"bruno": {"haut": 3, "iris": 36, "haar": "kurz", "haar1": 35, "haar2": 35, "bart": "voll", "bart1": 35, "hut": "caph", "hut1": 18, "hut2": 18, "top": "tank", "top1": 34, "top2": 31, "hose": "shorts", "hose1": 29, "hose2": 30, "schuh": "canvas", "schuh1": 19, "schuh2": 0, "socke": "mittel", "socke1": 0, "band": 1, "extra2": 18},
	"punk": {"haut": 1, "gesicht": "cool", "iris": 27, "haar": "iro", "haar1": 28, "haar2": 5, "brille": "", "hals": "kette", "hals1": 1, "hals2": 31, "top": "weste", "topm": "", "top1": 5, "top2": 7, "top3": 7, "hose": "zerrissen", "hose1": 4, "schuh": "boots", "schuh1": 5, "schuh2": 7, "tattoo": 1, "band": 1, "gurt": 1, "extra2": 5},
	"retro": {"k": "w", "haut": 5, "iris": 36, "gesicht": "grinsen", "haar": "afro", "haar1": 36, "haar2": 36, "hut": "stirnband", "hut1": 31, "brille": "herz", "brille1": 31, "brille2": 11, "top": "bauchfrei", "topm": "ringel", "top1": 34, "top2": 31, "hose": "kurz", "hose1": 18, "schuh": "high", "schuh1": 0, "schuh2": 7, "socke": "ringel", "socke1": 0, "band": 1, "extra2": 34},
	"ritter": {"haut": 1, "iris": 19, "haar": "wellen", "haar1": 33, "haar2": 31, "hut": "krone", "hut1": 31, "hut2": 7, "ruecken": "umhang", "ruecken1": 7, "ruecken2": 31, "top": "langarm", "topm": "halb", "top1": 19, "top2": 31, "hose": "slim", "hose1": 4, "schuh": "boots", "schuh1": 36, "schuh2": 31, "gurt": 1, "handschuh": 1, "extra1": 36, "extra2": 36},
	"hase": {"k": "w", "haut": 0, "iris": 11, "gesicht": "staunen", "haar": "zoepfe", "haar1": 12, "haar2": 0, "hut": "hase", "hut1": 0, "hut2": 10, "top": "hoodie", "topm": "punkte", "top1": 10, "top2": 11, "top3": 0, "hose": "legging", "hosem": "", "hose1": 0, "schuh": "slipper", "schuh1": 11, "schuh2": 0, "ruecken": "fluegel", "ruecken1": 0, "ruecken2": 21},
}
## Besondere Teile kosten Spielgeld (einmal kaufen, dann für immer frei). Alles andere ist von Anfang an da.
const PREIS := {"hut:cowboy": 600, "hut:zylinder": 700, "hut:wikinger": 900, "hut:party": 300, "hut:krone": 2500, "hut:hase": 800, "hut:katze": 800, "hut:hoerner": 1000, "hut:schein": 1500,
	"brille:herz": 300, "brille:cyber": 1200, "brille:klappe": 400, "hals:kette": 500, "ruecken:umhang": 1200, "ruecken:fluegel": 2000, "ruecken:fleder": 2000, "ruecken:jetpack": 3000, "ruecken:gitarre": 900,
	"topm:flammen": 400, "topm:batik": 300, "hosem:flammen": 400, "haar:iro": 300, "gesicht:cool": 0}

const NAMEN := {
	"k:m": "Männlich", "k:w": "Weiblich",
	"gesicht:normal": "Entspannt", "gesicht:grinsen": "Grinsen", "gesicht:cool": "Entschlossen", "gesicht:muede": "Müde", "gesicht:staunen": "Staunen",
	"haar:": "Glatze", "haar:stachel": "Stacheln", "haar:struppig": "Struppig", "haar:kurz": "Kurz", "haar:scheitel": "Seitenscheitel", "haar:buzz": "Stoppelschnitt", "haar:iro": "Irokese", "haar:vokuhila": "Vokuhila", "haar:pilz": "Pilzkopf",
	"haar:afro": "Afro", "haar:locs": "Locs", "haar:bob": "Bob", "haar:wellen": "Wellen", "haar:lang": "Lang", "haar:pferd": "Pferdeschwanz", "haar:zopf": "Flechtzopf", "haar:zoepfe": "Zwei Zöpfe", "haar:dutt": "Dutt", "haar:ohren": "Doppeldutt",
	"bart:": "Kein Bart", "bart:stoppel": "Stoppeln", "bart:schnurr": "Schnurrbart", "bart:kinn": "Kinnbart", "bart:voll": "Vollbart", "bart:lang": "Langer Bart", "bart:kotelett": "Koteletten",
	"hut:": "Nichts", "hut:cap": "Cap", "hut:caph": "Cap nach hinten", "hut:trucker": "Trucker-Cap", "hut:beanie": "Beanie", "hut:pudel": "Pudelmütze", "hut:bucket": "Fischerhut", "hut:helm": "Skatehelm", "hut:kapuze": "Kapuze auf", "hut:bandana": "Bandana",
	"hut:stirnband": "Stirnband", "hut:kopfhoerer": "Kopfhörer", "hut:cowboy": "Cowboyhut", "hut:zylinder": "Zylinder", "hut:wikinger": "Wikingerhelm", "hut:party": "Partyhut", "hut:krone": "Krone", "hut:hase": "Hasenohren", "hut:katze": "Katzenohren", "hut:hoerner": "Hörner", "hut:schein": "Heiligenschein",
	"brille:": "Nichts", "brille:brille": "Brille", "brille:sonne": "Sonnenbrille", "brille:schmal": "Sportbrille", "brille:herz": "Herzbrille", "brille:ski": "Skibrille oben", "brille:skiauf": "Skibrille", "brille:cyber": "Cyber-Visier", "brille:klappe": "Augenklappe", "brille:maske": "Maske", "brille:bandit": "Banditentuch",
	"hals:": "Nichts", "hals:kopfhoerer": "Kopfhörer um den Hals", "hals:kette": "Kette", "hals:tuch": "Halstuch", "hals:schal": "Schal", "hals:kragen": "Hoher Kragen", "hals:kapuze": "Kapuze hinten",
	"ruecken:": "Nichts", "ruecken:rucksack": "Rucksack", "ruecken:umhang": "Umhang", "ruecken:fluegel": "Engelsflügel", "ruecken:fleder": "Fledermausflügel", "ruecken:jetpack": "Jetpack", "ruecken:gitarre": "Gitarre",
	"top:hoodie": "Hoodie", "top:tshirt": "T-Shirt", "top:langarm": "Langarmshirt", "top:tank": "Tanktop", "top:bauchfrei": "Bauchfrei", "top:sport": "Sport-Top", "top:flanell": "Offenes Hemd", "top:bomber": "Bomberjacke", "top:training": "Trainingsjacke", "top:weste": "Weste", "top:trikot": "Trikot", "top:parka": "Parka", "top:frei": "Oberkörperfrei",
	"topm:": "Einfarbig", "topm:ringel": "Ringel", "topm:brust": "Bruststreifen", "topm:karo": "Karo", "topm:block": "Farbblock", "topm:batik": "Batik", "topm:punkte": "Punkte", "topm:camo": "Camouflage", "topm:flammen": "Flammen", "topm:blitz": "Blitz-Logo", "topm:halb": "Halb und halb", "topm:nummer": "Rückennummer",
	"hose:jeans": "Jeans", "hose:baggy": "Baggy", "hose:cargo": "Cargohose", "hose:jogger": "Jogginghose", "hose:slim": "Slim Fit", "hose:legging": "Leggings", "hose:dreiviertel": "Dreiviertelhose", "hose:shorts": "Shorts", "hose:kurz": "Hotpants", "hose:zerrissen": "Zerrissene Jeans", "hose:latz": "Latzhose",
	"hosem:": "Einfarbig", "hosem:camo": "Camouflage", "hosem:karo": "Karo", "hosem:flammen": "Flammen", "hosem:batik": "Batik", "hosem:nadel": "Seitenstreifen",
	"schuh:sneaker": "Skateschuhe", "schuh:canvas": "Leinenschuhe", "schuh:high": "High-Tops", "schuh:slipper": "Karo-Slipper", "schuh:boots": "Stiefel",
	"socke:kurz": "Kurze Socken", "socke:mittel": "Tennissocken", "socke:hoch": "Kniestrümpfe", "socke:ringel": "Ringelstrümpfe",
	"knie:1": "Knieschoner", "ellbogen:1": "Ellbogenschoner", "handschuh:1": "Handschuhe", "band:1": "Schweißbänder", "uhr:1": "Armbanduhr", "tattoo:1": "Tattoos", "gurt:1": "Gürtel",
}


# ---------- Mein Aussehen ----------

## Aussehen des eigenen Skaters (alte Spielstände: aus dem zuletzt gewählten Skater übernommen)
static func mein() -> Dictionary:
	var l = Save.d.get("look", null)
	if not (l is Dictionary) or l.is_empty():
		var ids := ["kai", "mila", "theo", "yuki", "bruno"]
		l = vorlage(ids[clampi(int(Save.d.get("char", 0)), 0, 4)])
		Save.d.look = l
	return ganz(l)


## Fehlende oder ungültige Felder auffüllen (aus dem Netz, aus JSON: Zahlen sind dort Kommazahlen)
static func ganz(l: Dictionary) -> Dictionary:
	var o := {}
	for f in FELDER:
		var v = l.get(f[0], START[f[0]])
		match f[1]:
			"id": o[f[0]] = str(v) if str(v) in f[2] else START[f[0]]
			"farbe": o[f[0]] = clampi(int(v) if (v is float or v is int) else 0, 0, FARBEN.size() - 1)
			"haut": o[f[0]] = clampi(int(v) if (v is float or v is int) else 0, 0, HAUT.size() - 1)
			"ja": o[f[0]] = 1 if (v is float or v is int) and int(v) > 0 else 0
	if o.k == "w" and o.top == "frei":
		o.top = "sport"
	return o


static func vorlage(id: String) -> Dictionary:
	var o := START.duplicate()
	o.merge(VORLAGEN.get(id, {}), true)
	return ganz(o)


const ZEICHEN := "0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ"


static func code(l: Dictionary) -> String:
	var s := "1"
	for f in FELDER:
		s += ZEICHEN[(f[2] as Array).find(l[f[0]]) if f[1] == "id" else int(l[f[0]])]
	return s


static func lesen(c: String) -> Dictionary:
	if c.length() < 2 or c[0] != "1":
		return {}
	var o := {}
	for i in FELDER.size():
		var f: Array = FELDER[i]
		if i + 1 >= c.length():
			break
		var n := ZEICHEN.find(c[i + 1])
		if n < 0:
			return {}
		if f[1] == "id":
			if n < (f[2] as Array).size(): o[f[0]] = f[2][n]
		else:
			o[f[0]] = n
	return ganz(o)


static func name_von(feld: String, wert) -> String:
	return NAMEN.get("%s:%s" % [feld, str(wert)], str(wert))


static func preis(feld: String, wert) -> int:
	var k := "%s:%s" % [feld, str(wert)]
	return 0 if (Save.d.get("teile", []) as Array).has(k) else int(PREIS.get(k, 0))


## Zufällige, aber stimmige Figur. nur_frei: keine Teile, die noch gekauft werden müssen.
static func zufall(r: RandomNumberGenerator, nur_frei := true) -> Dictionary:
	var o := START.duplicate()
	var wahl := func(feld: String, leer: float) -> String:
		for f in FELDER:
			if f[0] == feld:
				var a: Array = (f[2] as Array).filter(func(x): return x != "" and (not nur_frei or preis(feld, x) == 0))
				return "" if r.randf() < leer else a[r.randi() % a.size()]
		return ""
	o.k = "m" if r.randf() < 0.5 else "w"
	o.haut = r.randi() % 9 if r.randf() < 0.95 else r.randi() % HAUT.size()
	o.gesicht = wahl.call("gesicht", 0.0)
	o.iris = [20, 36, 26, 19, 22, 2][r.randi() % 6]
	o.haar = wahl.call("haar", 0.04)
	o.haar1 = [36, 36, 5, 37, 38, 39, 33, 35, 32][r.randi() % 9] if r.randf() < 0.6 else r.randi() % FARBEN.size()
	o.haar2 = o.haar1 if r.randf() < 0.6 else r.randi() % FARBEN.size()
	o.bart = wahl.call("bart", 0.6) if o.k == "m" else ""
	o.bart1 = o.haar1
	o.hut = wahl.call("hut", 0.5)
	o.brille = wahl.call("brille", 0.72)
	o.hals = wahl.call("hals", 0.65)
	o.ruecken = wahl.call("ruecken", 0.75)
	o.top = wahl.call("top", 0.0)
	if o.top == "frei" and (o.k == "w" or r.randf() < 0.6): o.top = "tshirt"
	o.topm = wahl.call("topm", 0.45)
	o.hose = wahl.call("hose", 0.0)
	o.hosem = wahl.call("hosem", 0.75)
	o.schuh = wahl.call("schuh", 0.0)
	o.socke = wahl.call("socke", 0.0)
	# Farben: eine Hauptfarbe, eine Akzentfarbe, dazu Neutrales – sonst wird es bunt wie ein Bonbonglas
	var neutral := [0, 1, 3, 4, 5, 18, 36, 39]
	var haupt := r.randi_range(6, 35)
	var akzent := r.randi_range(6, 35)
	var n1: int = neutral[r.randi() % neutral.size()]
	var n2: int = neutral[r.randi() % neutral.size()]
	o.top1 = haupt; o.top2 = akzent if r.randf() < 0.6 else n1; o.top3 = 0 if r.randf() < 0.7 else n2
	o.hose1 = [18, 4, 5, 3, 38, 29, 19, n2][r.randi() % 8]; o.hose2 = akzent
	o.schuh1 = [0, 5, haupt, akzent][r.randi() % 4]; o.schuh2 = [0, akzent, 33][r.randi() % 3]
	o.socke1 = [0, 0, akzent, 5][r.randi() % 4]
	o.hut1 = [haupt, akzent, 5, n1][r.randi() % 4]; o.hut2 = [akzent, 0, haupt][r.randi() % 3]
	o.brille1 = [5, 4, akzent][r.randi() % 3]; o.brille2 = [5, 24, 33, 11, 28][r.randi() % 5]
	o.hals1 = [akzent, 4, 31][r.randi() % 3]; o.hals2 = [1, 0, akzent][r.randi() % 3]
	o.ruecken1 = [akzent, 36, 4, haupt][r.randi() % 4]; o.ruecken2 = n1
	for k in ["knie", "ellbogen", "handschuh", "band", "uhr", "tattoo", "gurt"]:
		o[k] = 1 if r.randf() < 0.16 else 0
	o.extra1 = [4, 5, akzent][r.randi() % 3]; o.extra2 = [0, akzent, 5][r.randi() % 3]
	return ganz(o)


# ---------- Farben ----------

## Vier Stufen (dunkel → hell) zu einer Grundfarbe: Schatten ziehen ins Blaue, Lichter ins Warme
static func rampe(c: Color) -> Array:
	var o := []
	var grau := c.s < 0.06
	for q in [[0.40, 1.12, 0.69, 0.11], [0.69, 1.06, 0.69, 0.05], [1.0, 1.0, 0.0, 0.0], [1.28, 0.80, 0.14, 0.05]]:
		var h := c.h
		if q[3] > 0.0 and not grau:
			h = fposmod(c.h + wrapf(float(q[2]) - c.h, -0.5, 0.5) * float(q[3]), 1.0)
		var s := clampf(c.s * float(q[1]) + (0.10 if grau and float(q[0]) < 0.9 else 0.0), 0.0, 1.0)
		if grau and float(q[0]) < 0.9:
			h = 0.66
		o.append(Color.from_hsv(h, s, clampf(c.v * float(q[0]) + (0.035 if float(q[0]) < 0.9 else 0.0), 0.05, 1.0)))
	return o


static func _f(i: int) -> Color:
	return Color(FARBEN[clampi(i, 0, FARBEN.size() - 1)])


static func farben_koerper(l: Dictionary) -> Array:
	var h := Color(HAUT[l.haut])
	var tat := h.lerp(Color("#24355e"), 0.62)
	return [h, _f(l.top1), _f(l.top2), _f(l.top3), _f(l.hose1), _f(l.hose2), _f(l.schuh1), _f(l.schuh2), _f(l.socke1), _f(l.extra1), _f(l.extra1), _f(l.extra2), tat, Color("#f4f2ee"), Color("#f2c02e"), Color("#33354a"), _f(l.extra2)]


## Plätze wie in konzept/pixel-look/probe/koepfe.py: Haar, Haut, Hut ×2, Brille, Glas, Hals ×2, Bart, Iris, Strähne, Dunkel, Weiß
static func farben_kopf(l: Dictionary) -> Array:
	return [_f(l.haar1), Color(HAUT[l.haut]), _f(l.hut1), _f(l.hut2), _f(l.brille1), _f(l.brille2), _f(l.hals1), _f(l.hals2), _f(l.bart1), _f(l.iris), _f(l.haar2), Color("#1a1626"), Color("#f4f2ee")]


static func farben_ruecken(l: Dictionary) -> Array:
	var a := farben_kopf(l)
	a[6] = _f(l.ruecken1)
	a[7] = _f(l.ruecken2)
	return a


## Farbstufen als Bild: 4 Punkte je Platz, 32 Plätze
static func palette(c: Array) -> Image:
	var img := Image.create(128, 1, false, Image.FORMAT_RGBA8)
	for i in c.size():
		var r := rampe(c[i])
		for j in 4:
			img.set_pixel(i * 4 + j, 0, r[j])
	return img


# ---------- Schnittmuster ----------
# Bild 256 × 8, je Punkt: R = Farbplatz, G = Schattierung (0 = wie gemalt, 1 = eine Stufe dunkler, 2 = eine heller, 8+n = feste Stufe n), B = weiter Stoff sichtbar

static func _m(img: Image, glieder: Array, t0: int, t1: int, phi: Array, platz: int, stufe := 0, weit := true) -> void:
	var c := Color8(platz, stufe, 1 if weit else 0, 255)
	for g in glieder:
		for t in range(t0, t1 + 1):
			for p in phi:
				img.set_pixel(g * 16 + t, p, c)


## Platz an einer Stelle (für Muster, die nur auf dem Stoff liegen dürfen)
static func _p(img: Image, g: int, t: int, p: int) -> int:
	return int(img.get_pixel(g * 16 + t, p).r8)


static func _setz(img: Image, g: int, t: int, p: int, platz: int, stufe: int) -> void:
	var c := img.get_pixel(g * 16 + t, p)
	img.set_pixel(g * 16 + t, p, Color8(platz, stufe if stufe >= 0 else c.g8, c.b8, 255))


static func kleid(l: Dictionary) -> Image:
	var img := Image.create(256, 8, false, Image.FORMAT_RGBA8)
	# Haut: eng, glatt schattiert
	_m(img, range(0, 16), 0, 15, ALLE, HAUT_, 0, false)
	_hose(img, l)
	_oberteil(img, l)
	_schuhe(img, l)
	_extras(img, l)
	return img


static func _glatt_ruecken(img: Image, platz: int) -> void:
	# die gemalte Kapuze verschwindet: oberer Rücken gleichmäßig
	_m(img, [7], 10, 15, HINTEN, platz, 10)
	_m(img, [7], 10, 15, [3], platz, 9)
	_m(img, [7], 14, 15, [4], platz, 11)


static func _haut_rumpf(img: Image, t0: int, t1: int) -> void:
	_m(img, [7], t0, t1, [0, 4], HAUT_, 10)
	_m(img, [7], t0, t1, [1, 7, 3, 5], HAUT_, 10)
	_m(img, [7], t0, t1, [2, 6], HAUT_, 9)


static func _oberteil(img: Image, l: Dictionary) -> void:
	var top: String = l.top
	if top == "frei" and l.k == "w":
		top = "sport"
	var hose := HOSE_A
	_m(img, [7, 15], 0, 15, ALLE, TOP_A)
	_m(img, [15], 8, 15, ALLE, hose)
	match top:
		"hoodie":
			_m(img, ARM, 0, 15, ALLE, TOP_A)
			_m(img, A2, 14, 15, ALLE, TOP_A, 1)
			_m(img, [15], 0, 7, ALLE, TOP_C)
		"tshirt":
			_m(img, A1, 0, 9, ALLE, TOP_A); _m(img, A1, 9, 9, ALLE, TOP_A, 1)
			_glatt_ruecken(img, TOP_A)
		"langarm":
			_m(img, ARM, 0, 15, ALLE, TOP_A)
			_glatt_ruecken(img, TOP_A)
		"tank":
			_glatt_ruecken(img, TOP_A)
			_m(img, [7], 13, 15, [2, 6], HAUT_, 10)
			_m(img, [7], 15, 15, [0, 4], HAUT_, 10)
		"bauchfrei":
			_m(img, A1, 0, 7, ALLE, TOP_A)
			_glatt_ruecken(img, TOP_A)
			_haut_rumpf(img, 2, 6)
			_m(img, [7], 0, 1, ALLE, hose); _m(img, [15], 0, 7, ALLE, HAUT_, 10)
		"sport":
			_glatt_ruecken(img, TOP_A)
			_haut_rumpf(img, 2, 8); _m(img, [7], 14, 15, [1, 2, 3, 5, 6, 7], HAUT_, 10); _m(img, [7], 9, 9, ALLE, TOP_B)
			_m(img, [7], 0, 1, ALLE, hose); _m(img, [15], 0, 7, ALLE, HAUT_, 10)
		"frei":
			_haut_rumpf(img, 2, 15)
			_m(img, [7], 9, 11, [1, 7], HAUT_, 11); _m(img, [7], 8, 8, [0, 1, 7], HAUT_, 9); _m(img, [7], 5, 5, [0], HAUT_, 9); _m(img, [7], 3, 3, [0], HAUT_, 9)
			_m(img, [7], 0, 1, ALLE, hose); _m(img, [15], 0, 7, ALLE, HAUT_, 10)
		"flanell":
			_m(img, ARM, 0, 15, ALLE, TOP_A)
			_glatt_ruecken(img, TOP_A)
			_m(img, [7], 0, 15, [0], TOP_C, 10); _m(img, [7], 12, 15, [1, 7], TOP_C, 10)
		"bomber":
			_m(img, ARM, 0, 15, ALLE, TOP_A); _m(img, A2, 14, 15, ALLE, TOP_B)
			_glatt_ruecken(img, TOP_A)
			_m(img, [7], 0, 15, [0], TOP_C, 10)
			_m(img, [7], 0, 1, [1, 2, 3, 4, 5, 6, 7], TOP_B); _m(img, [15], 0, 7, ALLE, TOP_B)
			_m(img, [7], 15, 15, [1, 2, 3, 4, 5, 6, 7], TOP_B)
		"training":
			_m(img, ARM, 0, 15, ALLE, TOP_A); _m(img, ARM, 0, 15, [0], TOP_B); _m(img, A2, 15, 15, ALLE, TOP_B)
			_glatt_ruecken(img, TOP_A)
			_m(img, [7], 13, 13, ALLE, TOP_B)
		"weste":
			_m(img, A1, 0, 7, ALLE, TOP_C)
			_glatt_ruecken(img, TOP_A)
			_m(img, [7], 0, 15, [0], TOP_C); _m(img, [7], 13, 15, [1, 7], TOP_C)
			_m(img, [7], 0, 15, [1, 7], TOP_A, 1)
		"trikot":
			_m(img, A1, 0, 10, ALLE, TOP_A); _m(img, A1, 9, 10, ALLE, TOP_B)
			_glatt_ruecken(img, TOP_A)
			_m(img, [7], 0, 15, [2, 6], TOP_B); _m(img, [7], 15, 15, ALLE, TOP_B)
		"parka":
			_m(img, ARM, 0, 15, ALLE, TOP_A); _m(img, A2, 14, 15, ALLE, TOP_B)
			_m(img, B1, 0, 6, ALLE, TOP_A); _m(img, B1, 6, 6, ALLE, TOP_A, 1)
			_m(img, [15], 0, 15, ALLE, TOP_A)
			_m(img, [7], 0, 15, [0], TOP_C, 9); _m(img, [7], 5, 5, [1, 2, 3, 4, 5, 6, 7], TOP_B)
	if top != "frei":
		_muster(img, l.topm, [7] + ARM, TOP_A, TOP_B)
	if l.hose == "latz":
		_m(img, [7], 0, 10, [7, 0, 1], HOSE_A); _m(img, [7], 11, 15, [1, 7], HOSE_A); _m(img, [7], 10, 11, [1, 7], GOLD, 10)
		_m(img, [7], 0, 5, [2, 3, 4, 5, 6], HOSE_A); _m(img, [7], 6, 15, [3, 5], HOSE_A); _m(img, [15], 0, 15, ALLE, HOSE_A)
		_m(img, [7], 6, 8, [0], HOSE_A, 1)


## Muster liegen nur dort, wo vorher Platz `auf` war
static func _muster(img: Image, m: String, glieder: Array, auf: int, mit: int) -> void:
	if m == "":
		return
	for g in glieder:
		var rumpf: bool = g == 7
		var unten: bool = g in A2 or g in B2
		for t in 16:
			for p in 8:
				if _p(img, g, t, p) != auf:
					continue
				var z := _zufall(g, t / 2, p)
				match m:
					"ringel":
						if (t + (16 if unten else 0)) % 4 < 2: _setz(img, g, t, p, mit, -1)
					"brust":
						if (rumpf and t >= 7 and t <= 10) or ((g in A1) and t >= 9 and t <= 12): _setz(img, g, t, p, mit, -1)
						elif rumpf and (t == 6 or t == 11): _setz(img, g, t, p, WEISS, -1)
					"karo":
						var q := (1 if t % 4 == 1 else 0) + (1 if p % 2 == 1 else 0)
						if q == 1: _setz(img, g, t, p, auf, 1)
						elif q == 2: _setz(img, g, t, p, mit, 1)
						if t % 4 == 3 and p % 2 == 0: _setz(img, g, t, p, mit, -1)
					"block":
						if (rumpf and t < 8) or unten: _setz(img, g, t, p, mit, -1)
					"batik":
						var w := (t + p * 2 + (z % 3)) % 6
						if w < 2: _setz(img, g, t, p, mit, -1)
						elif w == 2: _setz(img, g, t, p, mit, 2)
						elif w == 5: _setz(img, g, t, p, auf, 2)
					"punkte":
						if t % 4 == 1 and (p + t / 4) % 2 == 0: _setz(img, g, t, p, mit, 10)
						elif t % 4 == 2 and (p + t / 4) % 2 == 0: _setz(img, g, t, p, mit, 10)
					"camo":
						if z % 7 < 2: _setz(img, g, t, p, mit, -1)
						elif z % 7 == 2: _setz(img, g, t, p, auf, 8)
						elif z % 7 == 3: _setz(img, g, t, p, mit, 1)
					"flammen":
						var h := [5, 3, 6, 4, 7, 3, 5, 4][p] as int
						if rumpf:
							if t < h - 1: _setz(img, g, t, p, mit, 10)
							elif t == h - 1: _setz(img, g, t, p, mit, 11)
						elif unten and t > 15 - h: _setz(img, g, t, p, mit, 10)
						elif unten and t == 15 - h: _setz(img, g, t, p, mit, 11)
					"blitz":
						if rumpf and ((p == 0 and t >= 7 and t <= 11) or (p == 1 and t >= 10 and t <= 12) or (p == 7 and t >= 6 and t <= 8)): _setz(img, g, t, p, mit, 10)
					"halb":
						if (rumpf and (p == 1 or p == 2 or p == 3)) or g == 8 or g == 9 or g == 1 or g == 2: _setz(img, g, t, p, mit, -1)
					"nummer":
						if rumpf and p == 4 and t >= 5 and t <= 12 and t != 8: _setz(img, g, t, p, mit, 10)
						elif rumpf and p == 0 and t >= 9 and t <= 11: _setz(img, g, t, p, mit, 10)
					"nadel":
						if p == 2: _setz(img, g, t, p, mit, -1)


static func _zufall(a: int, b: int, c: int) -> int:
	return absi(hash(a * 131 + b * 17 + c * 7 + 5)) % 997


static func _hose(img: Image, l: Dictionary) -> void:
	var h: String = l.hose
	_m(img, [15], 8, 15, ALLE, HOSE_A)
	_m(img, SCH, 4, 4, ALLE, HOSE_A)
	var so := {"kurz": 14, "mittel": 10, "hoch": 3, "ringel": 2}[l.socke] as int
	# Socken zuerst, die Hose liegt darüber
	_m(img, B2, so, 15, ALLE, SOCKE, 0, false)
	if l.socke == "ringel":
		for t in range(so, 15, 4): _m(img, B2, t, t + 1, ALLE, SCHUH_A, 0, false)
	elif l.socke != "kurz":
		_m(img, B2, so + 1, so + 1, ALLE, SCHUH_A, 0, false)
	match h:
		"jeans", "zerrissen", "latz":
			_m(img, B1 + B2, 0, 15, ALLE, HOSE_A); _m(img, B2, 14, 15, ALLE, HOSE_A, 2)
			if h == "zerrissen":
				_m(img, B1, 14, 15, VORN, HAUT_); _m(img, B2, 0, 1, [0, 1], HAUT_); _m(img, [1], 8, 9, [0, 1], HAUT_); _m(img, [5], 6, 7, [7, 0], HAUT_)
		"baggy": _m(img, B1 + B2, 0, 15, ALLE, HOSE_A)
		"cargo":
			_m(img, B1 + B2, 0, 15, ALLE, HOSE_A); _m(img, B1, 7, 12, [2, 3], HOSE_A, 1); _m(img, B1, 7, 7, [2, 3], HOSE_B); _m(img, B2, 3, 7, [2], HOSE_A, 1)
		"jogger":
			_m(img, B1 + B2, 0, 15, ALLE, HOSE_A); _m(img, B1 + B2, 0, 15, [2], HOSE_B); _m(img, B2, 13, 15, ALLE, HOSE_A, 1)
		"slim": _m(img, B1 + B2, 0, 15, ALLE, HOSE_A, 0, false)
		"legging":
			_m(img, B1 + B2, 0, 15, ALLE, HOSE_A, 9, false); _m(img, B1 + B2, 0, 15, [7, 0, 1], HOSE_A, 10, false); _m(img, B1 + B2, 0, 15, [2], HOSE_B, 10, false)
		"dreiviertel": _m(img, B1, 0, 15, ALLE, HOSE_A); _m(img, B2, 0, 7, ALLE, HOSE_A); _m(img, B2, 7, 7, ALLE, HOSE_A, 1)
		"shorts": _m(img, B1, 0, 15, ALLE, HOSE_A); _m(img, B2, 0, 1, ALLE, HOSE_A, 1)
		"kurz": _m(img, B1, 0, 7, ALLE, HOSE_A); _m(img, B1, 7, 7, ALLE, HOSE_A, 2)
	if l.hosem != "":
		_muster(img, l.hosem, B1 + B2, HOSE_A, HOSE_B)
	if not (h in ["dreiviertel", "shorts", "kurz"]):
		return
	_m(img, SCH, 4, 4, ALLE, SOCKE)


static func _schuhe(img: Image, l: Dictionary) -> void:
	_m(img, SCH, 0, 0, ALLE, SCHUH_A); _m(img, SCH, 1, 1, ALLE, SCHUH_B); _m(img, SCH, 2, 2, ALLE, SCHUH_B); _m(img, SCH, 3, 3, ALLE, DUNKEL)
	match l.schuh:
		"canvas": _m(img, SCH, 1, 1, ALLE, SCHUH_A); _m(img, SCH, 2, 2, ALLE, WEISS, 10); _m(img, SCH, 3, 3, ALLE, SCHUH_B, 10)
		"high": _m(img, B2, 13, 15, ALLE, SCHUH_A); _m(img, B2, 13, 13, ALLE, SCHUH_B); _m(img, SCH, 4, 4, ALLE, SCHUH_A)
		"slipper": _m(img, SCH, 0, 0, ALLE, SCHUH_A); _m(img, SCH, 1, 1, ALLE, DUNKEL, 9); _m(img, SCH, 2, 2, ALLE, WEISS, 10); _m(img, SCH, 3, 3, ALLE, WEISS, 11)
		"boots": _m(img, B2, 10, 15, ALLE, SCHUH_A); _m(img, B2, 10, 10, ALLE, SCHUH_B); _m(img, SCH, 1, 1, ALLE, SCHUH_A, 1); _m(img, SCH, 2, 2, ALLE, DUNKEL, 9); _m(img, SCH, 3, 3, ALLE, SCHUH_B); _m(img, SCH, 4, 4, ALLE, SCHUH_A)


static func _extras(img: Image, l: Dictionary) -> void:
	if l.tattoo:
		for g in ARM + B2:
			for t in 16:
				for p in 8:
					if _p(img, g, t, p) == HAUT_ and _zufall(g, t / 2, p / 2 + 3) % 5 < 2: _setz(img, g, t, p, TATTOO, -1)
		for t in range(8, 13):
			if _p(img, 7, t, 4) == HAUT_: _setz(img, 7, t, 4, TATTOO, 10)
	if l.knie:
		_m(img, B1, 13, 15, VORN, PAD, 9); _m(img, B2, 0, 2, VORN, PAD, 9); _m(img, B1, 14, 15, [0], PAD, 11); _m(img, B2, 0, 1, [0], PAD, 10); _m(img, B2, 3, 3, ALLE, PAD, 8)
	if l.ellbogen:
		_m(img, A1, 13, 15, [6, 7, 0, 1], PAD, 9); _m(img, A2, 0, 2, [6, 7, 0, 1], PAD, 9); _m(img, A1, 14, 15, [7, 0], PAD, 11)
	if l.handschuh:
		_m(img, HA, 0, 15, ALLE, HANDSCH); _m(img, A2, 14, 15, ALLE, HANDSCH, 1)
	if l.band:
		_m(img, A2, 11, 13, ALLE, BAND)
	if l.uhr:
		_m(img, [9], 13, 14, ALLE, GOLD, 10); _m(img, [9], 13, 14, [0], WEISS, 11)
	if l.gurt:
		_m(img, [15], 0, 7, ALLE, GURT, 9); _m(img, [15], 0, 7, [0], GOLD, 11); _m(img, [7], 0, 0, ALLE, GURT, 9)
