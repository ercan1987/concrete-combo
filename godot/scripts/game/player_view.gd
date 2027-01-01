extends Node2D
## Zeichnet den Skater (3D-Pixel-Rig), Schatten, Höhenlinie, Bail-Board und Balance-Anzeigen.
## Sitzt im y-sortierten Objects-Node, damit er korrekt vor/hinter Objekten erscheint.

var game
var canvas: RigCanvas
var _setup_key := ""


func _ready() -> void:
	canvas = RigCanvas.new()
	add_child(canvas)


func rig_state() -> Dictionary:
	var p = game.p
	var st := {"hd": p.hd, "st": p.st, "speed": Vector2(p.vx, p.vy).length() if p.st == "air" else p.s, "crouch": p.crouch,
		"land_t": p.land_t, "pushing": p.pushing, "bal": p.bal, "vz": p.vz, "bail_t": p.bail_t,
		"air_t": game.now - p.air_at, "sketch": p.sketch_t, "land_imp": p.land_imp, "charge": p.charge, "cheer": p.cheer_t}
	if p.wr != null:
		st.wr = p.wr.side
	if p.st == "bail":
		st.vdir = p.vdir
		st.bail_k = p.bail_k; st.bail_hard = p.bail_hard; st.bail_t = p.bail_t / game.BAIL_T * 1.4
	if p.st == "air":
		st.spin_dir = (1 if Ctl.held.get("spinr", false) else 0) - (1 if Ctl.held.get("spinl", false) else 0)
	if p.flip != null:
		st.flip = {"id": p.flip.get("id", ""), "ph": p.flip.t / p.flip.dur}
	if p.grab != null:
		st.grab = {"id": p.grab.get("id", ""), "t": p.grab.t}
	if p.st == "grind" and p.gr != null:
		st.gid = p.gr.get("id", "")
	if p.st == "lip" and p.lip != null:
		st.lid = p.lip.get("id", "")
	if p.st == "manual" and p.man != null:
		st.nose = p.man.nose
	return st


func _process(dt: float) -> void:
	if game == null or game.geo == null:
		return
	var p = game.p
	var ci: int = game.ci
	var cs: Dictionary = Save.char_save(Data.char_at(ci).id)
	var key := "%d|%s|%d" % [ci, str(hash(Save.d.get("look", 0))), int(Save.d.board)]
	if key != _setup_key:
		canvas.rig.setup(ci, int(cs.skin), int(Save.d.board))
		_setup_key = key
	# Sortier-Y: steht der Skater auf einer Kiste, muss er vor dieser gezeichnet werden
	var sk: float = p.y
	if p.st != "bail":
		for b in game.geo.boxes_in(p.x - 8, p.y - 8, p.x + 8, p.y + 40):
			if b.kind == "none":
				continue
			if p.z >= b.H - 2 and p.x > b.x - 8 and p.x < b.x + b.w + 8 and p.y > b.y - 40 and p.y < b.y + b.h + 8:
				sk = maxf(sk, b.y + b.h + b.S + 0.5)
		# Rails/Kanten: auf oder über der Stange → vor ihr zeichnen (nicht „dazwischen hängen“)
		for g in game.geo.grinds_in(p.x - 14, p.y - 40, p.x + 14, p.y + 14):
			if g.kind == "coping" or g.kind == "ledge":
				continue
			var gy := maxf(g.y1, g.y2)
			if p.z >= g.hxy(p.x, p.y) - 3 and p.x > minf(g.x1, g.x2) - 12 and p.x < maxf(g.x1, g.x2) + 12 and p.y > minf(g.y1, g.y2) - 40 and p.y < gy + 10:
				sk = maxf(sk, gy + 1.0)
	position = Vector2(p.x, sk)
	var rdt := dt if not game.paused else 0.0
	canvas.rig.show_board = p.st != "bail"
	canvas.rig.update(rdt, rig_state())
	canvas.world_origin = Vector3(p.x, p.y, p.z)
	canvas.rig.update_hair(rdt, canvas.world_origin)
	var t := Time.get_ticks_msec() / 1000.0
	canvas.aura = Color(1, 0.82, 0.3, 0.55 + 0.3 * sin(t * 14)) if game.special_on else Color(0, 0, 0, 0)
	if p.st == "bail" and p.board != null:
		var b = p.board
		canvas.loose_board = {"x": b.x - p.x, "y": b.y - p.y, "z": b.z - p.z, "roll": rad_to_deg(b.rot) * 2.0, "yaw": b.rot * 0.7}
	else:
		canvas.loose_board = null
	canvas.redraw()
	queue_redraw()


func _shadow(wx: float, wy: float, gz: float, hgt: float) -> void:
	var r := maxi(5, int(round(13 - hgt / 10.0)))
	var a := clampf(0.45 - hgt / 400.0, 0.18, 0.45)
	Pix.pell(self, round(wx - position.x), round(wy - gz - position.y), r, maxi(2, int(round(r * 0.42))), Color(18 / 255.0, 10 / 255.0, 42 / 255.0, a))


func _draw() -> void:
	if game == null or game.geo == null:
		return
	var p = game.p
	var geo: LevelGeo = game.geo
	var gq := geo.ground_at(p.x, p.y)
	var gz := 0.0 if gq.h >= CC.WALL else gq.h
	var ox := position.x
	var oy := position.y
	if p.st == "bail" and p.board != null:
		var b = p.board
		var bg := geo.ground_at(b.x, b.y).h
		_shadow(b.x, b.y, 0.0 if bg >= CC.WALL else bg, b.z)
	var hgt: float = p.z - gz
	_shadow(p.x, p.y, gz, hgt)
	# Sprung-Aufladung (Ollie gedrückt halten)
	if Ctl.held.get("ollie", false) and p.st in ["ground", "manual", "grind", "lip"] and p.charge > 0.04:
		var bx: float = round(p.x - ox) - 9
		var by: float = round(p.y - p.z - oy) + 5
		var full: bool = p.charge >= 0.999
		draw_rect(Rect2(bx - 1, by - 1, 20, 4), Color(0.07, 0.04, 0.16, 0.75))
		var col: Color = Color("#ffffff") if full and int(Time.get_ticks_msec() / 70) % 2 == 0 else Color("#ffd166").lerp(Color("#ff6b81"), float(p.charge))
		draw_rect(Rect2(bx, by, round(18 * float(p.charge)), 2), col)
	# Höhenlinie bei großen Sprüngen (aus der Draufsicht sonst schwer zu lesen)
	if p.st == "air" and hgt > 22:
		var sx := round(p.x - ox)
		var y0: float = p.y - gz - oy
		var y1: float = p.y - p.z - oy + 4
		var yy := y0 - 3
		while yy > y1:
			draw_rect(Rect2(sx, yy, 1, 2), Color(1, 1, 1, 0.22))
			yy -= 5
	if p.st == "air" and hgt > 6 and Save.d.get("land_hint", true):
		_landing_marker(p, geo, ox, oy)
	var sx2: float = round(p.x - ox + game.vis_off.x)
	var sy2: float = round(p.y - p.z - oy + game.vis_off.y)
	var tex := canvas.get_texture()
	for i in p.trail.size():
		var q: Vector3 = p.trail[i]
		draw_texture(tex, Vector2(round(q.x - ox), round(q.y - q.z - oy)) - RigCanvas.ORIGIN, Color(0.6, 0.8, 1, 0.08 + i * 0.035))
	# Squash & Stretch: gestaucht bei der Landung (je härter, desto mehr), gestreckt beim Absprung
	var sq := Vector2.ONE
	var spr := canvas.sprites_on()
	if spr:
		pass      # Sprites werden nie verzerrt: das Federn steckt in den Posen
	elif p.land_t > 0 and p.st in ["ground", "manual"]:
		var kq := clampf(p.land_t / 0.12, 0, 1)
		var amt := clampf(p.land_imp / 520.0, 0.2, 0.6)
		sq = Vector2(1.0 + 0.16 * amt * kq, 1.0 - 0.22 * amt * kq)
	elif p.st == "air" and game.now - p.air_at < 0.14:
		var e: float = 1.0 - (game.now - p.air_at) / 0.14
		sq = Vector2(1.0 - 0.06 * e, 1.0 + 0.12 * e)
	elif Ctl.held.get("ollie", false) and p.st == "ground" and p.charge > 0.04:
		sq = Vector2(1.0 + 0.05 * p.charge, 1.0 - 0.08 * p.charge)
	if sq != Vector2.ONE:
		draw_set_transform(Vector2(sx2, sy2), 0.0, sq)
		draw_texture(tex, -RigCanvas.ORIGIN)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		draw_texture(tex, Vector2(sx2, sy2) - RigCanvas.ORIGIN)
	_trick_tag(Vector2(sx2, sy2 - (94.0 if p.st == "grind" else 84.0) + (0.0 if spr else 14.0)))
	if p.st == "grind":
		_bal_meter(Vector2(sx2, sy2 - (80 if spr else 60)), p.bal, false)
	elif p.st == "manual" or p.st == "lip":
		_bal_meter(Vector2(sx2 + (38 if spr else 26), sy2 - 30), p.bal, true)


## Name des Tricks über dem Kopf: springt kurz auf und verblasst
func _trick_tag(c: Vector2) -> void:
	var g: Dictionary = game.trick_tag
	var q: float = g.t
	if q <= 0.0 or not Save.d.get("trick_tag", true):
		return
	var f := Art.font_bold
	var a := clampf(q / 0.25, 0.0, 1.0)
	var grow := clampf((float(g.max) - q) / 0.09, 0.0, 1.0)
	var w := f.get_string_size(g.n, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
	var col: Color = g.col
	col.a = a
	draw_set_transform(c + Vector2(0, -3.0 * grow), 0.0, Vector2.ONE * (0.6 + 0.4 * grow))
	draw_string_outline(f, Vector2(-w / 2, 0), g.n, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, 4, Color(0.05, 0.03, 0.12, a))
	draw_string(f, Vector2(-w / 2, 0), g.n, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Balance-Anzeige: grüne Mitte, rote Enden, Zeiger; ab halbem Ausschlag blinkt ein Pfeil in die Gegenrichtung
func _bal_meter(c: Vector2, bal: float, vertical: bool) -> void:
	var L := 23.0
	var ink := Color(14 / 255.0, 10 / 255.0, 30 / 255.0, 0.85)
	var danger := absf(bal) > 0.72
	var t := Time.get_ticks_msec() / 1000.0
	var ax := Vector2(0, 1) if vertical else Vector2(1, 0)
	var px := Vector2(1, 0) if vertical else Vector2(0, 1)
	# Rahmen
	var r := Rect2(c - ax * (L + 2) - px * 3, ax * (2 * L + 4) + px * 6)
	r = r.abs()
	draw_rect(r, ink)
	if danger and int(t * 10) % 2 == 0:
		draw_rect(r, Color(1, 0.3, 0.4, 0.5), false, 1.0)
	# Farbverlauf: rot – gelb – grün – gelb – rot
	var n := 23
	for i in n:
		var f := (i + 0.5) / n * 2.0 - 1.0
		var k := absf(f)
		var col := Color("#3ddc97").lerp(Color("#ffd166"), clampf((k - 0.3) / 0.35, 0, 1)).lerp(Color("#ff6b81"), clampf((k - 0.65) / 0.25, 0, 1))
		var a := c + ax * (f * L) - px * 1.5
		var seg := (ax * (2.0 * L / n + 0.4) + px * 3).abs()
		draw_rect(Rect2(a - ax * (L / n), seg), col)
	# Zeiger (bei vertikal: positiv = nach oben)
	var off := bal * L * (-1.0 if vertical else 1.0)
	var pc := c + ax * off
	draw_rect(Rect2(pc - px * 5 - ax * 1, (px * 10 + ax * 2).abs()).abs(), Color.WHITE)
	draw_rect(Rect2(pc - px * 5 - ax * 1, (px * 10 + ax * 2).abs()).abs(), Color(0, 0, 0, 0.5), false, 1.0)
	# Pfeil: in welche Richtung gegensteuern
	if absf(bal) > 0.45:
		var pulse := 0.55 + 0.45 * sin(t * 18)
		var dir := -signf(bal) * (-1.0 if vertical else 1.0)
		var tip := c + ax * dir * (L + 11)
		var base := c + ax * dir * (L + 5)
		var col2 := Color(1, 0.42, 0.5, pulse) if danger else Color(1, 0.82, 0.4, pulse)
		draw_colored_polygon(PackedVector2Array([tip, base + px * 4, base - px * 4]), col2)


## Landepunkt vorausberechnen und markieren: grün = saubere Landung, rot = Sturz (schief oder Flip nicht fertig)
func _landing_marker(p, geo: LevelGeo, ox: float, oy: float) -> void:
	var x: float = p.x
	var y: float = p.y
	var z: float = p.z
	var vz: float = p.vz
	var g: float = game.grav()
	var dt := 1.0 / 60.0
	var t := 0.0
	var hit := false
	var gz := 0.0
	var snap: float = Data.DF().snap
	for i in 150:
		var pz := z
		vz -= g * dt
		z += vz * dt
		x += p.vx * dt
		y += p.vy * dt
		t += dt
		# Rail in Reichweite? Dann die Rail markieren statt des Landepunkts
		if vz < 0 and i % 2 == 0:
			for gr in geo.grinds_in(x - snap, y - snap, x + snap, y + snap):
				var tt: float = (x - gr.x1) * gr.ux + (y - gr.y1) * gr.uy
				if tt < -2 or tt > gr.len + 2:
					continue
				var grh: float = gr.hat(tt)
				if z <= grh + 12 and pz >= grh - 1:
					if absf((x - gr.x1) * gr.uy - (y - gr.y1) * gr.ux) < snap:
						_rail_glow(gr, ox, oy)
						return
		var gq := geo.ground_at(x, y)
		if gq.h >= CC.WALL:
			return
		if vz < 0 and z <= gq.h:
			hit = true
			gz = gq.h
			break
	if not hit:
		return
	var sp := Vector2(p.vx, p.vy).length()
	var ok := true
	if sp > 8:
		var d := absf(CC.norm(p.hd - atan2(p.vy, p.vx)))
		var tol: float = game.PS.landTol
		if d > tol and d < PI - tol:
			ok = false
	if p.flip != null and Data.DF().flipBail and p.flip.t + t < p.flip.dur * 0.8:
		ok = false
	var col := Color("#3ddc97") if ok else Color("#ff6b81")
	var pulse := 0.55 + 0.3 * sin(Time.get_ticks_msec() / 90.0)
	col.a = pulse
	var cx: float = round(x - ox)
	var cy: float = round(y - gz - oy)
	var rx := 9.0
	var ry := 4.0
	var pts := PackedVector2Array()
	for k in 17:
		var a := k / 16.0 * TAU
		pts.append(Vector2(cx + cos(a) * rx, cy + sin(a) * ry))
	draw_polyline(pts, col, 1.0)
	draw_rect(Rect2(cx - 1, cy - 1, 2, 2), col)


## Rail aufleuchten lassen, auf der man gleich landen würde (Grind-Taste drücken!)
func _rail_glow(gr, ox: float, oy: float) -> void:
	game.rail_hint_ms = Time.get_ticks_msec()
	var pulse := 0.55 + 0.35 * sin(Time.get_ticks_msec() / 80.0)
	var a := Vector2(round(gr.x1 - ox), round(gr.y1 - gr.hat(0.0) - oy))
	var b := Vector2(round(gr.x2 - ox), round(gr.y2 - gr.hat(gr.len) - oy))
	draw_line(a, b, Color(1, 0.82, 0.4, 0.35 * pulse), 5.0)
	draw_line(a, b, Color(1, 0.9, 0.55, pulse), 1.0)
