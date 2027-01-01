extends Node
## --trickshow <Ordner> [ids mit Komma] [richtung 0–7]: führt jeden Trick im echten Level vor und speichert jedes Spielbild als Ausschnitt.
## Dateien: <id>_<bild>.png (220 × 260; mit --voll das ganze Spielbild). Aufruf wie --pxtest.
var dir := "/tmp/ts"
var only := PackedStringArray()
var face := 0
var half := Vector2(110, 130)
var main
var g


func _ready() -> void:
	main = get_parent()
	var ua := OS.get_cmdline_user_args()
	var i := ua.find("--trickshow")
	if i + 1 < ua.size(): dir = ua[i + 1]
	if i + 2 < ua.size() and ua[i + 2] != "-": only = ua[i + 2].split(",")
	if i + 3 < ua.size(): face = int(ua[i + 3])
	_run.call_deferred()


func _f(n: int) -> void:
	for k in n:
		await get_tree().process_frame


func _shot(nm: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if "--voll" in OS.get_cmdline_user_args():
		img.save_png("%s/%s.png" % [dir, nm])
		return
	var k: float = float(img.get_width()) / get_viewport().get_visible_rect().size.x
	var at2: Vector2 = (main.level.get_global_transform_with_canvas() * Vector2(g.p.x, g.p.y - g.p.z - 30.0)) * k
	var r := Rect2i(Vector2i((at2 - half).round()), Vector2i(half * 2.0))
	var out := Image.create(r.size.x, r.size.y, false, img.get_format())
	out.blit_rect(img, r, Vector2i.ZERO)
	out.save_png("%s/%s.png" % [dir, nm])


func _cam() -> void:
	var v: Vector2 = g.vis()
	g.cam = Vector2(g.p.x - v.x / 2.0, g.p.y - g.p.z - v.y / 2.0); g.cam_v = Vector2.ZERO
	await _f(1)


func _clear() -> void:
	Ctl.release_all()
	var p = g.p
	p.st = "ground"
	p.flip = null; p.grab = null; p.gr = null; p.lip = null; p.man = null; p.wr = null; p.vert_ramp = null; p.queued = null; p.man_buf = null
	p.bail_t = 0; p.board = null; p.land_win = 0; p.spin = 0; p.auto_spin = 0; p.sketch_t = 0; p.hazard = false; p.tw = 0; p.cheer_t = 0
	g.combo = {"tricks": [], "base": 0.0, "tags": {}}
	g.parts = []; g.popups = []; g.walkers = []; g.ev = {}; g.special_on = false; g.vis_off = Vector2.ZERO; g.hitstop = 0.0


func _free(q: Vector2, r: float) -> bool:
	for a in 16:
		for d in range(0, int(r), 12):
			var s := q + Vector2.from_angle(a * TAU / 16) * d
			var gq: LevelGeo.Ground = g.geo.ground_at(s.x, s.y)
			if gq.h >= CC.WALL or absf(gq.h) > 0.5 or gq.ramp != null:
				return false
	return true


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	Save.d.diff = 1
	var lk := Look.vorlage("kai")
	for a in OS.get_cmdline_user_args():      # --look=mila oder --look=<Code>
		if a.begins_with("--look="):
			lk = Look.vorlage(a.substr(7)) if Look.VORLAGEN.has(a.substr(7)) else Look.lesen(a.substr(7))
	Save.d.look = lk
	main.start_level(0, "free")
	await _f(260)
	g = main.game
	var p = g.p
	var at := Vector2(p.x, p.y)
	for k in 600:
		var q := Vector2(p.x, p.y) + Vector2.from_angle(k * 2.4) * (k * 2.5)
		if _free(q, 150.0):
			at = q
			break
	var rail = null
	for r in g.geo.grinds:
		if r.kind == "rail" and r.len > 110 and absf(r.uy) < 0.05 and r.h2 < 0 and (rail == null or r.len > rail.len):
			rail = r
	var ramp = null
	for r in g.geo.ramps:
		if r.vert and r.dir == "S" and r.w > 120: ramp = r
	if ramp == null:
		for r in g.geo.ramps:
			if r.vert and r.w > 60: ramp = r
	print("TS Platz ", at, " Rail ", rail != null, " Rampe ", ramp != null)
	var fa := face * PI / 4.0
	var looks := []                            # --looks=mila,<Code>,…: je Trick die nächste Figur
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--looks="):
			for c in a.substr(8).split(","): looks.append(Look.vorlage(c) if Look.VORLAGEN.has(c) else Look.lesen(c))
	var nr := 0
	for t in Data.TRICK_LIST:
		var id: String = t[0]
		if only.size() > 0 and not (id in only): continue
		var tr: Dictionary = Data.TRICKS[id]
		var ty: String = tr.get("sub", tr.t)
		if not looks.is_empty():
			Save.d.look = looks[nr % looks.size()]; Save.d.board = nr % Data.BOARDS.size(); nr += 1
		_clear()
		await _f(2)
		p = g.p
		if ty == "flip" or ty == "grab":
			p.st = "ground"; p.m = fa; p.hd = fa; p.s = 110.0; p.z = 0
			p.x = at.x - cos(fa) * 70; p.y = at.y - sin(fa) * 70
			p.charge = 1.0
			await _cam()
			var n := 64 if ty == "flip" else 92
			for f in n:
				if f == 6:
					g.ollie()
					if ty == "grab": p.vz = 330.0
				if f == 14 and p.st == "air":
					if ty == "flip":
						var kd: String = tr.a if tr.a != "" else "flip"
						p.flip = {"id": id, "kind": kd, "t": 0.0, "dur": (0.8 if kd == "mctwist" else 0.62) if tr.t == "special" else g.FLIP_DUR.get(kd, 0.4), "e": g.add_trick(tr.n, tr.p, "flip")}
						if kd == "mctwist":
							p.auto_spin = PI * 3; p.vz = 300.0
					else:
						Ctl.held.grab = true
						p.grab = {"id": id, "name": tr.n, "t": 0.0, "rate": 150.0, "e": g.add_trick(tr.n, tr.p, "grab")}
					g.tag_trick(tr.n, ty)
				if f == 70 and ty == "grab": Ctl.held.grab = false
				await get_tree().process_frame
				await _shot("%s_%03d" % [id, f])
			if p.st == "bail": print("TS Sturz ", id)
		elif ty == "grind" and rail != null:
			p.st = "air"; p.x = rail.x1 + rail.ux * 6; p.y = rail.y1 + 6; p.z = rail.hat(0) + 22; p.vx = rail.ux * 90.0; p.vy = 0; p.vz = 20; p.hd = atan2(rail.uy, rail.ux); p.m = p.hd
			p.safe_x = p.x; p.safe_y = p.y
			await _cam()
			for f in 60:
				if f == 8:
					g.start_grind(rail)
					p.gr.id = id; p.gr.spd = 95.0
					g.tag_trick(tr.n, "grind")
				if p.st == "grind": p.bal = 0.55 * sin(f * 0.11); p.bal_v = 0
				await get_tree().process_frame
				await _shot("%s_%03d" % [id, f])
		elif ty == "lip" and ramp != null:
			p.x = ramp.x + ramp.w * 0.5; p.y = ramp.y + ramp.h * 0.5
			p.st = "air"; p.z = ramp.H + 10
			g.start_lip(ramp)
			p.lip.id = id
			g.tag_trick(tr.n, "lip")
			await _cam()
			for f in 50:
				if p.st == "lip": p.bal = 0.5 * sin(f * 0.11); p.bal_v = 0
				await get_tree().process_frame
				await _shot("%s_%03d" % [id, f])
	# Sonderfälle: Manual, Nose Manual, Sturz weich/hart, Jubel, Spin
	for id in ["manual", "nosemanual", "sturz", "sturz_hart", "sturz_sitz", "jubel", "spin", "wallride"]:
		if only.size() > 0 and not (id in only): continue
		_clear()
		await _f(2)
		p = g.p
		p.st = "ground"; p.m = fa; p.hd = fa; p.s = 120.0; p.z = 0; p.x = at.x - cos(fa) * 70; p.y = at.y - sin(fa) * 70
		await _cam()
		for f in 100:
			if f == 6:
				match id:
					"manual": g.start_manual(false)
					"nosemanual": g.start_manual(true)
					"sturz": g.bail(); p.bail_hard = false; p.bail_k = 0
					"sturz_hart": g.bail(); p.bail_hard = true; p.bail_k = 0
					"sturz_sitz": g.bail(); p.bail_hard = false; p.bail_k = 2
					"jubel": p.cheer_t = 1.4; p.s = 20
					"spin": p.charge = 1.0; g.ollie(); p.vz = 260; Ctl.held.spinr = true
					"wallride":
						# echte Wand suchen: oben Wand, davor freie Strecke
						for k2 in 4000:
							var q2 := at + Vector2.from_angle(k2 * 2.4) * (k2 * 0.45)
							var ok := q2.y > 320.0
							for dx in range(-10, 130, 10):
								if g.geo.ground_at(q2.x + dx, q2.y).h > 0.5 or g.geo.ground_at(q2.x + dx, q2.y - 10).h < 60: ok = false; break
							if ok: p.x = q2.x; p.y = q2.y; break
						p.charge = 1.0; g.ollie(); p.z = 14; p.vz = 110; p.hd = 0
						p.wr = {"n": Vector2(0, 1), "t": Vector2(1, 0), "spd": 120.0, "time": 0.0, "side": 1.0, "e": g.add_trick("Wallride", 120, "wall")}
						g.tag_trick("Wallride", "wall"); await _cam()
			if p.st == "manual": p.bal = 0.5 * sin(f * 0.11); p.bal_v = 0
			if f == 60: Ctl.held.spinr = false
			if f > 60 and not id.begins_with("sturz"): break
			await get_tree().process_frame
			await _shot("%s_%03d" % [id, f])
	print("TS DONE")
	get_tree().quit()
