extends Node2D
## Zeichnet im Editor Raster, Cursor und Vorschau des Bauteils in Weltkoordinaten.

var ed


func _process(_d: float) -> void:
	visible = ed != null and ed.main != null and ed.main.state == "editor"
	if visible:
		queue_redraw()


func _draw() -> void:
	var d: Dictionary = ed.d
	var c: Vector2 = ed.cur
	var t := Time.get_ticks_msec() / 1000.0
	# Raster um den Cursor
	for gx in range(-12, 13):
		var x: float = c.x + gx * 16
		if x < 16 or x > d.w - 16: continue
		draw_line(Vector2(x, maxf(16, c.y - 192)), Vector2(x, minf(d.h - 16, c.y + 192)), Color(1, 1, 1, 0.06 if gx % 4 else 0.12), 1.0)
	for gy in range(-12, 13):
		var y: float = c.y + gy * 16
		if y < 16 or y > d.h - 16: continue
		draw_line(Vector2(maxf(16, c.x - 192), y), Vector2(minf(d.w - 16, c.x + 192), y), Color(1, 1, 1, 0.06 if gy % 4 else 0.12), 1.0)
	# Startpunkt
	var st: Array = d.start
	var sp := Vector2(st[0], st[1])
	var sa := int(st[2]) * PI / 2
	draw_circle(sp, 6, Color(0.24, 0.86, 0.6, 0.35))
	draw_line(sp, sp + Vector2(cos(sa), sin(sa)) * 14, Color("#3ddc97"), 2.0)
	if ed.menu_open:
		return
	var q: Dictionary = ed.cur_piece()
	var e: Array = ed.preview()
	var ok: bool = ed.valid(e) or q.t == "start"
	var col := Color(0.4, 1, 0.7) if ok else Color(1, 0.35, 0.4)
	var pul := 0.55 + 0.25 * sin(t * 6)
	if q.t == "start":
		draw_line(c, c + Vector2(cos(int(e[3]) * PI / 2), sin(int(e[3]) * PI / 2)) * 18, col, 3.0)
		draw_circle(c, 5, Color(col, pul))
		return
	var fp: Rect2 = Park.footprint(e)
	var h := Park.height(e)
	draw_rect(fp, Color(col, 0.18 * pul + 0.1))
	draw_rect(fp, Color(col, 0.9), false, 1.0)
	if q.t == "box":
		var top := Rect2(fp.position - Vector2(0, h), fp.size)
		draw_rect(top, Color(col, 0.5), false, 1.0)
		for k in [Vector2(0, 0), Vector2(fp.size.x, 0), Vector2(0, fp.size.y), fp.size]:
			draw_line(fp.position + k, fp.position + k - Vector2(0, h), Color(col, 0.4), 1.0)
	elif q.t == "rail":
		var a := Vector2(e[1], e[2])
		var b := a + (Vector2(e[4], 0) if int(e[3]) == 0 else Vector2(0, e[4]))
		draw_line(a - Vector2(0, h), b - Vector2(0, h), Color(col, 0.95), 2.0)
	elif q.t == "ramp":
		# Pfeil zeigt bergauf (zur Kante)
		var mid := fp.get_center()
		var dv: Vector2 = [Vector2(-1, 0), Vector2(0, -1), Vector2(1, 0)][int(e[3])]
		var tip := mid + dv * minf(fp.size.x, fp.size.y) * 0.4
		draw_line(mid - dv * 8, tip, Color(col, 0.95), 2.0)
		draw_line(tip, tip - dv * 6 + dv.orthogonal() * 5, Color(col, 0.95), 2.0)
		draw_line(tip, tip - dv * 6 - dv.orthogonal() * 5, Color(col, 0.95), 2.0)
	# Cursorkreuz
	draw_line(c - Vector2(5, 0), c + Vector2(5, 0), Color(1, 1, 1, 0.9), 1.0)
	draw_line(c - Vector2(0, 5), c + Vector2(0, 5), Color(1, 1, 1, 0.9), 1.0)
