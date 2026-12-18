@tool
class_name SkateDecal
extends SkatePiece
## Bodendetail: Gitter, Gullydeckel, Pfütze, Graffiti, Blumen, Reifenspuren.

@export_enum("grate", "manhole", "puddle", "graffiti", "flowers", "tracks") var kind := "graffiti":
	set(v): kind = v; _changed()
@export var text := "SK8":
	set(v): text = v; _changed()
@export_range(0, 4) var color := 0:
	set(v): color = v; _changed()
@export_range(1, 6) var scale_px := 3:
	set(v): scale_px = v; _changed()
@export var length := 80:
	set(v): length = v; _changed()


func _rebuild() -> void:
	z_as_relative = false
	z_index = Z_PAINT


func _draw() -> void:
	var t := th()
	var X := 0.0
	var Y := 0.0
	match kind:
		"grate":
			draw_rect(Rect2(X, Y, 20, 12), Art.C(t, [50, 52, 60]))
			for i in range(2, 20, 3):
				draw_rect(Rect2(X + i, Y + 1, 1, 10), Art.C(t, [90, 94, 104]))
		"manhole":
			for dy in range(-6, 7):
				var w := int(round(sqrt(36 - dy * dy) * 1.2))
				draw_rect(Rect2(X - w, Y + dy, w * 2, 1), Art.C(t, [58, 58, 66]))
			draw_rect(Rect2(X - 5, Y - 1, 10, 1), Art.C(t, [86, 86, 96])); draw_rect(Rect2(X - 5, Y + 2, 10, 1), Art.C(t, [86, 86, 96]))
		"puddle":
			for dy in range(-4, 5):
				var w := int(round(sqrt(16 - dy * dy) * 3))
				draw_rect(Rect2(X - w, Y + dy, w * 2, 1), Art.C(t, [70, 110, 150]))
			draw_rect(Rect2(X - 6, Y - 2, 5, 1), Art.C(t, [150, 190, 220]))
		"graffiti":
			var cols := ["#ff6b81", "#7cf3ff", "#ffd166", "#3ddc97", "#b28dff"]
			Pix.ptext_ci(self, text, X + 1, Y + 1, Color(0, 0, 0, 0.35), scale_px)
			Pix.ptext_ci(self, text, X, Y, Color(cols[color % 5]), scale_px)
		"flowers":
			var cols := ["#ff6b81", "#ffd166", "#ffffff", "#b28dff"]
			for i in 14:
				draw_rect(Rect2(X + int(CC.hash2(i, int(position.x)) * 30) - 15, Y + int(CC.hash2(int(position.y), i) * 14) - 7, 2, 2), Color(cols[i % 4]))
		"tracks":
			for i in length:
				draw_rect(Rect2(X + i, Y + round(sin(i * 0.05) * 4), 1, 2), Color(20 / 255.0, 20 / 255.0, 30 / 255.0, 0.18))
