@tool
class_name SkateLevel
extends Node2D
## Ein Level. Alle Bausteine (Rampen, Kisten, Rails, Zonen, Deko, Lichter, Sammelobjekte, Gaps) sind Kinder dieses Nodes.
## Tipp: Diese Szene direkt mit F6 starten, um nur dieses Level zu testen.

@export var level_id := "neu"
@export var display_name := "Neues Level"
@export_enum("hangar", "school", "docks", "mall", "park", "pool", "plaza", "canal", "roof", "winter", "foundry", "airport", "apron", "garage") var theme := "hangar":
	set(v): theme = v; _refresh_all()
## Levelgröße in Pixeln (inkl. 16 px Wand rundum)
@export var size := Vector2i(1600, 1100):
	set(v): size = v.max(Vector2i(400, 300)); _refresh_all()
@export var wall_text := "":
	set(v): wall_text = v; _refresh_all()
@export var wall_text_x := 90:
	set(v): wall_text_x = v; _refresh_all()
@export_group("Sammelobjekte")
@export var collect_name := "Goldschlüssel"
@export_enum("wrench", "book", "ring", "bag", "bearing", "neon", "spray", "feather", "crystal", "gear") var collect_icon := "wrench":
	set(v): collect_icon = v; _refresh_all()
@export_group("Ziele")
@export var goals: Array[SkateGoal] = []

var _floor: Node2D
var _overlay: Node2D
var _wall_tex: ImageTexture


func _ready() -> void:
	y_sort_enabled = true
	_floor = get_node_or_null("FloorView")
	if _floor == null:
		_floor = Node2D.new()
		_floor.name = "FloorView"
		add_child(_floor, false, Node.INTERNAL_MODE_FRONT)
	_floor.z_as_relative = false
	_floor.z_index = SkatePiece.Z_FLOOR
	_floor.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	if not _floor.draw.is_connected(_draw_floor):
		_floor.draw.connect(_draw_floor)
	if not Engine.is_editor_hint() and int(Save.d.get("fx", 2)) >= 1:
		var fm := ShaderMaterial.new()
		fm.shader = load("res://shaders/floor.gdshader")
		var t := th()
		var soft: bool = t.floor in ["snow", "ice"]
		fm.set_shader_parameter("strength", 0.04 if soft else (0.06 if t.night else 0.09))
		fm.set_shader_parameter("grime", 0.03 if soft else 0.07)
		_floor.material = fm
	if Engine.is_editor_hint():
		_overlay = Node2D.new()
		add_child(_overlay, false, Node.INTERNAL_MODE_BACK)
		_overlay.z_as_relative = false
		_overlay.z_index = 60
		_overlay.draw.connect(_draw_overlay)
		set_process(true)
	_build_walls()
	# Direkt gestartet (F6)? Dann das Spiel um dieses Level herum starten.
	if not Engine.is_editor_hint() and get_parent() == get_tree().root and get_tree().current_scene == self:
		_launch_self.call_deferred()


func _launch_self() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.set("direct_level", scene_file_path)
	get_tree().root.add_child(main)
	get_tree().current_scene = main
	queue_free()


func _process(_d: float) -> void:
	if _overlay:
		_overlay.queue_redraw()


func th() -> Dictionary:
	return Data.THEMES.get(theme, Data.THEMES.hangar)


func _refresh_all() -> void:
	if not is_inside_tree():
		return
	_build_walls()
	if _floor:
		_floor.queue_redraw()
	propagate_call("_changed")


func start_node() -> Node2D:
	return get_node_or_null("Start") as Node2D


# ---------- Boden & Wände ----------

func _draw_floor() -> void:
	var t := th()
	var W := size.x
	var H := size.y
	var n := 0.62 if t.night else 1.0
	_floor.draw_rect(Rect2(0, 0, W, H), Color8(20, 16, 32))
	_floor.draw_texture_rect_region(Art.mat_tex(t.floor), Rect2(16, 16, W - 32, H - 32), Rect2(16, 16, W - 32, H - 32), Color(t.tint[0] * n, t.tint[1] * n, t.tint[2] * n))
	# Umgebungsverdeckung an den Wänden
	var al := [0.16, 0.1, 0.06, 0.025]
	for i in 4:
		var c := Color(0.04, 0.02, 0.1, al[i])
		var o := 16 + 4 * i
		_floor.draw_rect(Rect2(o, o, W - 2 * o, 4), c)
		_floor.draw_rect(Rect2(o, H - o - 4, W - 2 * o, 4), c)
		_floor.draw_rect(Rect2(o, o + 4, 4, H - 2 * o - 8), c)
		_floor.draw_rect(Rect2(W - o - 4, o + 4, 4, H - 2 * o - 8), c)
	if _wall_tex:
		_floor.draw_texture(_wall_tex, Vector2(0, -CC.TOP))
	var side := Color(t.side)
	var wh := 56
	if t.wall in ["fence", "cabin"]: wh = 28
	elif t.wall == "parapet": wh = 20
	_floor.draw_rect(Rect2(0, 16 - wh, 16, H + wh - 16), side)
	_floor.draw_rect(Rect2(W - 16, 16 - wh, 16, H + wh - 16), side)
	_floor.draw_rect(Rect2(15, 16, 1, H - 32), Color(1, 1, 1, 0.12))
	_floor.draw_rect(Rect2(W - 16, 16, 1, H - 32), Color(1, 1, 1, 0.12))
	_floor.draw_rect(Rect2(0, H - 16, W, 16), side)
	_floor.draw_rect(Rect2(16, H - 16, W - 32, 1), Color(1, 1, 1, 0.15))
	_floor.draw_rect(Rect2(16, 16, W - 32, 2), Color(0, 0, 0, 0.25))


func _draw_overlay() -> void:
	_overlay.draw_rect(Rect2(0, 0, size.x, size.y), Color(1, 0.8, 0.3, 0.6), false, 2.0)
	var s := start_node()
	if s:
		var p := s.position
		var d := Vector2.from_angle(s.rotation)
		_overlay.draw_circle(p, 6, Color(0.3, 1, 0.6, 0.8))
		_overlay.draw_line(p, p + d * 24, Color(0.3, 1, 0.6, 1), 2.0)
		_overlay.draw_string(ThemeDB.fallback_font, p + Vector2(8, -8), "START", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.3, 1, 0.6))


## Wandband (über dem Level) als Bild erzeugen – Port von drawWalls()
func _build_walls() -> void:
	var t := th()
	var W := size.x
	var TOP := CC.TOP
	var face0 := TOP + 16
	var img := Pix.make(W, face0)
	var st: String = t.wall
	var T := func(c: Array) -> Color: return Art.C(t, c)
	var F := func(col: Color, X: int, Y: int, w: int, h: int): Pix.F(img, col, X, Y, w, h)
	var back := func(top: int, c1: String, c2: String):
		var a := Color(c1)
		var b := Color(c2)
		for yy in top:
			F.call(a.lerp(b, float(yy) / maxf(1, top - 1)), 0, yy, W, 1)
	var wh := 56
	match st:
		"metal":
			F.call(Color("#17132a"), 0, 0, W, TOP - 56); F.call(T.call([56, 51, 79]), 0, TOP - 56, W, 16)
			for X in W:
				F.call(T.call([86, 96, 126]) if X % 4 < 2 else T.call([75, 84, 114]), X, TOP - 40, 1, 56)
			F.call(T.call([107, 90, 82]), 0, TOP - 31, W, 3); F.call(T.call([138, 116, 102]), 0, TOP - 31, W, 1)
			for wx in range(36, W - 60, 120):
				F.call(Color("#2b2f48"), wx - 1, TOP - 27, 52, 16); F.call(Color("#8fc6e4"), wx, TOP - 26, 50, 14); F.call(Color("#bfe6fa"), wx, TOP - 26, 50, 5)
				for k in range(1, 4):
					F.call(Color("#2b2f48"), wx + k * 12 + 1, TOP - 26, 1, 14)
				F.call(Color("#2b2f48"), wx, TOP - 19, 50, 1); F.call(Color("#eaf8ff"), wx + 3, TOP - 24, 2, 1)
		"brick":
			back.call(TOP - 56, "#8fd3ff", "#cdeeff"); F.call(T.call([150, 80, 62]), 0, TOP - 56, W, 4)
			var mortar: Color = T.call([120, 72, 60])
			var brick: Color = T.call([178, 94, 70])
			var dark: Color = T.call([160, 84, 64])
			for yy in range(TOP - 52, face0):
				var row := (yy - TOP + 52) / 4
				var ox := (row & 1) * 6
				if yy % 4 == 0:
					F.call(mortar, 0, yy, W, 1); continue
				F.call(brick, 0, yy, W, 1)
				for b in range(0, (W >> 2) + 1):
					if CC.hash2(b, row) > 0.85:
						F.call(dark, b * 4, yy, 4, 1)
				for X in range((12 - ox) % 12, W, 12):
					F.call(mortar, X, yy, 1, 1)
			for wx in range(40, W - 60, 96):
				F.call(Color("#4a3a3a"), wx - 2, TOP - 46, 36, 24); F.call(Color("#9fd6f0"), wx, TOP - 44, 32, 20); F.call(Color("#d6f2ff"), wx, TOP - 44, 32, 6)
				F.call(Color("#4a3a3a"), wx + 15, TOP - 44, 2, 20); F.call(Color("#4a3a3a"), wx, TOP - 35, 32, 2); F.call(T.call([210, 200, 190]), wx - 3, TOP - 22, 38, 2)
		"warehouse":
			back.call(TOP - 56, "#ff9a6a", "#ffd08a"); F.call(T.call([40, 56, 74]), 0, TOP - 56, W, 5)
			for X in W:
				F.call(T.call([58, 84, 110]) if X % 6 < 3 else T.call([48, 72, 96]), X, TOP - 51, 1, 67)
			for wx in range(60, W - 100, 220):
				F.call(T.call([34, 46, 60]), wx, TOP - 40, 80, 56)
				for yy in range(TOP - 40, face0, 4):
					F.call(T.call([44, 60, 78]), wx, yy, 80, 1)
				F.call(Color("#f0c440"), wx, TOP - 44, 80, 3)
		"glass":
			F.call(Color("#1c2036"), 0, 0, W, TOP - 56); F.call(T.call([70, 76, 100]), 0, TOP - 56, W, 6)
			var sc := ["#ff6b81", "#ffd166", "#7cf3ff", "#3ddc97", "#b28dff"]
			var words := ["SHOP", "CAFE", "SALE", "MODE", "TOYS"]
			for X in range(0, W, 80):
				F.call(T.call([60, 66, 90]), X, TOP - 50, 4, 66); F.call(Color("#a8dcf0"), X + 4, TOP - 44, 76, 52); F.call(Color("#d4f0fa"), X + 4, TOP - 44, 76, 10)
				F.call(T.call([90, 98, 126]), X + 4, TOP - 50, 76, 6)
				Pix.ptext(img, words[(X / 80) % 5], X + 30, TOP - 49, Color(sc[(X / 80) % 5]), 1)
				for k in 5:
					F.call(Color(1, 1, 1, 0.35), X + 10 + k * 4, TOP - 40 + k * 4, 2, 1)
		"fence", "parapet", "cabin":
			wh = 20 if st == "parapet" else 28
			if st == "parapet":
				back.call(face0 - wh, "#2e2350", "#ff9b8a")
				for X in range(0, W, 26):
					var hh := 20 + int(CC.hash2(X, 3) * 46)
					F.call(Color("#3a2d58"), X, face0 - wh - hh, 22, hh)
					for wy in range(face0 - wh - hh + 4, face0 - wh - 2, 6):
						for wx2 in range(X + 3, X + 20, 5):
							if CC.hash2(wx2, wy) > 0.5:
								F.call(Color("#ffd98a"), wx2, wy, 2, 2)
			elif st == "cabin":
				back.call(face0 - wh, "#bfe3ff", "#f2fbff")
				for X in range(0, W, 18):
					var hh := 20 + int(CC.hash2(X, 7) * 30)
					for k in hh:
						var w := int(float(k) / hh * 9)
						F.call(Color("#2f6b4f"), X + 9 - w, face0 - wh - hh + k, w * 2 + 1, 1)
					F.call(Color("#ffffff"), X + 7, face0 - wh - hh + 2, 4, 2)
			else:
				back.call(face0 - wh, "#8fd3ff", "#d8f1ff")
				for X in range(0, W, 14):
					var hh := 10 + int(CC.hash2(X, 5) * 16)
					for dy in hh:
						var w := int(round(sqrt(maxf(0, hh * hh - dy * dy)) * 0.6))
						F.call(Color("#7cc46a") if dy < 3 else Color("#5aa64e"), X + 7 - w, face0 - wh - dy, w * 2, 1)
			if st == "fence":
				F.call(T.call([120, 130, 140]), 0, face0 - wh, W, 2)
				var lat: Color = T.call([150, 160, 170])
				for yy in range(face0 - wh + 2, face0):
					for X in range(posmod(-yy, 6), W, 6):
						img.set_pixel(X, yy, lat)
					for X in range(posmod(yy - 600, 6), W, 6):
						img.set_pixel(X, yy, lat)
				for X in range(0, W, 60):
					F.call(T.call([90, 96, 104]), X, face0 - wh - 4, 3, wh + 4)
			elif st == "parapet":
				F.call(T.call([120, 104, 110]), 0, face0 - wh, W, 4); F.call(T.call([96, 84, 92]), 0, face0 - wh + 4, W, wh - 4)
				for X in range(0, W, 20):
					F.call(T.call([84, 72, 80]), X, face0 - wh + 4, 1, wh - 4)
			else:
				for yy in range(face0 - wh, face0, 5):
					F.call(T.call([140, 96, 62]), 0, yy, W, 4); F.call(T.call([104, 70, 44]), 0, yy + 4, W, 1)
				F.call(Color("#f4fbff"), 0, face0 - wh - 2, W, 3)
		"building":
			F.call(Color("#0e0b1e"), 0, 0, W, TOP - 56)
			for X in range(0, W, 4):
				for yy in range(TOP - 56, face0, 6):
					F.call(T.call([40, 36, 66]), X, yy, 4, 6)
					if CC.hash2(X, yy) > 0.62 and yy < face0 - 8:
						F.call(Color("#ffd98a") if CC.hash2(yy, X) > 0.5 else Color("#9fd6ff"), X + 1, yy + 1, 2, 3)
			var neon := ["#ff4fd8", "#7cf3ff", "#ffd166", "#3ddc97"]
			var words := ["NEON", "HOTEL", "24/7", "RAMEN", "ARCADE"]
			for X in range(80, W - 120, 260):
				F.call(Color("#1a1530"), X - 2, TOP - 46, 58, 14)
				Pix.ptext(img, words[(X / 260) % 5], X + 2, TOP - 43, Color(neon[(X / 260) % 4]), 2)
		"concrete":
			back.call(TOP - 56, "#9ec8e8", "#dfeefa")
			var c0: Color = T.call([150, 152, 160])
			var c1: Color = T.call([136, 138, 148])
			var c2: Color = T.call([120, 122, 130])
			for yy in range(TOP - 52, face0):
				if (yy - TOP) % 18 == 0:
					F.call(c2, 0, yy, W, 1); continue
				F.call(c0, 0, yy, W, 1)
				for b in range(0, (W >> 3) + 1):
					if CC.hash2(b, yy >> 2) > 0.8:
						F.call(c1, b * 8, yy, 8, 1)
			for X in range(100, W - 60, 300):
				F.call(Color("#2a2a33"), X, TOP - 30, 26, 26); F.call(Color("#3a3a46"), X + 2, TOP - 28, 22, 22)
				for k in range(0, 22, 4):
					F.call(Color("#22222a"), X + 2, TOP - 28 + k, 22, 1)
			var cols := ["#ff6b81", "#7cf3ff", "#ffd166", "#b28dff"]
			var words := ["KANAL", "SK8", "RAD", "ZONE"]
			for X in range(40, W, 230):
				Pix.ptext(img, words[(X / 230) % 4], X, TOP - 22, Color(cols[(X / 230) % 4]), 3)
		"furnace":
			F.call(Color("#120808"), 0, 0, W, TOP - 56)
			var m: Color = T.call([40, 24, 24])
			var b2: Color = T.call([74, 40, 36])
			for yy in range(TOP - 56, face0):
				var row := yy / 4
				var ox := (row & 1) * 6
				if yy % 4 == 0:
					F.call(m, 0, yy, W, 1); continue
				F.call(b2, 0, yy, W, 1)
				for X in range((12 - ox) % 12, W, 12):
					F.call(m, X, yy, 1, 1)
			for X in range(120, W - 80, 280):
				F.call(Color("#2a0c06"), X - 2, TOP - 38, 44, 38); F.call(Color("#ff7a1a"), X, TOP - 36, 40, 36)
				F.call(Color("#ffd27a"), X + 6, TOP - 30, 28, 24); F.call(Color("#fff2c0"), X + 14, TOP - 22, 12, 10)
	if wall_text != "":
		Pix.ptext(img, wall_text, wall_text_x, face0 - 14, Color("#e9b949"), 2)
	_wall_tex = ImageTexture.create_from_image(img)
	if _floor:
		_floor.queue_redraw()


# ---------- Kompilieren für das Spiel ----------

func compile() -> LevelGeo:
	var g := LevelGeo.new()
	g.W = size.x
	g.H = size.y
	g.th = th()
	g.level = self
	var s := start_node()
	g.start = Vector3(s.position.x, s.position.y, s.rotation) if s else Vector3(size.x / 2.0, size.y / 2.0, 0)
	_collect(self, g)
	g.finish()
	return g


func _collect(n: Node, g: LevelGeo) -> void:
	for c in n.get_children():
		if c is SkateRamp:
			g.add_ramp(c)
		elif c is SkateBox:
			g.add_box(c)
		elif c is SkateBlock:
			g.add_block(c)
		elif c is SkateRail:
			g.add_rail(c)
		elif c is SkateZone:
			g.add_zone(c)
		elif c is SkateDecor:
			g.add_decor(c)
		elif c is SkateLight:
			g.lights.append(c)
		elif c is SkatePickup:
			g.pickups.append(c)
		elif c is SkateSwitch:
			g.switches.append(c)
		elif c is SkateGimmick:
			g.gimmicks.append(c)
		elif c is SkateGap:
			g.gaps.append({"name": c.gap_name, "pts": c.points, "a": [c.takeoff.position.x, c.takeoff.position.y, c.takeoff.size.x, c.takeoff.size.y], "b": [c.landing.position.x, c.landing.position.y, c.landing.size.x, c.landing.size.y]})
			if c.both_ways:
				g.gaps.append({"name": c.gap_name, "pts": c.points, "b": [c.takeoff.position.x, c.takeoff.position.y, c.takeoff.size.x, c.takeoff.size.y], "a": [c.landing.position.x, c.landing.position.y, c.landing.size.x, c.landing.size.y]})
		if c.get_child_count() > 0 and not (c is SkatePiece):
			_collect(c, g)

