@tool
class_name SkatePaint
extends SkatePiece
## Bodenmarkierung (Linie/Fläche), optional gestrichelt.

@export var size := Vector2i(100, 2):
	set(v): size = v.max(Vector2i(1, 1)); _changed()
@export var color := Color("#e2b848"):
	set(v): color = v; _changed()
## Punkte statt Linie (Abstand in Pixeln, 0 = aus) – z. B. Befeuerung an Bahn und Rollweg
@export var dots := 0:
	set(v): dots = v; _changed()
@export var dashed := false:
	set(v): dashed = v; _changed()


func _rebuild() -> void:
	z_as_relative = false
	z_index = Z_PAINT


func _draw() -> void:
	var c := Art.C(th(), [color.r8, color.g8, color.b8])
	if dots > 0:
		var hor2 := size.x >= size.y
		for t2 in range(0, size.x if hor2 else size.y, dots):
			var q := Vector2(t2, 0) if hor2 else Vector2(0, t2)
			draw_rect(Rect2(q - Vector2(1, 1), Vector2(4, 4)), Color(0.08, 0.08, 0.12))
			draw_rect(Rect2(q, Vector2(2, 2)), c)
		return
	if dashed:
		var hor := size.x >= size.y
		for t in range(0, size.x if hor else size.y, 12):
			if hor: draw_rect(Rect2(t, 0, mini(7, size.x - t), size.y), c)
			else: draw_rect(Rect2(0, t, size.x, mini(7, size.y - t)), c)
	else:
		draw_rect(Rect2(0, 0, size.x, size.y), c)
