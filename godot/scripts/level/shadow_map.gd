class_name ShadowMap
extends Node2D
## Weiche Schlagschatten für das ganze Level: alle Kisten, Rampen, Rails und Deko werden einmal beim Laden
## in eine halb aufgelöste Schatten-Textur gezeichnet (GPU, SubViewport) und weichgezeichnet über den Boden gelegt.
## Sonnenrichtung und Stärke je Theme; drinnen und nachts kurze, weiche Umgebungsschatten.

const SCALE := 0.5
## Theme -> [Versatz je Höhen-Pixel, Deckkraft, Weichheit]
const SUN := {
	"park": [Vector2(0.62, 0.3), 0.47, 1.3], "pool": [Vector2(0.58, 0.32), 0.47, 1.1], "school": [Vector2(0.6, 0.3), 0.45, 1.3],
	"docks": [Vector2(0.66, 0.26), 0.45, 1.4], "canal": [Vector2(0.55, 0.32), 0.37, 1.4], "roof": [Vector2(0.7, 0.34), 0.47, 1.2],
	"winter": [Vector2(0.75, 0.22), 0.31, 1.8], "garage": [Vector2(0.4, 0.3), 0.37, 1.6],
	"plaza": [Vector2(0.14, 0.12), 0.37, 2.1], "foundry": [Vector2(0.18, 0.14), 0.39, 1.9], "mall": [Vector2(0.1, 0.16), 0.33, 2.2],
	"hangar": [Vector2(0.12, 0.16), 0.35, 2.2], "airport": [Vector2(0.1, 0.14), 0.31, 2.4], "apron": [Vector2(0.6, 0.3), 0.37, 1.3],
}
## sichtbare Höhe der Deko (für die Schattenlänge) und Form des Kopfes
const DECOR := {
	"tree": [62, "crown", 19.0], "pine": [72, "crown", 14.0], "palm": [84, "palm", 20.0], "lamp": [58, "head", 4.0],
	"hoop": [56, "board", 9.0], "flag": [64, "flag", 8.0], "shower": [44, "head", 4.0], "umbrella": [36, "crown", 20.0],
	"lifeguard": [46, "box", 10.0], "mannequin": [28, "box", 4.0], "furnace": [52, "box", 16.0], "forklift": [20, "box", 12.0],
	"snowman": [22, "crown", 7.0], "barrel": [14, "box", 6.0], "bin": [13, "box", 5.0], "bollard": [10, "box", 3.0],
	"plant": [16, "crown", 7.0], "hydrant": [10, "box", 3.0], "bush": [12, "crown", 10.0], "dish": [14, "box", 7.0],
	"cone": [9, "box", 3.0], "lounger": [5, "box", 10.0], "ladder": [30, "flag", 4.0],
}

var lv: SkateLevel
var vp: SubViewport
var painter: Node2D
var sun := Vector2(0.5, 0.3)
var alpha := 0.3
var soft := 2.0
var casters: Array = []


static func attach(level: SkateLevel) -> ShadowMap:
	var old := level.get_node_or_null("ShadowMap")
	if old:
		old.free()
	var s := ShadowMap.new()
	s.name = "ShadowMap"
	s.lv = level
	level.add_child(s, false, Node.INTERNAL_MODE_FRONT)
	SkatePiece.cast_shadows = true
	s.build()
	level.propagate_call("_shadow_mode_changed")
	return s


func build() -> void:
	var cfg: Array = SUN.get(lv.theme, [Vector2(0.3, 0.22), 0.35, 1.8])
	sun = cfg[0]
	alpha = cfg[1]
	soft = cfg[2]
	z_as_relative = false
	z_index = SkatePiece.Z_SHADE
	_collect(lv)
	vp = SubViewport.new()
	vp.size = Vector2i(ceili(lv.size.x * SCALE), ceili(lv.size.y * SCALE))
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
	add_child(vp)
	painter = Node2D.new()
	painter.draw.connect(_paint)
	vp.add_child(painter)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_freeze.call_deferred()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/shadow.gdshader")
	m.set_shader_parameter("alpha", alpha)
	m.set_shader_parameter("soft", soft)
	m.set_shader_parameter("tint", Color(0.06, 0.04, 0.16))
	material = m
	queue_redraw()


func _freeze() -> void:
	# ein paar Frames rendern lassen, dann einfrieren (statische Textur, kostet danach nichts mehr)
	for i in 3:
		await get_tree().process_frame
	if is_instance_valid(vp):
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	queue_redraw()


func _draw() -> void:
	if vp:
		draw_texture_rect(vp.get_texture(), Rect2(Vector2.ZERO, Vector2(lv.size)), false)


func _collect(n: Node) -> void:
	for c in n.get_children():
		if c is SkateBox or c is SkateRamp or c is SkateRail or c is SkateDecor:
			casters.append(c)
		if c.get_child_count() > 0 and not (c is SkatePiece):
			_collect(c)


func _hull(pts: PackedVector2Array) -> PackedVector2Array:
	var h := Geometry2D.convex_hull(pts)
	if h.size() > 1:
		h.remove_at(h.size() - 1)
	return h


func _sweep_rect(r: Rect2, h0: float, h1: float) -> void:
	var pts := PackedVector2Array()
	for hh in [h0, h1]:
		var o: Vector2 = sun * hh
		pts.append_array([r.position + o, Vector2(r.end.x, r.position.y) + o, r.end + o, Vector2(r.position.x, r.end.y) + o])
	var hl := _hull(pts)
	if hl.size() >= 3:
		painter.draw_colored_polygon(_sc(hl), Color.WHITE)


func _sc(p: PackedVector2Array) -> PackedVector2Array:
	var o := PackedVector2Array()
	o.resize(p.size())
	for i in p.size():
		o[i] = p[i] * SCALE
	return o


func _line(a: Vector2, b: Vector2, w: float) -> void:
	painter.draw_line(a * SCALE, b * SCALE, Color.WHITE, maxf(1.0, w * SCALE))


func _circle(c: Vector2, r: float) -> void:
	painter.draw_circle(c * SCALE, r * SCALE, Color.WHITE)


func _paint() -> void:
	for c in casters:
		if not is_instance_valid(c):
			continue
		var p: Vector2 = lv.to_local(c.global_position)
		if c is SkateBox:
			var b := c as SkateBox
			if b.height < 3:
				continue
			_sweep_rect(Rect2(p, Vector2(b.size)), float(b.base_h), float(b.base_h + b.height))
		elif c is SkateRamp:
			var r := c as SkateRamp
			if r.height < 6:
				continue
			_sweep_rect(Rect2(p, Vector2(r.size)), float(r.base_h), r.base_h + r.height * 0.55)
		elif c is SkateRail:
			var rl := c as SkateRail
			if rl.kind == "cable" or rl.kind == "board":
				continue
			var a := p + sun * rl.height
			var e := p + Vector2(rl.end) + sun * rl.h2()
			_line(a, e, 5.0 if rl.kind in ["slide", "girder", "hubba"] else 2.5)
			# Pfosten
			var n := maxi(1, int(Vector2(rl.end).length() / 64.0))
			for k in n + 1:
				var f := float(k) / n
				var bp := p + Vector2(rl.end) * f
				_line(bp, bp + sun * lerpf(rl.height, rl.h2(), f), 2.0)
		elif c is SkateDecor:
			var d := c as SkateDecor
			if not DECOR.has(d.kind):
				continue
			var cfg: Array = DECOR[d.kind]
			var hgt: float = cfg[0]
			var size: float = cfg[2]
			var base := p + Vector2(0, -d.sort_add) + sun * d.elev
			var top := base + sun * hgt
			match cfg[1]:
				"crown":
					_line(base, base + sun * hgt * 0.6, 3.0)
					_circle(base + sun * hgt * 0.72, size)
					_circle(base + sun * hgt * 0.55 + Vector2(size * 0.4, size * 0.2), size * 0.75)
				"palm":
					_line(base, top, 3.0)
					for k in 6:
						var ang := TAU * k / 6.0 + 0.3
						_line(top, top + Vector2(cos(ang), sin(ang) * 0.6) * size, 3.0)
				"head":
					_line(base, top, 2.0)
					_circle(top, size)
				"board":
					_line(base, top, 2.0)
					_sweep_rect(Rect2(base + sun * hgt * 0.8 - Vector2(size, 2), Vector2(size * 2, 4)), 0, 0)
				"flag":
					_line(base, top, 2.0)
					_sweep_rect(Rect2(top + Vector2(1, 0), Vector2(size * 1.6, size)), 0, 0)
				_:
					var w := size * 2.0
					_sweep_rect(Rect2(base - Vector2(w / 2, w * 0.35), Vector2(w, w * 0.7)), 0, hgt)
