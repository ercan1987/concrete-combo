extends Node2D
## Zeichnet Quest-Gegenstände, Checkpoints, Zielzonen und Zielmarker im aktuellen Bereich.


func _process(_d: float) -> void:
	queue_redraw()


func _ring(c: Vector2, rx: float, ry: float, col: Color, w := 2.0) -> void:
	var pts := PackedVector2Array()
	for i in 33:
		var a := i / 32.0 * TAU
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_polyline(pts, col, w)


func _draw() -> void:
	if Adv.game == null:
		return
	var t := Time.get_ticks_msec() / 1000.0
	var area: String = Adv.area
	if not Adv.flyover.is_empty():
		_plane_shadow(Vector2(Adv.flyover.x, Adv.flyover.y))
	for id in Adv.active_ids():
		var st: Dictionary = Adv.step(id)
		var qs: Dictionary = Adv.q(id)
		var tracked: bool = id == Adv.tracked()
		match str(st.get("t", "")):
			"collect":
				var got: Array = qs.get("got", [])
				for i in st.items.size():
					var it: Array = st.items[i]
					if got.has(i) or str(it[0]) != area:
						continue
					var p := Vector2(it[1], it[2])
					var b := sin(t * 3 + i) * 2
					draw_rect(Rect2(p.x - 8, p.y - 3, 16, 5), Color(0, 0, 0, 0.3))
					var y := p.y - 18 + b
					var cols: Array = [Color("#d64550"), Color("#3c78d8"), Color("#f2b13c"), Color("#3fa66b"), Color("#9a5ec4")]
					var col: Color = cols[i % 5]
					draw_rect(Rect2(p.x - 8, y - 6, 16, 12), Color("#1d1430"))
					draw_rect(Rect2(p.x - 7, y - 5, 14, 10), col)
					draw_rect(Rect2(p.x - 7, y - 5, 14, 2), col.lightened(0.3))
					draw_rect(Rect2(p.x - 3, y - 9, 6, 3), Color("#1d1430"))
					if int(t * 3) % 2 == 0:
						draw_rect(Rect2(p.x + 6, y - 8, 1, 1), Color.WHITE)
					_ring(p, 14 + sin(t * 4) * 2, 6, Color(1, 0.82, 0.4, 0.6))
			"race":
				if str(st.area) == area:
					var k := int(qs.get("v", 0))
					for i in range(k, mini(k + 2, st.pts.size())):
						var cp: Vector2 = st.pts[i]
						var nx: bool = i == k
						_ring(cp, 26 * (1.0 + 0.12 * sin(t * 6)) if nx else 26.0, 11, Color("#3ddc97") if nx else Color(0.24, 0.86, 0.6, 0.35))
						if nx:
							draw_line(cp, cp - Vector2(0, 44), Color(0.24, 0.86, 0.6, 0.5), 2.0)
			"manual", "combo":
				if str(st.area) == area and st.has("rect"):
					var r: Rect2 = st.rect
					var a := 0.25 + 0.15 * sin(t * 3)
					draw_rect(r, Color(0.49, 0.95, 1, 0.06))
					draw_rect(r, Color(0.49, 0.95, 1, a), false, 2.0)
			"goto":
				if str(st.area) == area:
					_ring(st.pos, float(st.get("r", 50)), float(st.get("r", 50)) * 0.45, Color(1, 0.82, 0.4, 0.5 + 0.3 * sin(t * 4)))
		if tracked and qs.has("timer") and st.get("t", "") == "deliver":
			# Paket über dem Kopf
			var pp := Vector2(Adv.game.p.x, Adv.game.p.y - Adv.game.p.z - 58)
			draw_rect(Rect2(pp.x - 5, pp.y - 4, 10, 8), Color("#1d1430"))
			draw_rect(Rect2(pp.x - 4, pp.y - 3, 8, 6), Color("#d9a35b"))
			draw_rect(Rect2(pp.x - 4, pp.y - 1, 8, 1), Color("#8a5a2a"))


## Schatten eines tief fliegenden Flugzeugs (Nase rechts)
func _plane_shadow(c: Vector2) -> void:
	var col := Color(0.03, 0.02, 0.1, 0.28)
	var body := PackedVector2Array([c + Vector2(-170, -14), c + Vector2(150, -14), c + Vector2(190, 0), c + Vector2(150, 14), c + Vector2(-170, 14)])
	draw_colored_polygon(body, col)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-10, -14), c + Vector2(40, -14), c + Vector2(-50, -190), c + Vector2(-80, -190)]), col)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-10, 14), c + Vector2(40, 14), c + Vector2(-50, 190), c + Vector2(-80, 190)]), col)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-170, -12), c + Vector2(-140, -12), c + Vector2(-175, -70), c + Vector2(-190, -70)]), col)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-170, 12), c + Vector2(-140, 12), c + Vector2(-175, 70), c + Vector2(-190, 70)]), col)
