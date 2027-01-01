class_name PixelSkater
extends Node2D
## Die Spielfigur als Pixel-Sprites (Look „Modern“), zusammengesetzt aus dem Baukasten (scripts/figur/look.gd).
## Körper: assets/figur/koerper_<m|w>_<n>.bin (WebP). Ein Bildpunkt ist keine Farbe, sondern eine Stelle am Körper (16 Bit):
##   R = Glied << 4 | Länge t      G = Seite φ << 5 | Stufe << 3 | Stoffrand << 2 | vor dem Board << 1 | vor dem Kopf
##   Welche Farbe dort liegt, steht im Schnittmuster (Look.kleid); „Stoffrand“ wird nur bei weiter Kleidung gezeigt (sonst schmale, nackte Arme/Beine).
## Kopf: je Teil (Gesicht, Haare, Mütze …) ein Bogen mit allen Kopfhaltungen, im Shader nach Tiefe übereinandergelegt.
## Board: kleines 3D-Brett zwischen hinterer und vorderer Körperhälfte. Seine Lage gehört zur Haltung (net.brd: Mitte f/s/u, yaw/pitch/roll);
##   bei Flips kommt die Drehung aus dem Skelett (TrickAnims), darum passt jeder Flip.
## Erzeugt mit konzept/pixel-look/probe (koerper.py, koepfe.py, packen2.py).
##
## Bewegung: Die Haltungen bilden ein Wegenetz (Schlüsselposen + Zwischenbilder je Übergang). _pick sagt, wo auf dem Netz
## die Figur gerade sein soll (_on/_at), _walk läuft auf dem kürzesten Weg dorthin. So springt sie nie von Pose zu Pose.
## Welcher Trick welche Haltung zeigt, steht in FLIPP, GRABP, GRINDP und LIPP.

const DIR_ := "res://assets/figur/"
const PX := 1.5          ## Bildpunkte je Skelett-Einheit
const FORE := 0.75       ## Verkürzung in die Tiefe (Kamera schaut schräg von oben)
const OUT := Color("#141021")
## Flip → [Haltung beim Wegkicken, Haltung am höchsten Punkt]
const FLIPP := {
	"kickflip": ["kick", "flip"], "heelflip": ["heel", "flip"], "shove": ["scoop", "flip"], "impossible": ["imp", "imp"],
	"varial": ["scoop", "flip"], "hardflip": ["hard", "flip"], "treflip": ["scoop", "star"], "shove360": ["scoop", "star"],
	"varialheel": ["heel", "flip"], "doublekick": ["kick", "star"], "doubleheel": ["heel", "star"], "inward": ["heel", "flip"],
	"laser": ["heel", "star"], "bigspin": ["scoop", "pirou"], "ollienorth": ["north", "north"], "olliesouth": ["south", "south"],
	"bodyvarial": ["pirou", "pirou"], "kfbv": ["kick", "pirou"], "hospital": ["kick", "star"], "dolphin": ["hard", "flip"],
	"fingerflip": ["nosegrab", "flip"], "fsflip": ["kick", "pirou"], "shove540": ["scoop", "star"], "triplekick": ["kick", "star"],
	"nollieflip": ["kick", "flip"], "treheel": ["heel", "star"], "sp_underflip": ["kick", "star"], "sig_kai": ["kick", "pirou"],
	"sig_yuki": ["scoop", "pirou"], "sp_doublehard": ["hard", "star"], "sp_ghettobird": ["hard", "pirou"],
}
## Grab → [Haltung, Haltung nach längerem Halten]
const GRABP := {
	"method": ["method", "method_t"], "melon": ["melon", "melon_t"], "indy": ["indy", "indy_t"], "nosegrab": ["nosegrab", "nosegrab_t"],
	"tailgrab": ["tailgrab", "tailgrab_t"], "crossbone": ["crossbone", "crossbone_t"], "japan": ["japan", "japan_t"], "stalefish": ["stalefish", "stalefish_t"],
	"mute": ["mute", "mute_t"], "benihana": ["benihana", "benihana_t"], "madonna": ["madonna", "madonna_t"], "rocket": ["rocket", "rocket_t"],
	"judo": ["judo", "judo_t"], "roastbeef": ["roastbeef", ""], "seatbelt": ["seatbelt", ""], "stiffy": ["stiffy", "stiffy_t"], "crail": ["crail", ""],
	"airwalkg": ["airwalk", "airwalk_t"], "delmar": ["delmar", ""], "saran": ["madonna", "judo"], "tweak": ["tweak", ""],
	"sig_bruno": ["christ", ""], "sp_christ": ["christ", ""], "sp_rocketchrist": ["rchrist", ""], "sp_benivar": ["benihana", "benihana_t"],
}
## Haltungen, die aus einer anderen abgeleitet sind (Schwanken pendelt zu dieser hin)
const ELTERN := {"tweak": "melon", "roastbeef": "stalefish", "seatbelt": "mute", "crail": "indy", "delmar": "indy", "rchrist": "christ",
	"overcrook": "gnose", "feeble": "smith", "blunt": "slb", "nblunt": "slf", "nslide": "slf", "tslide": "slb", "dark": "slf", "casper": "slf", "prim": "slf", "sugar": "smith", "hurr": "crook", "one": "invert"}
const AX := Vector3(0, 0, -1.9)       ## Achse: liegt beim Grinden auf der Stange
const WHEEL_N := Vector3(7.6, 0, -1.9)
const WHEEL_T := Vector3(-7.6, 0, -1.9)
const MID := Vector3(0, 0, -1.0)
## Grind → [Haltung, Board-Drehung zur Fahrtrichtung (Grad), Stelle des Boards auf der Kante]
## Quer-Slides bewusst nur rund 65° statt 90° gedreht: genau quer sähe man Board und Arme nur als schmalen Strich.
const GRINDP := {
	"fiftyfifty": ["g50", 0, AX], "nosegrind": ["gnose", 0, WHEEL_N], "fiveo": ["g5o", 0, WHEEL_T], "boardslide": ["slb", 68, MID], "lipslide": ["slf", -66, MID],
	"crooked": ["crook", 20, WHEEL_N], "overcrook": ["overcrook", -20, WHEEL_N], "feeble": ["feeble", -12, WHEEL_T], "smith": ["smith", 12, WHEEL_T],
	"noseslide": ["nslide", -66, Vector3(9, 0, -1)], "tailslide": ["tslide", 68, Vector3(-9, 0, -1)], "bluntslide": ["blunt", 66, Vector3(-8.5, 0, -1)], "noseblunt": ["nblunt", -64, Vector3(8.5, 0, -1)],
	"salad": ["g5o", -24, WHEEL_T], "suski": ["g5o", 24, WHEEL_T], "willy": ["gnose", -24, WHEEL_N], "railstand": ["prim", -58, Vector3(0, -3.3, 0)], "sugarcane": ["sugar", 15, WHEEL_T],
	"sp_darkslide": ["dark", -58, Vector3(0, 0, 0.6)], "sig_theo": ["dark", 58, Vector3(0, 0, 0.6)], "sp_hurricane": ["hurr", 40, WHEEL_T], "sp_casper": ["casper", -56, Vector3(-8, 0, 0.6)],
}
## Lip-Trick → [Haltung, Board-Drehung, Stelle auf dem Coping]
const LIPP := {
	"rocktofakie": ["stall", 0, Vector3(1, 0, -1)], "nosestall": ["gnose", 0, Vector3(9, 0, -1)], "axlestall": ["g50", 90, AX], "disaster": ["hurr", 90, MID],
	"blunttofakie": ["blunt", 0, Vector3(-8.5, 0, -1)], "nosepick": ["nosegrab", 0, WHEEL_N], "tailstall": ["stall", 0, Vector3(-9, 0, -1)],
	"smithstall": ["smith", 90, WHEEL_T], "feeblestall": ["feeble", 90, WHEEL_T], "invert": ["invert", 0, null], "handplant": ["invert", 0, null],
	"rocknroll": ["slb", 0, MID], "nosebluntstall": ["nblunt", 0, Vector3(8.5, 0, -1)], "gymnast": ["split", 0, null], "mute_invert": ["invert", 180, null],
	"sp_eggplant": ["one", 180, null], "sig_mila": ["split", 0, null], "sp_onefoot": ["one", 0, null],
}
const HAND := {"invert": Vector3(-2.5, 2.5, 0.6), "one": Vector3(-2.5, 2.5, 0.6), "split": Vector3(0, 1.5, 0.6)}      ## stützende Hand beim Handstand
const SH_KOERPER := "shader_type canvas_item;
uniform sampler2D blatt : filter_nearest, repeat_disable;
uniform sampler2D kleid : filter_nearest, repeat_disable;
uniform sampler2D pal : filter_nearest, repeat_disable;
uniform vec4 aura = vec4(0.0);
uniform float lage = 0.0;
vec4 lies(vec2 uv) {
	vec2 q = floor(texture(blatt, uv).rg * 255.0 + 0.5);
	if (q.r < 16.0) return vec4(-1.0);
	float ph = floor(q.g / 32.0); float r = q.g - ph * 32.0;
	float st = floor(r / 8.0); r -= st * 8.0;
	float rand = floor(r / 4.0); r -= rand * 4.0;
	float fb = floor(r / 2.0);
	vec3 k = floor(texture(kleid, vec2((q.r + 0.5) / 256.0, (ph + 0.5) / 8.0)).rgb * 255.0 + 0.5);
	if (rand > 0.5 && k.b < 0.5) return vec4(-1.0);
	float s = k.g > 7.5 ? k.g - 8.0 : (k.g > 1.5 ? min(st + 1.0, 3.0) : (k.g > 0.5 ? max(st - 1.0, 0.0) : st));
	return vec4(k.r * 4.0 + s, fb, r - fb * 2.0, 1.0);
}
bool dran(vec4 v) { return v.w > 0.0 && (lage > 1.5 ? v.z > 0.5 : abs(v.y - lage) < 0.5); }
void fragment() {
	vec4 v = lies(UV);
	COLOR = vec4(0.0);
	if (v.w > 0.0) {
		if (dran(v)) COLOR = vec4(texture(pal, vec2((v.x + 0.5) / 128.0, 0.5)).rgb, 1.0);
	} else {
		vec2 p = TEXTURE_PIXEL_SIZE;
		vec4 a = lies(UV + vec2(p.x, 0.0)); vec4 b = lies(UV - vec2(p.x, 0.0)); vec4 c = lies(UV + vec2(0.0, p.y)); vec4 d = lies(UV - vec2(0.0, p.y));
		if (dran(a) || dran(b) || dran(c) || dran(d)) COLOR = vec4(0.078, 0.063, 0.129, 1.0);
		else if (lage < 0.5 && aura.a > 0.0) {
			p *= 2.0;
			if (max(max(lies(UV + vec2(p.x, 0.0)).w, lies(UV - vec2(p.x, 0.0)).w), max(lies(UV + vec2(0.0, p.y)).w, lies(UV - vec2(0.0, p.y)).w)) > 0.0) COLOR = aura;
		}
	}
}"
const SH_KOPF := "shader_type canvas_item;
uniform sampler2DArray teile : filter_nearest, repeat_disable;
uniform int anzahl = 1;
uniform sampler2D pal : filter_nearest, repeat_disable;
uniform vec4 zelle = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec4 aura = vec4(0.0);
uniform float lage = 2.0;
vec3 lies(vec2 uv) {
	vec3 o = vec3(-1.0, 0.0, 0.0);
	if (uv.x < zelle.x || uv.y < zelle.y || uv.x > zelle.z || uv.y > zelle.w) return o;
	float tief = 0.0;
	for (int i = 0; i < 6; i++) {
		if (i >= anzahl) break;
		vec2 q = floor(textureLod(teile, vec3(uv, float(i)), 0.0).rg * 255.0 + 0.5);
		if (q.r > 0.5 && q.g >= tief) { tief = q.g; o = vec3(floor(q.r / 4.0), mod(q.r, 2.0), 1.0); }
	}
	return o;
}
bool dran(vec3 v) { return v.z > 0.0 && (lage > 1.5 || abs((1.0 - v.y) - lage) < 0.5); }
void fragment() {
	vec3 v = lies(UV);
	COLOR = vec4(0.0);
	if (v.z > 0.0) {
		if (dran(v)) COLOR = vec4(texture(pal, vec2((v.x + 0.5) / 128.0, 0.5)).rgb, 1.0);
	} else {
		vec2 p = TEXTURE_PIXEL_SIZE;
		if (dran(lies(UV + vec2(p.x, 0.0))) || dran(lies(UV - vec2(p.x, 0.0))) || dran(lies(UV + vec2(0.0, p.y))) || dran(lies(UV - vec2(0.0, p.y)))) COLOR = vec4(0.078, 0.063, 0.129, 1.0);
		else if (lage < 0.5 && aura.a > 0.0) {
			p *= 2.0;
			if (max(max(lies(UV + vec2(p.x, 0.0)).z, lies(UV - vec2(p.x, 0.0)).z), max(lies(UV + vec2(0.0, p.y)).z, lies(UV - vec2(0.0, p.y)).z)) > 0.0) COLOR = aura;
		}
	}
}"

static var _shk: Shader
static var _shh: Shader
static var _netz := {}    ## gemeinsames Wegenetz (Namen, Kanten, kürzeste Wege, Kopf- und Rumpfhaltung je Bild)
static var _net := {}     ## je Körper (m/w): Wegenetz + Bildtabelle, Board-Lagen
static var _tex := {}     ## Körper-Seiten je Körper, geladen bei Bedarf
static var _bild0 := {}   ## erste Körper-Seite als Rohdaten (für kleine Vorschaubilder)
static var _teil := {}    ## geladene Kopf- und Rückenteile (Image)
static var _looks := {}   ## fertige Texturen je Aussehen: {kleid, pal, kpal, rpal, kopf, n, rueck}
static var _reihe: Array = []
var holder: Node2D        ## dreht Körper und Board gemeinsam (Salto, Sturzrolle)
var ruck0: Sprite2D       ## Rucksack, Flügel … hinter dem Körper
var kopf0: Sprite2D       ## lange Haare hinter dem Körper
var back: Sprite2D        ## Körperteile hinter dem Board
var deck_n: Node2D
var front: Sprite2D       ## Körperteile vor dem Board
var ruck1: Sprite2D       ## Rucksack … vor dem Körper (man sieht den Rücken)
var kopf1: Sprite2D
var vorn: Sprite2D        ## Arme und Beine vor dem Kopf
var fx_n: Node2D
var _mk: Array = []       ## Materialien Körper, Kopf, Rücken
var _mh: Array = []
var _mr: Array = []
var net := {}
# Ort im Wegenetz: zwischen Pose a und b, u Bilder von a entfernt (a == b: genau auf der Pose)
var na := 0
var nb := 0
var nu := 0.0
var ta := 0
var tb := 0
var tu := 0.0
var catch_up := 0.07      ## in dieser Zeit (s) wird ein Rückstand aufgeholt
var pace := 40.0          ## mindestens so viele Bilder pro Sekunde
var dir := 0
var ang := 0.0            ## Blickrichtung des Boards
var spin := 0.0           ## Drehung des ganzen Bildes (Grad, in 45°-Schritten): Salto, Sturzrolle
var deck_c := Vector3(0, 0, 5)
var deck_b := Basis.IDENTITY
var off := Vector2.ZERO   ## Verschiebung, damit die richtige Stelle des Boards auf Rail, Coping oder Boden liegt
var _grip := 0.0
var _want_off := Vector2.ZERO
var _look_key := ""
var _flipped_air := false   ## in diesem Sprung schon geflippt: danach Beine ausstrecken, nicht noch einmal anziehen
var _pitch := 0.0           ## Restneigung des Boards beim Übergang Absprung -> Flip
var _last_t := -1.0
var _fresh := true
var _from_ride := true      ## Schub beginnt aus dem Stand auf dem Board (nicht aus dem vorigen Schub)
var _push := 0
var _a := 0.0               ## geglättete Blickrichtung
var _trail: Array = []      ## letzte Board-Umrisse (Nachzieher beim Flip)
var _flip := false
var _dizzy := 0.0
var _rig: SkaterRig
var _o := Vector2.ZERO
var _aura := Color(0, 0, 0, 0)


static func has(rig: SkaterRig) -> bool:
	return not rig.look.is_empty() and rig.last_st.get("st", "") != "walk"


func _init() -> void:
	if _shk == null:
		_shk = Shader.new()
		_shk.code = SH_KOERPER
		_shh = Shader.new()
		_shh.code = SH_KOPF
	holder = Node2D.new()
	add_child(holder)
	ruck0 = _sprite(_shh, 2.0, _mr)
	kopf0 = _sprite(_shh, 0.0, _mh)
	back = _sprite(_shk, 0.0, _mk)
	deck_n = Node2D.new()
	holder.add_child(deck_n)
	deck_n.draw.connect(_draw_deck)
	front = _sprite(_shk, 1.0, _mk)
	ruck1 = _sprite(_shh, 2.0, _mr)
	kopf1 = _sprite(_shh, 1.0, _mh)
	vorn = _sprite(_shk, 2.0, _mk)
	fx_n = Node2D.new()
	add_child(fx_n)
	fx_n.draw.connect(_draw_fx)


func _sprite(sh: Shader, lage: float, liste: Array) -> Sprite2D:
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("lage", lage)
	liste.append(m)
	var b := Sprite2D.new()
	b.centered = false
	b.region_enabled = true
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.material = m
	holder.add_child(b)
	return b


# ---------- Aussehen ----------

static func teil(art: String, name: String) -> Image:
	var k := art + "_" + name
	if not _teil.has(k):
		var img := Image.new()
		img.load_webp_from_buffer(FileAccess.get_file_as_bytes(DIR_ + "teile/" + k + ".bin"))
		img.convert(Image.FORMAT_RG8)
		_teil[k] = img
	return _teil[k]


## Welche Bögen ein Aussehen braucht: [[art, name], …]
static func kopfteile(l: Dictionary) -> Array:
	var o := [["gesicht", "%s_%s" % [l.k, l.gesicht]]]
	if l.haar != "":
		o.append(["haarhut" if l.hut in MUETZEN else "haar", l.haar])
	for a in ["bart", "brille", "hals", "hut"]:
		if l[a] != "":
			o.append([a, l[a]])
	return o


## Kopfbedeckungen, unter denen die Haare flach anliegen
const MUETZEN := ["cap", "caph", "trucker", "beanie", "pudel", "bucket", "helm", "kapuze", "bandana", "cowboy", "zylinder", "wikinger"]


## Texturen zu einem Aussehen (zwischengespeichert, die letzten zwölf bleiben im Speicher)
static func texturen(l: Dictionary) -> Dictionary:
	var k := Look.code(l)
	if _looks.has(k):
		return _looks[k]
	var t := {"kleid": ImageTexture.create_from_image(Look.kleid(l)), "pal": ImageTexture.create_from_image(Look.palette(Look.farben_koerper(l))),
		"kpal": ImageTexture.create_from_image(Look.palette(Look.farben_kopf(l)))}
	var bilder: Array[Image] = []
	for x in kopfteile(l):
		bilder.append(teil(x[0], x[1]))
	var ta := Texture2DArray.new()
	ta.create_from_images(bilder)
	t.kopf = ta
	t.n = bilder.size()
	t.flach = ImageTexture.create_from_image(Image.create(bilder[0].get_width(), bilder[0].get_height(), false, Image.FORMAT_L8))
	if l.ruecken != "":
		var r := teil("ruecken", l.ruecken)
		var rb: Array[Image] = [r]
		var ra := Texture2DArray.new()
		ra.create_from_images(rb)
		t.rueck = ra
		t.rpal = ImageTexture.create_from_image(Look.palette(Look.farben_ruecken(l)))
		t.rflach = ImageTexture.create_from_image(Image.create(r.get_width(), r.get_height(), false, Image.FORMAT_L8))
	_looks[k] = t
	_reihe.append(k)
	if _reihe.size() > 12:
		_looks.erase(_reihe.pop_front())
	return t


func _anziehen(l: Dictionary) -> void:
	var k := Look.code(l)
	if k == _look_key:
		return
	_look_key = k
	var t := texturen(l)
	for m in _mk:
		m.set_shader_parameter("kleid", t.kleid)
		m.set_shader_parameter("pal", t.pal)
	for m in _mh:
		m.set_shader_parameter("teile", t.kopf)
		m.set_shader_parameter("anzahl", t.n)
		m.set_shader_parameter("pal", t.kpal)
	for sp in [kopf0, kopf1]:
		sp.texture = t.flach
	if t.has("rueck"):
		for m in _mr:
			m.set_shader_parameter("teile", t.rueck)
			m.set_shader_parameter("anzahl", 1)
			m.set_shader_parameter("pal", t.rpal)
		for sp in [ruck0, ruck1]:
			sp.texture = t.rflach


# ---------- Wegenetz ----------

## Wegenetz und Bildtabellen laden (einmal)
static func _lade_netz() -> void:
	if not _netz.is_empty():
		return
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR_ + "figur.json"))
	var names: Array = d.posen
	var n := names.size()
	var id := {}
	for i in n:
		id[names[i]] = i
	# Kante (a,b) -> [erstes Zwischenbild, Anzahl, Richtung]; Länge = Zwischenbilder + 1
	var edge := {}
	var dist := PackedFloat32Array()
	var hop := PackedInt32Array()
	dist.resize(n * n)
	hop.resize(n * n)
	for i in n * n:
		dist[i] = 0.0 if i / n == i % n else 1e6
		hop[i] = i % n
	var first := n
	for e in d.wege:
		var a := int(e[0]); var b := int(e[1]); var k := int(e[2])
		edge[a * n + b] = [first, k, 1]
		edge[b * n + a] = [first, k, -1]
		dist[a * n + b] = k + 1
		dist[b * n + a] = k + 1
		first += k
	for m in n:
		for i in n:
			var im := dist[i * n + m]
			if im > 1e5:
				continue
			for j in n:
				var q := im + dist[m * n + j]
				if q < dist[i * n + j]:
					dist[i * n + j] = q
					hop[i * n + j] = hop[i * n + m]
	var tab := FileAccess.get_file_as_bytes(DIR_ + "figur_tab.bin").decompress(int(d.roh), FileAccess.COMPRESSION_DEFLATE).to_int32_array()
	var nb_ := int(d.bilder) * int(d.ansichten)
	_netz = {"n": n, "id": id, "names": names, "edge": edge, "dist": dist, "hop": hop, "dirs": int(d.ansichten), "blick": d.blick, "halt": tab.slice(nb_ * 24), "zelle": d.kopf}
	for f in 2:
		var key: String = ["m", "w"][f]
		var brd := PackedFloat32Array(d.brd)
		var s := float(d.statur[key])
		for i in brd.size():
			if i % 6 < 3:
				brd[i] *= s
		var o := _netz.duplicate()
		o.merge({"box": tab.slice(nb_ * 12 * f, nb_ * 12 * (f + 1)), "brd": brd, "seiten": int(d.seiten[key]), "statur": s})
		_net[key] = o
		var leer := []
		leer.resize(int(d.seiten[key]))
		_tex[key] = leer


## Netz eines Körpers ("m"/"w"); alles = auch alle Bildseiten (Ladebildschirm, damit es im Spiel nicht hakt)
static func load_net(key: String, alles := false) -> Dictionary:
	_lade_netz()
	if alles:
		for i in int(_net[key].seiten):
			_seite(key, i)
	return _net[key]


static func _seite(key: String, i: int) -> Texture2D:
	if _tex[key][i] == null:
		var img := Image.new()
		img.load_webp_from_buffer(FileAccess.get_file_as_bytes("%skoerper_%s_%d.bin" % [DIR_, key, i]))
		img.convert(Image.FORMAT_RG8)
		if i == 0:
			_bild0[key] = img.get_data()
			_bild0[key + "w"] = img.get_width()
		_tex[key][i] = ImageTexture.create_from_image(img)
	return _tex[key][i]


func _len(a: int, b: int) -> float:
	return 0.0 if a == b else float(net.edge[a * net.n + b][1]) + 1.0


## Ziel: genau auf einer Pose
func _at(p: String) -> void:
	ta = net.id[p]
	tb = ta
	tu = 0.0


## Ziel: zwischen zwei verbundenen Posen, f = 0 (a) … 1 (b)
func _on(a: String, b: String, f: float) -> void:
	ta = net.id[a]
	tb = net.id[b]
	tu = clampf(f, 0.0, 1.0) * _len(ta, tb)


func _walk(dt: float) -> void:
	var n: int = net.n
	# gleiche Kante, andere Richtung: umdrehen
	if ta == nb and tb == na and na != nb:
		nu = _len(na, nb) - nu
		var h := na; na = nb; nb = h
	if na == ta and nb == tb:
		var gap := tu - nu
		nu += clampf(gap, -1.0, 1.0) * minf(absf(gap), maxf(pace * dt, absf(gap) * dt / maxf(catch_up, dt))) if absf(gap) > 0.001 else 0.0
		return
	var left := -1.0
	for guard in 24:
		# kürzester Weg: über welches Ende der jetzigen Kante zu welchem Ende der Zielkante
		var la := _len(na, nb)
		var lt := _len(ta, tb)
		var best := 1e9
		var via := na
		var to := ta
		for x in [[nb, la - nu], [na, nu]]:      # bei Gleichstand vorwärts (sonst bliebe man auf der Pose stehen)
			for y in [[ta, tu], [tb, lt - tu]]:
				var q: float = float(x[1]) + net.dist[int(x[0]) * n + int(y[0])] + float(y[1])
				if q < best - 0.001:
					best = q; via = x[0]; to = y[0]
		if left < 0.0:
			left = maxf(pace * dt, best * dt / maxf(catch_up, dt))
		# bis zum Ende der Kante laufen
		var need := nu if via == na else la - nu
		if left < need:
			nu += -left if via == na else left
			return
		left -= need
		na = via; nb = via; nu = 0.0
		if via == to:
			# auf die Zielkante einbiegen
			if ta == tb:
				return
			var fwd := via == ta
			na = ta if fwd else tb
			nb = tb if fwd else ta
			nu = minf(left, tu if fwd else lt - tu)
			if not fwd:
				var h2 := na; na = nb; nb = h2
				nu = lt - nu
			return
		nb = net.hop[via * n + to]
		if left <= 0.0:
			return


## Bildnummer für den jetzigen Ort
func _frame() -> int:
	var l := _len(na, nb)
	var i := int(round(nu))
	if na == nb or i <= 0:
		return na
	if i >= int(l):
		return nb
	var e: Array = net.edge[na * net.n + nb]
	return int(e[0]) + (i - 1 if int(e[2]) > 0 else int(e[1]) - i)


# ---------- Zustand → Haltung, Ansicht, Board-Stellung ----------

static func _s(x: float) -> float:
	return SkaterRig.smooth(clampf(x, 0.0, 1.0))


## Balance-Haltung: neutral nahe der Pose, bei Ausschlag zur Gegenhaltung (_w) bzw. zur Ausgangspose hin
func _sway(pose: String, bal: float, t: float) -> void:
	var w := 0.10 * sin(t * 6.0)
	if net.id.has(pose + "_w"):
		_on(pose, pose + "_w", 0.28 + 0.6 * bal + w)
	elif ELTERN.has(pose):
		_on(pose, ELTERN[pose], 0.12 + 0.3 * absf(bal) + w)
	else:
		_at(pose)


func _pick(rig: SkaterRig, dt: float) -> void:
	var st: Dictionary = rig.last_st
	var s: String = st.get("st", "ground")
	var hd := float(st.get("hd", 0.0))
	var byaw := 0.0            # Körperdrehung gegenüber dem Board (Body Varial …)
	var turn_k := 30.0         # wie schnell die gezeichnete Richtung nachkommt
	spin = 0.0
	_flip = false
	if s != "air":
		_flipped_air = false
	var own := false           # true: Board-Drehung kommt aus dem Flip-Ablauf
	var xroll := 0.0           # zusätzliche Board-Rolle (Saran Wrap)
	var contact = null         # Board-Stelle (Vector3) bzw. Hand, die auf der Kante liegen muss
	var hand = null
	var lift := 0.0
	var wave := 0.5 - 0.5 * cos(rig.t * 5.0)
	catch_up = 0.07
	pace = 40.0
	match s:
		"idle", "ground":
			var spd := float(st.get("speed", 0.0))
			# Hocke: Aufladen, hohes Tempo, Kurvenlage – stufenlos
			var squat := maxf(float(st.get("charge", 0.0)) * 1.5 if float(st.get("charge", 0.0)) > 0.04 else 0.0, float(st.get("crouch", 0.0)))
			var low := squat
			low = maxf(low, clampf((spd - 230.0) / 110.0, 0.0, 1.0) * 0.62)
			low = maxf(low, clampf(absf(rig.lean_s) * 1.5 - 0.1, 0.0, 0.45))
			if rig.push_state == 0:
				_push = 0
			elif _push == 0:
				_push = 1
				_from_ride = true
			if float(st.get("land_t", 0.0)) > 0.0:
				_at("land")
				catch_up = 0.045
			elif float(st.get("sketch", 0.0)) > 0.0:
				_on("land", "fall", 0.45 + 0.45 * sin(rig.t * 17.0))
			elif squat > 0.08 or (low > 0.08 and rig.push_state == 0):
				_on("ride", "crouch", low)
				pace = 34.0
			elif rig.push_state == 1:
				var q := clampf(rig.push_t / 0.17, 0.0, 1.0)
				if _from_ride:
					_on("ride", "push1", q)
				else:
					_on("push4", "push1", 0.5 + 0.5 * q)
			elif rig.push_state == 2:
				_from_ride = false
				var q2 := clampf((4.5 - rig.plant.x) / 19.0, 0.0, 1.0)
				if q2 < 0.45:
					_on("push1", "push2", q2 / 0.45)
				else:
					_on("push2", "push3", (q2 - 0.45) / 0.55)
			elif rig.push_state == 3:
				var q3 := clampf(rig.push_t / 0.22, 0.0, 1.0)
				if q3 < 0.55:
					_on("push3", "push4", q3 / 0.55)
				elif st.get("pushing", false):
					_on("push4", "push1", (q3 - 0.55) / 0.45 * 0.5)
				else:
					_on("push4", "ride", (q3 - 0.55) / 0.45)
			elif float(st.get("cheer", 0.0)) > 0.0:
				_on("cheer", "cheer2", 0.5 + 0.5 * sin(float(st.cheer) * 11.0))
			else:
				# ruhiges Mitfedern; nach Landung und Hocke mit etwas Zeit hochkommen
				_on("ride", "ride2", 0.5 - 0.5 * cos(rig.t * (2.4 if spd < 8.0 else 4.2)))
				pace = 30.0
				catch_up = 0.14
		"air":
			var fl = st.get("flip", null)
			var gb = st.get("grab", null)
			if st.has("wr"):
				var wp := "wall" if float(st.wr) > 0 else "wall2"
				_on(wp, wp + "_w", 0.3 + 0.3 * sin(rig.t * 9.0))
			elif fl != null and fl.id == "sp_mctwist":
				# McTwist: Mute-Grab im Salto
				_flipped_air = true
				var pm := clampf(float(fl.ph), 0.0, 1.0)
				if pm < 0.72: _at("mute")
				else: _on("tuck", "fall", (pm - 0.72) / 0.28)
				spin = 360.0 * _s(pm)
			elif fl != null:
				own = true
				_flipped_air = true
				_flip = true
				catch_up = 0.05
				var ph := clampf(float(fl.ph), 0.0, 1.0)
				var seq: Array = FLIPP.get(fl.id, ["kick", "flip"])
				var p0: String = seq[0]
				var p1: String = seq[1]
				if ph < 0.16:
					_on("pop", p0, ph / 0.16)
				elif ph < 0.32:
					_at(p0)            # Kick kurz stehen lassen – daran erkennt man den Trick
				elif p0 != p1 and ph < 0.5:
					_on(p0, p1, (ph - 0.32) / 0.18)
				elif ph < 0.78:
					_at(p1)
				elif p1 == "imp":
					_on("imp", "flip", (ph - 0.78) / 0.22)
				else:
					_on(p1, "fall", (ph - 0.78) / 0.22)
				byaw = deg_to_rad(float(TrickAnims.FLIP.get(fl.id, {}).get("body_yaw", 0.0))) * _s(ph)
			elif gb != null:
				var gp: Array = GRABP.get(gb.id, ["indy", "indy_t"])
				var gt := float(gb.t)
				catch_up = 0.085
				var tw := _s((gt - 0.28) / 0.4)
				if gt < 0.28 or (gp[1] == "" and not ELTERN.has(gp[0])):
					_at(gp[0])
				elif gp[1] != "":
					_on(gp[0], gp[1], tw * (0.8 + 0.2 * sin(rig.t * 5.0)))
				else:
					_on(gp[0], ELTERN[gp[0]], tw * 0.22 * wave)
				# in der Luft so eindrehen, dass Board und Griff gut zu sehen sind (kurz vor der Landung zurück)
				if net.blick.has(gp[0]) and int(st.get("spin_dir", 0)) == 0:
					var hi := posmod(int(round(hd / (TAU / net.dirs))), net.dirs)
					hd += float(net.blick[gp[0]][hi]) * TAU / net.dirs
					turn_k = 14.0
				match gb.id:
					"saran": xroll = TAU * fmod(gt / 0.55, 1.0) if gt > 0.12 else 0.0
					"sig_bruno": hd += TAU * gt / 0.7
					"sp_benivar": hd += TAU * gt / 0.6
			else:
				var at := float(st.get("air_t", 1.0))
				var vz := float(st.get("vz", 0.0))
				var down := clampf((-vz - 15.0) / 110.0, 0.0, 1.0)
				if int(st.get("spin_dir", 0)) != 0 and at > 0.12:
					_at("pirou")       # Spin: Arme eng am Körper wie beim Eiskunstlauf
				elif at < 0.09 and vz > 0.0:
					_at("pop")
					catch_up = 0.05
				elif _flipped_air or (vz < 0.0 and at < 0.2):
					_on("fall", "fall2", wave)
				elif at < 0.3 and down <= 0.0:
					_on("pop", "tuck", (at - 0.09) / 0.2)
				elif down <= 0.0:
					_on("tuck", "tuck2", wave)
				elif down < 1.0:
					_on("tuck", "fall", down)
				else:
					_on("fall", "fall2", wave)
		"grind":
			var gr: Array = GRINDP.get(st.get("gid", ""), GRINDP.fiftyfifty)
			_sway(gr[0], float(st.get("bal", 0.0)), rig.t)
			hd += deg_to_rad(float(gr[1]))
			contact = gr[2]
			turn_k = 18.0
			catch_up = 0.09
		"manual":
			var nose: bool = st.get("nose", false)
			_sway("gnose" if nose else "g5o", float(st.get("bal", 0.0)), rig.t)
			contact = Vector3(7.6 if nose else -7.6, 0, -2.6)
			lift = 2.4
		"lip":
			var lp: Array = LIPP.get(st.get("lid", ""), LIPP.rocktofakie)
			_sway(lp[0], float(st.get("bal", 0.0)), rig.t)
			hd += deg_to_rad(float(lp[1]))
			if lp[2] == null:
				hand = HAND.get(lp[0], Vector3.ZERO)
				hd += 0.35 * sin(rig.t * 1.7) + (rig.t * 2.2 if st.get("lid", "") == "sig_mila" else 0.0)
			else:
				contact = lp[2]
			turn_k = 14.0
			catch_up = 0.11
		"bail":
			# T läuft von 0 bis 1,4: Abflug (bei harten Stürzen mit Rolle), Bauchlandung, liegen, aufstehen
			var T := 1.4 - float(st.get("bail_t", 0.0))
			var hard: bool = st.get("bail_hard", false)
			hd = float(st.get("vdir", hd))
			var sit := int(st.get("bail_k", 0)) >= 2
			if hard and T < 0.34:
				_at("tuck")
				spin = 360.0 * T / 0.34
				catch_up = 0.05
			elif T < (0.5 if hard else 0.3):
				_at("hecht")
			elif T < (0.72 if sit else 0.9):
				_on("bauch", "bauch2", wave)
			elif sit and T < 1.16:
				_at("sitz")
				_dizzy = 0.15
			else:
				_at("crouch")
	_dizzy = maxf(0.0, _dizzy - dt)
	if _fresh:
		_fresh = false
		na = ta; nb = tb; nu = tu
		_a = hd
	else:
		_walk(dt)
	# Ansicht: weich nachdrehen, auf 22,5° rasten, mit etwas Haftung, damit es an den Grenzen nicht flackert
	var step: float = TAU / net.dirs
	_a += wrapf(hd - _a, -PI, PI) * minf(1.0, dt * turn_k)
	_a = wrapf(_a, -PI, PI)
	var b := _a + byaw
	if absf(wrapf(b - dir * step, -PI, PI)) > step * 0.5 + 0.035:
		dir = posmod(int(round(b / step)), net.dirs)
	# das Board dreht stufenlos mit, bleibt aber unter den Füßen
	ang = _a if absf(byaw) > 0.01 else dir * step + clampf(wrapf(_a - dir * step, -PI, PI), -0.2, 0.2)
	# Board-Lage zur gezeigten Haltung
	var f := _frame() * 6
	var bd: PackedFloat32Array = net.brd
	if own:
		_pitch = move_toward(_pitch, 0.0, dt * 260.0)
		deck_b = Basis(Vector3(0, 1, 0), deg_to_rad(_pitch)) * rig.board_basis if absf(_pitch) > 0.5 else rig.board_basis
		deck_c = rig.board_c + Vector3(0, 0, 1.5)
		if st.flip.id == "impossible":
			# Board wickelt sich eng um den hinteren Fuß: Drehpunkt ist die Sohle, nicht die Board-Mitte
			var wrap := _s((clampf(float(st.flip.ph), 0.0, 1.0) - 0.16) / 0.6)
			var rt := Basis(Vector3(0, 1, 0), TAU * wrap)
			var foot := Vector3(-5.0, 0.0, 9.0)
			deck_b = rt
			deck_c = foot + rt * Vector3(5.0 - 2.0 * sin(PI * wrap), 0.0, -2.2 - 1.6 * sin(PI * wrap))
	elif s in ["idle", "ground"] and bd[f + 3] == 0.0 and bd[f + 4] == 0.0 and bd[f + 5] == 0.0:
		_pitch = 0.0
		deck_b = rig.board_basis       # Kurvenlage, Kippeln
		deck_c = Vector3(bd[f], bd[f + 1], bd[f + 2])
	else:
		_pitch = bd[f + 4]
		deck_b = rotb(bd[f + 3], bd[f + 4], bd[f + 5])
		if xroll != 0.0:
			deck_b = deck_b * Basis(Vector3(1, 0, 0), xroll)
		deck_c = Vector3(bd[f], bd[f + 1], bd[f + 2])
	# Kontaktpunkt auf die Kante legen
	if contact != null:
		_want_off = _prj(Vector3(0, 0, lift), ang) - _prj(deck_c + deck_b * (contact as Vector3), ang)
	elif hand != null:
		_want_off = -_prj(hand, dir * step)
	_grip = move_toward(_grip, 1.0 if contact != null or hand != null else 0.0, dt * 9.0)
	off = (_want_off * _s(_grip)).round()


static func rotb(yaw: float, pitch: float, roll: float) -> Basis:
	return Basis(Vector3(0, 0, 1), deg_to_rad(yaw)) * Basis(Vector3(0, 1, 0), deg_to_rad(pitch)) * Basis(Vector3(1, 0, 0), deg_to_rad(roll))


func refresh(rig: SkaterRig, o: Vector2, aura: Color) -> void:
	var kp: String = rig.look.k
	net = load_net(kp)
	_anziehen(rig.look)
	var dt := clampf(rig.t - _last_t, 0.0, 0.1) if _last_t >= 0.0 else 0.0
	_last_t = rig.t
	_pick(rig, dt)
	_rig = rig
	_o = o + off
	_aura = aura
	var nr: int = _frame() * net.dirs + dir
	var q: int = nr * 12
	var bx: PackedInt32Array = net.box
	var fuss := o + off
	var tx := _seite(kp, bx[q])
	var rg := Rect2(bx[q + 1], bx[q + 2], bx[q + 3], bx[q + 4])
	for i in 3:
		var sp: Sprite2D = [back, front, vorn][i]
		sp.texture = tx
		sp.region_rect = rg
		sp.position = fuss + Vector2(bx[q + 5], bx[q + 6])
		_mk[i].set_shader_parameter("blatt", tx)
		_mk[i].set_shader_parameter("aura", aura)
	# Kopf und Rücken: Haltung aus dem Sammelbuch
	_teil_setzen([kopf0, kopf1], _mh, net.halt[nr * 2], fuss + Vector2(bx[q + 7], bx[q + 8]), aura)
	var fl: int = bx[q + 11]
	var rk: bool = rig.look.ruecken != ""
	ruck0.visible = rk and (fl & 1) == 0
	ruck1.visible = rk and (fl & 1) == 1
	if rk:
		_teil_setzen([ruck0, ruck1], _mr, net.halt[nr * 2 + 1], fuss + Vector2(bx[q + 9], bx[q + 10]), Color(0, 0, 0, 0))
	# Board vor dem Kopf (über den Kopf gehalten, hochgezogen)
	var bv := 1 if (fl & 2) != 0 and not _flip else 0
	deck_n.z_index = bv
	front.z_index = bv * 2
	vorn.z_index = bv * 3
	# Salto / Rolle: um die Körpermitte, in Blickrichtung vorwärts
	var r := 0.0
	if spin != 0.0:
		r = deg_to_rad(snappedf(spin, 45.0)) * (1.0 if cos(dir * TAU / net.dirs) >= -0.01 else -1.0)
	holder.rotation = r
	var piv := o + Vector2(0, -30)
	holder.position = piv - piv.rotated(r)
	deck_n.queue_redraw()
	fx_n.queue_redraw()


func _teil_setzen(sp: Array, mats: Array, nr: int, at: Vector2, aura: Color) -> void:
	var z: Array = net.zelle
	var w := float(z[0]); var h := float(z[1])
	var rg := Rect2(float(nr % int(z[4])) * w, float(nr / int(z[4])) * h, w, h)
	var gr: Vector2 = sp[0].texture.get_size()
	var ze := Vector4((rg.position.x + 0.1) / gr.x, (rg.position.y + 0.1) / gr.y, (rg.end.x - 0.1) / gr.x, (rg.end.y - 0.1) / gr.y)
	for i in sp.size():
		sp[i].region_rect = rg
		sp[i].position = at - Vector2(float(z[2]), float(z[3]))
		mats[i].set_shader_parameter("zelle", ze)
		mats[i].set_shader_parameter("aura", aura)


## Kleines Standbild ohne Grafikkarte (Knöpfe im Baukasten, Listen). pose muss auf der ersten Seite liegen (ride, crouch, push…, land).
## aus = Ausschnitt in Bildpunkten, bezogen auf den Fußpunkt der Figur
static func bild(l: Dictionary, aus: Rect2i, pose := "ride", ansicht := 2, koerper := true, kopf := true) -> Image:
	_lade_netz()
	var kp: String = l.k
	_seite(kp, 0)
	var nt: Dictionary = _net[kp]
	var nr: int = int(nt.id[pose]) * int(nt.dirs) + ansicht
	var bx: PackedInt32Array = nt.box
	var q := nr * 12
	var W := aus.size.x
	var H := aus.size.y
	var px := PackedByteArray()          # RGBA
	px.resize(W * H * 4)
	var sch := PackedByteArray()         # 1 = Körper, 2 = Körper vor dem Kopf
	sch.resize(W * H)
	if koerper:
		var kl := Look.kleid(l).get_data()
		var pal := Look.palette(Look.farben_koerper(l)).get_data()
		var src: PackedByteArray = _bild0[kp]
		var bw: int = _bild0[kp + "w"]
		var ox := bx[q + 5] - aus.position.x
		var oy := bx[q + 6] - aus.position.y
		for y in range(maxi(0, -oy), mini(bx[q + 4], H - oy)):
			var zi := ((bx[q + 2] + y) * bw + bx[q + 1]) * 2
			var di := (y + oy) * W + ox
			for x in range(maxi(0, -ox), mini(bx[q + 3], W - ox)):
				var r := src[zi + x * 2]
				if r < 16:
					continue
				var g := src[zi + x * 2 + 1]
				var ki := ((g >> 5) * 256 + r) * 4
				if (g & 4) != 0 and kl[ki + 2] == 0:
					continue
				var st := (g >> 3) & 3
				var m := kl[ki + 1]
				if m >= 8: st = m - 8
				elif m == 2: st = mini(st + 1, 3)
				elif m == 1: st = maxi(st - 1, 0)
				var pi_ := (kl[ki] * 4 + st) * 4
				var o := (di + x) * 4
				px[o] = pal[pi_]; px[o + 1] = pal[pi_ + 1]; px[o + 2] = pal[pi_ + 2]; px[o + 3] = 255
				sch[di + x] = 2 if (g & 1) != 0 else 1
	if kopf:
		var z: Array = nt.zelle
		var zw := int(z[0]); var zh := int(z[1]); var sp := int(z[4])
		var lagen := [[kopfteile(l), Look.palette(Look.farben_kopf(l)), int(nt.halt[nr * 2]), bx[q + 7], bx[q + 8], false]]
		if l.ruecken != "" and koerper:
			lagen.push_front([[["ruecken", l.ruecken]], Look.palette(Look.farben_ruecken(l)), int(nt.halt[nr * 2 + 1]), bx[q + 9], bx[q + 10], (bx[q + 11] & 1) == 0])
		for la in lagen:
			var pal: PackedByteArray = la[1].get_data()
			var ecke := ((int(la[2]) / sp) * zh * zw * sp + (int(la[2]) % sp) * zw) * 2
			var bogen: Array[PackedByteArray] = []
			for x in la[0]:
				bogen.append(teil(x[0], x[1]).get_data())
			var ox := int(la[3]) - int(z[2]) - aus.position.x
			var oy := int(la[4]) - int(z[3]) - aus.position.y
			for y in range(maxi(0, -oy), mini(zh, H - oy)):
				for x in range(maxi(0, -ox), mini(zw, W - ox)):
					var i := ecke + (y * zw * sp + x) * 2
					var tief := 0
					var code := 0
					for b in bogen:
						if b[i] > 0 and b[i + 1] >= tief:
							tief = b[i + 1]
							code = b[i]
					if code == 0:
						continue
					var d := (y + oy) * W + x + ox
					if sch[d] == 2 or (sch[d] == 1 and ((code & 1) != 0 or la[5])):
						continue
					var pi_ := (code >> 2) * 4
					d *= 4
					px[d] = pal[pi_]; px[d + 1] = pal[pi_ + 1]; px[d + 2] = pal[pi_ + 2]; px[d + 3] = 255
	# Kontur
	var aus_ := px.duplicate()
	for y in range(1, H - 1):
		for x in range(1, W - 1):
			var i := (y * W + x) * 4
			if px[i + 3] == 0 and (px[i - 1] > 0 or px[i + 7] > 0 or px[i + 3 - W * 4] > 0 or px[i + 3 + W * 4] > 0):
				aus_[i] = 20; aus_[i + 1] = 16; aus_[i + 2] = 33; aus_[i + 3] = 255
	return Image.create_from_data(W, H, false, Image.FORMAT_RGBA8, aus_)


# ---------- Board ----------

static func _prj(p: Vector3, a: float) -> Vector2:
	var w := Vector3(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a), p.z)
	return Vector2(w.x, w.y * FORE - w.z) * PX


static func _scr(o: Vector2, p: Vector3, a: float) -> Vector2:
	return (o + _prj(p, a)).round()


func _draw_deck() -> void:
	if _rig == null or not _rig.show_board:
		_trail.clear()
		return
	# Nachzieher: die letzten Board-Stellungen als durchscheinende Fläche, damit man die Flip-Richtung sieht
	if _flip:
		for i in _trail.size():
			var c: Color = _rig.bcol.lightened(0.25)
			c.a = 0.12 + 0.1 * i
			_rig._poly(deck_n, _trail[i], c)
	_deck(deck_n, _rig, func(q: Vector3) -> Vector2: return _scr(_o, deck_c + deck_b * q, ang), _aura)


## Sternchen über dem Kopf, wenn Kai nach einem Sturz benommen sitzt
func _draw_fx() -> void:
	if _dizzy <= 0.0 or _rig == null:
		return
	for i in 4:
		var a := _rig.t * 6.0 + i * TAU / 4.0
		var q := (_o + Vector2(cos(a) * 13.0, -47.0 + sin(a) * 4.0)).round()
		var c := Color("#ffd166") if i % 2 == 0 else Color("#ffffff")
		for d in [Vector2(0, 0), Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			fx_n.draw_rect(Rect2(q + d * 2.0 - Vector2(1, 1), Vector2(3, 3)), OUT)
		for d in [Vector2(0, 0), Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			fx_n.draw_rect(Rect2(q + d, Vector2.ONE), c)


## Einzelnes Board (Sturz)
func draw_loose(cv: CanvasItem, o: Vector2, rig: SkaterRig, roll_deg: float, yaw: float) -> void:
	var b := Basis(Vector3(1, 0, 0), deg_to_rad(roll_deg))
	_deck(cv, rig, func(q: Vector3) -> Vector2: return _scr(o, Vector3(0, 0, 3) + b * q, yaw), Color(0, 0, 0, 0))


func _deck(cv: CanvasItem, rig: SkaterRig, P: Callable, aura: Color) -> void:
	var poly := PackedVector2Array()
	var edge := PackedVector2Array()
	var inner := PackedVector2Array()
	for side in [1.0, -1.0]:
		for k in 7:
			var a := deg_to_rad(-90.0 + k * 30.0)
			var f: float = side * (9.3 + 3.2 * cos(a))
			var q := Vector3(f, side * 3.3 * sin(a), maxf(0.0, absf(f) - 9.0) * 0.42)
			poly.append(P.call(q))
			inner.append(P.call(Vector3(q.x * 0.91, q.y * 0.62, q.z)))
			edge.append(P.call(q - Vector3(0, 0, 0.75)))
	# Sieht man die Oberseite? Umlaufsinn der projizierten Fläche
	var area := 0.0
	for i in poly.size():
		area += poly[i].cross(poly[(i + 1) % poly.size()])
	var top := area > 0.0
	if cv == deck_n:
		_trail.append(poly)
		if _trail.size() > 4:
			_trail.pop_front()
	if aura.a > 0:
		for d in [Vector2(2, 0), Vector2(-2, 0), Vector2(0, 2), Vector2(0, -2)]:
			_fill(cv, rig, poly, aura, d)
	var wh := []
	for q in [Vector3(7.6, 2.5, -2.1), Vector3(7.6, -2.5, -2.1), Vector3(-7.6, 2.5, -2.1), Vector3(-7.6, -2.5, -2.1)]:
		wh.append(P.call(q))
	var cross := [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]
	if top:
		for w in wh:
			cv.draw_rect(Rect2(w - Vector2(2, 2), Vector2(4, 4)), OUT)
		for w in wh:
			cv.draw_rect(Rect2(w - Vector2(1, 1), Vector2(2, 2)), Color("#f2e9d8"))
	for d in cross:
		_fill(cv, rig, poly, OUT, d)
		_fill(cv, rig, edge, OUT, d)
	_fill(cv, rig, edge, Color("#b9824a"), Vector2.ZERO)
	if top:
		# farbiger Rand um das Griptape: so hebt sich das Board von Hose und Boden ab
		_fill(cv, rig, poly, rig.bcol.lightened(0.18), Vector2.ZERO)
		_fill(cv, rig, inner, Color("#45435c"), Vector2.ZERO)
		for f in [7.6, -7.6]:
			cv.draw_rect(Rect2(P.call(Vector3(f, 0, 0)), Vector2.ONE), Color("#8f95b4"))
	else:
		_fill(cv, rig, poly, rig.bcol, Vector2.ZERO)
		cv.draw_line(P.call(Vector3(-5.5, 0.9, 0)), P.call(Vector3(5.5, 0.9, 0)), rig.bcol.lightened(0.4), 1.0, false)
		cv.draw_line(P.call(Vector3(-4.5, -0.9, 0)), P.call(Vector3(4.5, -0.9, 0)), rig.bcol.darkened(0.35), 1.0, false)
		for f in [7.6, -7.6]:
			cv.draw_line(P.call(Vector3(f, -2.2, -1.2)), P.call(Vector3(f, 2.2, -1.2)), Color("#a9aec4"), 2.0, false)
		for w in wh:
			cv.draw_rect(Rect2(w - Vector2(2, 2), Vector2(4, 4)), OUT)
			cv.draw_rect(Rect2(w - Vector2(1, 1), Vector2(2, 2)), Color("#f2e9d8"))


func _fill(cv: CanvasItem, rig: SkaterRig, pts: PackedVector2Array, col: Color, d: Vector2) -> void:
	var q := PackedVector2Array()
	for p in pts:
		q.append(p + d)
	rig._poly(cv, q, col)
