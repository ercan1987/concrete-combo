@tool
class_name SkateBox
extends SkatePiece
## Kiste / Kante / Plattform / Objekt mit Höhe. Kanten sind grindbar (außer ledge = false).
## Position = linke obere Ecke der Grundfläche, size = Grundfläche, height = Höhe in Pixeln.

const KINDS := "ledge,platform,funbox,deck,crate,container,planter,bench,table,car,fountain,roof,ac,skylight,snowbox,cabin,building,podium,fuselage,wing,tail,crucible,watertower"

@export var size := Vector2i(64, 16):
	set(v): size = v.max(Vector2i(2, 2)); _changed()
@export_range(0, 200) var height := 16:
	set(v): height = v; _changed()
@export_enum("ledge", "platform", "funbox", "deck", "crate", "container", "planter", "bench", "table", "car", "fountain", "roof", "ac", "skylight", "snowbox", "cabin", "building", "podium", "fuselage", "wing", "tail", "crucible", "watertower") var kind := "ledge":
	set(v): kind = v; _changed()
## Name für Ziele wie „Grinde X“ (leer = Art der Kiste)
@export var tag := ""
## Kanten grindbar?
@export var ledge := true
## Geheimtor: wird von einem Schalter (SkateSwitch) mit derselben ID geöffnet
@export var gate_id := ""
## Farbvariante (Container, Autos)
@export_range(0, 4) var color := 0:
	set(v): color = v; _changed()
## Beschriftung (Funbox)
@export var label := "":
	set(v): label = v; _changed()
## Seite mit roter Spitze (Tragfläche/Leitwerk): n oder s
@export_enum("n", "s") var side := "n":
	set(v): side = v; _changed()

var _tex: ImageTexture
var _body: Node2D
var _shade: Node2D


func _rebuild() -> void:
	# Kinder (Body an der Unterkante) nehmen an der Tiefensortierung des Elternknotens teil
	y_sort_enabled = true
	_body = _layer("Body", 0, Vector2(0, size.y))
	_body.z_as_relative = true
	_body.z_index = 0
	if not _body.draw.is_connected(_draw_body):
		_body.draw.connect(_draw_body)
	_shade = _layer("Shade", Z_SHADE)
	if not _shade.draw.is_connected(_draw_shade):
		_shade.draw.connect(_draw_shade)
	_tex = ImageTexture.create_from_image(paint(th()))
	_body.queue_redraw()
	_shade.queue_redraw()
	set_process(not Engine.is_editor_hint() and kind in ["fuselage", "fountain", "crucible"])


func _process(_d: float) -> void:
	if _body:
		_body.queue_redraw()


func _draw_shade() -> void:
	var w := size.x
	var h := size.y
	if height >= 6:
		var o := mini(18, int(round(height * 0.4)))
		_shade.draw_rect(Rect2(3, 3, w + o - 3, h + o - 3), Color(0, 0, 0, 0.26))
	if height >= 10:
		var al := [0.16, 0.1, 0.06, 0.025]
		for i in 4:
			var a := Rect2(-4 * (i + 1), -4 * (i + 1), w + 8 * (i + 1), h + 8 * (i + 1))
			var c := Color(0.04, 0.02, 0.1, al[i])
			_shade.draw_rect(Rect2(a.position.x, a.position.y, a.size.x, 4), c)
			_shade.draw_rect(Rect2(a.position.x, a.end.y - 4, a.size.x, 4), c)
			_shade.draw_rect(Rect2(a.position.x, a.position.y + 4, 4, a.size.y - 8), c)
			_shade.draw_rect(Rect2(a.end.x - 4, a.position.y + 4, 4, a.size.y - 8), c)


func _draw_body() -> void:
	if _tex == null:
		return
	# Body sitzt an der Unterkante (für die Tiefensortierung); Sprite geht von Oberkante - Höhe bis Unterkante
	_body.draw_texture(_tex, Vector2(0, -size.y - height))
	if Engine.is_editor_hint():
		return
	var t := Time.get_ticks_msec() / 1000.0
	var w := size.x
	var T := size.y
	var oy := -size.y  # Oberkante der Grundfläche relativ zum Body
	if kind == "fuselage":
		var px := w
		var py := oy + T / 2.0 - height / 2.0
		var l := int(round(cos(t * 38) * 13))
		Pix.pell(_body, px + 1, round(py), 1, 13, Color(220 / 255.0, 226 / 255.0, 240 / 255.0, 0.28))
		_body.draw_rect(Rect2(px, minf(py - l, py + l), 2, absi(2 * l) + 1), Color("#3a3550"))
		_body.draw_rect(Rect2(px - 1, py - 2, 4, 4), Color("#de4858"))
	elif kind == "fountain":
		for i in 3:
			var a := t * 4 + i * 2
			_body.draw_rect(Rect2(w / 2.0 + sin(a) * 3, oy + T / 2.0 - height - 6 - absf(sin(a * 1.3)) * 8, 2, 2), Color(200 / 255.0, 240 / 255.0, 1, 0.9))
	elif kind == "crucible" and randf() < 0.2:
		var g := get_tree().get_first_node_in_group("game")
		if g:
			g.add_part({"x": global_position.x + randf_range(8, w - 8), "y": global_position.y + randf_range(8, T - 8), "z": height + 2.0, "vx": randf_range(-20, 20), "vy": randf_range(-10, 10), "vz": randf_range(40, 90), "life": 0.6, "max": 0.6, "col": Color("#ffd166"), "g": 200.0, "s": 1})


const CONT_COL := [[200, 64, 60], [52, 104, 170], [60, 150, 96], [226, 140, 46], [120, 90, 170]]
const CAR_COL := [[214, 60, 72], [250, 200, 60], [70, 150, 220], [90, 200, 140], [230, 230, 240]]


## Kisten-Sprite malen (Draufsicht oben, Vorderseite unten)
func paint(t: Dictionary) -> Image:
	var w := size.x
	var T := size.y
	var Hh := height
	var img := Pix.make(w, T + Hh)
	var C := func(a: Array) -> Color: return Art.C(t, a)
	var F := func(col: Color, X: int, Y: int, W: int, H: int): Pix.F(img, col, X, Y, W, H)
	var white := [255, 255, 255]
	var black := [0, 0, 0]
	var front := func(col: Array):
		F.call(C.call(col), 0, T, w, Hh)
		F.call(C.call(CC.mixc(col, white, 0.18)), 0, T, w, 1)
		F.call(C.call(CC.mixc(col, black, 0.35)), 0, T + Hh - 2, w, 2)
	var k := kind
	match k:
		"deck":
			F.call(C.call([180, 126, 82]), 0, 0, w, T)
			for yy in range(0, T, 6):
				F.call(C.call([148, 100, 63]), 0, yy, w, 1); F.call(C.call([196, 140, 94]), 0, yy + 1, w, 1)
			for yy in range(3, T, 6):
				for xx in range((yy * 7) % 23, w, 29):
					F.call(C.call([160, 110, 70]), xx, yy, 2, 1)
			F.call(Color("#4a5068"), 0, 0, 3, T); F.call(Color("#c9d0de"), 0, 0, 2, T); F.call(Color("#f4f7fc"), 0, 0, 1, T)
			F.call(Color("#4a5068"), w - 3, 0, 3, T); F.call(Color("#c9d0de"), w - 2, 0, 2, T)
			front.call([112, 74, 48])
			for xx in range(4, w, 14):
				F.call(C.call([84, 54, 31]), xx, T, 2, Hh)
			for yy in range(T + 8, T + Hh, 10):
				F.call(C.call([94, 62, 39]), 0, yy, w, 1)
		"funbox", "ledge", "platform":
			var top: Array = [168, 174, 192] if k == "funbox" else ([152, 150, 166] if k == "ledge" else [160, 150, 160])
			var sd: Array = [108, 114, 136] if k == "funbox" else ([102, 100, 118] if k == "ledge" else [112, 102, 114])
			F.call(C.call(top), 0, 0, w, T)
			for i in int(w * T / 12.0):
				var xx := int(CC.hash2(i, 7) * w)
				var yy := int(CC.hash2(i, 9) * T)
				F.call(C.call(CC.mixc(top, white, 0.12) if CC.hash2(i, 3) > 0.5 else CC.mixc(top, black, 0.1)), xx, yy, 1, 1)
			if k == "funbox" and w > 40:
				var lb := label if label != "" else "RAD"
				Pix.ptext(img, lb, w / 2 - 11, T / 2 - 5, Color("#ff6b81"), 2)
				Pix.ptext(img, lb, w / 2 - 12, T / 2 - 6, Color("#ffd166"), 2)
			F.call(Color("#e6e9f2"), 0, 0, w, 1); F.call(Color("#e6e9f2"), 0, 0, 1, T); F.call(Color("#e6e9f2"), w - 1, 0, 1, T)
			F.call(C.call(CC.mixc(top, white, 0.3)), 0, T - 1, w, 1)
			front.call(sd)
			if k == "funbox" and Hh >= 12:
				for xx in w:
					for yy in range(T + 4, T + mini(Hh - 3, 9)):
						F.call(Color("#f0c440") if ((xx + yy) >> 2) & 1 else Color("#2a2a3a"), xx, yy, 1, 1)
		"crate":
			F.call(C.call([196, 146, 92]), 0, 0, w, T)
			for yy in range(4, T, 5):
				F.call(C.call([176, 125, 74]), 1, yy, w - 2, 1)
			var e := C.call([126, 82, 48])
			F.call(e, 0, 0, w, 1); F.call(e, 0, T - 1, w, 1); F.call(e, 0, 0, 1, T); F.call(e, w - 1, 0, 1, T)
			front.call([163, 111, 64])
			F.call(C.call([110, 69, 36]), 0, T, 1, Hh); F.call(C.call([110, 69, 36]), w - 1, T, 1, Hh)
			Pix.bres(img, 1, T + 1, w - 2, T + Hh - 3, C.call([122, 77, 40])); Pix.bres(img, w - 2, T + 1, 1, T + Hh - 3, C.call([122, 77, 40]))
		"container":
			var col: Array = CONT_COL[color % 5]
			F.call(C.call(col), 0, 0, w, T)
			var hor := w >= T
			for i in range(3, w if hor else T, 4):
				if hor: F.call(C.call(CC.mixc(col, black, 0.2)), i, 0, 1, T)
				else: F.call(C.call(CC.mixc(col, black, 0.2)), 0, i, w, 1)
			F.call(C.call(CC.mixc(col, white, 0.25)), 0, 0, w, 1); F.call(C.call(CC.mixc(col, white, 0.15)), 0, 0, 1, T)
			front.call(CC.mixc(col, black, 0.2))
			for i in range(2, w, 4):
				F.call(C.call(CC.mixc(col, black, 0.38)), i, T + 1, 1, Hh - 3)
			if w > 40:
				Pix.ptext(img, "CC-" + str(100 + color * 37), 6, T + Hh / 2 - 2, Color(1, 1, 1, 0.75), 1)
		"planter":
			F.call(C.call([186, 182, 176]), 0, 0, w, T); F.call(C.call([40, 34, 40]), 2, 2, w - 4, T - 4)
			var nb := maxi(2, int(w * T / 90.0))
			for i in nb:
				var bx := 4 + int(CC.hash2(i, int(position.x)) * (w - 8))
				var by := 3 + int(CC.hash2(int(position.y), i) * (T - 6))
				var r := 3 + int(CC.hash2(i, int(position.y)) * 4)
				Pix.disc(img, bx, by + 1, r, Color("#1c3626")); Pix.disc(img, bx, by, r, C.call([52, 96, 66]))
				Pix.disc(img, bx - 1, by - 1, maxi(1, r - 2), C.call([84, 140, 86])); F.call(C.call([132, 186, 112]), bx - 2, by - r + 1, 2, 1)
			front.call([120, 128, 146]); F.call(C.call([150, 158, 176]), 0, T, w, 2)
		"bench", "table":
			var wc: Array = [176, 120, 70] if k == "bench" else [188, 134, 82]
			F.call(C.call(wc), 0, 0, w, T)
			for yy in range(0, T, 4):
				F.call(C.call(CC.mixc(wc, black, 0.3)), 0, yy, w, 1)
			F.call(C.call(CC.mixc(wc, white, 0.2)), 0, 0, w, 1)
			F.call(C.call([70, 70, 84]), 2, T, 3, Hh); F.call(C.call([70, 70, 84]), w - 5, T, 3, Hh); F.call(C.call(CC.mixc(wc, black, 0.25)), 0, T, w, 2)
		"car":
			var col: Array = CAR_COL[color % 5]
			F.call(C.call(col), 0, 2, w, T - 4); F.call(C.call(col), 2, 0, w - 4, T)
			F.call(C.call([40, 50, 70]), int(w * 0.28), 2, int(w * 0.44), T - 4)
			F.call(C.call([120, 170, 210]), int(w * 0.3), 3, int(w * 0.12), T - 6); F.call(C.call([120, 170, 210]), int(w * 0.6), 3, int(w * 0.1), T - 6)
			F.call(C.call(CC.mixc(col, white, 0.35)), 2, 1, w - 4, 1)
			if tag == "taxi":
				F.call(Color("#222222"), int(w * 0.45), T / 2 - 2, 8, 4); F.call(Color("#ffd166"), int(w * 0.45) + 1, T / 2 - 1, 6, 2)
			front.call(CC.mixc(col, black, 0.25))
			F.call(C.call([30, 30, 40]), 6, T + Hh - 6, 12, 6); F.call(C.call([30, 30, 40]), w - 18, T + Hh - 6, 12, 6)
			F.call(Color("#ffe9a0"), 1, T + 3, 4, 3); F.call(Color("#ff6060"), w - 5, T + 3, 4, 3)
		"fountain":
			F.call(C.call([190, 186, 196]), 0, 0, w, T); F.call(C.call([60, 140, 200]), 4, 4, w - 8, T - 8)
			for i in int(w * T / 20.0):
				F.call(C.call([150, 210, 240]), 4 + int(CC.hash2(i, 2) * (w - 10)), 4 + int(CC.hash2(3, i) * (T - 10)), 3, 1)
			F.call(C.call([230, 230, 236]), w / 2 - 5, T / 2 - 5, 10, 10); F.call(C.call([140, 200, 240]), w / 2 - 3, T / 2 - 3, 6, 6)
			F.call(Color("#f4f4f8"), 0, 0, w, 1); front.call([150, 146, 158])
		"roof":
			F.call(C.call([130, 122, 114]), 0, 0, w, T)
			for i in int(w * T / 5.0):
				F.call(C.call([150, 142, 132] if CC.hash2(i, 4) > 0.5 else [110, 104, 96]), int(CC.hash2(i, int(position.x)) * w), int(CC.hash2(int(position.y), i) * T), 1, 1)
			F.call(C.call([160, 150, 146]), 0, 0, w, 2); front.call([96, 84, 92])
		"ac":
			F.call(C.call([176, 182, 192]), 0, 0, w, T); F.call(C.call([90, 96, 110]), w / 2 - 9, 3, 18, T - 6)
			for i in range(0, 16, 3):
				F.call(C.call([60, 64, 76]), w / 2 - 8 + i, 4, 1, T - 8)
			F.call(Color("#ffffff"), 0, 0, w, 1); front.call([140, 146, 158])
			for i in range(2, w, 3):
				F.call(C.call([110, 116, 128]), i, T + 2, 1, Hh - 4)
		"skylight":
			F.call(C.call([90, 110, 130]), 0, 0, w, T)
			for i in range(0, w, 10):
				F.call(C.call([150, 200, 230]), i + 1, 1, 8, T - 2); F.call(C.call([210, 240, 255]), i + 2, 2, 2, T - 6)
			F.call(C.call([180, 184, 190]), 0, 0, w, 1); front.call([150, 154, 160])
		"snowbox":
			F.call(C.call([244, 250, 255]), 0, 0, w, T)
			for i in range(0, w, 7):
				F.call(C.call([220, 232, 244]), i, int(CC.hash2(i, 3) * T), 5, 1)
			front.call([130, 94, 64]); F.call(C.call([244, 250, 255]), 0, T, w, 3)
			for i in range(0, w, 5):
				F.call(C.call([244, 250, 255]), i, T + 3, 2, 1 + int(CC.hash2(i, 1) * 3))
		"cabin", "building":
			var isC := k == "cabin"
			var top: Array = [150, 64, 52] if isC else [54, 50, 80]
			var sd: Array = [140, 96, 62] if isC else [44, 40, 70]
			F.call(C.call(top), 0, 0, w, T)
			for yy in range(0, T, 4):
				F.call(C.call(CC.mixc(top, black, 0.2)), 0, yy, w, 1)
			if isC:
				F.call(Color("#f4fbff"), 0, 0, w, 4); F.call(Color("#f4fbff"), 0, T / 2, w, 2)
			else:
				F.call(C.call([80, 76, 110]), 0, 0, w, 2)
				for i in 4:
					F.call(C.call([70, 74, 92]), 6 + i * (w / 4), 6, w / 6, T / 4)
			F.call(C.call(sd), 0, T, w, Hh)
			var yy2 := T + 6
			while yy2 < T + Hh - 8:
				if isC:
					F.call(C.call(CC.mixc(sd, black, 0.25)), 0, yy2, w, 1)
				else:
					for xx in range(6, w - 10, 14):
						F.call(Color("#ffd98a") if CC.hash2(xx, yy2) > 0.45 else C.call([70, 74, 110]), xx, yy2, 8, 7)
				yy2 += 5 if isC else 12
			if isC:
				F.call(C.call([90, 60, 40]), w / 2 - 9, T + Hh - 30, 18, 30); F.call(Color("#ffd98a"), 12, T + 14, 14, 12); F.call(Color("#ffd98a"), w - 26, T + 14, 14, 12)
			F.call(C.call(CC.mixc(sd, black, 0.4)), 0, T + Hh - 2, w, 2)
		"podium":
			F.call(C.call([238, 238, 244]), 0, 0, w, T); F.call(Color("#ffd166"), 0, 0, w, 1); F.call(Color("#ffd166"), 0, T - 1, w, 1)
			front.call([200, 200, 210]); F.call(Color("#ffd166"), 0, T, w, 1)
		"fuselage":
			F.call(C.call([230, 234, 242]), 0, 0, w, T); F.call(C.call([248, 250, 253]), 0, 2, w, 4); F.call(C.call([207, 213, 226]), 0, T - 5, w, 5)
			F.call(C.call([222, 72, 88]), 0, T / 2 - 1, w, 3)
			for xx in range(24, w - 40, 24):
				F.call(C.call([195, 202, 216]), xx, 0, 1, T)
			F.call(C.call([62, 111, 174]), w - 42, 3, 18, T - 6); F.call(C.call([93, 147, 211]), w - 41, 4, 16, T - 8); F.call(Color("#b8e2ff"), w - 40, 5, 6, 3)
			front.call([185, 193, 210]); F.call(C.call([194, 58, 74]), 0, T + 5, w, 3)
			for xx in range(24, w - 56, 16):
				F.call(C.call([58, 95, 147]), xx - 1, T + 11, 6, 6); F.call(C.call([91, 143, 207]), xx, T + 12, 4, 4); F.call(Color("#d4ecff"), xx, T + 12, 1, 1)
			Pix.clear(img, w - 4, 0, 4, 2); Pix.clear(img, w - 2, 0, 2, 5); Pix.clear(img, w - 4, T + Hh - 2, 4, 2); Pix.clear(img, w - 2, T + Hh - 5, 2, 5)
		"wing", "tail":
			F.call(C.call([217, 222, 232]), 0, 0, w, T); F.call(C.call([244, 246, 251]), w - 2, 0, 2, T); F.call(C.call([184, 192, 207]), 5, 0, 1, T)
			for yy in range(12, T, 18):
				F.call(C.call([198, 205, 219]), 0, yy, w, 1)
			var tip := 7 if k == "wing" else 4
			if side == "n": F.call(C.call([222, 72, 88]), 0, 0, w, tip)
			else: F.call(C.call([222, 72, 88]), 0, T - tip, w, tip)
			front.call([169, 177, 195])
		"crucible":
			F.call(C.call([70, 64, 70]), 0, 0, w, T); F.call(C.call([40, 36, 40]), 4, 4, w - 8, T - 8)
			F.call(Color("#ff8c2a"), 7, 7, w - 14, T - 14); F.call(Color("#ffd27a"), 11, 11, w - 22, T - 22); F.call(Color("#fff2c0"), w / 2 - 3, T / 2 - 3, 6, 6)
			front.call([60, 54, 58])
			for i in range(4, w, 10):
				F.call(C.call([84, 78, 84]), i, T + 2, 3, Hh - 4)
		"watertower":
			F.call(C.call([130, 90, 70]), 0, 0, w, T)
			for i in range(0, w, 5):
				F.call(C.call([110, 74, 56]), i, 0, 1, T)
			F.call(C.call([150, 110, 86]), 0, 0, w, 2); front.call([120, 84, 62])
			for i in range(0, w, 5):
				F.call(C.call([100, 68, 50]), i, T, 1, Hh)
			F.call(C.call([60, 60, 70]), 0, T + 6, w, 2); F.call(C.call([60, 60, 70]), 0, T + Hh - 10, w, 2)
		_:
			F.call(C.call([150, 150, 166]), 0, 0, w, T); F.call(Color("#e6e9f2"), 0, 0, w, 1); front.call([104, 104, 120])
	if k != "car" and k != "fuselage":
		var o1 := Color(14 / 255.0, 12 / 255.0, 30 / 255.0, 0.85)
		F.call(o1, 0, 0, w, 1); F.call(o1, 0, 0, 1, T + Hh); F.call(o1, w - 1, 0, 1, T + Hh); F.call(o1, 0, T + Hh - 1, w, 1)
		F.call(Color(14 / 255.0, 12 / 255.0, 30 / 255.0, 0.45), 0, T, w, 1)
	return img
