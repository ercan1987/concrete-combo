class_name PixelSkater
extends Node2D
## Skater als gezeichnete Pixel-Sprites (Look „Modern“, seit Jan. 2027 als Probe für Kai).
## Körper: Sprite-Atlas mit Farbnummern (assets/art/kai_modern.png, 12 Posen × 8 Ansichten, erzeugt mit konzept/pixel-look/probe).
## Board: wird weiterhin aus der Board-Stellung des Rigs gezeichnet – dadurch passt jeder Flip ohne eigene Bilder.
## Zustände ohne eigenes Sprite nutzen die nächstliegende Pose (siehe _pick).

const ATLAS := {"kai": preload("res://assets/art/kai_modern.png")}
const POSES := ["ride", "push1", "push2", "push3", "push4", "crouch", "pop", "tuck", "kick", "flip", "fall", "land"]
const FW := 104
const FH := 112
const ANCHOR := Vector2(52, 88)
const PX := 1.5          ## Bildpunkte je Skelett-Einheit
const FORE := 0.75       ## Verkürzung in die Tiefe (Kamera schaut schräg von oben)
const OUT := Color("#141021")
## Höhe (u) und Neigung (Grad) des Boards, solange die Füße darauf stehen – passend zur gezeichneten Pose
const DECK := {"pop": [9.6, -25.5], "tuck": [9.4, 0.0], "fall": [6.4, 0.0]}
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
uniform float bob = 0.0;
uniform float cut = 0.0;
vec4 px(sampler2D t, vec2 uv) { return texture(t, uv); }
void fragment() {
	vec2 uv = UV;
	if (uv.y < cut) { uv.y -= bob * TEXTURE_PIXEL_SIZE.y; }
	vec4 t = px(TEXTURE, uv);
	if (t.a > 0.5) {
		float i = floor(t.r * 255.0 / 7.0 + 0.5);
		COLOR = vec4(texture(pal, vec2((i + 0.5) / 40.0, 0.5)).rgb, 1.0);
	} else {
		float n = 0.0;
		if (aura.a > 0.0) {
			for (int k = 1; k <= 2; k++) {
				vec2 d = TEXTURE_PIXEL_SIZE * float(k);
				n = max(n, px(TEXTURE, uv + vec2(d.x, 0.0)).a); n = max(n, px(TEXTURE, uv - vec2(d.x, 0.0)).a);
				n = max(n, px(TEXTURE, uv + vec2(0.0, d.y)).a); n = max(n, px(TEXTURE, uv - vec2(0.0, d.y)).a);
			}
		}
		COLOR = vec4(aura.rgb, aura.a * step(0.5, n));
	}
}"

static var _sh: Shader
var body: Sprite2D
var mat: ShaderMaterial
var pose := "ride"
var dir := 0
var ang := 0.0            ## auf die 8 Ansichten gerastete Richtung (auch fürs Board)
var turn := 0             ## Drehung des Sprites in 90°-Schritten (Überschlag, Sturz)
var flipped := false      ## kopfüber (Handstand-Tricks)
var deck_c := Vector3.ZERO
var deck_b := Basis.IDENTITY
var _pal_key := ""
var _flipped_air := false   ## in diesem Sprung schon geflippt: danach Beine ausstrecken, nicht noch einmal anziehen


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


## Zustand → Pose, Ansicht, Board-Stellung
func _pick(rig: SkaterRig) -> void:
	var st: Dictionary = rig.last_st
	var s: String = st.get("st", "ground")
	var byaw := 0.0
	turn = 0
	flipped = false
	if s != "air":
		_flipped_air = false
	var own := false      # true: Board folgt dem Rig (Flip, Grab, Grind …) statt den Füßen
	pose = "ride"
	match s:
		"idle", "ground":
			if float(st.get("land_t", 0.0)) > 0.0:
				pose = "land"
			elif float(st.get("charge", 0.0)) > 0.04 or float(st.get("crouch", 0.0)) > 0.5:
				pose = "crouch"
			elif float(st.get("sketch", 0.0)) > 0.0:
				pose = "land" if int(rig.t * 12.0) % 2 == 0 else "fall"
			elif rig.push_state == 1:
				pose = "push4" if rig.push_t < 0.05 else "push1"
			elif rig.push_state == 2:
				pose = "push2" if rig.plant.x > -5.0 else "push3"
			elif rig.push_state == 3:
				pose = "push4" if rig.push_t < 0.14 else "ride"
			elif float(st.get("cheer", 0.0)) > 0.0:
				pose = "fall" if int(float(st.cheer) * 6.0) % 2 == 0 else "ride"
			elif float(st.get("speed", 0.0)) > 290.0:
				pose = "crouch"
		"air":
			var fl = st.get("flip", null)
			if fl != null:
				own = true
				_flipped_air = true
				var ph := clampf(float(fl.ph), 0.0, 1.0)
				pose = "pop" if ph < 0.1 else ("kick" if ph < 0.36 else ("flip" if ph < 0.8 else "fall"))
				var spec: Dictionary = TrickAnims.FLIP.get(fl.id, {})
				byaw = deg_to_rad(float(spec.get("body_yaw", 0.0))) * SkaterRig.smooth(ph)
				if spec.has("body_pitch"):
					turn = posmod(int(round(ph * 4.0)), 4)
			elif st.get("grab", null) != null:
				own = true
				pose = "tuck"
			elif st.has("wr"):
				pose = "crouch"
			else:
				var at := float(st.get("air_t", 1.0))
				var vz := float(st.get("vz", 0.0))
				pose = "pop" if at < 0.13 else ("fall" if vz < -70.0 or _flipped_air else "tuck")
		"grind":
			own = true
			pose = "land"
			byaw = deg_to_rad(float(TrickAnims.GRIND.get(st.get("gid", ""), {}).get("body_yaw", 0.0)))
		"manual":
			own = true
			pose = "fall"
		"lip":
			own = true
			pose = "land"
			if TrickAnims.LIP.get(st.get("lid", ""), {}).get("invert", false):
				flipped = true
				pose = "flip"
		"bail":
			own = true
			var bt := float(st.get("bail_t", 0.0))
			pose = "flip" if bt > 1.05 else ("land" if bt < 0.3 else "fall")
			if bt > 0.3:
				var tumble := clampf((1.4 - bt) / 0.4, 0.0, 1.0)
				turn = (int(tumble * 4.99) if st.get("bail_hard", false) and tumble < 1.0 else 1) if tumble > 0.25 else 0
	# Ansicht: auf 45° rasten, mit etwas Haftung, damit es an den Grenzen nicht flackert
	var a := rig.draw_hd + byaw
	if absf(wrapf(a - dir * PI / 4.0, -PI, PI)) > PI / 8.0 + 0.07:
		dir = posmod(int(round(a / (PI / 4.0))), 8)
	ang = dir * PI / 4.0 + wrapf(-byaw, -PI, PI)
	if absf(byaw) < 0.01:
		ang = dir * PI / 4.0
	if own:
		deck_b = rig.board_basis
		deck_c = rig.board_c
		if s == "air" and st.get("grab", null) != null:
			deck_c = Vector3(rig.board_c.x, rig.board_c.y, 9.4)
	else:
		var d: Array = DECK.get(pose, [5.0, 0.0])
		deck_b = Basis(Vector3(0, 1, 0), deg_to_rad(d[1])) if d[1] != 0.0 else rig.board_basis if s in ["idle", "ground"] else Basis.IDENTITY
		deck_c = Vector3(0, 0, d[0])


func refresh(rig: SkaterRig, o: Vector2, aura: Color) -> void:
	_palette(rig)
	_pick(rig)
	body.texture = ATLAS[rig.sheet]
	var row := POSES.find(pose)
	body.region_rect = Rect2(dir * FW, row * FH, FW, FH)
	mat.set_shader_parameter("aura", aura)
	# Atmen/Federn: Oberkörper sackt für einen Moment um einen Bildpunkt ab
	var calm: bool = pose == "ride" and turn == 0
	mat.set_shader_parameter("bob", 1.0 if calm and fmod(rig.t, 1.1) > 0.62 else 0.0)
	mat.set_shader_parameter("cut", (row * FH + 54.0) / (POSES.size() * FH))
	body.flip_v = flipped
	body.rotation = 0.0
	var off := Vector2.ZERO
	if rig.last_st.get("st", "") in ["grind", "lip"]:
		off.y = 3.0
	if flipped:
		# Kopfüber um die Körpermitte (20 Einheiten über dem Boden)
		body.position = o + Vector2(-ANCHOR.x, -2.0 * 20.0 * PX - (FH - ANCHOR.y))
	elif turn != 0:
		var right := cos(dir * PI / 4.0) >= -0.01
		var r := turn if right else 4 - turn
		var piv := Vector2(0, -24) if turn != 1 or rig.last_st.get("st", "") != "bail" else Vector2(0, -12)
		body.rotation = r * PI / 2.0
		body.position = (o + piv - (ANCHOR + Vector2(0, -26)).rotated(body.rotation)).round()
	else:
		body.position = o - ANCHOR + off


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
