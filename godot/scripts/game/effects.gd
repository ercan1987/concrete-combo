extends Node2D
## Partikel (Staub, Funken, Sterne, Konfetti, Speed-Lines), Schockwellen-Ringe und schwebende Texte.

var game


func _process(_d: float) -> void:
	queue_redraw()


func _ring(cx: float, cy: float, rx: float, ry: float, col: Color, w: float) -> void:
	var n := maxi(16, int(rx * 1.2))
	var pts := PackedVector2Array()
	for i in n + 1:
		var a := float(i) / n * TAU
		pts.append(Vector2(cx + cos(a) * rx, cy + sin(a) * ry).round())
	draw_polyline(pts, col, w)


func _draw() -> void:
	if game == null:
		return
	var t := Time.get_ticks_msec() / 1000.0
	# Graffiti: getaggte Kanten leuchten in Pink
	if game.rule == "graffiti" and game.geo:
		for g in game.geo.grinds:
			if game.tags.has(g.obj):
				draw_line(Vector2(g.x1, g.y1 - g.h).round(), Vector2(g.x2, g.y2 - g.h).round(), Color(1, 0.3, 0.85, 0.85), 3.0)
	# Rennen: nächster Checkpoint
	if game.rule == "race" and game.cp_idx < game.race_cp.size():
		for i in range(game.cp_idx, mini(game.cp_idx + 2, game.race_cp.size())):
			var cp2: Vector2 = game.race_cp[i]
			var gq: LevelGeo.Ground = game.geo.ground_at(cp2.x, cp2.y)
			var cp := Vector2(cp2.x, cp2.y - (0.0 if gq.h >= CC.WALL else gq.h))
			var nxt: bool = i == game.cp_idx
			var col := Color("#3ddc97") if nxt else Color(0.24, 0.86, 0.6, 0.35)
			var pul := 1.0 + 0.15 * sin(t * 6) if nxt else 1.0
			_ring(cp.x, cp.y, 22 * pul, 10 * pul, col, 2.0)
			if nxt:
				draw_line(Vector2(cp.x, cp.y), Vector2(cp.x, cp.y - 46), Color(0.24, 0.86, 0.6, 0.5), 2.0)
				var f0 := Art.font_bold
				var lbl := str(i + 1)
				draw_string_outline(f0, Vector2(cp.x - 4, cp.y - 50), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 3, Color(0.05, 0.04, 0.12))
				draw_string(f0, Vector2(cp.x - 4, cp.y - 50), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#3ddc97"))
	for r in game.rings:
		var k: float = 1.0 - r.t / r.max
		var rad: float = r.r * (0.3 + 0.7 * sqrt(k))
		var c: Color = r.col
		c.a *= (1.0 - k)
		_ring(r.x, r.y - r.z, rad, rad * 0.45, c, 2.0 if k < 0.5 else 1.0)
	for q in game.parts:
		var c: Color = q.col
		var life := clampf(q.life / q.max, 0, 1)
		c.a *= life
		var x: float = round(q.x)
		var y: float = round(q.y - q.z)
		match q.get("type", ""):
			"star":
				var s := 1.0 if life < 0.4 else 2.0
				draw_rect(Rect2(x - s, y, s * 2 + 1, 1), c)
				draw_rect(Rect2(x, y - s, 1, s * 2 + 1), c)
				if life > 0.6:
					draw_rect(Rect2(x, y, 1, 1), Color(1, 1, 1, c.a))
			"streak":
				draw_line(Vector2(x, y), Vector2(x - q.dx, y - q.dy).round(), c, 1.0)
			"conf":
				var flip := int((q.life + q.x) * 12) % 2 == 0
				draw_rect(Rect2(x, y, 2 if flip else 1, 1 if flip else 2), c)
			_:
				draw_rect(Rect2(x, y, q.s, q.s), c)
	# Schwindel-Sterne beim Sturz
	var p = game.p
	if p.st == "bail" and p.bail_t < 1.0:
		for i in 3:
			var a := t * 5 + i * TAU / 3
			draw_rect(Rect2(round(p.x + cos(a) * 9), round(p.y - p.z - 14 + sin(a) * 3), 2, 2), Color("#ffd166"))
	for q in game.popups:
		var age: float = q.max - q.t
		var a := clampf(q.t / 0.4, 0, 1)
		var pop := 1.0 + 0.6 * maxf(0, 1.0 - age / 0.15)
		var f := Art.font_bold
		var sz := int(round(q.get("size", 9.0) * pop))
		var w := f.get_string_size(q.text, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
		var pos := Vector2(q.x - w / 2, q.y - q.z)
		draw_string_outline(f, pos, q.text, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 4, Color(14 / 255.0, 11 / 255.0, 34 / 255.0, a))
		var c2: Color = q.col
		c2.a = a
		draw_string(f, pos, q.text, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c2)
