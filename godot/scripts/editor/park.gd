class_name Park
extends RefCounted
## Eigene Parks: Bauteil-Katalog, Bau eines SkateLevels aus Daten und Teilen-Codes.
## Park-Daten: {"v":1, "name", "theme", "w", "h", "start":[x,y,rot], "p":[[id, x, y, rot, len], ...]}

const GRID := 16
const THEMES := ["park", "plaza", "hangar", "school", "docks", "mall", "canal", "roof", "winter", "foundry"]
const THEME_NAMES := {"park": "Park", "plaza": "Plaza", "hangar": "Hangar", "school": "Schulhof", "docks": "Hafen", "mall": "Mall",
	"canal": "Kanal", "roof": "Dach", "winter": "Winter", "foundry": "Gießerei"}
const SIZES := [[960, 704], [1280, 896], [1600, 1088]]
const MAX_PIECES := 160

## t: Bauart · h: Höhe · d: Tiefe · len: [min, max, Standard] · rots: erlaubte Drehungen
const PIECES := [
	{"id": "qp", "name": "Quarterpipe", "t": "ramp", "kind": "quarter", "h": 56, "d": 44, "len": [64, 384, 160], "rots": 3},
	{"id": "vert", "name": "Vert-Wand", "t": "ramp", "kind": "quarter", "h": 96, "d": 60, "len": [96, 384, 192], "rots": 3},
	{"id": "bank", "name": "Bank-Rampe", "t": "ramp", "kind": "bank", "h": 30, "d": 56, "len": [48, 384, 128], "rots": 3},
	{"id": "kick", "name": "Kicker", "t": "ramp", "kind": "kicker", "h": 22, "d": 36, "len": [32, 128, 48], "rots": 3},
	{"id": "stairs", "name": "Treppe", "t": "ramp", "kind": "stairs", "h": 32, "d": 64, "len": [48, 192, 96], "rots": 3},
	{"id": "ledge", "name": "Ledge", "t": "box", "kind": "ledge", "h": 16, "d": 16, "len": [32, 384, 128], "rots": 2},
	{"id": "funbox", "name": "Funbox", "t": "box", "kind": "funbox", "h": 16, "d": 64, "len": [64, 320, 128], "rots": 2},
	{"id": "plat", "name": "Plattform", "t": "box", "kind": "platform", "h": 40, "d": 80, "len": [48, 320, 112], "rots": 2},
	{"id": "rail", "name": "Rail", "t": "rail", "kind": "rail", "h": 12, "len": [48, 448, 192], "rots": 2},
	{"id": "pipe", "name": "Rohr", "t": "rail", "kind": "pipe", "h": 8, "len": [48, 448, 160], "rots": 2},
	{"id": "bench", "name": "Sitzbank", "t": "box", "kind": "bench", "h": 12, "d": 16, "len": [32, 128, 48], "rots": 2},
	{"id": "planter", "name": "Pflanzkübel", "t": "box", "kind": "planter", "h": 20, "d": 32, "len": [32, 192, 64], "rots": 2},
	{"id": "crate", "name": "Kiste", "t": "box", "kind": "crate", "h": 24, "d": 32, "len": [32, 32, 32], "rots": 1},
	{"id": "car", "name": "Auto", "t": "box", "kind": "car", "h": 22, "d": 36, "len": [64, 64, 64], "rots": 1},
	{"id": "tree", "name": "Baum", "t": "decor", "kind": "tree", "rots": 1},
	{"id": "lamp", "name": "Laterne", "t": "decor", "kind": "lamp", "rots": 1},
	{"id": "cone", "name": "Hütchen", "t": "decor", "kind": "cone", "rots": 1},
	{"id": "barrel", "name": "Fass", "t": "decor", "kind": "barrel", "rots": 1},
	{"id": "letter", "name": "Buchstabe", "t": "pickup", "rots": 1},
	{"id": "start", "name": "Startpunkt", "t": "start", "rots": 4},
]


static func piece(id: String) -> Dictionary:
	for q in PIECES:
		if q.id == id:
			return q
	return PIECES[0]


static func new_park() -> Dictionary:
	var w: int = SIZES[1][0]
	var h: int = SIZES[1][1]
	return {"v": 1, "name": "Mein Park", "theme": "park", "w": w, "h": h, "start": [w / 2, h / 2 + 64, 3], "p": [
		["qp", 32, 192, 0, 384], ["qp", w - 76, 192, 2, 384], ["ledge", w / 2 - 96, h / 2 - 96, 0, 192], ["rail", w / 2 - 128, h / 2 + 160, 0, 256],
		["kick", w / 2 - 176, h / 2 - 32, 2, 48]]}


## Grundfläche eines Bauteils (Weltkoordinaten) – für Vorschau, Löschen und Prüfen
static func footprint(e: Array) -> Rect2:
	var q := piece(str(e[0]))
	var x := float(e[1])
	var y := float(e[2])
	var r := int(e[3])
	var ln := float(e[4]) if e.size() > 4 else 0.0
	match q.t:
		"ramp":
			if r == 1:
				return Rect2(x, y, ln, q.d)
			return Rect2(x, y, q.d, ln)
		"box":
			if q.id == "crate" or q.id == "car":
				return Rect2(x, y, ln, q.d)
			return Rect2(x, y, ln, q.d) if r == 0 else Rect2(x, y, q.d, ln)
		"rail":
			return Rect2(x, y - 4, ln, 8) if r == 0 else Rect2(x - 4, y, 8, ln)
	return Rect2(x - 8, y - 12, 16, 16)


static func height(e: Array) -> float:
	var q := piece(str(e[0]))
	return float(q.get("h", 0))


static func clean(d: Dictionary) -> Dictionary:
	var out := new_park()
	out.p = []
	out.name = str(d.get("name", "Mein Park")).left(24)
	out.theme = str(d.get("theme", "park")) if THEMES.has(str(d.get("theme", ""))) else "park"
	out.w = clampi(int(d.get("w", 1280)), 640, 1600)
	out.h = clampi(int(d.get("h", 896)), 480, 1088)
	var st: Array = d.get("start", [out.w / 2, out.h / 2, 0])
	out.start = [clampi(int(st[0]), 40, out.w - 40), clampi(int(st[1]), 40, out.h - 40), posmod(int(st[2]) if st.size() > 2 else 0, 4)]
	for e in d.get("p", []):
		if not (e is Array) or e.size() < 4:
			continue
		var q := piece(str(e[0]))
		if q.id != str(e[0]) or q.t == "start":
			continue
		var ln := int(e[4]) if e.size() > 4 else 0
		if q.has("len"):
			ln = clampi(ln, q.len[0], q.len[1])
		out.p.append([q.id, clampi(int(e[1]), 0, out.w), clampi(int(e[2]), 0, out.h), posmod(int(e[3]), int(q.rots)), ln])
		if out.p.size() >= MAX_PIECES:
			break
	return out


# ---------- Teilen-Codes ----------

static func encode(d: Dictionary) -> String:
	var c := clean(d)
	var flat := [c.name, c.theme, c.w, c.h, c.start, c.p]
	var raw := JSON.stringify(flat).to_utf8_buffer()
	var z := raw.compress(FileAccess.COMPRESSION_DEFLATE)
	var b64 := Marshalls.raw_to_base64(z).replace("+", "-").replace("/", "_").replace("=", "")
	return "CC1-" + b64


static func decode(code: String) -> Dictionary:
	var s := code.strip_edges()
	var i := s.find("CC1-")
	if i < 0:
		return {}
	s = s.substr(i + 4)
	var stop := s.length()
	for k in s.length():
		var ch := s[k]
		if not (ch.is_valid_identifier() or ch.is_valid_int() or ch == "-" or ch == "_"):
			stop = k
			break
	s = s.left(stop).replace("-", "+").replace("_", "/")
	while s.length() % 4 != 0:
		s += "="
	var z := Marshalls.base64_to_raw(s)
	if z.is_empty():
		return {}
	var raw := z.decompress_dynamic(200000, FileAccess.COMPRESSION_DEFLATE)
	var j = JSON.parse_string(raw.get_string_from_utf8())
	if not (j is Array) or j.size() < 6:
		return {}
	return clean({"name": j[0], "theme": j[1], "w": j[2], "h": j[3], "start": j[4], "p": j[5]})


# ---------- Level bauen ----------

static func build(d: Dictionary) -> SkateLevel:
	var c := clean(d)
	var lv := SkateLevel.new()
	lv.name = "Park"
	lv.level_id = "custom"
	lv.display_name = c.name
	lv.theme = c.theme
	lv.size = Vector2i(c.w, c.h)
	lv.wall_text = c.name.to_upper()
	lv.collect_name = "Sticker"
	lv.collect_icon = "spray"
	for nm in ["Ground", "Ramps", "Objects", "Lights", "Pickups", "Gaps"]:
		var n := Node2D.new()
		n.name = nm
		if nm == "Objects" or nm == "Pickups":
			n.y_sort_enabled = true
		lv.add_child(n)
	var st := Marker2D.new()
	st.name = "Start"
	st.position = Vector2(c.start[0], c.start[1])
	st.rotation = int(c.start[2]) * PI / 2
	lv.add_child(st)
	var letters := 0
	for e in c.p:
		var n := make_node(e, letters)
		if n == null:
			continue
		if str(e[0]) == "letter":
			letters += 1
		lv.get_node(parent_of(e)).add_child(n)
	# gleichmäßig verteilte Lichter
	for ly in range(1, 3):
		for lx in range(1, 4):
			var l := SkateLight.new()
			l.position = Vector2(c.w * lx / 4.0, c.h * ly / 3.0)
			l.radius = 220
			lv.get_node("Lights").add_child(l)
	return lv


static func parent_of(e: Array) -> String:
	var q := piece(str(e[0]))
	match q.t:
		"ramp": return "Ramps"
		"pickup": return "Pickups"
	return "Objects"


static func make_node(e: Array, letter_idx := 0) -> Node2D:
	var q := piece(str(e[0]))
	var x := int(e[1])
	var y := int(e[2])
	var r := int(e[3])
	var ln := int(e[4]) if e.size() > 4 else 0
	match q.t:
		"ramp":
			var n := SkateRamp.new()
			n.kind = q.kind
			n.dir = ["W", "N", "E"][clampi(r, 0, 2)]
			n.height = int(q.h)
			var fp := footprint(e)
			n.position = Vector2(x, y)
			n.size = Vector2i(int(fp.size.x), int(fp.size.y))
			return n
		"box":
			var n := SkateBox.new()
			n.kind = q.kind
			n.height = int(q.h)
			var fp := footprint(e)
			n.position = Vector2(x, y)
			n.size = Vector2i(int(fp.size.x), int(fp.size.y))
			n.color = (x / 16 + y / 16) % 4
			if q.kind == "funbox":
				n.label = "CC"
			return n
		"rail":
			var n := SkateRail.new()
			n.kind = q.kind
			n.height = int(q.h)
			n.position = Vector2(x, y)
			n.end = Vector2i(ln, 0) if r == 0 else Vector2i(0, ln)
			return n
		"decor":
			var n := SkateDecor.new()
			n.kind = q.kind
			n.position = Vector2(x, y)
			return n
		"pickup":
			if letter_idx >= 5:
				return null
			var n := SkatePickup.new()
			n.kind = "letter"
			n.letter = "GRIND"[letter_idx]
			n.z = 20
			n.position = Vector2(x, y)
			return n
	return null
