@tool
class_name SkateZone
extends SkatePiece
## Bodenfläche mit anderem Material (Gras, Eis, Wasser, Lava, Abgrund, Förderband …).
## Wasser, Lava und Abgrund sind gefährlich (Sturz + Respawn).

@export var size := Vector2i(200, 100):
	set(v): size = v.max(Vector2i(2, 2)); _changed()
@export_enum("concrete", "smooth", "asphalt", "tiles", "planks", "wood", "grass", "pavers", "gravel", "snow", "ice", "metal", "water", "lava", "void", "court", "carpet", "carpetb", "convE", "convW", "convN", "convS") var surface := "grass":
	set(v): surface = v; _changed()


static var _wmat: ShaderMaterial
static var _lmat: ShaderMaterial


func _rebuild() -> void:
	if not Engine.is_editor_hint() and (surface == "water" or surface == "lava"):
		if _wmat == null:
			_wmat = ShaderMaterial.new(); _wmat.shader = load("res://shaders/water.gdshader")
			_lmat = ShaderMaterial.new(); _lmat.shader = load("res://shaders/water.gdshader"); _lmat.set_shader_parameter("lava", true)
		material = _wmat if surface == "water" else _lmat
	z_as_relative = false
	z_index = Z_ZONE
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	set_process(not Engine.is_editor_hint() and (surface == "water" or surface == "lava" or surface.begins_with("conv")))
	if surface == "lava":
		var gl := _layer("Glow", Z_SHADE)
		if not gl.draw.is_connected(_draw_glow):
			gl.draw.connect(_draw_glow)
		gl.queue_redraw()


func _process(_d: float) -> void:
	if SkatePiece.on_screen(Rect2(global_position - Vector2(16, 40), Vector2(size) + Vector2(32, 56))):
		queue_redraw()


func _draw_glow() -> void:
	var gl := get_node("Glow") as Node2D
	gl.material = _add_mat()
	# weiches Glühen: viele feine Stufen, nach außen schwächer
	for i in 14:
		var g := 3.0 * (i + 1)
		var c := Color(0.95, 0.38, 0.1, 0.055 * (1.0 - i / 14.0))
		gl.draw_rect(Rect2(-g, -g, size.x + 2 * g, size.y + 2 * g), c)


static var _addm: CanvasItemMaterial
static func _add_mat() -> CanvasItemMaterial:
	if _addm == null:
		_addm = CanvasItemMaterial.new()
		_addm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _addm


func _draw() -> void:
	var t := th()
	if surface.begins_with("conv"):
		_draw_conveyor()
		return
	var tint := Color(1, 1, 1) if surface == "lava" else Color(t.tint[0] * (0.62 if t.night else 1.0), t.tint[1] * (0.62 if t.night else 1.0), t.tint[2] * (0.62 if t.night else 1.0))
	draw_texture_rect_region(Art.mat_tex(surface), Rect2(0, 0, size.x, size.y), Rect2(position.x, position.y, size.x, size.y), tint)
	if Engine.is_editor_hint() or not (surface == "water" or surface == "lava"):
		return
	var tt := Time.get_ticks_msec() / 1000.0
	var col := Color(220 / 255.0, 245 / 255.0, 1, 0.5) if surface == "water" else Color(1, 240 / 255.0, 180 / 255.0, 0.6)
	# Glitzern nur im sichtbaren Teil, in festen 64er-Zellen (große Wasserflächen kosten sonst viel)
	var vr := Rect2(SkatePiece.view.position - global_position, SkatePiece.view.size).intersection(Rect2(Vector2.ZERO, Vector2(size)))
	if vr.size.x <= 0 or vr.size.y <= 0:
		return
	var spd := 14.0 if surface == "water" else 6.0
	for cy in range(int(vr.position.y / 64), int(vr.end.y / 64) + 1):
		for cx in range(int(vr.position.x / 64), int(vr.end.x / 64) + 1):
			for k in 7:
				var i := (cy * 977 + cx) * 7 + k
				var xx := cx * 64.0 + fposmod(CC.hash2(i, int(position.x)) * 64.0 + tt * spd * (1 + CC.hash2(int(position.y), i)), 64.0)
				var yy := cy * 64.0 + CC.hash2(i, int(position.y)) * 64.0
				if xx < size.x and yy < size.y and sin(tt * 3 + i) > 0.4:
					draw_rect(Rect2(round(xx), round(yy), 2, 1), col)


## Laufband: dunkler Gummi, Metallrand, wandernde Lamellen in Laufrichtung
func _draw_conveyor() -> void:
	var w := float(size.x)
	var h := float(size.y)
	draw_rect(Rect2(0, 0, w, h), Color("#5a5f72"))
	draw_rect(Rect2(3, 3, w - 6, h - 6), Color("#24232e"))
	var tt := Time.get_ticks_msec() / 1000.0 if not Engine.is_editor_hint() else 0.0
	var horiz := surface == "convE" or surface == "convW"
	var sgn := 1.0 if surface == "convE" or surface == "convS" else -1.0
	var off := fposmod(tt * 40.0 * sgn, 10.0)
	var L := w if horiz else h
	var x := off
	while x < L - 4:
		if horiz:
			draw_rect(Rect2(3 + x, 4, 1, h - 8), Color(0.4, 0.4, 0.5, 0.7))
		else:
			draw_rect(Rect2(4, 3 + x, w - 8, 1), Color(0.4, 0.4, 0.5, 0.7))
		x += 10.0
	# Pfeile
	var n := int(L / 60.0)
	for i in n:
		var c := (i + 0.5) * L / n
		var col := Color(1, 0.82, 0.4, 0.55)
		if horiz:
			var cy := h / 2.0
			draw_line(Vector2(c - 4 * sgn, cy - 4), Vector2(c + 2 * sgn, cy), col, 2.0)
			draw_line(Vector2(c - 4 * sgn, cy + 4), Vector2(c + 2 * sgn, cy), col, 2.0)
		else:
			var cx := w / 2.0
			draw_line(Vector2(cx - 4, c - 4 * sgn), Vector2(cx, c + 2 * sgn), col, 2.0)
			draw_line(Vector2(cx + 4, c - 4 * sgn), Vector2(cx, c + 2 * sgn), col, 2.0)
