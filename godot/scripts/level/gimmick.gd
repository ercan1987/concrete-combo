@tool
class_name SkateGimmick
extends Node2D
## Spaß-Objekt im Level. Position = Mittelpunkt am Boden. Logik in scripts/game/gimmicks.gd.
## tramp   Trampolin (size = Fläche)            fan    Turbo-Lüfter (size = Fläche, param = Höhe)
## spin    Drehscheibe (size.x = Radius)         bumper Flipper-Pilz (Radius 12)
## smash   Zerbrechliches (param = Art)          birds  Tauben zum Aufscheuchen
## bell    Hau den Lukas (dir = Richtung)        fuse   Zünder (param = Ereignis)
## tube    Rohrpost-Station (target = Ziel)      cannon Kanone (dir = Schussrichtung)
## car     Fahrzeug mit Tore-Rennen (param = Art, dir = Startrichtung)

@export_enum("tramp", "fan", "spin", "bumper", "smash", "birds", "bell", "fuse", "tube", "cannon", "car") var kind := "tramp":
	set(v): kind = v; queue_redraw()
@export var size := Vector2i(60, 40):
	set(v): size = v; queue_redraw()
@export var param := ""
@export var label := ""
@export var dir := 0.0
@export var target := Vector2i.ZERO
@export var tint := 0

var ground_z := 0.0
var st := {}          ## Laufzeit-Zustand (von Gimmicks gesetzt)

const INK := Color("#1d1430")
const SH := Color(18 / 255.0, 10 / 255.0, 42 / 255.0, 0.38)


func _ready() -> void:
	set_process(not Engine.is_editor_hint())
	if kind in ["tramp", "fan", "spin", "tube"]:
		z_as_relative = false
		z_index = -7


func _process(_d: float) -> void:
	var r := 260.0 if kind in ["car", "cannon", "tube"] else 120.0
	if SkatePiece.on_screen(Rect2(global_position - Vector2(r, r + 80), Vector2(r * 2, r * 2 + 80))):
		queue_redraw()


func _t() -> float:
	return Time.get_ticks_msec() / 1000.0 if not Engine.is_editor_hint() else 0.0


func _draw() -> void:
	var gz: float = round(-ground_z)
	match kind:
		"tramp": _d_tramp(gz)
		"fan": _d_fan(gz)
		"spin": _d_spin(gz)
		"bumper": _d_bumper(gz)
		"smash": _d_smash(gz)
		"birds": _d_birds(gz)
		"bell": _d_bell(gz)
		"fuse": _d_fuse(gz)
		"tube": _d_tube(gz)
		"cannon": _d_cannon(gz)
		"car": _d_car(gz)
	if label != "" and kind in ["car", "cannon", "tube", "bell", "fuse"] and not st.get("busy", false):
		var f: Font = Art.font_bold
		var txt: String = Loc.T(label) if not Engine.is_editor_hint() else label
		var lw := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		var ly: float = gz - {"car": 34.0, "cannon": 40.0, "tube": 30.0, "bell": 96.0, "fuse": 24.0}[kind]
		if Vector2(st.get("px", 1e9), st.get("py", 1e9)).distance_to(global_position) < 140:
			draw_string_outline(f, Vector2(-lw / 2, ly), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 3, INK)
			draw_string(f, Vector2(-lw / 2, ly), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ffd166"))


# ---------------------------------------------------------------- Trampolin
func _d_tramp(gz: float) -> void:
	var w := float(size.x); var h := float(size.y)
	var x0 := -w / 2; var y0 := gz - h / 2
	var sq: float = st.get("squash", 0.0)
	draw_rect(Rect2(x0 + 3, y0 + 4, w, h), SH)
	draw_rect(Rect2(x0 - 1, y0 - 4, w + 2, h + 2), INK)
	draw_rect(Rect2(x0, y0 - 3, w, h), Color("#3a3f58"))
	draw_rect(Rect2(x0, y0 + h - 4, w, 3), Color("#262a3d"))
	var col: Color = [Color("#2f9cff"), Color("#ff4d8d"), Color("#3ddc97"), Color("#ffb020")][tint % 4]
	var m := 5.0
	var sy := sq * 3.0
	draw_rect(Rect2(x0 + m, y0 - 3 + m + sy, w - 2 * m, h - 2 * m - 2), col.darkened(0.35))
	draw_rect(Rect2(x0 + m, y0 - 3 + m + sy, w - 2 * m, h - 2 * m - 4), col)
	draw_rect(Rect2(x0 + m + 2, y0 - 3 + m + 1 + sy, w - 2 * m - 4, 2), col.lightened(0.4))
	# Federn am Rand
	var n := int(w / 8)
	for i in n:
		var fx := x0 + 4 + i * (w - 8) / maxf(1, n - 1)
		draw_rect(Rect2(round(fx), y0 - 2, 1, 3), Color("#c8ccd8"))
		draw_rect(Rect2(round(fx), y0 + h - 7, 1, 3), Color("#c8ccd8"))
	if int(_t() * 2) % 2 == 0:
		draw_rect(Rect2(-6, y0 + h / 2 - 5 + sy, 12, 2), Color(1, 1, 1, 0.55))
		draw_rect(Rect2(-1, y0 + h / 2 - 9 + sy, 2, 10), Color(1, 1, 1, 0.55))


# ---------------------------------------------------------------- Lüfter
func _d_fan(gz: float) -> void:
	var w := float(size.x); var h := float(size.y)
	var x0 := -w / 2; var y0 := gz - h / 2
	var t := _t()
	draw_rect(Rect2(x0 - 2, y0 - 2, w + 4, h + 4), INK)
	draw_rect(Rect2(x0 - 1, y0 - 1, w + 2, h + 2), Color("#8d93ad"))
	draw_rect(Rect2(x0 + 2, y0 + 2, w - 4, h - 4), Color("#22243a"))
	var cx := 0.0; var cy := gz
	var r := minf(w, h) / 2 - 4
	var a0 := t * 14.0
	for k in 4:
		var a := a0 + k * TAU / 4
		var p1 := Vector2(cx, cy); var p2 := Vector2(cx + cos(a) * r, cy + sin(a) * r * 0.9)
		var p3 := Vector2(cx + cos(a + 0.55) * r, cy + sin(a + 0.55) * r * 0.9)
		draw_colored_polygon(PackedVector2Array([p1, p2, p3]), Color("#6a7090"))
	draw_circle(Vector2(cx, cy), 3, Color("#c8ccd8"))
	for yy in range(int(y0 + 3), int(y0 + h - 3), 4):
		draw_rect(Rect2(x0 + 2, yy, w - 4, 1), Color(0.55, 0.58, 0.7, 0.55))
	# Warnstreifen
	for i in range(0, int(w), 8):
		draw_rect(Rect2(x0 + i, y0 + h + 2, 4, 2), Color("#ffd166"))
	# aufsteigender Luftstrom
	var top := float(param.to_int() if param != "" else 160)
	for i in 6:
		var k := fmod(t * 0.9 + i / 6.0, 1.0)
		var xx := x0 + 6 + fmod(i * 13.7, w - 12)
		var yy := gz - k * top
		draw_rect(Rect2(round(xx), round(yy), 1, 6), Color(0.8, 0.95, 1.0, 0.45 * (1.0 - k)))


# ---------------------------------------------------------------- Drehscheibe
func _d_spin(gz: float) -> void:
	var r := float(size.x)
	var a0: float = st.get("ang", 0.0)
	draw_circle(Vector2(2, gz + 3), r + 1, SH)
	draw_circle(Vector2(0, gz), r + 2, INK)
	draw_circle(Vector2(0, gz), r, Color("#f4f1e8"))
	var col := [Color("#ff4d5e"), Color("#2f9cff"), Color("#ffd166"), Color("#3ddc97")]
	var n := 8
	for k in n:
		var a := a0 + k * TAU / n
		var pts := PackedVector2Array([Vector2(0, gz)])
		for j in 7:
			var b := a + j * (TAU / n) / 6.0
			pts.append(Vector2(cos(b) * (r - 1), gz + sin(b) * (r - 1) * 0.6))
		draw_colored_polygon(pts, col[(k + tint) % 4] if k % 2 == 0 else Color("#f4f1e8"))
	draw_circle(Vector2(0, gz), 6, INK)
	draw_circle(Vector2(0, gz), 4, Color("#ffd166"))


# ---------------------------------------------------------------- Bumper
func _d_bumper(gz: float) -> void:
	var hit: float = st.get("hit", 0.0)
	var r := 11.0 + hit * 3.0
	var hgt := 16.0
	Pix.pell(self, 2, gz + 2, 13, 6, SH)
	draw_rect(Rect2(-9, gz - hgt, 18, hgt), INK)
	draw_rect(Rect2(-8, gz - hgt, 16, hgt), Color("#b03a72"))
	draw_rect(Rect2(-8, gz - hgt, 3, hgt), Color("#d65a92"))
	Pix.pell(self, 0, gz - hgt, int(r), int(r * 0.5), INK)
	var top := Color("#ffd166") if hit > 0.05 else Color("#ff7ab0")
	Pix.pell(self, 0, gz - hgt, int(r) - 1, int(r * 0.5) - 1, top)
	Pix.pell(self, -2, gz - hgt - 1, int(r * 0.4), int(r * 0.2), Color(1, 1, 1, 0.6))
	var on := int(_t() * 4 + position.x) % 2 == 0
	for k in 6:
		var a := k * TAU / 6
		var c: Color = Color("#fff2c0") if (on != (k % 2 == 0)) or hit > 0.05 else Color("#7a2a50")
		draw_rect(Rect2(round(cos(a) * 7) - 1, round(gz - hgt / 2 + sin(a) * 3), 2, 2), c)


# ---------------------------------------------------------------- Zerbrechliches
func _d_smash(gz: float) -> void:
	if st.get("broken", false):
		# Scherben
		for k in 7:
			var a := k * 2.1 + position.x
			draw_rect(Rect2(round(cos(a) * (5 + k * 1.6)), round(gz + sin(a) * (3 + k)), 2, 1), Color(0.75, 0.75, 0.8, 0.6))
		return
	Pix.pell(self, 2, gz + 1, 13, 5, SH)
	match param:
		"melon":
			for i in 5:
				var px: int = [-6, 4, -1, -8, 6][i]; var py: int = [0, 1, -5, -6, -5][i]
				Pix.pell(self, px, gz - 4 + py, 5, 4, INK); Pix.pell(self, px, gz - 4 + py, 4, 3, Color("#3f9a4a"))
				draw_rect(Rect2(px - 2, gz - 6 + py, 1, 3), Color("#9be27a"))
		"cones":
			for i in 3:
				var px := -8 + i * 8
				draw_colored_polygon(PackedVector2Array([Vector2(px - 4, gz), Vector2(px + 4, gz), Vector2(px, gz - 13)]), Color("#ff7a1a"))
				draw_rect(Rect2(px - 2, gz - 7, 4, 2), Color("#f4f1e8"))
		"tv":
			draw_rect(Rect2(-10, gz - 16, 20, 16), INK)
			draw_rect(Rect2(-9, gz - 15, 18, 14), Color("#5a5f78"))
			draw_rect(Rect2(-7, gz - 13, 12, 10), Color("#7cf3ff").darkened(0.3 + 0.2 * sin(_t() * 9)))
			draw_rect(Rect2(6, gz - 12, 2, 2), Color("#ff4d5e"))
		"bottles":
			for i in 6:
				var px := -9 + i * 3.5
				var c: Color = [Color("#3ddc97"), Color("#7a4a2a"), Color("#7cc4ff")][i % 3]
				draw_rect(Rect2(round(px), gz - 11, 3, 11), INK); draw_rect(Rect2(round(px), gz - 10, 2, 9), c)
				draw_rect(Rect2(round(px), gz - 14, 2, 3), c.darkened(0.3))
		"snowman":
			Pix.pell(self, 0, gz - 6, 8, 6, INK); Pix.pell(self, 0, gz - 6, 7, 5, Color("#f4f6ff"))
			Pix.pell(self, 0, gz - 16, 5, 5, INK); Pix.pell(self, 0, gz - 16, 4, 4, Color("#f4f6ff"))
			draw_rect(Rect2(1, gz - 16, 4, 1), Color("#ff7a1a"))
			draw_rect(Rect2(-4, gz - 23, 8, 3), INK)
		"pumpkin":
			for i in 3:
				var px := -7 + i * 7
				Pix.pell(self, px, gz - 5, 5, 4, INK); Pix.pell(self, px, gz - 5, 4, 3, Color("#ff8c2a"))
				draw_rect(Rect2(px, gz - 10, 1, 2), Color("#3f9a4a"))
		"barrel":
			for i in 2:
				var px := -6 + i * 12
				draw_rect(Rect2(px - 5, gz - 16, 10, 16), INK); draw_rect(Rect2(px - 4, gz - 15, 8, 14), Color("#2f7ad0") if i == 0 else Color("#d04a3a"))
				draw_rect(Rect2(px - 4, gz - 11, 8, 1), Color(0, 0, 0, 0.3)); draw_rect(Rect2(px - 4, gz - 5, 8, 1), Color(0, 0, 0, 0.3))
		_:
			# Kistenstapel
			for i in 3:
				var bx: int = [-10, 1, -5][i]; var by: int = [0, 0, -9][i]
				draw_rect(Rect2(bx, gz - 9 + by, 10, 9), INK)
				draw_rect(Rect2(bx + 1, gz - 8 + by, 8, 7), Color("#b0793a"))
				draw_line(Vector2(bx + 1, gz - 8 + by), Vector2(bx + 9, gz - 1 + by), Color("#7a4f22"))


# ---------------------------------------------------------------- Tauben
func _d_birds(gz: float) -> void:
	if st.get("gone", false):
		return
	var t := _t()
	for i in 7:
		var bx: float = roundf(cos(i * 2.4 + position.y) * 26 + sin(t * 0.7 + i) * 2)
		var by: float = roundf(gz + sin(i * 1.7 + position.x) * 12)
		var peck := int(t * 3 + i * 1.3) % 4 == 0
		draw_rect(Rect2(bx, by + 2, 4, 1), SH)
		draw_rect(Rect2(bx - 1, by - 2, 5, 3), Color("#2a2436"))
		draw_rect(Rect2(bx, by - 2, 3, 2), Color("#8a8aa0") if i % 3 else Color("#f4f1e8"))
		var hx: float = bx + (4 if i % 2 == 0 else -1)
		draw_rect(Rect2(hx, by - (1 if peck else 3), 2, 2), Color("#5a5f78"))


# ---------------------------------------------------------------- Hau den Lukas
func _d_bell(gz: float) -> void:
	var lvl: float = st.get("meter", 0.0)
	var t := _t()
	# Schlagplatte
	draw_rect(Rect2(-14, gz - 6, 28, 12), INK)
	draw_rect(Rect2(-13, gz - 5, 26, 10), Color("#d04a3a"))
	draw_rect(Rect2(-13, gz - 5, 26, 2), Color("#ff8c6a"))
	draw_rect(Rect2(-5, gz - 3, 10, 6), Color("#ffd166"))
	# Mast
	var top := gz - 78
	draw_rect(Rect2(-5, top, 10, 72), INK)
	draw_rect(Rect2(-4, top + 1, 8, 70), Color("#f4f1e8"))
	for i in 7:
		var c := Color.from_hsv(0.33 - i * 0.05, 0.8, 0.95)
		var on := lvl * 7.0 > i
		draw_rect(Rect2(-3, top + 62 - i * 9, 6, 7), c if on else c.darkened(0.7))
	# Puck
	var py := top + 64 - lvl * 62
	draw_rect(Rect2(-6, py, 12, 4), INK); draw_rect(Rect2(-5, py + 1, 10, 2), Color("#c8ccd8"))
	# Glocke
	var ring: float = st.get("ring", 0.0)
	var sh := sin(t * 40) * 2.0 * ring
	Pix.pell(self, sh, top - 4, 8, 6, INK)
	Pix.pell(self, sh, top - 4, 7, 5, Color("#ffd166"))
	draw_rect(Rect2(sh - 7, top - 2, 14, 2), Color("#e0a040"))
	if ring > 0.1:
		for k in 6:
			var a := k * TAU / 6 + t * 3
			draw_rect(Rect2(round(cos(a) * 16), round(top - 6 + sin(a) * 9), 2, 2), Color(1, 0.9, 0.4, ring))


# ---------------------------------------------------------------- Zünder
func _d_fuse(gz: float) -> void:
	var used: bool = st.get("used", false)
	Pix.pell(self, 2, gz + 1, 11, 5, SH)
	draw_rect(Rect2(-9, gz - 12, 18, 12), INK)
	draw_rect(Rect2(-8, gz - 11, 16, 10), Color("#7a2a2a") if used else Color("#d03030"))
	draw_rect(Rect2(-8, gz - 11, 16, 2), Color("#ff6a5a") if not used else Color("#9a4a4a"))
	draw_rect(Rect2(-6, gz - 7, 12, 3), Color("#ffd166"))
	var ph := 0.0 if used else 6.0
	draw_rect(Rect2(-1, gz - 12 - ph - 4, 2, ph + 4), INK)
	draw_rect(Rect2(-5, gz - 12 - ph - 6, 10, 3), INK)
	draw_rect(Rect2(-4, gz - 12 - ph - 5, 8, 1), Color("#c8ccd8"))
	if not used and int(_t() * 3) % 2 == 0:
		draw_rect(Rect2(-1, gz - 32, 2, 5), Color("#ffd166"))
		draw_rect(Rect2(-1, gz - 26, 2, 2), Color("#ffd166"))


# ---------------------------------------------------------------- Rohrpost
func _d_tube(gz: float) -> void:
	var t := _t()
	draw_circle(Vector2(1, gz + 2), 17, SH)
	draw_circle(Vector2(0, gz), 17, INK)
	draw_circle(Vector2(0, gz), 15, Color("#5a5f78"))
	draw_circle(Vector2(0, gz), 12, Color("#1a2a3a"))
	var pul := 0.5 + 0.5 * sin(t * 5)
	draw_circle(Vector2(0, gz), 9, Color(0.3, 0.8, 1.0, 0.25 + 0.25 * pul))
	for k in 3:
		var rr := fmod(t * 10 + k * 4, 12.0)
		draw_arc(Vector2(0, gz), rr, 0, TAU, 20, Color(0.6, 0.95, 1.0, 0.6 * (1.0 - rr / 12.0)), 1.0)
	# Pfeil Richtung Ziel
	var d := Vector2(target) - position
	if d.length() > 1:
		var u := d.normalized()
		var tip := Vector2(u.x * 24, gz + u.y * 24 * 0.6)
		draw_line(Vector2(u.x * 18, gz + u.y * 18 * 0.6), tip, Color("#7cf3ff"), 2.0)
		draw_circle(tip, 2, Color("#7cf3ff"))


# ---------------------------------------------------------------- Kanone
func _d_cannon(gz: float) -> void:
	var a: float = st.get("aim", dir)
	var busy: bool = st.get("busy", false)
	Pix.pell(self, 2, gz + 2, 16, 7, SH)
	# Lafette
	draw_rect(Rect2(-13, gz - 8, 26, 8), INK)
	draw_rect(Rect2(-12, gz - 7, 24, 6), Color("#6a4a2a"))
	Pix.pell(self, -9, gz - 2, 4, 4, INK); Pix.pell(self, 9, gz - 2, 4, 4, INK)
	Pix.pell(self, -9, gz - 2, 3, 3, Color("#3a3d4e")); Pix.pell(self, 9, gz - 2, 3, 3, Color("#3a3d4e"))
	# Rohr (schräg nach oben in Schussrichtung)
	var u := Vector2(cos(a), sin(a) * 0.6)
	var base := Vector2(0, gz - 10)
	var tip := base + u * 18 + Vector2(0, -10)
	draw_line(base, tip, INK, 9.0)
	draw_line(base, tip, Color("#3a3d4e"), 7.0)
	draw_line(base + Vector2(-1, -2), tip + Vector2(-1, -2), Color("#6a7090"), 2.0)
	draw_circle(tip, 4, INK)
	draw_circle(tip, 3, Color("#111"))
	# Flugbahn-Vorschau beim Zielen
	if busy and st.has("path"):
		var path: Array = st.path
		for i in range(0, path.size(), 2):
			var q: Vector3 = path[i]
			var c := Color(1, 0.85, 0.3, 0.9 - 0.6 * float(i) / path.size())
			draw_rect(Rect2(round(q.x - position.x) - 1, round(q.y - position.y - q.z) - 1, 2, 2), c)
	if st.has("tx"):
		var tx: float = st.tx - position.x; var ty: float = st.ty - position.y - st.get("tz", 0.0)
		var pul := 1.0 + 0.1 * sin(_t() * 6)
		for k in 3:
			var rr := (22 - k * 7) * pul
			draw_arc(Vector2(tx, ty), rr, 0, TAU, 28, [Color("#ff4d5e"), Color("#f4f1e8"), Color("#ff4d5e")][k], 2.0)


# ---------------------------------------------------------------- Fahrzeug
func _d_car(gz: float) -> void:
	var a: float = st.get("hd", dir)
	var z: float = st.get("z", ground_z)
	var dz: float = round(-z)
	var L := float(size.x) * 1.35; var D := float(size.y) * 1.35
	var u := Vector2(cos(a), sin(a) * 0.75)
	var v := Vector2(-sin(a), cos(a) * 0.75)
	var c := Vector2(0, dz)
	var body: Color = [Color("#e8463a"), Color("#2f9cff"), Color("#ffd166"), Color("#3ddc97"), Color("#c9a7ff"), Color("#f4f1e8")][tint % 6]
	var h := 7.0
	if param == "cart":
		h = 10.0
	# Schatten
	var shp := PackedVector2Array()
	for s: Vector2 in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(-1, 1)]:
		shp.append(Vector2(0, round(-ground_z)) + u * s.x * L / 2 + v * s.y * D / 2 + Vector2(2, 3))
	draw_colored_polygon(shp, SH)
	var pts := PackedVector2Array()
	var top := PackedVector2Array()
	for s: Vector2 in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(-1, 1)]:
		var q: Vector2 = c + u * s.x * L / 2 + v * s.y * D / 2
		pts.append(q)
		top.append(q + Vector2(0, -h))
	# Räder
	for s: Vector2 in [Vector2(0.6, 1), Vector2(0.6, -1), Vector2(-0.6, 1), Vector2(-0.6, -1)]:
		var q: Vector2 = c + u * s.x * L / 2 + v * s.y * (D / 2 + 1)
		draw_circle(q, 3, INK)
	draw_colored_polygon(pts, INK)
	if param == "cart":
		# Einkaufswagen: Gitterkorb
		draw_colored_polygon(top, Color(0.75, 0.78, 0.85, 0.35))
		for i in 5:
			var k := float(i) / 4.0
			draw_line(top[0].lerp(top[3], k), top[1].lerp(top[2], k), Color("#c8ccd8"), 1.0)
		for i in 4:
			var k := float(i) / 3.0
			draw_line(top[0].lerp(top[1], k), top[3].lerp(top[2], k), Color("#c8ccd8"), 1.0)
		draw_polyline(PackedVector2Array([top[0], top[1], top[2], top[3], top[0]]), Color("#e8ecf4"), 1.0)
		draw_line(top[2], top[2] - u * 5 + Vector2(0, -4), Color("#ff4d5e"), 2.0)
		draw_line(top[3], top[3] - u * 5 + Vector2(0, -4), Color("#ff4d5e"), 2.0)
	else:
		draw_colored_polygon(top, body)
		var hood := PackedVector2Array([top[0], top[1], top[1].lerp(top[2], 0.35), top[0].lerp(top[3], 0.35)])
		draw_colored_polygon(hood, body.lightened(0.25))
		var seat := c + Vector2(0, -h) - u * L * 0.12
		Pix.pell(self, seat.x, seat.y, 4, 3, INK)
		match param:
			"forklift":
				var f0 := top[0].lerp(top[1], 0.2) + u * 8
				var f1 := top[0].lerp(top[1], 0.8) + u * 8
				draw_line(f0, f0 + u * 10, Color("#c8ccd8"), 2.0)
				draw_line(f1, f1 + u * 10, Color("#c8ccd8"), 2.0)
				draw_line(top[0].lerp(top[1], 0.5), top[0].lerp(top[1], 0.5) + Vector2(0, -16), INK, 3.0)
			"mower":
				for i in 3:
					draw_line(top[3].lerp(top[2], 0.2 + i * 0.3), top[3].lerp(top[2], 0.2 + i * 0.3) - u * 5, Color("#3ddc97"), 2.0)
			"sled":
				draw_line(pts[1] + v * 2, pts[0] + v * 2 + u * 5, Color("#c8ccd8"), 2.0)
				draw_line(pts[2] - v * 2, pts[3] - v * 2 + u * 5, Color("#c8ccd8"), 2.0)
			"golf":
				var r0 := top[3].lerp(top[2], 0.5) + Vector2(0, -10)
				draw_line(top[3], top[3] + Vector2(0, -10), INK, 1.0); draw_line(top[2], top[2] + Vector2(0, -10), INK, 1.0)
				draw_line(top[3] + Vector2(0, -10), top[2] + Vector2(0, -10), Color("#f4f1e8"), 3.0)
				draw_rect(Rect2(r0.x - 1, r0.y, 2, 2), Color("#ffd166"))
		# Scheinwerfer
		draw_rect(Rect2(round(top[0].x) - 1, round(top[0].y) - 1, 2, 2), Color("#fff2c0"))
		draw_rect(Rect2(round(top[1].x) - 1, round(top[1].y) - 1, 2, 2), Color("#fff2c0"))
