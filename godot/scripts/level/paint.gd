@tool
class_name SkatePaint
extends SkatePiece
## Bodenmarkierung (Linie/Fläche), optional gestrichelt.

@export var size := Vector2i(100, 2):
	set(v): size = v.max(Vector2i(1, 1)); _changed()
@export var color := Color("#e2b848"):
	set(v): color = v; _changed()
@export var dashed := false:
	set(v): dashed = v; _changed()


func _rebuild() -> void:
	z_as_relative = false
	z_index = Z_PAINT


func _draw() -> void:
	var c := Art.C(th(), [color.r8, color.g8, color.b8])
	if dashed:
		var hor := size.x >= size.y
		for t in range(0, size.x if hor else size.y, 12):
			if hor: draw_rect(Rect2(t, 0, mini(7, size.x - t), size.y), c)
			else: draw_rect(Rect2(0, t, size.x, mini(7, size.y - t)), c)
	else:
		draw_rect(Rect2(0, 0, size.x, size.y), c)
