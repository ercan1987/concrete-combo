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
	_items(t)
	if not Adv.ko.is_empty():
		_ambulance(t)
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


# ---------- Heil-Gegenstände ----------

func _items(t: float) -> void:
	var g = Adv.game
	var cam: Vector2 = Vector2(g.cam.x, g.cam.y)
	var vs: Vector2 = g.vis()
	var full := Adv.hp() >= Adv.HP_MAX
	for it in Adv.items:
		if not Adv.item_here(it):
			continue
		var p := Vector2(it.x, it.y)
		if p.x < cam.x - 40 or p.x > cam.x + vs.x + 40 or p.y < cam.y - 60 or p.y > cam.y + vs.y + 40:
			continue
		var b := sin(t * 3 + p.x * 0.01) * 1.5
		draw_rect(Rect2(p.x - 6, p.y - 1, 12, 3), Color(0, 0, 0, 0.28))
		var y := p.y - 12 + b
		var ink := Color("#1d1430")
		match str(it.kind):
			"food":
				# Brezel / Burger
				if int(it.v) % 2 == 0:
					draw_rect(Rect2(p.x - 6, y - 4, 12, 9), ink)
					draw_rect(Rect2(p.x - 5, y - 3, 10, 3), Color("#e0a050"))
					draw_rect(Rect2(p.x - 5, y, 10, 2), Color("#6b3a1e"))
					draw_rect(Rect2(p.x - 5, y + 2, 10, 2), Color("#d99a48"))
					draw_rect(Rect2(p.x - 4, y - 1, 8, 1), Color("#5cbf4a"))
				else:
					draw_rect(Rect2(p.x - 6, y - 4, 12, 9), ink)
					draw_rect(Rect2(p.x - 5, y - 3, 4, 7), Color("#c27a32")); draw_rect(Rect2(p.x + 1, y - 3, 4, 7), Color("#c27a32"))
					draw_rect(Rect2(p.x - 2, y - 1, 4, 3), Color("#c27a32"))
					draw_rect(Rect2(p.x - 4, y - 2, 1, 1), Color.WHITE); draw_rect(Rect2(p.x + 3, y + 1, 1, 1), Color.WHITE)
			"drink":
				draw_rect(Rect2(p.x - 4, y - 6, 8, 12), ink)
				var c: Color = [Color("#d64550"), Color("#3c78d8"), Color("#3fa66b")][int(it.v) % 3]
				draw_rect(Rect2(p.x - 3, y - 5, 6, 10), c)
				draw_rect(Rect2(p.x - 3, y - 5, 6, 1), Color("#d8dbe4"))
				draw_rect(Rect2(p.x - 1, y - 2, 2, 4), Color(1, 1, 1, 0.8))
			_:
				draw_rect(Rect2(p.x - 7, y - 5, 14, 10), ink)
				draw_rect(Rect2(p.x - 6, y - 4, 12, 8), Color("#f4f1e8"))
				draw_rect(Rect2(p.x - 1, y - 3, 2, 6), Color("#e03a4a")); draw_rect(Rect2(p.x - 3, y - 1, 6, 2), Color("#e03a4a"))
		# Glanz: grün, wenn man es gerade brauchen kann
		var gc := Color(0.24, 0.86, 0.6, 0.35 + 0.25 * sin(t * 4)) if not full else Color(1, 1, 1, 0.15)
		_ring(p, 10, 4, gc, 1.0)


# ---------- Rettungsdienst ----------

func _ambulance(t: float) -> void:
	var k: Dictionary = Adv.ko
	var kt: float = k.t
	var px: float = k.x
	var py: float = k.y
	var side: float = k.side
	# Wagen: fährt heran (0–2.2 s), steht, fährt ab (6.2 s+)
	var stop_x := px + side * -70.0
	var start_x := px + side * -420.0
	var vx := stop_x
	if kt < 2.2:
		vx = lerpf(start_x, stop_x, 1.0 - pow(1.0 - kt / 2.2, 2.0))
	elif kt > 6.2:
		vx = stop_x + side * -pow(kt - 6.2, 2.0) * 120.0
	var vy := py + 26.0
	_van(Vector2(vx, vy), side, t)
	# Sanitäter mit Trage: hin (2.4–3.4), heben (3.4–3.9), zurück (3.9–5.2), einladen (5.2–5.8)
	if kt > 2.3 and kt < 5.9:
		var door := Vector2(stop_x + side * 34.0, vy - 2)
		var target := Vector2(px, py + 4)
		var pos := door
		var carry := false
		if kt < 3.4:
			pos = door.lerp(target, smoothstep(2.3, 3.4, kt))
		elif kt < 3.9:
			pos = target
			carry = kt > 3.6
		elif kt < 5.2:
			pos = target.lerp(door, smoothstep(3.9, 5.2, kt))
			carry = true
		else:
			pos = door
			carry = true
		var walk := sin(t * 14) * 1.5 if (kt < 3.4 or (kt > 3.9 and kt < 5.2)) else 0.0
		var a := pos + Vector2(-20, 0)
		var b2 := pos + Vector2(20, 0)
		# Trage
		var sy := pos.y - (12.0 if carry else 3.0)
		draw_rect(Rect2(pos.x - 14, sy - 2, 28, 5), Color("#1d1430"))
		draw_rect(Rect2(pos.x - 13, sy - 1, 26, 3), Color("#e8e8ee"))
		if carry:
			# Patient (zugedeckt)
			draw_rect(Rect2(pos.x - 12, sy - 5, 24, 5), Color("#1d1430"))
			draw_rect(Rect2(pos.x - 11, sy - 4, 18, 3), Color("#ff8a3d"))
			draw_rect(Rect2(pos.x + 7, sy - 5, 5, 5), Color("#e0b090"))
		_medic(a + Vector2(0, walk), t)
		_medic(b2 + Vector2(0, -walk), t)


func _van(c: Vector2, side: float, t: float) -> void:
	var w := 64.0
	var h := 26.0
	var ink := Color("#1d1430")
	draw_rect(Rect2(c.x - w / 2, c.y + 2, w, 6), Color(0, 0, 0, 0.3))
	draw_rect(Rect2(c.x - w / 2 - 1, c.y - h - 1, w + 2, h + 2), ink)
	draw_rect(Rect2(c.x - w / 2, c.y - h, w, h), Color("#f2f2f4"))
	draw_rect(Rect2(c.x - w / 2, c.y - 10, w, 4), Color("#e03a4a"))
	draw_rect(Rect2(c.x - w / 2, c.y - 6, w, 2), Color("#f4c430"))
	# Fahrerhaus vorne
	var fx := c.x + side * (w / 2 - 12)
	draw_rect(Rect2(fx - 9, c.y - h + 3, 18, 9), Color("#6fa8dc"))
	# Kreuz
	draw_rect(Rect2(c.x - side * 10 - 2, c.y - h + 5, 4, 10), Color("#e03a4a"))
	draw_rect(Rect2(c.x - side * 10 - 5, c.y - h + 8, 10, 4), Color("#e03a4a"))
	# Räder
	for wx in [-w / 2 + 10, w / 2 - 12]:
		draw_rect(Rect2(c.x + wx, c.y - 2, 9, 6), ink)
	# Blaulicht
	var on := int(t * 8) % 2 == 0
	draw_rect(Rect2(c.x - 10, c.y - h - 4, 8, 4), Color("#3c8cff") if on else Color("#1a3a80"))
	draw_rect(Rect2(c.x + 2, c.y - h - 4, 8, 4), Color("#1a3a80") if on else Color("#3c8cff"))
	var gl := Color(0.3, 0.55, 1.0, 0.22)
	draw_circle(Vector2(c.x - 6 if on else c.x + 6, c.y - h - 2), 26.0, gl)


func _medic(p0: Vector2, _t: float) -> void:
	# Sanitäter etwas größer zeichnen (Figurengröße wie die Skater)
	draw_set_transform(p0, 0.0, Vector2(1.45, 1.45))
	var p := Vector2.ZERO
	var ink := Color("#1d1430")
	draw_rect(Rect2(p.x - 4, p.y - 1, 8, 2), Color(0, 0, 0, 0.25))
	draw_rect(Rect2(p.x - 4, p.y - 22, 8, 21), ink)
	draw_rect(Rect2(p.x - 3, p.y - 21, 6, 9), Color("#e8562a"))
	draw_rect(Rect2(p.x - 3, p.y - 16, 6, 1), Color("#f4f1e8"))
	draw_rect(Rect2(p.x - 3, p.y - 12, 6, 10), Color("#33364a"))
	draw_rect(Rect2(p.x - 3, p.y - 27, 6, 6), ink)
	draw_rect(Rect2(p.x - 2, p.y - 26, 4, 5), Color("#d9a07a"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
