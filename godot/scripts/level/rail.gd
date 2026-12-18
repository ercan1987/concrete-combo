@tool
class_name SkateRail
extends SkatePiece
## Grind-Rail / Rohr / Baumstamm. Position = Startpunkt, end = Endpunkt relativ dazu (waagerecht oder senkrecht).

@export var end := Vector2i(200, 0):
	set(v): end = v; _changed()
@export_range(2, 80) var height := 12:
	set(v): height = v; _changed()
@export_enum("rail", "pipe", "log") var kind := "rail":
	set(v): kind = v; _changed()
@export var tag := ""


func _rebuild() -> void:
	var sh := _layer("Shade", Z_SHADE)
	if not sh.draw.is_connected(_draw_shade):
		sh.draw.connect(_draw_shade)
	sh.queue_redraw()


func _draw_shade() -> void:
	var sh := get_node("Shade") as Node2D
	if absi(end.y) <= absi(end.x):
		sh.draw_rect(Rect2(mini(0, end.x) + 3, 2, absi(end.x), 2), Color(0, 0, 0, 0.26))
	else:
		sh.draw_rect(Rect2(2, mini(0, end.y) + 3, 2, absi(end.y)), Color(0, 0, 0, 0.26))


func _draw() -> void:
	var bar := Color("#a8675a") if kind == "pipe" else (Color("#8a5a36") if kind == "log" else Color("#8f98b2"))
	var hi := Color("#d89a84") if kind == "pipe" else (Color("#b98256") if kind == "log" else Color("#eef2fa"))
	var post := Color("#6a4226") if kind == "log" else Color("#4d5470")
	var th := 3 if kind == "rail" else 4
	var x1 := mini(0, end.x)
	var x2 := maxi(0, end.x)
	var y1 := mini(0, end.y)
	var y2 := maxi(0, end.y)
	if absi(end.y) <= absi(end.x):
		var n := maxi(2, int(round((x2 - x1) / 40.0)) + 1)
		for i in n:
			var px := round(x1 + 3 + (x2 - x1 - 6) * float(i) / (n - 1))
			draw_rect(Rect2(px, -height, 2, height), post)
			draw_rect(Rect2(px - 1, -1, 4, 1), Color("#2a2e40"))
		draw_rect(Rect2(x1, -height - th + 1, x2 - x1, th), bar)
		draw_rect(Rect2(x1, -height - th + 1, x2 - x1, 1), hi)
		if kind == "log":
			for xx in range(x1 + 10, x2, 26):
				draw_rect(Rect2(xx, -height - 2, 2, 1), Color("#5a3a20"))
	else:
		var n := maxi(2, int(round((y2 - y1) / 40.0)) + 1)
		for i in n:
			var py := round(y1 + 3 + (y2 - y1 - 6) * float(i) / (n - 1))
			draw_rect(Rect2(0, py - height, 2, height), post)
			draw_rect(Rect2(-1, py - 1, 4, 1), Color("#2a2e40"))
		draw_rect(Rect2(-1, y1 - height - 1, th, y2 - y1), bar)
		draw_rect(Rect2(-1, y1 - height - 1, 1, y2 - y1), hi)
