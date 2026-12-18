extends Node2D
## Partikel (Staub, Funken, Schnee …) und schwebende Texte über dem Skater.

var game


func _process(_d: float) -> void:
	queue_redraw()


func _draw() -> void:
	if game == null:
		return
	for q in game.parts:
		var c: Color = q.col
		c.a *= clampf(q.life / q.max, 0, 1)
		draw_rect(Rect2(round(q.x), round(q.y - q.z), q.s, q.s), c)
	for q in game.popups:
		var a := clampf(q.t / 0.4, 0, 1)
		var f := Art.font_bold
		var sz := 9
		var w := f.get_string_size(q.text, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
		var pos := Vector2(q.x - w / 2, q.y - q.z)
		draw_string_outline(f, pos, q.text, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 3, Color(14 / 255.0, 11 / 255.0, 34 / 255.0, a))
		var c2: Color = q.col
		c2.a = a
		draw_string(f, pos, q.text, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c2)
