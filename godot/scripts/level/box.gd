@tool
class_name SkateBox
extends SkatePiece
## Kiste / Kante / Plattform / Objekt mit Höhe. Kanten sind grindbar (außer ledge = false).
## Position = linke obere Ecke der Grundfläche, size = Grundfläche, height = Höhe in Pixeln.

const KINDS := "catwalk,gallery,ship,barge,pooldeck,diveplat,terrace,ledge,platform,funbox,deck,crate,container,planter,bench,table,car,fountain,roof,ac,skylight,snowbox,cabin,building,podium,fuselage,wing,tail,crucible,watertower,glasswall,wall,counter,carousel,seats,kiosk,scanner,column,elevator,suitcase,bus,tug,jetbridge,gatedesk,shopfront,fids,train,fuel,catering,followme,wc,stall,sink,tower,hangar,canopy,rental,gatebridge,vending,cart,ad,stairtruck"

@export var size := Vector2i(64, 16):
	set(v): size = v.max(Vector2i(2, 2)); _changed()
@export_range(0, 200) var height := 16:
	set(v): height = v; _changed()
@export_enum("catwalk", "gallery", "ship", "barge", "pooldeck", "diveplat", "terrace", "ledge", "platform", "funbox", "deck", "crate", "container", "planter", "bench", "table", "car", "fountain", "roof", "ac", "skylight", "snowbox", "cabin", "building", "podium", "fuselage", "wing", "tail", "crucible", "watertower", "glasswall", "wall", "counter", "carousel", "seats", "kiosk", "scanner", "column", "elevator", "suitcase", "bus", "tug", "jetbridge", "gatedesk", "shopfront", "fids", "train", "fuel", "catering", "followme", "wc", "stall", "sink", "tower", "hangar", "canopy", "rental", "gatebridge", "vending", "cart", "ad", "stairtruck") var kind := "ledge":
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
## Bereiche der Vorderseite (x von, x bis – relativ), die offen bleiben: dort schließt eine Treppe/Rampe an
@export var front_gaps := PackedInt32Array():
	set(v): front_gaps = v; _changed()
## Grundhöhe: Kiste steht auf einer anderen Kiste dieser Höhe (Vorderseite nur von base_h bis height)
@export_range(0, 199) var base_h := 0:
	set(v): base_h = v; _changed()
## Tiefensortierung: so viel weiter unten einsortieren (Kiste steht auf einer anderen Kiste)
@export_range(0, 800, 0.1) var sort_add := 0.0:
	set(v): sort_add = v; _changed()
## Seite mit roter Spitze (Tragfläche/Leitwerk): n oder s
@export_enum("n", "s") var side := "n":
	set(v): side = v; _changed()

var _tex: ImageTexture
var _body: Node2D
var _shade: Node2D


func _rebuild() -> void:
	# Kinder (Body an der Unterkante) nehmen an der Tiefensortierung des Elternknotens teil
	y_sort_enabled = true
	_body = _layer("Body", 0, Vector2(0, size.y + sort_add))
	_body.z_as_relative = true
	_body.z_index = 0
	if not Engine.is_editor_hint():
		_body.material = prop_mat()
	if not _body.draw.is_connected(_draw_body):
		_body.draw.connect(_draw_body)
	_shade = _layer("Shade", Z_SHADE)
	if not _shade.draw.is_connected(_draw_shade):
		_shade.draw.connect(_draw_shade)
	if _defer():
		_tex = null
		_body.queue_redraw()
		_shade.queue_redraw()
		return
	_tex = ImageTexture.create_from_image(paint(th()))
	_body.queue_redraw()
	_shade.queue_redraw()
	set_process(not Engine.is_editor_hint() and kind in ["fuselage", "fountain", "crucible", "carousel", "elevator"])


func lazy_rect() -> Rect2:
	return Rect2(global_position - Vector2(0, height + 8), Vector2(size.x + 20, size.y + height + 28))


func _process(_d: float) -> void:
	if _body and SkatePiece.on_screen(Rect2(global_position - Vector2(8, height + 8), Vector2(size.x + 16, size.y + height + 24))):
		_body.queue_redraw()


func _draw_shade() -> void:
	if base_h > 0:
		return
	var w := size.x
	var h := size.y
	if height >= 6 and not cast_shadows:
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
	_body.draw_texture(_tex, Vector2(0, -size.y - height - sort_add))
	if Engine.is_editor_hint():
		return
	var t := Time.get_ticks_msec() / 1000.0
	var w := size.x
	var T := size.y
	var oy := -size.y - sort_add  # Oberkante der Grundfläche relativ zum Body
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
	elif kind == "carousel":
		# laufendes Gepäckband: Lamellen wandern
		var off := int(t * 24) % 8
		for xx in range(4 + off, w - 4, 8):
			_body.draw_rect(Rect2(xx, oy - height + 4, 1, T - 8), Color(0.35, 0.35, 0.42, 0.8))
	elif kind == "elevator":
		var blink := int(t * 2) % 2 == 0
		_body.draw_rect(Rect2(w / 2.0 - 3, oy + T - height + 3, 6, 3), Color("#ffd166") if blink else Color("#7a6a40"))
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
	var Hh := maxi(1, height - base_h)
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
		"catwalk":
			# Laufsteg aus Gitterrost auf Stelzen: Draufsicht Gitter, darunter nur Stützen und Querstreben
			F.call(C.call([70, 74, 84]), 0, 0, w, T)
			for yy in range(1, T, 3):
				for xx in range((yy / 3) % 2, w, 3):
					F.call(C.call([40, 42, 50]), xx, yy, 1, 1)
			F.call(C.call([150, 156, 170]), 0, 0, w, 1); F.call(C.call([110, 116, 130]), 0, T - 2, w, 2)
			F.call(C.call([110, 116, 130]), 0, 0, 1, T); F.call(C.call([110, 116, 130]), w - 1, 0, 1, T)
			F.call(C.call([96, 100, 114]), 0, T, w, 4)
			F.call(C.call([240, 180, 40]), 0, T + 1, w, 1)
			for xx in range(0, w, 40):
				var px := mini(xx, w - 4)
				F.call(C.call([84, 88, 100]), px, T + 4, 4, Hh - 4)
				F.call(C.call([120, 126, 140]), px, T + 4, 1, Hh - 4)
			for xx in range(0, w - 40, 40):
				Pix.bres(img, xx + 4, T + 6, xx + 40, T + Hh - 2, C.call([70, 74, 86]))
		"gallery":
			# Einkaufszentrum-Galerie: heller Marmor in großen Platten, Glanzstreifen, weiße Front mit LED-Band
			var top: Array = [222, 220, 228]
			var ox := int(position.x) % 32
			var oy := int(position.y) % 32
			for sy in range(-oy, T, 32):
				for sx in range(-ox, w, 32):
					var hv := CC.hash2(int(position.x) + sx, int(position.y) + sy)
					var tc: Array = CC.mixc(top, [206, 204, 214] if hv < 0.4 else [232, 230, 238], 0.5)
					F.call(C.call(tc), maxi(0, sx), maxi(0, sy), mini(32, w - sx) - maxi(0, -sx), mini(32, T - sy) - maxi(0, -sy))
			for yy in range(posmod(-oy, 32), T, 32):
				F.call(C.call([196, 194, 204]), 0, yy, w, 1)
			for xx in range(posmod(-ox, 32), w, 32):
				F.call(C.call([196, 194, 204]), xx, 0, 1, T)
			# Lichtreflexe: kurze helle Striche
			for i in int(w * T / 900.0):
				var xx := int(CC.hash2(i, 61) * w)
				var yy := int(CC.hash2(i, 67) * T)
				F.call(C.call([244, 244, 250]), xx, yy, 6, 1)
				F.call(C.call([244, 244, 250]), xx + 1, yy + 1, 3, 1)
			F.call(C.call([246, 246, 250]), 0, 0, w, 1)
			front.call([236, 236, 242])
			F.call(Color("#58e0ff"), 0, T + 3, w, 2)
			F.call(C.call([190, 190, 200]), 0, T + Hh - 4, w, 4)
		"ship":
			# Frachter: Stahldeck mit Ladeluken, weiße Reling, Rumpf rot/schwarz mit Namen
			F.call(C.call([118, 126, 138]), 0, 0, w, T)
			for yy in range(0, T, 8):
				F.call(C.call([108, 116, 128]), 0, yy, w, 1)
			for i in int(w * T / 40.0):
				F.call(C.call([150, 104, 70]), int(CC.hash2(i, 41) * w), int(CC.hash2(i, 43) * T), 2, 1)
			for xx in range(18, w - 50, 70):
				F.call(C.call([62, 104, 84]), xx, 14, 50, T - 28)
				for yy in range(18, T - 16, 8):
					F.call(C.call([50, 86, 68]), xx + 2, yy, 46, 1)
				F.call(C.call([90, 140, 112]), xx, 14, 50, 1)
			F.call(C.call([240, 240, 236]), 0, 0, w, 2); F.call(C.call([240, 240, 236]), 0, 0, 2, T); F.call(C.call([240, 240, 236]), w - 2, 0, 2, T)
			F.call(C.call([240, 240, 236]), 0, T - 2, w, 2)
			front.call([150, 40, 44])
			F.call(C.call([30, 30, 36]), 0, T, w, mini(8, Hh))
			if Hh > 20:
				F.call(C.call([236, 236, 232]), 0, T + Hh - 8, w, 2)
				for xx in range(10, w, 40):
					F.call(C.call([120, 30, 34]), xx, T + 10, 1, Hh - 20)
				if label != "":
					Pix.ptext(img, label, 10, T + 12, Color("#f4f0e4"), 2)
		"barge":
			# Schute: flacher Lastkahn, rostiges Deck, schwarzer Rumpf mit roter Wasserlinie
			F.call(C.call([112, 98, 86]), 0, 0, w, T)
			for i in int(w * T / 14.0):
				var c: Array = [140, 96, 62] if CC.hash2(i, 51) > 0.6 else [96, 86, 78]
				F.call(C.call(c), int(CC.hash2(i, 53) * w), int(CC.hash2(i, 57) * T), 2, 1)
			for xx in range(0, w, 30):
				F.call(C.call([88, 78, 70]), xx, 0, 1, T)
			F.call(C.call([150, 140, 128]), 0, 0, w, 1); F.call(C.call([70, 62, 56]), 0, T - 1, w, 1)
			front.call([40, 40, 46])
			F.call(C.call([200, 60, 50]), 0, T + Hh - 4, w, 2)
		"pooldeck":
			# Beckenumgang: große helle Betonplatten (leicht unterschiedlich getönt), feine Fugen,
			# an der Vorderseite ein Band blauer Fliesen
			var top: Array = [204, 201, 192]
			var gx := int(position.x) % 24
			var gy := int(position.y) % 24
			for sy in range(-gy, T, 24):
				for sx in range(-gx, w, 24):
					var hv := CC.hash2(int(position.x) + sx, int(position.y) + sy)
					var tc: Array = CC.mixc(top, [190, 187, 178] if hv < 0.33 else ([214, 211, 203] if hv > 0.7 else top), 0.5)
					F.call(C.call(tc), maxi(0, sx), maxi(0, sy), mini(24, w - sx) - maxi(0, -sx), mini(24, T - sy) - maxi(0, -sy))
			for yy in range(posmod(-gy, 24), T, 24):
				F.call(C.call([178, 174, 164]), 0, yy, w, 1)
			for xx in range(posmod(-gx, 24), w, 24):
				F.call(C.call([178, 174, 164]), xx, 0, 1, T)
			for i in int(w * T / 26.0):
				var xx := int(CC.hash2(i, 17) * w)
				var yy := int(CC.hash2(i, 19) * T)
				F.call(C.call([214, 211, 202] if CC.hash2(i, 5) > 0.5 else [190, 186, 176]), xx, yy, 1, 1)
			F.call(C.call([232, 230, 222]), 0, 0, w, 1)
			F.call(C.call([226, 223, 214]), 0, T - 1, w, 1)
			front.call([150, 146, 138])
			if Hh >= 10:
				for xx in range(0, w, 4):
					F.call(C.call([62, 128, 196] if (xx / 4) % 2 == 0 else [86, 156, 214]), xx, T + 2, 4, 3)
				F.call(C.call([40, 92, 160]), 0, T + 5, w, 1)
				for xx in range(10, w, 22):
					F.call(C.call([136, 132, 124]), xx, T + 7, 1, Hh - 9)
		"diveplat":
			# Sprungturm-Plattform: blaue Rutschfest-Fläche, Geländer hinten, Betonpfeiler mit Höhenangabe
			var top: Array = [64, 138, 196]
			F.call(C.call(top), 0, 0, w, T)
			for yy in range(2, T, 4):
				for xx in range((yy * 3) % 4, w, 4):
					F.call(C.call([84, 158, 212]), xx, yy, 1, 1)
			F.call(C.call([238, 244, 250]), 0, 0, w, 2)
			for xx in range(0, w, 10):
				F.call(C.call([238, 244, 250]), xx, 0, 1, 4)
			F.call(C.call([238, 244, 250]), 0, 0, 2, T); F.call(C.call([238, 244, 250]), w - 2, 0, 2, T)
			F.call(C.call([40, 96, 150]), 0, T - 1, w, 1)
			front.call([190, 186, 180])
			for xx in range(6, w, 12):
				F.call(C.call([170, 166, 160]), xx, T + 2, 1, Hh - 4)
			for yy in range(T + 14, T + Hh - 4, 18):
				F.call(C.call([172, 168, 162]), 0, yy, w, 1)
			F.call(C.call([64, 138, 196]), 0, T, w, 3)
			if label != "" and Hh > 30:
				var lw := Pix.ptext_w(label, 2)
				var lx := w / 2 - lw / 2
				F.call(Color("#f8f8f4"), lx - 3, T + 8, lw + 6, 15)
				F.call(Color("#1c2230"), lx - 3, T + 22, lw + 6, 1)
				Pix.ptext(img, label, lx, T + 10, Color("#1c2230"), 2)
		"terrace":
			# Tribünen-/Terrassenstufe: Beton, farbiger Sitzstreifen, Dehnfugen
			var top: Array = [196, 190, 180]
			F.call(C.call(top), 0, 0, w, T)
			for i in int(w * T / 16.0):
				var xx := int(CC.hash2(i, 23) * w)
				var yy := int(CC.hash2(i, 29) * T)
				F.call(C.call([208, 202, 192] if CC.hash2(i, 3) > 0.5 else [180, 174, 164]), xx, yy, 1, 1)
			var seat: Array = [[204, 86, 76], [226, 176, 70], [70, 136, 192], [84, 160, 120], [214, 120, 160]][color % 5]
			var sy := T / 2 - 5
			for xx in range(4, w - 14, 18):
				F.call(C.call(CC.mixc(seat, black, 0.35)), xx, sy + 8, 14, 2)
				F.call(C.call(seat), xx, sy, 14, 8)
				F.call(C.call(CC.mixc(seat, white, 0.3)), xx, sy, 14, 2)
				F.call(C.call(CC.mixc(seat, black, 0.15)), xx + 11, sy + 2, 3, 6)
			for xx in range(60, w, 60):
				F.call(C.call([168, 162, 152]), xx, 0, 1, T)
			F.call(C.call([226, 222, 214]), 0, 0, w, 1)
			F.call(C.call([232, 228, 220]), 0, T - 1, w, 1)
			front.call([146, 140, 132])
			for xx in range(60, w, 60):
				F.call(C.call([122, 116, 108]), xx, T + 1, 1, Hh - 2)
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
		"table" when tag == "Tischtennisplatte":
			F.call(C.call([34, 104, 78]), 0, 0, w, T)
			F.call(C.call([46, 128, 96]), 1, 1, w - 2, 2)
			F.call(Color("#f2f2ec"), 0, 0, w, 1); F.call(Color("#f2f2ec"), 0, T - 1, w, 1)
			F.call(Color("#f2f2ec"), 0, 0, 1, T); F.call(Color("#f2f2ec"), w - 1, 0, 1, T)
			F.call(Color("#e8e8e0"), 1, T / 2, w - 2, 1)
			F.call(C.call([30, 30, 36]), w / 2 - 1, 0, 2, T); F.call(Color("#f8f8f4"), w / 2 - 1, 0, 2, 1)
			F.call(C.call([22, 76, 58]), 0, T, w, 2)
			F.call(C.call([60, 62, 72]), 4, T + 2, 3, Hh - 2); F.call(C.call([60, 62, 72]), w - 7, T + 2, 3, Hh - 2)
			F.call(C.call([60, 62, 72]), w / 2 - 2, T + 2, 4, Hh - 2)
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
			# Kies: auf großen Dächern weniger, dafür größere Körner (sonst dauert das Malen zu lange)
			var nd := int(w * T / 5.0)
			var ds := 1
			if nd > 12000:
				ds = 2
				nd = int(w * T / 20.0)
			var c_hi: Color = C.call([150, 142, 132])
			var c_lo: Color = C.call([110, 104, 96])
			for i in nd:
				F.call(c_hi if CC.hash2(i, 4) > 0.5 else c_lo, int(CC.hash2(i, int(position.x)) * w), int(CC.hash2(int(position.y), i) * T), ds, ds)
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
		"glasswall":
			# Glasfassade: dünner Rahmen oben, vorne Scheiben mit Spiegelung
			F.call(C.call([196, 204, 220]), 0, 0, w, T)
			F.call(C.call([150, 160, 182]), 0, T - 1, w, 1)
			F.call(Color(0.62, 0.8, 0.95, 0.55), 0, T, w, Hh)
			for xx in range(0, w, 24):
				F.call(C.call([170, 180, 200]), xx, T, 2, Hh)
				for yy in range(0, Hh - 4, 3):
					var rx := xx + 5 + yy / 2
					if rx < mini(w, xx + 20):
						F.call(Color(1, 1, 1, 0.28), rx, T + yy, 2, 1)
			F.call(C.call([170, 180, 200]), 0, T + Hh / 2, w, 1)
			F.call(C.call([120, 128, 150]), 0, T + Hh - 3, w, 3)
		"wall":
			F.call(C.call([214, 210, 204]), 0, 0, w, T); F.call(C.call([238, 236, 232]), 0, 0, w, 2)
			if gate_id != "":
				# Tor: grünes Stahltor mit Querstreben
				F.call(C.call([60, 110, 84]), 0, 0, w, T)
				front.call([70, 128, 96])
				for xx in range(3, w, 6):
					F.call(C.call([48, 92, 68]), xx, T + 2, 1, Hh - 4)
				F.call(C.call([48, 92, 68]), 0, T + Hh / 3, w, 2); F.call(C.call([48, 92, 68]), 0, T + 2 * Hh / 3, w, 2)
			else:
				front.call([196, 192, 188]); F.call(C.call([120, 118, 130]), 0, T + Hh - 6, w, 4)
				for xx in range(30, w - 10, 60):
					F.call(C.call([170, 168, 176]), xx, T + 4, 1, Hh - 12)
			if label != "" and Hh > 16:
				var lw := Pix.ptext_w(label, 1)
				F.call(Color("#f4e04a"), w / 2 - lw / 2 - 3, T + 6, lw + 6, 9)
				Pix.ptext(img, label, w / 2 - lw / 2, T + 8, Color("#1c1c24"), 1)
		"counter", "gatedesk":
			var top2: Array = [70, 76, 96] if k == "counter" else [60, 90, 130]
			F.call(C.call(top2), 0, 0, w, T); F.call(C.call([230, 232, 240]), 0, 0, w, 2)
			for xx in range(6, w - 12, 26):
				F.call(C.call([30, 34, 50]), xx, 3, 12, maxi(3, T - 7)); F.call(C.call([90, 170, 230]), xx + 1, 4, 10, maxi(1, T - 9))
			front.call([46, 96, 170] if k == "counter" else [40, 60, 90])
			F.call(Color("#ffd166"), 0, T + 3, w, 2)
			if w > 60:
				Pix.ptext(img, label if label != "" else ("CHECK-IN" if k == "counter" else "GATE"), 6, T + 7, Color(1, 1, 1, 0.9), 1)
		"carousel":
			F.call(C.call([150, 156, 170]), 0, 0, w, T); F.call(C.call([40, 40, 48]), 4, 4, w - 8, T - 8)
			F.call(C.call([200, 204, 214]), 0, 0, w, 2); F.call(C.call([90, 96, 110]), 6, T / 2 - 3, w - 12, 6)
			front.call([110, 116, 130])
			for xx in range(8, w - 8, 36):
				var cc: Array = [[200, 70, 60], [60, 110, 190], [230, 170, 50], [90, 170, 110]][(xx / 36) % 4]
				F.call(C.call(cc), xx, 5, 10, 7); F.call(C.call(CC.mixc(cc, black, 0.3)), xx, 11, 10, 1)
		"seats":
			F.call(C.call([150, 156, 170]), 0, 0, w, T)
			for xx in range(1, w - 6, 9):
				F.call(C.call([40, 90, 170]), xx, 1, 8, T - 2); F.call(C.call([80, 140, 220]), xx + 1, 1, 6, 2)
			F.call(C.call([200, 204, 214]), 0, T, w, 2); F.call(C.call([90, 96, 110]), 3, T + 2, 2, Hh - 2); F.call(C.call([90, 96, 110]), w - 5, T + 2, 2, Hh - 2)
		"kiosk", "shopfront":
			var cols := [[226, 80, 90], [60, 160, 120], [70, 120, 210], [240, 170, 60], [160, 90, 190]]
			var cc2: Array = cols[color % 5]
			for xx in range(0, w, 8):
				F.call(C.call(cc2 if (xx / 8) % 2 == 0 else [240, 240, 244]), xx, 0, 8, T)
			F.call(C.call(CC.mixc(cc2, black, 0.3)), 0, T - 2, w, 2)
			front.call([70, 64, 80])
			F.call(Color(1, 0.9, 0.6, 0.85), 4, T + 6, w - 8, maxi(4, Hh - 16))
			for xx in range(8, w - 10, 12):
				F.call(C.call([[200, 60, 80], [60, 140, 220], [250, 210, 80]][(xx / 12) % 3]), xx, T + Hh - 16, 6, 6)
			if w > 50 and label != "":
				Pix.ptext(img, label, 6, T + 1, Color(1, 1, 1, 0.95), 1)
		"scanner":
			F.call(C.call([170, 176, 190]), 0, 0, w, T); F.call(C.call([30, 30, 40]), 0, T / 2 - 4, w, 8)
			F.call(C.call([60, 60, 70]), 0, T / 2 - 1, w, 2)
			front.call([140, 146, 160]); F.call(C.call([20, 20, 28]), w / 2 - 10, T + 4, 20, Hh - 8)
			F.call(Color("#3ddc97"), 4, T + 4, 4, 3)
		"column":
			F.call(C.call([226, 228, 236]), 0, 0, w, T); F.call(C.call([250, 250, 255]), 1, 1, w / 2, T - 2)
			front.call([200, 204, 216]); F.call(C.call([240, 242, 250]), 2, T, 2, Hh)
			F.call(C.call([140, 150, 170]), 0, T + Hh - 8, w, 3)
		"elevator":
			F.call(C.call([120, 126, 142]), 0, 0, w, T); F.call(C.call([170, 176, 190]), 0, 0, w, 2)
			front.call([150, 156, 172])
			F.call(C.call([196, 202, 214]), 4, T + 10, w / 2 - 5, Hh - 12); F.call(C.call([196, 202, 214]), w / 2 + 1, T + 10, w / 2 - 5, Hh - 12)
			F.call(C.call([110, 116, 130]), w / 2 - 1, T + 10, 2, Hh - 12)
			F.call(C.call([40, 40, 50]), w / 2 - 6, T + 2, 12, 6)
		"suitcase":
			var sc: Array = [[200, 60, 70], [60, 120, 200], [240, 180, 50], [70, 160, 110], [150, 90, 190]][color % 5]
			F.call(C.call(sc), 0, 0, w, T); F.call(C.call(CC.mixc(sc, white, 0.3)), 0, 0, w, 1)
			F.call(C.call([40, 40, 50]), w / 2 - 3, T / 2 - 1, 6, 2)
			front.call(CC.mixc(sc, black, 0.15))
			for xx in range(3, w - 2, 5):
				F.call(C.call(CC.mixc(sc, black, 0.3)), xx, T + 2, 1, Hh - 4)
		"bus" when color == 1:
			# Schulbus: gelb mit schwarzen Streifen
			F.call(C.call([246, 196, 40]), 0, 0, w, T); F.call(C.call([30, 30, 36]), 0, T / 2 - 1, w, 2)
			F.call(C.call([255, 226, 110]), 0, 0, w, 1)
			front.call([240, 186, 30])
			for xx in range(8, w - 12, 14):
				F.call(C.call([50, 60, 80]), xx, T + 4, 10, 8); F.call(Color("#cfe8ff"), xx + 1, T + 5, 3, 2)
			F.call(C.call([30, 30, 36]), 0, T + 14, w, 2)
			if w > 90: Pix.ptext(img, "SCHULBUS", w / 2 - 22, T + 18, Color("#1c1c24"), 1)
			F.call(C.call([30, 30, 40]), 10, T + Hh - 6, 14, 6); F.call(C.call([30, 30, 40]), w - 24, T + Hh - 6, 14, 6)
		"bus":
			F.call(C.call([236, 238, 244]), 0, 0, w, T); F.call(C.call([60, 120, 200]), 0, T / 2 - 2, w, 4)
			front.call([220, 224, 232])
			for xx in range(8, w - 12, 14):
				F.call(C.call([60, 90, 130]), xx, T + 4, 10, 8); F.call(Color("#cfe8ff"), xx + 1, T + 5, 3, 2)
			F.call(C.call([60, 120, 200]), 0, T + 14, w, 3)
			F.call(C.call([30, 30, 40]), 10, T + Hh - 6, 14, 6); F.call(C.call([30, 30, 40]), w - 24, T + Hh - 6, 14, 6)
		"tug":
			F.call(C.call([240, 190, 40]), 0, 0, w, T); F.call(C.call([40, 40, 50]), w / 3, 2, w / 3, T - 4)
			F.call(Color("#ff8c2a"), w / 2 - 2, T / 2 - 2, 4, 4)
			front.call([210, 160, 30]); F.call(C.call([30, 30, 40]), 3, T + Hh - 5, 8, 5); F.call(C.call([30, 30, 40]), w - 11, T + Hh - 5, 8, 5)
		"train":
			F.call(C.call([210, 214, 224]), 0, 0, w, T); F.call(C.call([180, 40, 50]), 0, T / 2 - 2, w, 4)
			for xx in range(0, w, 120):
				F.call(C.call([60, 64, 80]), xx, 0, 2, T)
			front.call([196, 200, 212])
			for xx in range(10, w - 16, 20):
				F.call(C.call([40, 60, 90]), xx, T + 5, 14, 10); F.call(Color("#cfe8ff"), xx + 1, T + 6, 4, 2)
			F.call(C.call([180, 40, 50]), 0, T + Hh - 10, w, 3)
		"fuel":
			F.call(C.call([200, 204, 214]), 0, 0, w, T); F.call(C.call([230, 60, 60]), 0, 0, w / 4, T)
			for xx in range(w / 4 + 4, w - 4, 10):
				F.call(C.call([170, 174, 186]), xx, 0, 1, T)
			front.call([180, 184, 196]); F.call(C.call([230, 60, 60]), 0, T + 4, w / 4, Hh - 8)
			if w > 50: Pix.ptext(img, "FUEL", w / 2 - 8, T + 6, Color("#d64550"), 1)
		"catering":
			F.call(C.call([240, 242, 248]), 0, 0, w, T); F.call(C.call([60, 120, 200]), 0, 0, w, 3)
			front.call([220, 224, 232]); F.call(C.call([60, 120, 200]), 0, T + Hh / 2, w, 3)
			if w > 50: Pix.ptext(img, "CATERING", 4, T + 4, Color("#2f62c8"), 1)
		"followme":
			for xx in range(0, w, 6):
				F.call(C.call([250, 210, 40] if (xx / 6) % 2 == 0 else [30, 30, 40]), xx, 0, 6, T)
			front.call([240, 200, 40]); F.call(Color("#ff8c2a"), w / 2 - 2, T / 2 - 2, 4, 4)
			if w > 40: Pix.ptext(img, "FOLLOW ME", 2, T + 3, Color("#1d1430"), 1)
		"wc":
			F.call(C.call([214, 210, 204]), 0, 0, w, T); F.call(C.call([238, 236, 232]), 0, 0, w, 2)
			front.call([60, 110, 170])
			var cx := w / 2
			F.call(Color("#ffffff"), cx - 18, T + 6, 36, 18)
			F.call(Color("#2f62c8"), cx - 14, T + 9, 3, 3); F.call(Color("#2f62c8"), cx - 15, T + 13, 5, 8)
			F.call(Color("#d64550"), cx + 10, T + 9, 3, 3); F.call(Color("#d64550"), cx + 8, T + 13, 7, 5); F.call(Color("#d64550"), cx + 10, T + 18, 3, 3)
			F.call(Color("#1d1430"), cx - 1, T + 7, 2, 16)
			if w > 60: Pix.ptext(img, "WC", 6, T + 6, Color(1, 1, 1, 0.9), 2)
		"stall":
			F.call(C.call([180, 186, 200]), 0, 0, w, T)
			for xx in range(0, w, 30):
				F.call(C.call([120, 126, 140]), xx, 0, 2, T)
			front.call([150, 160, 178])
			for xx in range(4, w - 20, 30):
				F.call(C.call([190, 196, 210]), xx, T + 3, 22, Hh - 6); F.call(Color("#3ddc97") if (xx / 30) % 3 else Color("#ff4d5e"), xx + 16, T + Hh / 2, 3, 3)
		"sink":
			F.call(C.call([236, 238, 244]), 0, 0, w, T)
			for xx in range(8, w - 14, 28):
				F.call(C.call([200, 206, 218]), xx, 2, 18, T - 4); F.call(C.call([140, 150, 170]), xx + 8, 1, 2, 3)
			front.call([200, 204, 214])
			F.call(Color(0.6, 0.8, 1.0, 0.8), 2, T + 2, w - 4, 4)
		"tower":
			F.call(C.call([70, 80, 110]), 0, 0, w, T); F.call(C.call([150, 200, 240]), 4, 4, w - 8, T - 8); F.call(C.call([220, 240, 255]), 8, 8, 8, T - 16)
			front.call([200, 204, 214])
			F.call(C.call([60, 90, 130]), 0, T + 4, w, 18)
			for xx in range(4, w - 6, 10):
				F.call(Color("#cfe8ff"), xx, T + 6, 6, 12)
			for yy in range(T + 30, T + Hh - 10, 16):
				F.call(C.call([170, 174, 186]), 0, yy, w, 2)
		"hangar":
			F.call(C.call([150, 156, 170]), 0, 0, w, T)
			for xx in range(0, w, 8):
				F.call(C.call([130, 136, 150]), xx, 0, 2, T)
			front.call([120, 126, 140])
			F.call(C.call([60, 64, 80]), w / 6, T + 12, w * 2 / 3, Hh - 14)
			for xx in range(w / 6, w * 5 / 6, 16):
				F.call(C.call([80, 84, 100]), xx, T + 12, 1, Hh - 14)
			if w > 120: Pix.ptext(img, "CCX TECHNIK", w / 2 - 30, T + 4, Color("#ffd166"), 1)
		"canopy":
			F.call(C.call([236, 238, 244]), 0, 0, w, T); F.call(C.call([214, 60, 60]), 0, T - 6, w, 6)
			for xx in range(20, w - 20, 60):
				F.call(C.call([220, 224, 232]), xx, 6, 40, T - 16)
			front.call([214, 60, 60])
			if w > 80: Pix.ptext(img, "TANKSTELLE", 6, T + 3, Color(1, 1, 1, 0.95), 1)
		"rental":
			F.call(C.call([60, 64, 80]), 0, 0, w, T); F.call(C.call([240, 240, 245]), 0, 0, w, 2)
			front.call([250, 200, 40] if color % 2 == 0 else [60, 160, 90])
			if w > 50: Pix.ptext(img, label if label != "" else "MIETWAGEN", 4, T + 4, Color("#1d1430"), 1)
		"vending":
			var vc: Array = [[200, 50, 60], [40, 110, 200], [40, 150, 90]][color % 3]
			F.call(C.call(vc), 0, 0, w, T)
			front.call(CC.mixc(vc, black, 0.1))
			F.call(Color("#cfe8ff"), 3, T + 4, w - 12, Hh - 14)
			for yy in range(T + 6, T + Hh - 12, 6):
				for xx in range(5, w - 12, 5):
					F.call(C.call([[230, 80, 80], [250, 200, 60], [60, 160, 230], [90, 200, 120]][(xx + yy) % 4]), xx, yy, 3, 3)
			F.call(C.call([30, 30, 40]), w - 8, T + 6, 4, 8)
		"cart":
			for xx in range(0, w - 6, 14):
				F.call(C.call([170, 176, 190]), xx, 0, 12, T)
				F.call(C.call([120, 126, 140]), xx, 0, 12, 2)
			front.call([140, 146, 160])
			for xx in range(0, w - 6, 14):
				F.call(C.call([60, 64, 80]), xx + 1, T + Hh - 4, 3, 3); F.call(C.call([60, 64, 80]), xx + 8, T + Hh - 4, 3, 3)
		"ad":
			var ac: Array = [[230, 80, 120], [60, 140, 230], [250, 190, 60], [90, 200, 140], [150, 90, 220]][color % 5]
			F.call(C.call([60, 64, 80]), 0, 0, w, T)
			front.call([60, 64, 80])
			F.call(C.call(ac), 2, T + 3, w - 4, Hh - 8)
			F.call(C.call(CC.mixc(ac, white, 0.5)), 4, T + 6, w - 8, 4)
			F.call(C.call(CC.mixc(ac, black, 0.3)), 4, T + Hh / 2, w - 8, 3)
		"stairtruck":
			F.call(C.call([240, 242, 248]), 0, 0, w, T)
			for xx in range(4, w - 4, 6):
				F.call(C.call([150, 156, 170]), xx, 2, 3, T - 4)
			front.call([220, 224, 232]); F.call(C.call([60, 120, 200]), 0, T + Hh - 10, w, 3)
			F.call(C.call([30, 30, 40]), 4, T + Hh - 5, 8, 5); F.call(C.call([30, 30, 40]), w - 12, T + Hh - 5, 8, 5)
		"fids":
			# Anzeigetafel: dunkles Feld mit Flugliste
			F.call(C.call([60, 64, 80]), 0, 0, w, T)
			front.call([40, 42, 56])
			F.call(Color("#0c0c16"), 3, T + 3, w - 6, Hh - 8)
			Pix.ptext(img, "ABFLUG" if label == "" else label, 6, T + 5, Color("#ffd166"), 1)
			var ly := T + 13
			for fl in AirportData.FLIGHTS:
				if ly > T + Hh - 10:
					break
				Pix.ptext(img, "%s %s" % [fl[0], fl[1]], 6, ly, Color("#f2e6b8"), 1)
				if w > 150:
					Pix.ptext(img, fl[2], w - 76, ly, Color("#7cf3ff"), 1)
					Pix.ptext(img, fl[3], w - 56, ly, Color("#3ddc97") if fl[3] != "GESTRICHEN" else Color("#ff6b81"), 1)
				ly += 8
		"jetbridge":
			F.call(C.call([150, 156, 170]), 0, 0, w, T)
			for xx in range(0, w, 12):
				F.call(C.call([130, 136, 150]), xx, 0, 1, T)
			F.call(C.call([196, 200, 210]), 0, 0, w, 2)
			front.call([170, 176, 190])
			for xx in range(6, w - 10, 18):
				F.call(C.call([70, 100, 140]), xx, T + 6, 10, 8); F.call(Color("#cfe8ff"), xx + 1, T + 7, 3, 2)
			F.call(C.call([60, 64, 80]), 0, T + Hh - 10, w, 2)
		_:
			F.call(C.call([150, 150, 166]), 0, 0, w, T); F.call(Color("#e6e9f2"), 0, 0, w, 1); front.call([104, 104, 120])
	if k not in ["car", "fuselage", "glasswall"]:
		var o1 := Color(14 / 255.0, 12 / 255.0, 30 / 255.0, 0.85)
		F.call(o1, 0, 0, w, 1); F.call(o1, 0, 0, 1, T + Hh); F.call(o1, w - 1, 0, 1, T + Hh); F.call(o1, 0, T + Hh - 1, w, 1)
		F.call(Color(14 / 255.0, 12 / 255.0, 30 / 255.0, 0.45), 0, T, w, 1)
	for gi in range(0, front_gaps.size() - 1, 2):
		var gx0 := clampi(front_gaps[gi], 0, w)
		var gx1 := clampi(front_gaps[gi + 1], 0, w)
		if gx1 > gx0:
			img.fill_rect(Rect2i(gx0, T, gx1 - gx0, Hh), Color(0, 0, 0, 0))
	return img


func _shadow_mode_changed() -> void:
	if _shade:
		_shade.queue_redraw()
