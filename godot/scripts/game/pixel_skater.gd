class_name PixelSkater
extends Node2D
## Skater als gezeichnete Pixel-Sprites (Look „Modern“, seit Jan. 2027 als Probe für Kai).
## Körper: Sprite-Atlas mit Farbnummern (assets/art/kai_modern.png + .json, 78 Haltungen × 16 Ansichten, erzeugt mit konzept/pixel-look/probe).
## Board: wird weiterhin aus der Board-Stellung des Rigs gezeichnet – dadurch passt jeder Flip ohne eigene Bilder.
##
## Bewegung: Die Haltungen bilden ein Wegenetz (Schlüsselposen + Zwischenbilder je Übergang). _pick sagt, wo auf dem Netz
## die Figur gerade sein soll (_on/_at), _walk läuft auf dem kürzesten Weg dorthin. So springt sie nie von Pose zu Pose.
## Zustände ohne eigene Bilder nutzen die nächstliegende Pose.

const ATLAS := {"kai": preload("res://assets/art/kai_modern.png")}
const TABLE := {"kai": "res://assets/art/kai_modern.json"}
const ANCHOR := Vector2(52, 88)
const PX := 1.5          ## Bildpunkte je Skelett-Einheit
const FORE := 0.75       ## Verkürzung in die Tiefe (Kamera schaut schräg von oben)
const OUT := Color("#141021")
## Höhe (u) und Neigung (Grad) des Boards, solange die Füße darauf stehen – passend zur gezeichneten Pose (sonst 5.0 / 0)
const DECK := {"pop": [9.6, -25.5], "tuck": [9.4, 0.0], "tuck2": [9.4, 0.0], "fall": [6.4, 0.0], "fall2": [6.4, 0.0]}
## Farbstufen im Atlas: Werkstoff × 4 + Stufe (dunkel → hell), 32 = Kontur
const RAMP := [
	["#12306e", "#1758a8", "#1f86d8", "#5cb6f2"],   # 0 Haare
	["#8a4a3a", "#c47a58", "#eba982", "#eba982"],   # 1 Haut
	["#5e1020", "#8e1722", "#bb2026", "#db4038"],   # 2 Oberteil
	["#161c40", "#222b5c", "#303c7c", "#46569c"],   # 3 Hose
	["#7c7f98", "#bcbfd0", "#f2f1ee", "#f2f1ee"],   # 4 Schuhe
	["#a8641c", "#eaa62c", "#eaa62c", "#eaa62c"],   # 5 Akzent
	["#141021", "#33344f", "#747a9c", "#747a9c"],   # 6 Kopfhörer
	["#7c7f98", "#bcbfd0", "#f2f1ee", "#f2f1ee"],   # 7 Hemd
]
const PART := {0: "hair", 1: "skin", 2: "jacket", 3: "pants", 5: "acc", 7: "shirt"}
const SHADER := "shader_type canvas_item;
uniform sampler2D pal : filter_nearest, repeat_disable;
uniform vec4 aura = vec4(0.0);
void fragment() {
	vec2 uv = UV;
	vec4 t = texture(TEXTURE, uv);
	if (t.a > 0.5) {
		float i = floor(t.r * 255.0 / 7.0 + 0.5);
		COLOR = vec4(texture(pal, vec2((i + 0.5) / 40.0, 0.5)).rgb, 1.0);
	} else {
		float n = 0.0;
		if (aura.a > 0.0) {
			for (int k = 1; k <= 2; k++) {
				vec2 d = TEXTURE_PIXEL_SIZE * float(k);
				n = max(n, texture(TEXTURE, uv + vec2(d.x, 0.0)).a); n = max(n, texture(TEXTURE, uv - vec2(d.x, 0.0)).a);
				n = max(n, texture(TEXTURE, uv + vec2(0.0, d.y)).a); n = max(n, texture(TEXTURE, uv - vec2(0.0, d.y)).a);
			}
		}
		COLOR = vec4(aura.rgb, aura.a * step(0.5, n));
	}
}"

static var _sh: Shader
static var _net := {}     ## Wegenetz je Sprite-Satz (Namen, Kanten, kürzeste Wege, Bildtabelle)
var body: Sprite2D
var mat: ShaderMaterial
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
var turn := 0             ## Drehung des Sprites in 90°-Schritten (Überschlag, Sturz)
var flipped := false      ## kopfüber (Handstand-Tricks)
var deck_c := Vector3(0, 0, 5)
var deck_b := Basis.IDENTITY
var _pal_key := ""
var _flipped_air := false   ## in diesem Sprung schon geflippt: danach Beine ausstrecken, nicht noch einmal anziehen
var _pitch := 0.0           ## Restneigung des Boards beim Übergang Absprung -> Flip
var _last_t := -1.0
var _fresh := true
var _from_ride := true      ## Schub beginnt aus dem Stand auf dem Board (nicht aus dem vorigen Schub)
var _push := 0


static func has(rig: SkaterRig) -> bool:
	return rig.sheet != "" and ATLAS.has(rig.sheet) and rig.last_st.get("st", "") != "walk" and Save.d.get("px_look", true)


func _init() -> void:
	if _sh == null:
		_sh = Shader.new()
		_sh.code = SHADER
	mat = ShaderMaterial.new()
	mat.shader = _sh
	body = Sprite2D.new()
	body.centered = false
	body.region_enabled = true
	body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	body.material = mat
	add_child(body)


## Farben des Outfits: gezeichnete Stufen auf die Outfit-Farbe übertragen (Original-Outfit = Farben wie gezeichnet)
func _palette(rig: SkaterRig) -> void:
	var key := "%d|%d" % [rig.ci, rig.skin]
	if key == _pal_key:
		return
	_pal_key = key
	var img := Image.create(40, 1, false, Image.FORMAT_RGBA8)
	for m in RAMP.size():
		var mid := Color(RAMP[m][2])
		for j in 4:
			var c := Color(RAMP[m][j])
			if rig.skin > 0 and PART.has(m) and rig.C.has(PART[m]):
				var t: Color = rig.C[PART[m]]
				if t.v < 0.24:
					t.v = 0.24       # sonst verschwinden die Falten in der Kontur
				var s := clampf(t.s + (c.s - mid.s) * 0.5, 0, 1)
				c = Color.from_hsv(fposmod(t.h + wrapf(c.h - mid.h, -0.5, 0.5) * 0.4, 1.0) if t.s > 0.05 else t.h, s if t.s > 0.05 else t.s, clampf(t.v * c.v / mid.v, 0, 1))
			img.set_pixel(m * 4 + j, 0, c)
	img.set_pixel(32, 0, OUT)
	mat.set_shader_parameter("pal", ImageTexture.create_from_image(img))


# ---------- Wegenetz ----------

static func _load_net(key: String) -> Dictionary:
	if _net.has(key):
		return _net[key]
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TABLE[key]))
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
			for j in n:
				var q := dist[i * n + m] + dist[m * n + j]
				if q < dist[i * n + j]:
					dist[i * n + j] = q
					hop[i * n + j] = hop[i * n + m]
	_net[key] = {"n": n, "id": id, "names": names, "edge": edge, "dist": dist, "hop": hop, "box": PackedInt32Array(d.box), "dirs": int(d.ansichten)}
	return _net[key]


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


func _deck_of(k: int) -> Array:
	return DECK.get(net.names[k], [5.0, 0.0])


# ---------- Zustand → Haltung, Ansicht, Board-Stellung ----------

func _pick(rig: SkaterRig, dt: float) -> void:
	var st: Dictionary = rig.last_st
	var s: String = st.get("st", "ground")
	var byaw := 0.0
	turn = 0
	flipped = false
	if s != "air":
		_flipped_air = false
	var own := false      # true: Board folgt dem Rig (Flip, Grab, Grind …) statt den Füßen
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
				_on("ride", "fall", 0.5 + 0.5 * sin(float(st.cheer) * 11.0))
			else:
				# ruhiges Mitfedern; nach Landung und Hocke mit etwas Zeit hochkommen
				_on("ride", "ride2", 0.5 - 0.5 * cos(rig.t * (2.4 if spd < 8.0 else 4.2)))
				pace = 30.0
				catch_up = 0.14
		"air":
			var fl = st.get("flip", null)
			if fl != null:
				own = true
				_flipped_air = true
				catch_up = 0.05
				var ph := clampf(float(fl.ph), 0.0, 1.0)
				if ph < 0.24:
					_on("pop", "kick", ph / 0.24)
				elif ph < 0.5:
					_on("kick", "flip", (ph - 0.24) / 0.26)
				elif ph < 0.68:
					_at("flip")
				else:
					_on("flip", "fall", (ph - 0.68) / 0.3)
				var spec: Dictionary = TrickAnims.FLIP.get(fl.id, {})
				byaw = deg_to_rad(float(spec.get("body_yaw", 0.0))) * SkaterRig.smooth(ph)
				if spec.has("body_pitch"):
					turn = posmod(int(round(ph * 4.0)), 4)
			elif st.get("grab", null) != null:
				own = true
				_on("tuck", "tuck2", wave)
			elif st.has("wr"):
				_on("ride", "crouch", 0.8)
			else:
				var at := float(st.get("air_t", 1.0))
				var vz := float(st.get("vz", 0.0))
				var down := clampf((-vz - 15.0) / 110.0, 0.0, 1.0)
				if at < 0.09 and vz > 0.0:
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
			own = true
			_on("land", "ride", 0.3 + 0.3 * float(st.get("bal", 0.0)) + 0.08 * sin(rig.t * 7.0))
			byaw = deg_to_rad(float(TrickAnims.GRIND.get(st.get("gid", ""), {}).get("body_yaw", 0.0)))
		"manual":
			own = true
			_on("fall", "fall2", 0.5 + 0.5 * float(st.get("bal", 0.0)))
		"lip":
			own = true
			_on("land", "ride", 0.3 + 0.3 * float(st.get("bal", 0.0)))
			if TrickAnims.LIP.get(st.get("lid", ""), {}).get("invert", false):
				flipped = true
				_at("flip")
		"bail":
			own = true
			var bt := float(st.get("bail_t", 0.0))
			if bt > 1.05:
				_at("flip")
			elif bt < 0.3:
				_on("ride", "land", bt / 0.3)
			else:
				_on("fall", "fall2", wave)
			if bt > 0.3:
				var tumble := clampf((1.4 - bt) / 0.4, 0.0, 1.0)
				turn = (int(tumble * 4.99) if st.get("bail_hard", false) and tumble < 1.0 else 1) if tumble > 0.25 else 0
	if _fresh:
		_fresh = false
		na = ta; nb = tb; nu = tu
	else:
		_walk(dt)
	# Ansicht: auf 22,5° rasten, mit etwas Haftung, damit es an den Grenzen nicht flackert
	var step: float = TAU / net.dirs
	var a := rig.draw_hd + byaw
	if absf(wrapf(a - dir * step, -PI, PI)) > step * 0.5 + 0.035:
		dir = posmod(int(round(a / step)), net.dirs)
	# das Board dreht stufenlos mit, bleibt aber unter den Füßen
	ang = rig.draw_hd
	if not own:
		ang = dir * step + clampf(wrapf(rig.draw_hd - dir * step, -PI, PI), -0.17, 0.17)
	elif absf(byaw) < 0.01:
		ang = dir * step + clampf(wrapf(rig.draw_hd - dir * step, -PI, PI), -0.22, 0.22)
	var k := clampf(nu / maxf(_len(na, nb), 1.0), 0.0, 1.0)
	var d0 := _deck_of(na)
	var d1 := _deck_of(nb)
	if own:
		deck_b = rig.board_basis
		deck_c = rig.board_c
		if s == "air" and st.get("grab", null) != null:
			deck_c = Vector3(rig.board_c.x, rig.board_c.y, 9.4)
		# Neigung vom Absprung weich auslaufen lassen
		_pitch = move_toward(_pitch, 0.0, dt * 260.0)
		if absf(_pitch) > 0.5:
			deck_b = Basis(Vector3(0, 1, 0), deg_to_rad(_pitch)) * deck_b
	else:
		if s in ["idle", "ground"]:
			_pitch = 0.0
			deck_b = rig.board_basis
			deck_c = Vector3(0, 0, 5)
		else:
			_pitch = lerpf(d0[1], d1[1], k)
			deck_b = Basis(Vector3(0, 1, 0), deg_to_rad(_pitch))
			deck_c = Vector3(0, 0, lerpf(d0[0], d1[0], k))


func refresh(rig: SkaterRig, o: Vector2, aura: Color) -> void:
	net = _load_net(rig.sheet)
	_palette(rig)
	var dt := clampf(rig.t - _last_t, 0.0, 0.1) if _last_t >= 0.0 else 0.0
	_last_t = rig.t
	_pick(rig, dt)
	body.texture = ATLAS[rig.sheet]
	var q: int = (_frame() * net.dirs + dir) * 6
	var bx: PackedInt32Array = net.box
	var size := Vector2(bx[q + 2], bx[q + 3])
	var at := Vector2(bx[q + 4], bx[q + 5]) - ANCHOR       # linke obere Ecke, bezogen auf den Fußpunkt
	body.region_rect = Rect2(Vector2(bx[q], bx[q + 1]), size)
	mat.set_shader_parameter("aura", aura)
	body.flip_v = flipped
	body.rotation = 0.0
	if flipped:
		# Kopfüber um die Körpermitte (20 Einheiten über dem Boden)
		body.position = o + Vector2(at.x, -2.0 * 20.0 * PX - at.y - size.y)
	elif turn != 0:
		var right := cos(dir * TAU / net.dirs) >= -0.01
		var r := turn if right else 4 - turn
		var piv := Vector2(0, -24) if turn != 1 or rig.last_st.get("st", "") != "bail" else Vector2(0, -12)
		body.rotation = r * PI / 2.0
		body.position = (o + piv + (at + Vector2(0, 26)).rotated(body.rotation)).round()
	else:
		body.position = o + at + (Vector2(0, 3) if rig.last_st.get("st", "") in ["grind", "lip"] else Vector2.ZERO)


# ---------- Board ----------

func _pt(o: Vector2, rig: SkaterRig, q: Vector3) -> Vector2:
	var p := deck_c + deck_b * q
	if rig.global_basis != Basis.IDENTITY and not (rig.last_st.get("st", "") == "bail"):
		p = rig.global_pivot + rig.global_basis * (p - rig.global_pivot)
	return _scr(o, p, ang)


static func _scr(o: Vector2, p: Vector3, a: float) -> Vector2:
	var w := Vector3(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a), p.z)
	return (o + Vector2(w.x, w.y * FORE - w.z) * PX).round()


func draw_board(cv: CanvasItem, o: Vector2, rig: SkaterRig, aura: Color) -> void:
	_deck(cv, rig, func(q: Vector3) -> Vector2: return _pt(o, rig, q), aura)


## Einzelnes Board (Sturz)
func draw_loose(cv: CanvasItem, o: Vector2, rig: SkaterRig, roll_deg: float, yaw: float) -> void:
	var b := Basis(Vector3(1, 0, 0), deg_to_rad(roll_deg))
	_deck(cv, rig, func(q: Vector3) -> Vector2: return _scr(o, Vector3(0, 0, 3) + b * q, yaw), Color(0, 0, 0, 0))


func _deck(cv: CanvasItem, rig: SkaterRig, P: Callable, aura: Color) -> void:
	var poly := PackedVector2Array()
	var edge := PackedVector2Array()
	for side in [1.0, -1.0]:
		for k in 7:
			var a := deg_to_rad(-90.0 + k * 30.0)
			var f: float = side * (9.3 + 3.2 * cos(a))
			var q := Vector3(f, side * 3.3 * sin(a), maxf(0.0, absf(f) - 9.0) * 0.42)
			poly.append(P.call(q))
			edge.append(P.call(q - Vector3(0, 0, 0.75)))
	# Sieht man die Oberseite? Umlaufsinn der projizierten Fläche
	var area := 0.0
	for i in poly.size():
		area += poly[i].cross(poly[(i + 1) % poly.size()])
	var top := area > 0.0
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
		_fill(cv, rig, poly, Color("#3b3a50"), Vector2.ZERO)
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
