extends Node2D
## Verkehrsflugzeug von oben (Nase zeigt in Richtung pl.hd). Wird auch als Schatten benutzt.

var pl: Dictionary
var shadow := false

const OUT := Color("#141226")
static var _ol_cache := {}
var _last := Vector4(INF, 0, 0, 0)


func _process(_d: float) -> void:
	if pl.is_empty():
		return
	var alt: float = pl.alt
	if shadow:
		position = Vector2(pl.pos) + Vector2(alt * 0.35, alt * 0.12)
		visible = true
	else:
		position = Vector2(pl.pos) - Vector2(0, alt * 0.55)
		# in der Luft über allem, am Boden normal y-sortiert
		z_as_relative = alt < 20
		z_index = 0 if alt < 20 else 45
	var sc: float = pl.scale * (1.0 + alt / 900.0) * 0.85
	var on := SkatePiece.view.grow(240 * sc).has_point(global_position)
	visible = on
	if not on:
		return
	var key := Vector4(pl.hd, alt, float(int(Time.get_ticks_msec() / 400) % 2), 0.0)
	if key != _last:
		_last = key
		queue_redraw()


func _poly(pts: Array, col: Color, outline: bool) -> void:
	var pv := PackedVector2Array(pts)
	if outline:
		var k := str(pts)
		if not _ol_cache.has(k):
			_ol_cache[k] = Geometry2D.offset_polygon(pv, 2.0)
		for g in _ol_cache[k]:
			draw_colored_polygon(g, OUT)
	draw_colored_polygon(pv, col)


func _mirror(pts: Array) -> Array:
	var o := []
	for i in range(pts.size() - 1, -1, -1):
		o.append(Vector2(pts[i].x, -pts[i].y))
	return o


func _draw() -> void:
	if pl.is_empty():
		return
	var alt: float = pl.alt
	var sc: float = pl.scale * (1.0 + alt / 900.0) * 0.85
	draw_set_transform(Vector2.ZERO, pl.hd, Vector2(sc, sc))
	var at = get_tree().get_first_node_in_group("air_traffic")
	var liv: Dictionary = at.LIVERIES[int(pl.liv)] if at else {"body": Color.WHITE, "stripe": Color.RED, "tail": Color.RED}
	var body: Color = liv.body
	var wing := body.darkened(0.12)
	var ol := not shadow
	if shadow:
		var sh := Color(0.03, 0.02, 0.1, 0.26 if alt < 5 else maxf(0.08, 0.26 - alt / 2000.0))
		body = sh; wing = sh
	# Tragflächen (gepfeilt)
	var w1 := [Vector2(40, 16), Vector2(-62, 200), Vector2(-96, 200), Vector2(-44, 16)]
	_poly(w1, wing, ol)
	_poly(_mirror(w1), wing, ol)
	# Triebwerke
	if not shadow:
		for sy in [-1, 1]:
			var e := [Vector2(34, sy * 72), Vector2(34, sy * 92), Vector2(-14, sy * 92), Vector2(-14, sy * 72)]
			_poly(e, Color("#5a5f72"), true)
			draw_rect(Rect2(30, sy * 92 if sy < 0 else 72, 5, 20), Color("#2a2a36"))
	# Höhenleitwerk
	var t1 := [Vector2(-150, 8), Vector2(-198, 78), Vector2(-214, 78), Vector2(-188, 8)]
	_poly(t1, wing, ol)
	_poly(_mirror(t1), wing, ol)
	# Rumpf
	var f := [Vector2(200, 0), Vector2(194, 12), Vector2(176, 19), Vector2(-150, 19), Vector2(-196, 8), Vector2(-206, 0),
		Vector2(-196, -8), Vector2(-150, -19), Vector2(176, -19), Vector2(194, -12)]
	_poly(f, body, ol)
	if shadow:
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		return
	# Streifen, Fenster, Cockpit, Seitenleitwerk
	draw_rect(Rect2(-150, -3, 330, 6), liv.stripe)
	draw_rect(Rect2(-150, -19, 330, 3), body.lightened(0.4))
	for x in range(-130, 160, 12):
		draw_rect(Rect2(x, 11, 4, 3), Color("#3a5a8a"))
		draw_rect(Rect2(x, -14, 4, 3), Color("#3a5a8a"))
	_poly([Vector2(186, -8), Vector2(194, -5), Vector2(194, 5), Vector2(186, 8), Vector2(178, 7), Vector2(178, -7)], Color("#24325a"), false)
	_poly([Vector2(-140, -4), Vector2(-210, -3), Vector2(-210, 3), Vector2(-140, 4)], liv.tail, true)
	# Positionslichter
	var blink := int(Time.get_ticks_msec() / 400) % 2 == 0
	draw_rect(Rect2(-96, 196, 5, 5), Color("#3ddc97"))
	draw_rect(Rect2(-96, -201, 5, 5), Color("#ff4d5e"))
	if blink:
		draw_rect(Rect2(-12, -3, 6, 6), Color("#ff4d5e"))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
