@tool
class_name SkateLight
extends SkatePiece
## Lichtkegel auf dem Boden (bei Nacht-Levels zusätzlich ein Leuchten).

@export_range(20, 400) var radius := 150:
	set(v): radius = v; _changed()
@export var color := Color8(255, 220, 150):
	set(v): color = v; _changed()

static var _grad: GradientTexture2D
static var _add: CanvasItemMaterial


static func grad() -> GradientTexture2D:
	if _grad == null:
		var g := Gradient.new()
		var offs := PackedFloat32Array()
		var cols := PackedColorArray()
		for i in 9:
			var r := i / 8.0
			offs.append(r)
			var k := exp(-r * r / 0.28) if i < 8 else 0.0
			cols.append(Color(k, k, k, 1))
		g.offsets = offs
		g.colors = cols
		g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_LINEAR
		_grad = GradientTexture2D.new()
		_grad.gradient = g
		_grad.fill = GradientTexture2D.FILL_RADIAL
		_grad.fill_from = Vector2(0.5, 0.5)
		_grad.fill_to = Vector2(1.0, 0.5)
		_grad.width = 128
		_grad.height = 128
	return _grad


static func add_mat() -> CanvasItemMaterial:
	if _add == null:
		_add = CanvasItemMaterial.new()
		_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _add


func _rebuild() -> void:
	z_as_relative = false
	z_index = Z_SHADE
	material = add_mat()
	var t := th()
	var gl := _layer("Glow", Z_GLOW)
	gl.material = add_mat()
	gl.visible = t.night
	if not gl.draw.is_connected(_draw_glow):
		gl.draw.connect(_draw_glow)
	gl.queue_redraw()


func _draw() -> void:
	var t := th()
	var ls := 1.7 if t.night else 0.45
	var k := minf(1.4, ls) * 60.0 / 255.0
	var c := Color(color.r * k, color.g * k, color.b * k)
	draw_texture_rect(grad(), Rect2(-radius, -radius / 1.15, radius * 2, radius * 2 / 1.15), false, c)
	if Engine.is_editor_hint():
		draw_arc(Vector2.ZERO, 4, 0, TAU, 12, Color(1, 0.9, 0.5, 0.8))


func _draw_glow() -> void:
	var gl := get_node("Glow") as Node2D
	gl.draw_texture_rect(grad(), Rect2(-60, -90, 120, 120), false, Color(color.r * 0.3, color.g * 0.3, color.b * 0.3))
