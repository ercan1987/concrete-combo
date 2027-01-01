@tool
extends Node
## Spieldaten: Skater, Boards, Tricks, Schwierigkeitsstufen, Themes, Musik.
## Alles hier lässt sich direkt ändern (Preise, Punkte, Werte) – das Spiel liest es beim Start.

const STATS := [["air", "Air"], ["ollie", "Ollie"], ["speed", "Speed"], ["spin", "Spin"], ["landing", "Landung"], ["rail", "Rail-Balance"], ["manual", "Manual-Balance"]]

## Recolor-Parameter je Kleidungsteil: [Farbton, Sättigung, Helligkeitsfaktor]
## Die Crew (Story, Vorlagen im Baukasten). Gespielt wird immer der eigene Skater: Nummer ME, siehe char_at().
const ME := 5
const STILE := ["Allrounder", "Vert", "Street", "Speed & Spin", "Big Air"]
const CHARS := [
	{"id": "kai", "name": "Kai Brenner", "tag": "Allrounder", "bio": "Kopfhörer immer auf, Hoodie immer an. Kann von allem etwas – ideal zum Einstieg.",
	 "stats": {"air": 6, "ollie": 6, "speed": 6, "spin": 6, "landing": 6, "rail": 6, "manual": 6},
	 "skins": [{"name": "Original", "cost": 0, "p": {"hair": [52, 92, 220], "jacket": [208, 56, 64], "shirt": [240, 240, 246], "pants": [52, 78, 128], "acc": [250, 204, 64]}, "c": {}},
		{"name": "Nachtschicht", "cost": 900, "p": {"hair": [150, 90, 230], "jacket": [36, 34, 48], "shirt": [230, 230, 240], "pants": [28, 28, 40], "acc": [70, 220, 240]}, "c": {"hair": [265, 0.6, 1], "acc": [185, 0.8, 1.1], "jacket": [230, 0.35, 0.9]}},
		{"name": "Glut", "cost": 1400, "p": {"hair": [250, 110, 40], "jacket": [250, 140, 40], "shirt": [40, 36, 44], "pants": [40, 36, 44], "acc": [255, 240, 200]}, "c": {"hair": [12, 0.8, 1.1], "acc": [40, 0.85, 1.2], "jacket": [0, 0.3, 0.9], "pants": [220, 0.35, 1]}},
		{"name": "Goldjunge", "cost": 2600, "p": {"hair": [255, 214, 90], "jacket": [245, 240, 230], "shirt": [230, 180, 40], "pants": [200, 170, 90], "acc": [230, 180, 40]}, "c": {"hair": [45, 0.7, 1.3], "acc": [45, 0.9, 1.3], "jacket": [40, 0.25, 1.4], "pants": [0, 0, 0.8]}}]},
	{"id": "mila", "name": "Mila Novak", "tag": "Vert-Queen", "bio": "Knieschoner, Pferdeschwanz, keine Angst vor Höhe. Lebt in der Halfpipe.",
	 "stats": {"air": 8, "ollie": 5, "speed": 6, "spin": 7, "landing": 7, "rail": 4, "manual": 5},
	 "skins": [{"name": "Standard", "cost": 0, "p": {"hair": [255, 92, 170], "jacket": [40, 190, 190], "shirt": [250, 250, 255], "pants": [36, 34, 48], "acc": [255, 214, 64]}, "c": {"hair": [330, 0.6, 1.25], "acc": [165, 0.7, 1.2], "jacket": [180, 0.3, 1.25], "pants": [235, 0.35, 1]}},
		{"name": "Polarlicht", "cost": 900, "p": {"hair": [120, 240, 220], "jacket": [90, 80, 220], "shirt": [200, 255, 240], "pants": [30, 40, 70], "acc": [180, 120, 255]}, "c": {"hair": [180, 0.45, 1.4], "acc": [280, 0.7, 1.2], "jacket": [200, 0.35, 1.3], "pants": [260, 0.4, 0.9]}},
		{"name": "Kirsche", "cost": 1400, "p": {"hair": [180, 20, 50], "jacket": [250, 250, 250], "shirt": [230, 40, 70], "pants": [40, 20, 30], "acc": [230, 40, 70]}, "c": {"hair": [350, 0.75, 0.9], "acc": [0, 0.85, 1.1], "jacket": [340, 0.25, 1.1], "pants": [0, 0, 0.7]}},
		{"name": "Neon", "cost": 2600, "p": {"hair": [140, 255, 60], "jacket": [24, 24, 30], "shirt": [255, 60, 200], "pants": [20, 20, 26], "acc": [255, 60, 200]}, "c": {"hair": [110, 0.9, 1.3], "acc": [310, 0.9, 1.3], "jacket": [0, 0, 0.7], "pants": [0, 0, 0.6]}}]},
	{"id": "theo", "name": "Theo Okoye", "tag": "Street-Technik", "bio": "Flanellhemd, Locs, Rucksack voller Wachs. Grindet alles, was nicht wegläuft.",
	 "stats": {"air": 4, "ollie": 6, "speed": 5, "spin": 5, "landing": 6, "rail": 8, "manual": 8},
	 "skins": [{"name": "Standard", "cost": 0, "p": {"hair": [44, 34, 36], "skin": [126, 82, 56], "jacket": [52, 140, 84], "shirt": [245, 245, 240], "pants": [176, 154, 104], "acc": [244, 124, 44]}, "c": {"hair": [240, 0.15, 0.45], "skin": [22, 0.5, 0.62], "acc": [140, 0.7, 1.1], "jacket": [80, 0.3, 1.05], "pants": [38, 0.35, 1.1]}},
		{"name": "Tarnfarbe", "cost": 900, "p": {"hair": [44, 34, 36], "skin": [126, 82, 56], "jacket": [96, 110, 60], "shirt": [230, 220, 190], "pants": [70, 80, 50], "acc": [200, 180, 90]}, "c": {"hair": [240, 0.15, 0.45], "skin": [22, 0.5, 0.62], "acc": [60, 0.5, 1.1], "jacket": [95, 0.4, 0.95], "pants": [70, 0.3, 0.8]}},
		{"name": "Eisblau", "cost": 1400, "p": {"hair": [44, 34, 36], "skin": [126, 82, 56], "jacket": [70, 150, 220], "shirt": [245, 250, 255], "pants": [230, 230, 240], "acc": [120, 220, 255]}, "c": {"hair": [240, 0.15, 0.45], "skin": [22, 0.5, 0.62], "acc": [190, 0.7, 1.3], "jacket": [200, 0.15, 1.6], "pants": [215, 0.5, 0.9]}},
		{"name": "Royal", "cost": 2600, "p": {"hair": [44, 34, 36], "skin": [126, 82, 56], "jacket": [110, 50, 170], "shirt": [244, 196, 48], "pants": [30, 30, 60], "acc": [244, 196, 48]}, "c": {"hair": [240, 0.15, 0.45], "skin": [22, 0.5, 0.62], "acc": [48, 0.9, 1.3], "jacket": [275, 0.55, 1.1], "pants": [48, 0.6, 1.2]}}]},
	{"id": "yuki", "name": "Yuki Hara", "tag": "Speed & Spin", "bio": "Trainingsjacke und Skibrille. Die Schnellste auf dem Brett, dreht sich wie ein Kreisel.",
	 "stats": {"air": 5, "ollie": 5, "speed": 8, "spin": 8, "landing": 6, "rail": 5, "manual": 5},
	 "skins": [{"name": "Standard", "cost": 0, "p": {"hair": [232, 234, 244], "skin": [246, 214, 190], "jacket": [120, 64, 206], "shirt": [250, 250, 255], "pants": [96, 52, 176], "acc": [60, 224, 236]}, "c": {"hair": [220, 0.06, 1.7], "acc": [190, 0.8, 1.2], "jacket": [275, 0.45, 1.05], "pants": [0, 0, 0.65], "skin": [20, 0.25, 1.05]}},
		{"name": "Sakura", "cost": 900, "p": {"hair": [255, 180, 210], "skin": [246, 214, 190], "jacket": [255, 236, 244], "shirt": [255, 90, 150], "pants": [250, 170, 200], "acc": [255, 90, 150]}, "c": {"hair": [340, 0.35, 1.5], "acc": [330, 0.7, 1.2], "jacket": [340, 0.2, 1.5], "pants": [280, 0.3, 0.9], "skin": [20, 0.25, 1.05]}},
		{"name": "Cyber", "cost": 1400, "p": {"hair": [40, 240, 255], "skin": [246, 214, 190], "jacket": [22, 24, 32], "shirt": [255, 40, 200], "pants": [22, 24, 32], "acc": [255, 40, 200]}, "c": {"hair": [185, 0.8, 1.2], "acc": [310, 0.9, 1.2], "jacket": [0, 0, 0.55], "pants": [185, 0.6, 1]}},
		{"name": "Tiger", "cost": 2600, "p": {"hair": [255, 150, 30], "skin": [246, 214, 190], "jacket": [255, 140, 20], "shirt": [20, 20, 24], "pants": [20, 20, 24], "acc": [255, 230, 80]}, "c": {"hair": [30, 0.9, 1.2], "acc": [30, 0.9, 1.3], "jacket": [30, 0.5, 1.2], "pants": [0, 0, 0.55]}}]},
	{"id": "bruno", "name": "Bruno Kessler", "tag": "Big Air", "bio": "Bart, Kappe verkehrt rum, Arme wie Baumstämme. Springt am höchsten, landet fast alles.",
	 "stats": {"air": 7, "ollie": 8, "speed": 5, "spin": 4, "landing": 8, "rail": 5, "manual": 5},
	 "skins": [{"name": "Standard", "cost": 0, "p": {"hair": [150, 78, 36], "skin": [214, 158, 118], "jacket": [244, 132, 40], "shirt": [244, 244, 240], "pants": [98, 108, 68], "acc": [44, 64, 126]}, "c": {"hair": [24, 0.8, 1.15], "acc": [48, 0.85, 1.25], "jacket": [355, 0.45, 1.15], "pants": [218, 0.4, 1.05], "skin": [18, 0.4, 0.9]}},
		{"name": "Holzfäller", "cost": 900, "p": {"hair": [110, 60, 30], "skin": [214, 158, 118], "jacket": [180, 40, 40], "shirt": [40, 40, 44], "pants": [60, 80, 130], "acc": [60, 40, 30]}, "c": {"hair": [20, 0.7, 0.8], "acc": [30, 0.6, 1], "jacket": [140, 0.4, 0.9], "pants": [25, 0.35, 0.9], "skin": [18, 0.4, 0.9]}},
		{"name": "Wüste", "cost": 1400, "p": {"hair": [150, 100, 50], "skin": [214, 158, 118], "jacket": [214, 184, 130], "shirt": [250, 245, 230], "pants": [160, 130, 90], "acc": [120, 90, 60]}, "c": {"hair": [30, 0.5, 0.9], "acc": [25, 0.5, 1], "jacket": [38, 0.3, 1.4], "pants": [30, 0.35, 1], "skin": [18, 0.4, 0.9]}},
		{"name": "Rockstar", "cost": 2600, "p": {"hair": [24, 24, 28], "skin": [214, 158, 118], "jacket": [24, 24, 28], "shirt": [240, 240, 240], "pants": [24, 24, 28], "acc": [200, 30, 40]}, "c": {"hair": [0, 0, 0.4], "acc": [0, 0, 1.6], "jacket": [0, 0, 0.45], "pants": [0, 0, 0.4], "skin": [18, 0.4, 0.9]}}]},
]

const BOARDS := [
	{"name": "Klassik", "cost": 0, "h": 345, "s": 0.65, "vm": 1},
	{"name": "Mint Wave", "cost": 300, "h": 165, "s": 0.6, "vm": 1.2},
	{"name": "Holzmaserung", "cost": 500, "h": 30, "s": 0.55, "vm": 1.05},
	{"name": "Lava", "cost": 700, "h": 18, "s": 0.95, "vm": 1.3},
	{"name": "Galaxie", "cost": 900, "h": 270, "s": 0.7, "vm": 1.1},
	{"name": "Goldrausch", "cost": 1600, "h": 48, "s": 0.9, "vm": 1.4},
	{"name": "Kugellager Pro", "cost": -1, "h": 188, "s": 0.8, "vm": 1.25},
	{"name": "Asphalt Wear", "cost": -1, "h": 350, "s": 0.85, "vm": 0.9},
	{"name": "Grip Tape Riot", "cost": -1, "h": 44, "s": 1.0, "vm": 1.3},
	{"name": "Neon Soda", "cost": -1, "h": 140, "s": 0.95, "vm": 1.3},
	# Kapitel-Boards: Belohnung für alle 10 Ziele eines Levels
	{"name": "Badeschluss", "cost": -2, "lvl": "freibad", "h": 195, "s": 0.85, "vm": 1.25},
	{"name": "Hofpause", "cost": -2, "lvl": "schule", "h": 50, "s": 1.0, "vm": 1.3},
	{"name": "Pier 4", "cost": -2, "lvl": "docks", "h": 210, "s": 0.7, "vm": 0.95},
	{"name": "Ladenschluss", "cost": -2, "lvl": "mall", "h": 300, "s": 0.6, "vm": 1.35},
	{"name": "Betonmischer", "cost": -2, "lvl": "park", "h": 25, "s": 0.35, "vm": 1.0},
	{"name": "Neon Nacht", "cost": -2, "lvl": "plaza", "h": 315, "s": 1.0, "vm": 1.35},
	{"name": "Hochwasser", "cost": -2, "lvl": "kanal", "h": 180, "s": 0.8, "vm": 1.1},
	{"name": "Skyline", "cost": -2, "lvl": "dach", "h": 260, "s": 0.75, "vm": 1.15},
	{"name": "Pulverschnee", "cost": -2, "lvl": "winter", "h": 200, "s": 0.25, "vm": 1.45},
	{"name": "Gussform", "cost": -2, "lvl": "giesserei", "h": 12, "s": 1.0, "vm": 1.2},
]

## Benötigte Ziele zum Freischalten der Level 1–10
const UNLOCK := [0, 3, 7, 12, 17, 23, 29, 36, 44, 52]

## Trick-Katalog: [id, Typ, Name, Punkte, Preis, Animation, Extras]
## Preis 0 = von Anfang an freigeschaltet. Animationen: flip, varial, imp, shove, shove2, hard, tre, flip2, flip3, shove3, north, body, bodyflip, mctwist, under
const TRICK_LIST := [
	["kickflip", "flip", "Kickflip", 100, 0, "flip"], ["heelflip", "flip", "Heelflip", 100, 0, "flip"], ["shove", "flip", "Pop Shove-It", 100, 0, "shove"],
	["impossible", "flip", "Impossible", 150, 0, "imp"], ["varial", "flip", "Varial Kickflip", 150, 0, "varial"], ["hardflip", "flip", "Hardflip", 175, 0, "hard"],
	["treflip", "flip", "360 Flip", 200, 0, "tre"], ["shove360", "flip", "360 Shove-It", 150, 0, "shove2"], ["varialheel", "flip", "Varial Heelflip", 150, 0, "varial"],
	["doublekick", "flip", "Double Kickflip", 220, 400, "flip2"], ["doubleheel", "flip", "Double Heelflip", 220, 400, "flip2"], ["inward", "flip", "Inward Heelflip", 190, 350, "varial"],
	["laser", "flip", "Laser Flip", 260, 700, "tre"], ["bigspin", "flip", "Bigspin", 180, 350, "shove2"], ["ollienorth", "flip", "Ollie North", 160, 300, "north"],
	["olliesouth", "flip", "Ollie South", 160, 300, "north"], ["bodyvarial", "flip", "Body Varial", 180, 350, "body"], ["kfbv", "flip", "Kickflip Body Varial", 240, 600, "bodyflip"],
	["hospital", "flip", "Hospital Flip", 230, 550, "flip"], ["dolphin", "flip", "Dolphin Flip", 220, 500, "imp"], ["fingerflip", "flip", "Fingerflip", 200, 450, "flip"],
	["fsflip", "flip", "Frontside Flip", 210, 450, "tre"], ["shove540", "flip", "540 Shove-It", 260, 700, "shove3"], ["triplekick", "flip", "Triple Kickflip", 320, 900, "flip3"],
	["nollieflip", "flip", "Nollie Flip", 180, 400, "flip"], ["treheel", "flip", "360 Heelflip", 240, 650, "tre"],
	["method", "grab", "Method", 150, 0], ["melon", "grab", "Melon", 150, 0], ["indy", "grab", "Indy", 150, 0], ["nosegrab", "grab", "Nosegrab", 175, 0], ["tailgrab", "grab", "Tailgrab", 175, 0],
	["crossbone", "grab", "Crossbone", 200, 0], ["japan", "grab", "Japan", 200, 0], ["stalefish", "grab", "Stalefish", 200, 0], ["mute", "grab", "Mute", 175, 0],
	["benihana", "grab", "Benihana", 250, 400], ["madonna", "grab", "Madonna", 280, 600], ["rocket", "grab", "Rocket Air", 260, 500], ["judo", "grab", "Judo", 270, 550],
	["roastbeef", "grab", "Roastbeef", 220, 400], ["seatbelt", "grab", "Seatbelt", 230, 450], ["stiffy", "grab", "Stiffy", 220, 400], ["crail", "grab", "Crail Grab", 240, 450],
	["airwalkg", "grab", "Airwalk", 260, 500], ["delmar", "grab", "Del Mar Indy", 240, 450], ["saran", "grab", "Saran Wrap", 300, 800], ["tweak", "grab", "Tweaked Melon", 230, 400],
	["fiftyfifty", "grind", "50-50", 100, 0], ["nosegrind", "grind", "Nosegrind", 120, 0], ["fiveo", "grind", "5-0", 120, 0], ["boardslide", "grind", "Boardslide", 120, 0, "", {"perp": 1}],
	["lipslide", "grind", "Lipslide", 140, 0, "", {"perp": 1}], ["crooked", "grind", "Crooked", 150, 0], ["overcrook", "grind", "Overcrook", 150, 0], ["feeble", "grind", "Feeble", 150, 0], ["smith", "grind", "Smith", 150, 0],
	["noseslide", "grind", "Noseslide", 150, 300, "", {"perp": 1}], ["tailslide", "grind", "Tailslide", 160, 300, "", {"perp": 1}], ["bluntslide", "grind", "Bluntslide", 210, 500, "", {"perp": 1}],
	["noseblunt", "grind", "Nosebluntslide", 230, 600, "", {"perp": 1}], ["salad", "grind", "Salad", 170, 350], ["suski", "grind", "Suski", 170, 350], ["willy", "grind", "Willy", 170, 350],
	["railstand", "grind", "Railstand", 190, 400, "", {"perp": 1}], ["sugarcane", "grind", "Sugarcane", 200, 450],
	["rocktofakie", "lip", "Rock to Fakie", 150, 0, "", {"fk": 1}], ["nosestall", "lip", "Nose Stall", 150, 0], ["axlestall", "lip", "Axle Stall", 150, 0, "", {"fk": 1}],
	["disaster", "lip", "Disaster", 200, 0], ["blunttofakie", "lip", "Blunt to Fakie", 200, 0, "", {"fk": 1}], ["nosepick", "lip", "Nosepick", 200, 0],
	["tailstall", "lip", "Tail Stall", 175, 0, "", {"fk": 1}], ["smithstall", "lip", "Smith Stall", 175, 0], ["feeblestall", "lip", "Feeble Stall", 175, 0],
	["invert", "lip", "Invert", 300, 600], ["handplant", "lip", "Handplant", 280, 500], ["rocknroll", "lip", "Rock and Roll", 200, 300], ["nosebluntstall", "lip", "Nose Blunt Stall", 220, 400],
	["gymnast", "lip", "Gymnast Plant", 320, 700], ["mute_invert", "lip", "Mute Invert", 300, 650],
	["sp_underflip", "special", "Kickflip Underflip", 900, 0, "under", {"sub": "flip"}], ["sp_christ", "special", "Christ Air", 800, 0, "", {"sub": "grab", "rate": 400}],
	["sp_darkslide", "special", "Darkslide", 900, 0, "", {"sub": "grind", "perp": 1, "rate": 300}], ["sp_eggplant", "special", "Eggplant", 800, 0, "", {"sub": "lip"}],
	["sp_mctwist", "special", "McTwist", 1100, 2000, "mctwist", {"sub": "flip"}], ["sp_doublehard", "special", "Double Hardflip", 1100, 2400, "flip2", {"sub": "flip"}],
	["sp_ghettobird", "special", "Late Hardflip", 1000, 2200, "hard", {"sub": "flip"}], ["sp_rocketchrist", "special", "Rocket Christ", 1000, 2200, "", {"sub": "grab", "rate": 450}],
	["sp_benivar", "special", "Benihana Varial", 1000, 2000, "", {"sub": "grab", "rate": 400}], ["sp_hurricane", "special", "Hurricane", 1000, 2200, "", {"sub": "grind", "rate": 320}],
	["sp_casper", "special", "Casper Slide", 950, 1800, "", {"sub": "grind", "perp": 1, "rate": 300}], ["sp_onefoot", "special", "One-Foot Invert", 1000, 2000, "", {"sub": "lip"}],
	# Signature-Tricks: gehören genau einer Figur und werden über erreichte Ziele freigeschaltet
	["sig_kai", "special", "Hoodie Flip", 1400, 0, "bodyflip", {"sub": "flip", "sig": "kai", "need": 6}],
	["sig_mila", "special", "Pferdeschwanz-Invert", 1350, 0, "", {"sub": "lip", "sig": "mila", "need": 10}],
	["sig_theo", "special", "Rucksack-Darkslide", 1350, 0, "", {"sub": "grind", "perp": 1, "rate": 340, "sig": "theo", "need": 14}],
	["sig_yuki", "special", "Tornado Flip", 1500, 0, "tre", {"sub": "flip", "sig": "yuki", "need": 18}],
	["sig_bruno", "special", "Baumstamm-Christ", 1450, 0, "", {"sub": "grab", "rate": 480, "sig": "bruno", "need": 22}],
]

const DIRS := ["", "u", "d", "l", "r", "ul", "ur", "dl", "dr"]
const DIRLABEL := {"": "—", "u": "↑", "d": "↓", "l": "←", "r": "→", "ul": "↖", "ur": "↗", "dl": "↙", "dr": "↘"}
const DEFAULT_SLOTS := {
	"flip": {"": "kickflip", "l": "heelflip", "r": "varial", "u": "impossible", "d": "shove", "ul": "hardflip", "ur": "treflip", "dl": "shove360", "dr": "varialheel"},
	"grab": {"": "method", "l": "melon", "r": "indy", "u": "nosegrab", "d": "tailgrab", "ul": "crossbone", "ur": "japan", "dl": "stalefish", "dr": "mute"},
	"grind": {"": "fiftyfifty", "u": "nosegrind", "d": "fiveo", "l": "boardslide", "r": "lipslide", "ul": "crooked", "ur": "overcrook", "dl": "feeble", "dr": "smith"},
	"lip": {"": "rocktofakie", "u": "nosestall", "d": "axlestall", "l": "disaster", "r": "blunttofakie", "ul": "nosepick", "ur": "tailstall", "dl": "smithstall", "dr": "feeblestall"},
	"special": {"flip": "sp_underflip", "grab": "sp_christ", "grind": "sp_darkslide", "lip": "sp_eggplant"},
}
const TCATS := [["flip", "Flips"], ["grab", "Grabs"], ["grind", "Grinds"], ["lip", "Lip Tricks"], ["special", "Specials"]]

## Schwierigkeitsstufen
const DIFFS := [
	{"name": "Einsteiger", "land": 0.55, "flipBail": false, "balK": 0.45, "snap": 19.0, "gbuf": 0.6, "ollieOnPress": true, "turn": 5.6, "acc": 240.0, "spinWin": 0.45, "manWin": 0.5},
	{"name": "Normal", "land": 0.18, "flipBail": true, "balK": 0.8, "snap": 17.0, "gbuf": 0.45, "ollieOnPress": false, "turn": 4.6, "acc": 190.0, "spinWin": 0.25, "manWin": 0.35},
	{"name": "Profi", "land": 0.0, "flipBail": true, "balK": 1.0, "snap": 10.0, "gbuf": 0.3, "ollieOnPress": false, "turn": 3.8, "acc": 150.0, "spinWin": 0.2, "manWin": 0.3},
]

## Jukebox – eigene Songs einfach als .ogg in assets/music/ legen und hier eintragen
const TRACKS := [
	{"title": "Kickflip Kids", "artist": "Grip Tape Riot", "genre": "Punkrock", "file": "res://assets/music/01_kickflip_kids.ogg"},
	{"title": "Concrete Waves", "artist": "Night Bus Club", "genre": "Indie Rock", "file": "res://assets/music/02_concrete_waves.ogg"},
	{"title": "Boom Bap Bowl", "artist": "MC Kugellager", "genre": "Hip-Hop", "file": "res://assets/music/03_boom_bap_bowl.ogg"},
	{"title": "Ledge Lords", "artist": "808 Haie", "genre": "Trap", "file": "res://assets/music/04_ledge_lords.ogg"},
	{"title": "Rail Riot", "artist": "Halfpipe Heroes", "genre": "Hard Rock", "file": "res://assets/music/05_rail_riot.ogg"},
	{"title": "Sunset Session", "artist": "Polaroid Kids", "genre": "Indie Pop", "file": "res://assets/music/06_sunset_session.ogg"},
	{"title": "Bordstein Cypher", "artist": "Bordstein Kollektiv", "genre": "Rap-Beat", "file": "res://assets/music/07_bordstein_cypher.ogg"},
	{"title": "Wheelbite Boogie", "artist": "The Wheelbites", "genre": "Garage Rock", "file": "res://assets/music/08_wheelbite_boogie.ogg"},
	{"title": "Neon Owls", "artist": "Lo-Fi Plaza", "genre": "Lo-Fi Hip-Hop", "file": "res://assets/music/09_neon_owls.ogg"},
	{"title": "Final Grind", "artist": "Bailout", "genre": "Skate Punk", "file": "res://assets/music/10_final_grind.ogg"},
	{"title": "Grind Time Ghosts", "artist": "Kugellager Crew", "genre": "Post-Punk", "file": "res://assets/music/11_grind_time_ghosts.ogg"},
	{"title": "Manual Mondays", "artist": "Coping Club", "genre": "Lo-Fi Hip-Hop", "file": "res://assets/music/12_manual_mondays.ogg"},
	{"title": "Bowl Burner", "artist": "Grip Tape Riot", "genre": "Skate Punk", "file": "res://assets/music/13_bowl_burner.ogg"},
	{"title": "Nachtschicht", "artist": "808 Haie", "genre": "Trap", "file": "res://assets/music/14_nachtschicht.ogg"},
	{"title": "Pool Party Panic", "artist": "The Wheelbites", "genre": "Surf-Garage", "file": "res://assets/music/15_pool_party_panic.ogg"},
	{"title": "Asphalt Anthem", "artist": "Halfpipe Heroes", "genre": "Hard Rock", "file": "res://assets/music/16_asphalt_anthem.ogg"},
]

## Level-Themes: Boden, Wandstil, Rampenmaterial, Farbtönung, Nacht, Ambient-Partikel
const THEMES := {
	"hangar": {"floor": "concrete", "wall": "metal", "ramp": "wood", "tint": [0.95, 0.97, 1.04], "night": false, "amb": "dust", "side": "#2a2540"},
	"school": {"floor": "asphalt", "wall": "brick", "ramp": "wood", "tint": [1.16, 1.15, 1.14], "night": false, "amb": "leaves", "side": "#6a4034"},
	"docks": {"floor": "concrete", "wall": "warehouse", "ramp": "wood", "tint": [1.04, 0.96, 0.94], "night": false, "amb": "none", "side": "#2c3e50"},
	"mall": {"floor": "tiles", "wall": "glass", "ramp": "metal", "tint": [0.9, 0.92, 0.98], "night": false, "amb": "none", "side": "#3a3f5a"},
	"pool": {"floor": "pavers", "wall": "fence", "ramp": "concrete", "tint": [1.02, 1.0, 0.97], "night": false, "amb": "leaves", "side": "#4a5a3a"},
	"park": {"floor": "smooth", "wall": "fence", "ramp": "concrete", "tint": [0.98, 1, 1.03], "night": false, "amb": "leaves", "side": "#4a5a3a"},
	"plaza": {"floor": "pavers", "wall": "building", "ramp": "concrete", "tint": [0.9, 0.86, 1.05], "night": true, "amb": "none", "side": "#1c1830"},
	"canal": {"floor": "smooth", "wall": "concrete", "ramp": "concrete", "tint": [0.92, 0.96, 1.05], "night": false, "amb": "none", "side": "#4a4e5a"},
	"roof": {"floor": "gravel", "wall": "parapet", "ramp": "wood", "tint": [1.3, 1.2, 1.14], "night": false, "amb": "none", "side": "#3a2e40"},
	"winter": {"floor": "snow", "wall": "cabin", "ramp": "wood", "tint": [0.97, 1, 1.05], "night": false, "amb": "snow", "side": "#5a4636"},
	"airport": {"floor": "tiles", "wall": "glass", "ramp": "metal", "tint": [1.02, 1.02, 1.05], "night": false, "amb": "none", "side": "#3a4058"},
	"apron": {"floor": "asphalt", "wall": "fence", "ramp": "concrete", "tint": [1.0, 1.0, 1.03], "night": false, "amb": "none", "side": "#4a5060"},
	"garage": {"floor": "concrete", "wall": "parapet", "ramp": "concrete", "tint": [0.96, 0.97, 1.02], "night": false, "amb": "none", "side": "#3a3a48"},
	"foundry": {"floor": "metal", "wall": "furnace", "ramp": "metal", "tint": [1.22, 1.02, 0.9], "night": true, "amb": "sparks", "side": "#24181a"},
}

## Reihenfolge der Level in Karriere / Free Skate
const LEVELS := [
	"res://scenes/levels/freibad.tscn", "res://scenes/levels/schule.tscn", "res://scenes/levels/docks.tscn", "res://scenes/levels/mall.tscn",
	"res://scenes/levels/park.tscn", "res://scenes/levels/plaza.tscn", "res://scenes/levels/kanal.tscn", "res://scenes/levels/dach.tscn",
	"res://scenes/levels/winter.tscn", "res://scenes/levels/giesserei.tscn",
]
## Name + Kurzinfo für die Level-Auswahl (ohne die Szene laden zu müssen)
var level_info: Array = []


## Anzahl aller Karriere-Ziele über alle Level
func goal_count() -> int:
	var n := 0
	for li in level_info:
		n += li.goals.size()
	return n

var TRICKS: Dictionary = {}


func _init() -> void:
	for t in TRICK_LIST:
		var e := {"id": t[0], "t": t[1], "n": t[2], "p": t[3], "c": t[4], "a": t[5] if t.size() > 5 else ""}
		if t.size() > 6:
			e.merge(t[6])
		TRICKS[t[0]] = e


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	for path in LEVELS:
		var info := {"id": path.get_file().get_basename(), "name": path.get_file().get_basename().capitalize(), "goals": [], "gaps": []}
		var ps: PackedScene = load(path)
		if ps:
			var st := ps.get_state()
			for ni in st.get_node_count():
				for k in st.get_node_property_count(ni):
					if st.get_node_property_name(ni, k) == "gap_name":
						var gn := str(st.get_node_property_value(ni, k))
						if not info.gaps.has(gn):
							info.gaps.append(gn)
			for i in st.get_node_property_count(0):
				var pn := st.get_node_property_name(0, i)
				var pv = st.get_node_property_value(0, i)
				if pn == "level_id": info.id = pv
				elif pn == "display_name": info.name = pv
				elif pn == "goals": info.goals = pv
				elif pn == "theme": info.theme = pv
		level_info.append(info)


## Gefundene Gaps eines Levels (über alle Läufe) und Gesamtzahl
func gaps_found(lid: String) -> Vector2i:
	var info: Dictionary = {}
	for li in level_info:
		if li.id == lid:
			info = li
	var found: Array = Prog.st().get("gap_names", [])
	var n := 0
	for g in info.get("gaps", []):
		if found.has(lid + ":" + g):
			n += 1
	return Vector2i(n, info.get("gaps", []).size())


func ch() -> Dictionary:
	return char_at(ME)


## Crew-Mitglied oder (ab ME) der eigene Skater. Seine Grundwerte kommen vom gewählten Stil (= Werte eines Crew-Mitglieds), Upgrades obendrauf.
func char_at(i: int) -> Dictionary:
	if i < ME:
		return CHARS[clampi(i, 0, CHARS.size() - 1)]
	var s := stil()
	return {"id": "me", "name": my_name(), "tag": STILE[s], "bio": "", "stats": CHARS[s].stats, "skins": [{"name": "Baukasten", "cost": 0, "c": {}}]}


func stil() -> int:
	return clampi(int(Save.d.get("stil", Save.d.get("char", 0))), 0, STILE.size() - 1)


func my_name() -> String:
	var n: String = str(Save.d.get("name", ""))
	return n if n.length() >= 2 else ("Your skater" if Loc.lang == "en" else "Dein Skater")


func DF() -> Dictionary:
	return DIFFS[int(Save.d.diff)]


func stat_val(c: Dictionary, k: String) -> int:
	return mini(10, int(c.stats[k]) + int(Save.char_save(c.id).up.get(k, 0)))


func upgrade_cost(v: int) -> int:
	return 150 * v + 150


func owns_trick(id: String) -> bool:
	var tr: Dictionary = TRICKS[id]
	if tr.has("sig"):
		return Save.total_goals() >= int(tr.need)
	return int(tr.c) == 0 or Save.d.tricks.has(id)


## Signature-Tricks der Crew, nach nötigen Zielen sortiert
func sig_tricks() -> Array:
	var o := []
	for id in TRICKS:
		if TRICKS[id].has("sig"):
			o.append(TRICKS[id])
	o.sort_custom(func(a, b): return int(a.need) < int(b.need))
	return o


func slot_trick(cat: String, key: String):
	var sl: Dictionary = Save.char_save(ch().id).slots
	var id = sl.get(cat, {}).get(key, null)
	if id != null and TRICKS.has(id):
		return TRICKS[id]
	return null


## Abgeleitete Fahrwerte aus Stats + Schwierigkeit
func derive(c: Dictionary) -> Dictionary:
	var s := {}
	for st in STATS:
		s[st[0]] = stat_val(c, st[0])
	var D := DF()
	return {"s": s, "maxPush": 140.0 + s.speed * 6, "ollie": 128.0 + s.ollie * 4 + (24.0 if D.ollieOnPress else 0.0), "ollieC": 76.0 + s.ollie * 4,
		"vertMul": 1.38 + s.air * 0.035, "pumpCap": 128.0 + s.air * 5, "spin": 5.4 + s.spin * 0.42, "landTol": 0.42 + s.landing * 0.035 + D.land,
		"railK": (1.45 - s.rail * 0.085) * D.balK, "manK": (1.45 - s.manual * 0.085) * D.balK}
