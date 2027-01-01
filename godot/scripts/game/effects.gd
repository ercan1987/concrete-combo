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
				draw_line(Vector2(g.x1, g.y1 - g.hat(0.0)).round(), Vector2(g.x2, g.y2 - g.hat(g.len)).round(), Color(1, 0.3, 0.85, 0.85), 3.0)
	# Gold-Kante
	if game.ev.get("kind", "") == "gold":
		var g = game.ev.g
		var a := Vector2(g.x1, g.y1 - g.hat(0.0)).round()
		var b := Vector2(g.x2, g.y2 - g.hat(g.len)).round()
		var pul := 0.6 + 0.4 * sin(t * 8)
		draw_line(a, b, Color(1, 0.75, 0.2, 0.35 * pul), 7.0)
		draw_line(a, b, Color(1, 0.85, 0.3, 0.95), 3.0)
		draw_line(a, b, Color(1, 1, 0.8, pul), 1.0)
		for i in 4:
			var k := fmod(t * 0.7 + i * 0.25, 1.0)
			var q := a.lerp(b, k)
			draw_rect(Rect2(q.x - 1, q.y - 4 - 6 * k, 2, 2), Color(1, 1, 0.7, 1.0 - k))
		var mid := (a + b) / 2
		draw_line(mid, mid - Vector2(0, 30), Color(1, 0.85, 0.3, 0.4), 2.0)
	# Geldscheine
	for c in game.drops:
		var y0: float = round(c.y - c.z + sin(t * 4 + c.x) * 2)
		var x0: float = round(c.x)
		draw_rect(Rect2(x0 - 4, round(c.y - c.z + 10) , 8, 2), Color(0.07, 0.04, 0.16, 0.35))
		var wob := absf(sin(t * 3 + c.y))
		var wd: float = maxf(2, round(9 * wob))
		draw_rect(Rect2(x0 - wd / 2 - 1, y0 - 4, wd + 2, 8), Color("#1d1430"))
		draw_rect(Rect2(x0 - wd / 2, y0 - 3, wd, 6), Color("#3ddc97"))
		if wd > 4:
			draw_rect(Rect2(x0 - 1, y0 - 1, 2, 2), Color("#bdf5d8"))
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
	# Fahrzeug-Rennen: nächste Tore (gelb-grün), Linie zum nächsten Tor
	if game.gim and not game.gim.race.is_empty():
		var rc: Dictionary = game.gim.race
		var gates: Array = rc.gates
		for i in range(rc.i, mini(rc.i + 3, gates.size())):
			var gp: Vector2 = gates[i]
			var gq2: LevelGeo.Ground = game.geo.ground_at(gp.x, gp.y)
			var gy: float = gp.y - (0.0 if gq2.h >= CC.WALL else gq2.h)
			var nx2: bool = i == rc.i
			var last: bool = i == gates.size() - 1
			var col2 := (Color("#ffd166") if last else Color("#3ddc97")) if nx2 else Color(0.24, 0.86, 0.6, 0.3)
			var pul2 := 1.0 + 0.12 * sin(t * 7) if nx2 else 1.0
			# Torpfosten
			draw_rect(Rect2(round(gp.x - 30 * pul2) - 1, round(gy - 30), 3, 30), col2.darkened(0.3))
			draw_rect(Rect2(round(gp.x + 30 * pul2) - 1, round(gy - 30), 3, 30), col2.darkened(0.3))
			draw_line(Vector2(gp.x - 30 * pul2, gy - 30), Vector2(gp.x + 30 * pul2, gy - 30), col2, 2.0)
			_ring(gp.x, gy, 30 * pul2, 12 * pul2, col2, 2.0 if nx2 else 1.0)
			if nx2:
				var f1 := Art.font_bold
				var lb := "ZIEL" if last else str(i + 1)
				draw_string_outline(f1, Vector2(gp.x - 6, gy - 34), lb, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 3, Color(0.05, 0.04, 0.12))
				draw_string(f1, Vector2(gp.x - 6, gy - 34), lb, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, col2)
				# Richtungspfeil am Spieler
				var pv := Vector2(game.p.x, game.p.y - game.p.z)
				var dd := Vector2(gp.x, gy) - pv
				if dd.length() > 90:
					var u := dd.normalized()
					var tip := pv + u * 44
					draw_line(pv + u * 30, tip, Color(0.24, 0.86, 0.6, 0.8), 3.0)
					draw_line(tip, tip - u.rotated(0.6) * 7, Color(0.24, 0.86, 0.6, 0.8), 3.0)
					draw_line(tip, tip - u.rotated(-0.6) * 7, Color(0.24, 0.86, 0.6, 0.8), 3.0)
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
			"leaf":
				var ph: float = q.ph + q.life * 5.0
				var lx: float = round(x + sin(ph) * 4.0)
				var wide := cos(ph) > 0.0
				draw_rect(Rect2(lx, y, 3 if wide else 1, 2 if wide else 3), c)
				draw_rect(Rect2(lx, round(q.y + 2), 2, 1), Color(0.07, 0.04, 0.16, 0.18 * life))
			"fly":
				var ph2: float = q.ph + q.life * 14.0
				q.vx += sin(q.ph + q.life * 1.7) * 2.0
				var open := sin(ph2) > 0.0
				draw_rect(Rect2(x - (1 if open else 0), y, 3 if open else 1, 1), c)
				draw_rect(Rect2(x, y + 1, 1, 1), Color(0.1, 0.08, 0.15, c.a))
				draw_rect(Rect2(x, round(q.y + 2), 1, 1), Color(0.07, 0.04, 0.16, 0.25 * life))
			"mote":
				var tw := 0.5 + 0.5 * sin(q.life * 3.0 + q.x)
				draw_rect(Rect2(x, y, 1, 1), Color(c.r, c.g, c.b, c.a * tw))
			_:
				draw_rect(Rect2(x, y, q.s, q.s), c)
	# Vögel mit Schatten am Boden
	for b in game.birds:
		var bx: float = round(b.x)
		var by: float = round(b.y - b.z)
		var flap := sin(b.ph) > 0.0
		var bc := Color("#f4f1e8") if b.white else Color("#2a2436")
		draw_rect(Rect2(round(b.x + b.z * 0.35), round(b.y + b.z * 0.12), 4, 1), Color(0.07, 0.04, 0.16, 0.2))
		if flap:
			draw_rect(Rect2(bx - 3, by - 1, 2, 1), bc); draw_rect(Rect2(bx + 2, by - 1, 2, 1), bc)
		else:
			draw_rect(Rect2(bx - 3, by + 1, 2, 1), bc); draw_rect(Rect2(bx + 2, by + 1, 2, 1), bc)
		draw_rect(Rect2(bx - 1, by, 3, 1), bc)
	# Schwindel-Sterne beim Sturz
	var p = game.p
	if p.st == "bail" and p.bail_t < 1.0 and not game.view.canvas.sprites_on():      # Sprites haben eigene Sterne über dem Kopf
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
