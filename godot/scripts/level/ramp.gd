@tool
class_name SkateRamp
extends SkatePiece
## Rampe: Quarterpipe (vert, mit Coping), Bank, Kicker oder Treppe.
## Position = linke obere Ecke, size = Grundfläche, dir = Richtung, in die die Rampe ansteigt.

@export var size := Vector2i(44, 200):
	set(v): size = v.max(Vector2i(4, 4)); _changed()
## N = steigt nach oben (Norden) an, W = steigt nach links an, E = steigt nach rechts an
## S = steigt nach unten (zur Kamera) an – man sieht dann vor allem die Rückwand
@export_enum("N", "W", "E", "S") var dir := "W":
	set(v): dir = v; _changed()
@export_range(2, 200) var height := 40:
	set(v): height = v; _changed()
## Grundhöhe: Rampe steht auf einem Podest/Deck und steigt von base auf height
@export_range(0, 198) var base_h := 0:
	set(v): base_h = v; _changed()
## quarter = Vert-Rampe (Lip Tricks, Coping), bank = Schräge, kicker = gerade Sprungschanze, stairs = Treppe
@export_enum("quarter", "bank", "kicker", "stairs") var kind := "quarter":
	set(v): kind = v; _changed()
## Material (theme = Rampenmaterial des Level-Themes)
@export_enum("theme", "wood", "concrete", "metal", "steel", "stairs", "pool") var mat := "theme":
	set(v): mat = v; _changed()
@export var tag := ""
## Rampe steht auf einer Kiste: Node liegt so viel weiter unten (Tiefensortierung vor der Kiste);
## solche Rampen liegen im Objekt-Layer statt unter den Kisten.
@export var sort_add := 0.0:
	set(v): sort_add = v; _changed()

var _tex: ImageTexture
var _off := Vector2.ZERO

const RAMPMAT := {"wood": {"b": [184, 128, 82], "l": [232, 184, 130], "d": [132, 88, 56], "s": [110, 72, 46]},
	"concrete": {"b": [172, 174, 184], "l": [214, 216, 224], "d": [124, 126, 138], "s": [134, 136, 148]},
	"metal": {"b": [132, 140, 158], "l": [194, 202, 218], "d": [88, 94, 112], "s": [72, 78, 96]},
	"steel": {"b": [146, 156, 180], "l": [200, 210, 230], "d": [104, 112, 136], "s": [86, 92, 114]},
	"stairs": {"b": [156, 152, 160], "l": [196, 192, 200], "d": [112, 108, 118], "s": [100, 96, 106]},
	"pool": {"b": [150, 206, 222], "l": [206, 238, 246], "d": [96, 160, 190], "s": [86, 148, 178]}}


func is_vert() -> bool: return kind == "quarter"
func curve() -> String: return "qp" if kind == "quarter" or kind == "bank" else "lin"
func material(t: Dictionary) -> String:
	if mat != "theme" and mat != "": return mat
	if kind == "kicker": return "steel"
	if kind == "stairs": return "stairs"
	return t.ramp


func _rebuild() -> void:
	z_as_relative = sort_add > 0
	z_index = 0 if sort_add > 0 else Z_RAMP
	if not Engine.is_editor_hint():
		set("material", prop_mat())
	if _defer():
		_tex = null
		return
	var img := paint(th())
	_tex = ImageTexture.create_from_image(img)


func lazy_rect() -> Rect2:
	return Rect2(global_position - Vector2(10, height + 10 + sort_add), Vector2(size.x + 20, size.y + height + 20))


func _draw() -> void:
	if _tex:
		draw_texture(_tex, _off - Vector2(0, sort_add))


func rh(t: float) -> float:
	var b := mini(base_h, height - 2)
	return b + (height - b) * (t * t if curve() == "qp" else t)


func rslope(t: float) -> float:
	var depth := size.y if (dir == "N" or dir == "S") else size.x
	var hh := height - mini(base_h, height - 2)
	return (2.0 * hh * t if curve() == "qp" else float(hh)) / depth


func paint(t: Dictionary) -> Image:
	var M: Dictionary = RAMPMAT.get(material(t), RAMPMAT.wood)
	var base := Art.tcol(t, M.b)
	var lite := Art.tcol(t, M.l)
	var dark := Art.tcol(t, M.d)
	var side := Art.tcol(t, M.s)
	var wood := material(t) == "wood"
	var stairs := material(t) == "stairs"
	var pool := material(t) == "pool"
	# Coping: Metallrohr, beim Pool Beckenrand aus hellem Stein
	var cp0 := Color("#8a7f6a") if pool else Color("#4a5068")
	var cp1 := Color("#e4d8bc") if pool else Color("#c9d0de")
	var cp2 := Color("#fbf4e2") if pool else Color("#f4f7fc")
	var wline := Art.tcol(t, [40, 92, 168])
	var w := size.x
	var h := size.y
	var top := height + 3
	var img := Pix.make(w, h + top)
	_off = Vector2(0, -top)
	var F := func(col: Color, X: int, Y: int, W: int, H: int): Pix.F(img, col, X, Y + top, W, H)
	if dir == "N":
		for wy in range(h - 1, -1, -1):
			var ta := float(h - wy) / h
			var tb := float(h - wy - 1) / h
			var ytop := wy - rh(ta)
			var ybot := wy + 1 - rh(tb)
			var kk := clampf(rslope((ta + tb) / 2) / 2, 0, 1)
			var col := CC.mixc(base, lite, kk * 0.8)
			var step := h - wy
			if stairs:
				if (step / 6) % 2: col = CC.mixc(base, dark, 0.35)
			elif wood and step % 6 == 0:
				col = CC.mixc(base, dark, 0.6)
			elif pool:
				if ta > 0.8: col = CC.mixc(wline, base, 0.15) if ta > 0.86 else CC.mixc(wline, lite, 0.5)
				elif step % 6 == 0: col = CC.mixc(col, dark, 0.35)
			F.call(CC.rgb(col), 0, int(floor(ytop)), w, int(ceil(ybot - ytop)) + 1)
			if pool:
				for sx in range(3, w, 6):
					F.call(CC.rgb(CC.mixc(col, dark, 0.3)), sx, int(floor(ytop)), 1, int(ceil(ybot - ytop)) + 1)
			elif not stairs:
				for sx in range(20, w, 48):
					F.call(CC.rgb(CC.mixc(base, dark, 0.45)), sx, int(floor(ytop)), 1, int(ceil(ybot - ytop)) + 1)
		if is_vert():
			F.call(cp0, 0, -height - 2, w, 4); F.call(cp1, 0, -height - 2, w, 2); F.call(cp2, 0, -height - 2, w, 1)
			if pool:
				for sx in range(0, w, 16):
					F.call(cp0, sx, -height - 2, 1, 3)
		else:
			F.call(CC.rgb(lite), 0, -height - 1, w, 1)
		F.call(CC.rgb(CC.mixc(side, [0, 0, 0], 0.2)), 0, h - 1, w, 1)
		var b0 := mini(base_h, height - 2)
		if b0 > 0:
			F.call(CC.rgb(side), 0, h - b0, w, b0)
			for yy in range(h - b0 + 4, h, 6):
				F.call(CC.rgb(CC.mixc(side, lite, 0.22)), 0, yy, w, 1)
		return img
	if dir == "S":
		# Fahrfläche (von Norden nach Süden ansteigend), danach die Rückwand nach unten
		for wy in h:
			var ta := float(wy) / h
			var tb := float(wy + 1) / h
			var y1 := wy - rh(ta)
			var y2 := wy + 1 - rh(tb)
			var yt := minf(y1, y2)
			var yb := maxf(y1, y2)
			var kk := clampf(rslope((ta + tb) / 2) / 2, 0, 1)
			var col := CC.mixc(base, dark, kk * 0.55)
			if stairs and (wy / 6) % 2: col = CC.mixc(base, dark, 0.35)
			elif wood and wy % 6 == 0: col = CC.mixc(base, dark, 0.6)
			elif pool:
				if ta > 0.8: col = CC.mixc(wline, base, 0.15) if ta > 0.86 else CC.mixc(wline, lite, 0.5)
				elif wy % 6 == 0: col = CC.mixc(col, dark, 0.35)
			F.call(CC.rgb(col), 0, int(floor(yt)), w, int(ceil(yb - yt)) + 1)
		var wall_top := h - height
		F.call(CC.rgb(side), 0, wall_top, w, height)
		for yy in range(wall_top + 4, h, 6):
			F.call(CC.rgb(CC.mixc(side, lite, 0.22)), 0, yy, w, 1)
		if is_vert():
			F.call(cp0, 0, wall_top - 2, w, 4); F.call(cp1, 0, wall_top - 2, w, 2); F.call(cp2, 0, wall_top - 2, w, 1)
		else:
			F.call(CC.rgb(lite), 0, wall_top, w, 1)
		F.call(Color(0, 0, 0, 0.25), 0, h - 1, w, 1)
		return img
	var W2 := dir == "W"
	for wx in w:
		var tt := (w - wx - 0.5) / w if W2 else (wx + 0.5) / w
		var hh := int(round(rh(tt)))
		var kk := clampf(rslope(tt) / 2, 0, 1)
		var col := CC.mixc(base, dark, kk * 0.5) if W2 else CC.mixc(base, lite, kk * 0.7)
		var step := (w - wx) if W2 else wx
		if stairs:
			if (step / 6) % 2: col = CC.mixc(col, dark, 0.35)
		elif wood and step % 6 == 0:
			col = CC.mixc(base, dark, 0.7)
		elif pool:
			if tt > 0.8: col = CC.mixc(wline, base, 0.15) if tt > 0.86 else CC.mixc(wline, lite, 0.5)
			elif step % 6 == 0: col = CC.mixc(col, dark, 0.35)
		F.call(CC.rgb(col), wx, -hh, 1, h)
		if pool and tt <= 0.8:
			for yy in range(3, h, 6):
				F.call(CC.rgb(CC.mixc(col, dark, 0.3)), wx, -hh + yy, 1, 1)
		if not wood and not stairs and not pool and CC.hash2(wx + int(position.x), int(position.y)) > 0.9:
			F.call(CC.rgb(CC.mixc(col, dark, 0.3)), wx, -hh + int(CC.hash2(int(position.y), wx + int(position.x)) * h), 1, 2)
		F.call(CC.rgb(side), wx, h - hh, 1, hh)
		for yy in range(4, hh, 6):
			F.call(CC.rgb(CC.mixc(side, lite, 0.22)), wx, h - hh + yy, 1, 1)
		if hh > 0:
			F.call(CC.rgb(CC.mixc(side, lite, 0.5)), wx, h - hh, 1, 1)
		F.call(Color(0, 0, 0, 0.18), wx, -hh, 1, 1)
	if is_vert():
		var cx := 0 if W2 else w - 2
		F.call(cp0, cx - (0 if W2 else 1), -height - 1, 3, h + 1)
		F.call(cp1, cx, -height - 1, 2, h + 1)
		F.call(cp2, cx, -height - 1, 1, h + 1)
		if pool:
			for yy in range(0, h, 16):
				F.call(cp0, cx - (0 if W2 else 1), -height - 1 + yy, 3, 1)
	return img
