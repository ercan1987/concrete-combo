extends Node2D
## Zeichnet den Skater (Sprites aus deinem Artwork), Schatten, Flip-Board, Bail und Balance-Anzeigen.
## Sitzt im y-sortierten Objects-Node, damit er korrekt vor/hinter Objekten erscheint.

var game


func _process(_d: float) -> void:
	if game == null or game.geo == null:
		return
	var p = game.p
	# Sortier-Y: steht der Skater auf einer Kiste, muss er vor dieser gezeichnet werden
	var key: float = p.y
	if p.st != "bail":
		for b in game.geo.boxes:
			if b.kind == "none":
				continue
			if p.z >= b.H - 2 and p.x > b.x - 8 and p.x < b.x + b.w + 8 and p.y > b.y - 40 and p.y < b.y + b.h + 8:
				key = maxf(key, b.y + b.h + 0.5)
	position = Vector2(p.x, key)
	queue_redraw()


func _shadow(wx: float, wy: float, gz: float, hgt: float) -> void:
	var r := maxi(4, int(round(12 - hgt / 12.0)))
	Pix.pell(self, round(wx - position.x), round(wy - gz - position.y), r, maxi(1, int(round(r * 0.45))), Color(18 / 255.0, 10 / 255.0, 42 / 255.0, 0.4))


func _frame() -> int:
	var p = game.p
	var FR := Art.FR
	if p.grab != null: return FR.tuck
	if p.flip != null: return FR.squat
	if p.st == "air": return FR.up if p.vz > 40 else FR.down
	if p.st in ["grind", "manual", "lip"]: return FR.bal
	if p.land_t > 0 or p.crouch > 0.5: return FR.low
	if p.pushing and int(game.now * 5) % 2: return FR.push
	return FR.ride


func _draw() -> void:
	if game == null or game.geo == null:
		return
	var p = game.p
	var geo: LevelGeo = game.geo
	var ci: int = game.ci
	var cs: Dictionary = Save.char_save(Data.CHARS[ci].id)
	var bi := int(Save.d.board)
	var tex := Art.skater_tex(ci, int(cs.skin), bi)
	var t := Time.get_ticks_msec() / 1000.0
	var gq := geo.ground_at(p.x, p.y)
	var gz := 0.0 if gq.h >= CC.WALL else gq.h
	var c := cos(p.gr.bang if p.st == "grind" else p.hd)
	if c > 0.25: game.face_l = false
	elif c < -0.25: game.face_l = true
	var fl: bool = game.face_l
	var ox := position.x
	var oy := position.y
	if p.st == "bail":
		var b = p.board
		if b != null:
			var bg := geo.ground_at(b.x, b.y).h
			var bgz := 0.0 if bg >= CC.WALL else bg
			_shadow(b.x, b.y, bgz, b.z - bgz)
			Art.draw_side_board(self, round(b.x - ox), round(b.y - b.z - oy), cos(b.rot * 1.3), cos(b.rot * 0.7), 0, bi)
		_shadow(p.x, p.y, gz, p.z - gz)
		var sx: float = round(p.x - ox)
		var sy: float = round(p.y - p.z - oy)
		if p.bail_t > 0.7:
			Art.draw_skater(self, tex, Art.FR.stumble, fl, sx, sy)
		else:
			draw_set_transform(Vector2(sx, sy), -PI / 2 if fl else PI / 2, Vector2.ONE)
			var f: Dictionary = Art.frames[Art.FR.idle]
			var ax: float = (f.w - 1 - f.ax) if fl else f.ax
			var dst := Rect2(-ax, 10 - f.ay, f.w, f.h)
			if fl:
				draw_set_transform(Vector2(sx, sy), -PI / 2, Vector2(-1, 1))
				dst = Rect2(-(f.w - ax), 10 - f.ay, f.w, f.h)
			draw_texture_rect_region(tex, dst, Rect2(f.x, f.y, f.w, f.h))
			draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
			for i in 3:
				var a := t * 6 + i * TAU / 3
				draw_rect(Rect2(sx + (-22 if fl else 22) + cos(a) * 6, sy - 14 + sin(a) * 2, 2, 2), Color("#ffd166"))
		return
	var fr := _frame()
	for i in p.trail.size():
		var q: Vector3 = p.trail[i]
		Art.draw_skater(self, tex, fr, fl, round(q.x - ox), round(q.y - q.z - oy), 0.1 + i * 0.04)
	_shadow(p.x, p.y, gz, p.z - gz)
	var sx2: float = round(p.x - ox)
	var sy2: float = round(p.y - p.z - oy)
	if p.flip != null:
		var ph := clampf(p.flip.t / p.flip.dur, 0, 1)
		var a := _board_anim(p.flip.kind, ph)
		var fl2 := fl
		if p.flip.kind == "body" or p.flip.kind == "bodyflip":
			fl2 = fl if ph < 0.5 else not fl
		var lift: float = round(a.lift)
		var nx: float = ((-1.0 if fl2 else 1.0) * round(sin(ph * PI) * 6)) if p.flip.kind == "north" else 0.0
		Art.draw_side_board(self, sx2 + nx, sy2 - 2, a.ws, cos(a.rot), 0, bi)
		Art.draw_skater(self, tex, Art.FR.squat, fl2, sx2, sy2 - 6 - lift)
	else:
		Art.draw_skater(self, tex, fr, fl, sx2, sy2 + 1)
	if game.special_on and int(t * 10) % 2:
		draw_rect(Rect2(sx2 - 14 + int(CC.hash2(int(t * 10), 1) * 28), sy2 - 40 + int(CC.hash2(1, int(t * 10)) * 36), 2, 2), Color(1, 209 / 255.0, 102 / 255.0, 0.9))
	if p.st == "grind":
		var mx := sx2
		var my := sy2 - 56
		draw_rect(Rect2(mx - 17, my - 2, 34, 5), Color(14 / 255.0, 10 / 255.0, 30 / 255.0, 0.8))
		draw_rect(Rect2(mx - 16, my - 1, 5, 3), Color("#ff6b81")); draw_rect(Rect2(mx + 11, my - 1, 5, 3), Color("#ff6b81"))
		draw_rect(Rect2(mx - 4, my - 1, 8, 3), Color("#3ddc97")); draw_rect(Rect2(mx + round(p.bal * 15), my - 3, 1, 7), Color.WHITE)
	elif p.st == "manual" or p.st == "lip":
		var mx2 := sx2 + 22
		var my2 := sy2 - 26
		draw_rect(Rect2(mx2 - 2, my2 - 16, 5, 33), Color(14 / 255.0, 10 / 255.0, 30 / 255.0, 0.8))
		draw_rect(Rect2(mx2 - 1, my2 - 15, 3, 5), Color("#ff6b81")); draw_rect(Rect2(mx2 - 1, my2 + 11, 3, 5), Color("#ff6b81"))
		draw_rect(Rect2(mx2 - 1, my2 - 4, 3, 8), Color("#3ddc97")); draw_rect(Rect2(mx2 - 3, my2 - round(p.bal * 15), 7, 1), Color.WHITE)


func _board_anim(kind: String, ph: float) -> Dictionary:
	var c := cos(ph * TAU)
	var l := sin(ph * PI)
	match kind:
		"flip": return {"ws": c, "rot": 0.0, "lift": l * 5}
		"varial": return {"ws": c, "rot": ph * PI, "lift": l * 5}
		"imp": return {"ws": c, "rot": sin(ph * TAU) * 0.6, "lift": l * 7}
		"shove": return {"ws": 1.0, "rot": ph * PI, "lift": l * 4}
		"shove2": return {"ws": 1.0, "rot": ph * TAU, "lift": l * 5}
		"hard": return {"ws": c, "rot": l * 1.2, "lift": l * 6}
		"tre": return {"ws": c, "rot": ph * TAU, "lift": l * 6}
		"under": return {"ws": cos(ph * TAU * 2), "rot": sin(ph * TAU) * 0.9, "lift": l * 9}
		"flip2": return {"ws": cos(ph * TAU * 2), "rot": 0.0, "lift": l * 7}
		"flip3": return {"ws": cos(ph * TAU * 3), "rot": 0.0, "lift": l * 9}
		"shove3": return {"ws": 1.0, "rot": ph * PI * 3, "lift": l * 7}
		"north": return {"ws": 1.0, "rot": 0.0, "lift": l * 4}
		"body": return {"ws": 1.0, "rot": 0.0, "lift": l * 6}
		"bodyflip": return {"ws": c, "rot": 0.0, "lift": l * 7}
		"mctwist": return {"ws": c, "rot": ph * TAU, "lift": l * 8}
	return {"ws": 1.0, "rot": 0.0, "lift": 0.0}
