extends Control
## Bildschirm-Effekte über der Spielwelt: Lichtstrahlen im Hangar und eine leichte Vignette.

var main
var _vig: GradientTexture2D


func _ready() -> void:
	main = get_tree().get_first_node_in_group("main")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.62, 1.0])
	g.colors = PackedColorArray([Color(10 / 255.0, 6 / 255.0, 24 / 255.0, 0), Color(10 / 255.0, 6 / 255.0, 24 / 255.0, 0), Color(10 / 255.0, 6 / 255.0, 24 / 255.0, 0.35)])
	_vig = GradientTexture2D.new()
	_vig.gradient = g
	_vig.fill = GradientTexture2D.FILL_RADIAL
	_vig.fill_from = Vector2(0.5, 0.5)
	_vig.fill_to = Vector2(1.05, 0.5)
	_vig.width = 128
	_vig.height = 128


func _process(_d: float) -> void:
	queue_redraw()


func _draw() -> void:
	if main == null or main.level == null:
		return
	var th: Dictionary = main.level.th()
	var cx: float = main.cam.position.x
	if not th.night and th.wall == "metal":
		var c := Color(1, 236 / 255.0, 190 / 255.0, 0.05)
		for i in 5:
			var bx := fposmod(i * 300 - cx * 0.7, 1500) - 300
			draw_colored_polygon(PackedVector2Array([Vector2(bx, -10), Vector2(bx + 46, -10), Vector2(bx + 150, size.y), Vector2(bx + 70, size.y)]), c)
	if int(Save.d.get("fx", 2)) == 0:
		draw_texture_rect(_vig, Rect2(Vector2.ZERO, size), false)
	var g = main.game
	if g and g.active:
		if g.flash > 0:
			var c: Color = g.flash_col
			c.a = g.flash * 0.5
			draw_rect(Rect2(Vector2.ZERO, size), c)
		if g.special_on:
			var a := 0.1 + 0.05 * sin(Time.get_ticks_msec() / 90.0)
			var e := Color(1, 0.75, 0.3, a)
			draw_rect(Rect2(0, 0, size.x, 4), e); draw_rect(Rect2(0, size.y - 4, size.x, 4), e)
			draw_rect(Rect2(0, 0, 4, size.y), e); draw_rect(Rect2(size.x - 4, 0, 4, size.y), e)
