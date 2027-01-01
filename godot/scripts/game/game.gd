extends Node
## Spiellogik eines Laufs: Skater-Physik (Boden, Luft, Grind, Lip, Manual, Bail), Tricks, Combos, Ziele, Kamera.
## Spielerphysik in 120-Hz-Teilschritten innerhalb von _process (siehe _process/step).

signal run_ended

class P:
	var x := 0.0; var y := 0.0; var z := 0.0
	var vx := 0.0; var vy := 0.0; var vz := 0.0
	var m := 0.0; var s := 0.0; var hd := 0.0
	var st := "ground"
	var crouch := 0.0; var charge := 0.0; var pushing := false
	var flip = null; var grab = null; var spin := 0.0; var auto_spin := 0.0
	var air_at := 0.0; var z0 := 0.0; var peak := 0.0
	var vert_ramp: LevelGeo.Ramp = null
	var takeoff_x := 0.0; var takeoff_y := 0.0
	var gr = null; var lip = null; var man = null; var man_buf = null
	var bal := 0.0; var bal_v := 0.0; var wind := 0.0
	var land_win := 0.0; var bail_t := 0.0; var board = null
	var skip_release := false; var ollied := false
	var safe_x := 0.0; var safe_y := 0.0; var resp_x := 0.0; var resp_y := 0.0; var resp_t := 0.0
	var hazard := false; var land_t := 0.0; var land_imp := 0.0; var sketch_t := 0.0; var cheer_t := 0.0; var trail: Array = []; var fakie_air := false; var last_spin := 0
	var trick_end_t := -9.0; var tricks_in_air := 0
	var fakie_t := 0.0          ## wie lange schon rückwärts (Boden) → automatischer Revert
	var queued = null           ## vorgemerkter Trick {"k": "flip"/"grab", "dir": String, "t": float}
	var bail_k := 0; var bail_hard := false   ## Sturz-Art (vorwärts/rückwärts/seitlich) und ob mit Überschlag
	var wr = null               ## Wallride {"n": Vector2, "t": Vector2, "spd", "time", "e", "side"}
	var air_ollie_t := -9.0     ## Ollie in der Luft gedrückt (für Wallplant)
	var popped := false         ## aktueller Luftstand kam von einem Ollie (nicht vom Abrollen)
	var coy_charge := 0.0
	var tw := 0.0               ## aktuelle Lenkgeschwindigkeit (rad/s) – baut sich weich auf und ab
	var vdir := 0.0             ## Sturzrichtung (Bewegung beim Sturz)
	var pop_buf := -9.0         ## Ollie kurz vor der Landung losgelassen → direkt nach dem Aufsetzen springen

var geo: LevelGeo
var level: SkateLevel
var mode := "career"
var rule := "career"          ## career, score, free, combo, graffiti, race
var board := ""               ## ID für Rekorde/Bestenliste
var daily := {}
var mods := {}
var final_score := 0
var rec := Ghost.new()
var rec_t := 0.0
var ghost: Ghost = null
var ghost_label := ""
var race_cp: Array = []
var cp_idx := 0
var race_ms := 0
var tags := {}
var post_state := ""
var _combo_over := false
var walkers: Array = []      ## Passanten
var tut := {}                ## Tutorial: aktueller Schritt und erledigte Dinge
var online := false
var challenge := false        ## Online-Challenge im Raum
var countdown := 0.0
var remotes: Node2D
var ev := {}                 ## laufendes Level-Event (gold/double/rain)
var ev_next := 30.0
var dbl := 0.0
var drops: Array = []        ## Geldscheine zum Einsammeln          ## Status des Online-Eintrags
var paused := false
var active := false
var now := 0.0
var time_left := 120.0
var run := {}
var p := P.new()
var combo := {"tricks": [], "base": 0.0}
var special_on := false
var gim := Gimmicks.new()   ## Spaß-Objekte (Trampolin, Kanone, Fahrzeuge …)
const CHARGE_RATE := 1.45      ## Sprung aufladen: volle Höhe nach ~0,7 s gedrückt halten
const AIR_ACC := 170.0         ## Lenken in der Luft (Pfeiltasten / Stick)
var trick_log: Array = []     ## letzte Tricknamen (Test-Hilfe)
var rail_hint_ms := -100000   ## Zeitpunkt, zu dem zuletzt eine Rail in Reichweite leuchtete (für Touch-Knopf)
var spec := 0.0
var pickups: Array = []
var parts: Array = []
var popups: Array = []
var toasts: Array = []
var last_combo = null
var shake := 0.0
var hitstop := 0.0      ## Mini-Zeitlupe bei großen Momenten
var trick_tag := {"t": 0.0, "max": 1.0, "n": "", "col": Color.WHITE}   ## Trickname über dem Kopf
var vis_off := Vector2.ZERO   ## Zeichen-Versatz des Skaters: gleicht harte Ortswechsel (Aufspringen auf Rail/Coping) weich aus
var zoom_kick := 0.0    ## kurzer Kamera-Zoom
var zoom_out := 0.0     ## Kamera zoomt bei hohen Sprüngen und viel Tempo etwas heraus
var flash := 0.0        ## Bildschirmblitz
var flash_col := Color.WHITE
var rings: Array = []   ## Schockwellen-Ringe
var PS := {}
var ci := 0
var last_press := {}
var prev_press := {}
var cam := Vector2.ZERO
var cam_v := Vector2.ZERO     ## geglättetes Tempo für den Kamera-Vorausblick
var face_l := false

var view: Node2D       ## Spieler-Darstellung (im y-sortierten Objects-Node)
var fx: Node2D         ## Partikel & Popups


func _ready() -> void:
	add_to_group("game")
	process_priority = -100   ## vor Kamera und Darstellung rechnen
	Prog.unlocked.connect(_on_unlock)


func _on_unlock(kind: String, title: String, detail: String) -> void:
	if not active:
		return
	toast(title + "  " + detail, Color("#b28dff") if kind == "ach" else (Color("#7cf3ff") if kind == "level" else Color("#3ddc97")))
	confetti(p.x, p.y, p.z, 20)
	Audio.play("goal")
	process_physics_priority = 0


func vis() -> Vector2:
	return get_viewport().get_visible_rect().size


# ---------- Lauf starten ----------

func setup(lv: SkateLevel, m: String, opts := {}) -> void:
	level = lv
	geo = lv.compile()
	DetailLayer.build(lv, geo, 0.3 if m == "adv" else 1.0)
	SkatePiece.cast_shadows = false
	if int(Save.d.get("fx", 2)) >= 1:
		ShadowMap.attach(lv)
	mode = m
	daily = opts.get("daily", {})
	rule = m
	if m == "daily":
		rule = daily.mode
	if m == "tutorial":
		rule = "free"
	tut = {"i": 0, "dist": 0.0, "done_t": 0.0, "flag": {}} if m == "tutorial" else {}
	mods = {}
	for k in daily.get("mods", []):
		mods[k] = true
	board = Modes.board_id(m, lv.level_id, daily.get("id", ""))
	if m == "score" and opts.has("park") and str(opts.park.get("code", "")) != "":
		board = "park-" + str(opts.park.code)
	online = opts.has("online") and MP.in_room()
	challenge = online and opts.get("challenge", false)
	countdown = 4.0 if challenge else 0.0
	if not online and MP.in_room():
		MP.leave()
	paused = false
	now = 0.0
	time_left = 90.0 if rule == "combo" else 120.0
	ci = Data.ME
	PS = Data.derive(Data.char_at(ci))
	if mods.has("turbo"):
		PS.maxPush *= 1.3
	if mods.has("pop"):
		PS.ollie *= 1.35
		PS.ollieC *= 1.35
	rec = Ghost.new()
	rec_t = 0.0
	tags = {}
	race_cp = Modes.race_points(geo) if rule == "race" else []
	cp_idx = 0
	race_ms = 0
	final_score = 0
	post_state = ""
	_combo_over = false
	ghost = null
	ghost_label = ""
	if board != "" and not online:
		var gtxt := Ghost.load_local(board)
		if gtxt != "":
			ghost = Ghost.decode(gtxt)
			ghost_label = "Dein Rekord"
		if mode == "daily":
			_load_online_ghost()
	run = {"score": 0, "letters": {}, "lines": {}, "items": 0, "tape": false, "gaps": {}, "grinds": {}, "lips": {}, "best_combo": 0, "max_spin": 0,
		"max_air": 0.0, "max_manual": 0.0, "grind_time": {}, "cash": 0, "goals_new": [], "new_best": false, "bails": 0, "clean": 0}
	p = P.new()
	p.x = geo.start.x; p.y = geo.start.y; p.m = geo.start.z; p.hd = geo.start.z
	if opts.has("spawn"):
		var sp: Node2D = lv.get_node_or_null("Spawns/" + str(opts.spawn))
		if sp:
			p.x = sp.position.x; p.y = sp.position.y; p.m = sp.rotation; p.hd = sp.rotation
	elif opts.has("pos"):
		p.x = float(opts.pos[0]); p.y = float(opts.pos[1])
	p.safe_x = p.x; p.safe_y = p.y; p.resp_x = p.x; p.resp_y = p.y
	var g0 := geo.ground_at(p.x, p.y)
	p.z = 0.0 if g0.h >= CC.WALL else g0.h
	combo = {"tricks": [], "base": 0.0, "tags": {}}
	special_on = false
	spec = 0.0
	pickups = geo.pickups
	for it in pickups:
		it.got = false
		var gq := geo.ground_at(it.global_position.x - lv.global_position.x, it.global_position.y - lv.global_position.y)
		it.ground_z = 0.0 if gq.h >= CC.WALL else gq.h
		it.queue_redraw()
	for sw in geo.switches:
		sw.on = false
		var sq := geo.ground_at(sw.global_position.x - lv.global_position.x, sw.global_position.y - lv.global_position.y)
		sw.ground_z = 0.0 if sq.h >= CC.WALL else sq.h
		sw.queue_redraw()
	for b in geo.boxes:
		if b.gate != "" and b.node:
			b.node.visible = true
			b.node.remove_meta("cull_hide")
	ev = {}; dbl = 0.0; drops = []
	ev_next = randf_range(22, 32)
	parts = []; popups = []; toasts = []; rings = []; last_combo = null; shake = 0.0; hitstop = 0.0; zoom_kick = 0.0; zoom_out = 0.0; flash = 0.0; vis_off = Vector2.ZERO
	var v := vis()
	cam = Vector2(p.x - v.x / 2, p.y - v.y / 2)
	cam_v = Vector2.ZERO
	for a in Ctl.ACTS:
		last_press[a] = -9.0
		prev_press[a] = -9.0
	p.skip_release = Ctl.held.ollie
	_make_views()
	_spawn_walkers()
	gim.setup(self)
	if mode == "adv":
		Adv.enter(self, lv, str(opts.get("adv", "eg")))
		for k in 10:
			_recycle_t = 0.0
			_recycle_walkers(0.0, 4)
		_spawn_vehicles(str(opts.get("adv", "eg")))
	else:
		Adv.leave()
	active = true
	if not online or mode != "free":
		Stats.level_start(level.level_id if level else "?", mode)
	if mods.has("special"):
		special_on = true
		spec = 1.0


func _make_views() -> void:
	var objs := level.get_node("Objects")
	view = Node2D.new()
	view.name = "Player"
	view.set_script(load("res://scripts/game/player_view.gd"))
	view.set("game", self)
	objs.add_child(view)
	fx = Node2D.new()
	fx.name = "Effects"
	fx.set_script(load("res://scripts/game/effects.gd"))
	fx.set("game", self)
	fx.z_index = 30
	level.add_child(fx)
	remotes = Node2D.new()
	remotes.name = "Remotes"
	remotes.y_sort_enabled = true
	remotes.set_script(load("res://scripts/game/remote_views.gd"))
	remotes.set("game", self)
	objs.add_child(remotes)
	var gv := Node2D.new()
	gv.name = "Ghost"
	gv.set_script(load("res://scripts/game/ghost_view.gd"))
	gv.set("game", self)
	objs.add_child(gv)


func _flat(x: float, y: float) -> bool:
	var g := geo.ground_at(x, y)
	return g.h < 1 and g.h < CC.WALL and g.box == null and g.ramp == null and not CC.HAZ.has(geo.mat_at(x, y))


## Weg für Passanten frei? (dicht abgetastet, mit Abstand zu Wänden, Kisten, Rampen, Wasser und Geländern)
func _path_ok(a: Vector2, b: Vector2) -> bool:
	var ln := a.distance_to(b)
	if ln < 1:
		return false
	var dv := (b - a) / ln
	var st := 0.0
	while st <= ln:
		var q := a + dv * st
		if not (_flat(q.x, q.y) and _flat(q.x + 8, q.y) and _flat(q.x - 8, q.y) and _flat(q.x, q.y + 8) and _flat(q.x, q.y - 8)):
			return false
		st += 8
	for g in geo.grinds_in(minf(a.x, b.x) - 10, minf(a.y, b.y) - 10, maxf(a.x, b.x) + 10, maxf(a.y, b.y) + 10):
		if g.kind != "rail":
			continue
		if Geometry2D.segment_intersects_segment(a, b, Vector2(g.x1, g.y1), Vector2(g.x2, g.y2)) != null:
			return false
		if Geometry2D.get_closest_point_to_segment(Vector2(g.x1, g.y1), a, b).distance_to(Vector2(g.x1, g.y1)) < 8 \
				or Geometry2D.get_closest_point_to_segment(Vector2(g.x2, g.y2), a, b).distance_to(Vector2(g.x2, g.y2)) < 8:
			return false
	return true


func _spawn_walkers() -> void:
	for w in walkers:
		if is_instance_valid(w.view):
			w.view.queue_free()
	walkers = []
	if rule == "race":
		return
	var objs := level.get_node("Objects")
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(level.level_id + board)
	var want := 5
	var spots: Array = []     ## [Rect2, Anzahl] – Menschenmengen (Adventure)
	if mode == "adv":
		for cr in AirportLayout.CROWD.get(Adv.area, []):
			spots.append(cr)
		want = 0
		for cr in spots: want += int(cr[1])
	else:
		spots = [[Rect2(60, 60, geo.W - 120, geo.H - 120), want]]
	var tries := 0
	var spot_i := 0
	var spot_n := 0
	while walkers.size() < want and tries < want * 40:
		tries += 1
		if spot_n >= int(spots[spot_i][1]):
			spot_i += 1
			spot_n = 0
			if spot_i >= spots.size():
				break
		var sr: Rect2 = spots[spot_i][0]
		var ax := rng.randf_range(sr.position.x, sr.end.x)
		var ay := rng.randf_range(sr.position.y, sr.end.y)
		if Vector2(ax, ay).distance_to(Vector2(geo.start.x, geo.start.y)) < 140:
			continue
		var dirs := [Vector2(1, 0), Vector2(0, 1), Vector2(1, 1).normalized(), Vector2(1, -1).normalized()]
		var dv: Vector2 = dirs[rng.randi() % 4]
		var ln := rng.randf_range(110, 260)
		if not _path_ok(Vector2(ax, ay), Vector2(ax, ay) + dv * ln):
			continue
		var far := true
		for o in walkers:
			if Vector2(o.ax, o.ay).distance_to(Vector2(ax, ay)) < (60 if mode == "adv" else 120):
				far = false
				break
		if not far:
			continue
		spot_n += 1
		var w := {"ax": ax, "ay": ay, "bx": ax + dv.x * ln, "by": ay + dv.y * ln, "len": ln, "t": rng.randf(), "dir": 1.0 if rng.randf() < 0.5 else -1.0,
			"spd": rng.randf_range(32, 48), "x": ax, "y": ay, "gz": 0.0, "hd": 0.0, "ph": rng.randf(), "stun": 0.0, "cool": 0.0, "wait": 0.0,
			"ci": rng.randi() % Data.CHARS.size(), "skin": rng.randi() % 3,
			"bag": mode == "adv" and rng.randf() < 0.65, "bagc": rng.randi() % 5}
		var v := Node2D.new()
		v.name = "Walker%d" % walkers.size()
		v.set_script(load("res://scripts/game/walker_view.gd"))
		v.set("game", self)
		v.set("w", w)
		objs.add_child(v)
		w.view = v
		walkers.append(w)
		_move_walker(w, 0.0)


var _recycle_t := 0.0
var _wframe := 0


## Große Karten: Passanten, die weit weg sind, tauchen in der Nähe des Spielers wieder auf
func _recycle_walkers(dt: float, burst := 3) -> void:
	_recycle_t -= dt
	if _recycle_t > 0:
		return
	_recycle_t = 0.15
	var me := Vector2(p.x, p.y)
	var near := 0
	var far_list := []
	for w in walkers:
		var d := Vector2(w.x, w.y).distance_to(me)
		if d < 1100: near += 1
		elif d > 1500: far_list.append(w)
	if near >= 42 or far_list.is_empty():
		return
	var rects: Array = AirportLayout.CROWD.get(Adv.area, [])
	for k in mini(burst, far_list.size()):
		var w: Dictionary = far_list.pop_at(randi() % far_list.size())
		for tr in 12:
			var a := randf() * TAU
			var r := randf_range(360, 1000)
			var q := me + Vector2(cos(a), sin(a)) * r
			var ok := false
			for cr in rects:
				if Rect2(cr[0]).has_point(q): ok = true
			if not ok or not _flat(q.x, q.y):
				continue
			var dirs := [Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1), Vector2(1, 1).normalized(), Vector2(1, -1).normalized()]
			var dv: Vector2 = dirs[randi() % dirs.size()]
			var ln := randf_range(100, 260)
			var b := q + dv * ln
			if not _path_ok(q, b):
				continue
			w.ax = q.x; w.ay = q.y; w.bx = b.x; w.by = b.y; w.len = ln; w.t = 0.0; w.dir = 1.0; w.wait = 0.0
			w.x = q.x; w.y = q.y
			break


func _move_walker(w: Dictionary, dt: float) -> void:
	if w.stun > 0:
		w.stun -= dt
	elif w.wait > 0:
		w.wait -= dt
	else:
		w.t += w.dir * w.spd * dt / w.len
		w.ph = fmod(w.ph + dt * w.spd / 22.0, 1.0)
		if w.t >= 1.0 or w.t <= 0.0:
			w.t = clampf(w.t, 0, 1)
			w.dir = -w.dir
			w.wait = randf_range(0.6, 2.0)
	w.x = lerpf(w.ax, w.bx, w.t)
	w.y = lerpf(w.ay, w.by, w.t)
	var hd := atan2(w.by - w.ay, w.bx - w.ax)
	w.hd = hd if w.dir > 0 else hd + PI
	w.cool = maxf(0, w.cool - dt)


var vehicles: Array = []


## Fahrzeuge (Adventure): fahren Rundkurse, Reinfahren = Sturz, Drüberspringen = Bonus
func _spawn_vehicles(area: String) -> void:
	vehicles = []
	var objs := level.get_node("Objects")
	for vd in AirportLayout.VEHICLES.get(area, []):
		var op: Dictionary = vd[7] if vd.size() > 7 else {}
		var v := {"kind": vd[0], "L": float(vd[1]), "D": float(vd[2]), "H": float(vd[3]), "col": int(vd[4]), "spd": float(vd[5]),
			"pts": vd[6], "seg": int(op.get("start", 0)), "t": 0.0, "x": vd[6][0].x, "y": vd[6][0].y, "horiz": true, "cool": 0.0, "wait": 0.0,
			"stop": op.get("stop", {}), "tp": op.get("tp", false)}
		var node := Node2D.new()
		node.set_script(load("res://scripts/game/vehicle_view.gd"))
		node.set("v", v)
		objs.add_child(node)
		v.view = node
		vehicles.append(v)


func _move_vehicles(dt: float) -> void:
	for v in vehicles:
		v.cool = maxf(0, v.cool - dt)
		# Vor Spieler bremsen
		var near := Vector2(p.x - v.x, p.y - v.y)
		var a: Vector2 = v.pts[v.seg]
		var b: Vector2 = v.pts[(v.seg + 1) % v.pts.size()]
		var dir := (b - a).normalized()
		var ahead: bool = near.dot(dir) > 0 and near.dot(dir) < v.L * 0.5 + 40 and absf(near.dot(dir.orthogonal())) < v.D * 0.6 + 10
		var spd: float = v.spd * (0.15 if ahead and p.st != "air" else 1.0)
		if v.wait > 0:
			v.wait -= dt
			spd = 0.0
		v.t += spd * dt
		var L := a.distance_to(b)
		while v.t >= L:
			v.t -= L
			v.seg = (v.seg + 1) % v.pts.size()
			# Haltestelle?
			if v.stop.has(str(v.seg)):
				v.wait = float(v.stop[str(v.seg)])
				v.t = 0.0
			# letzter Punkt → zurück zum Anfang springen (Zug fährt aus dem Bild)
			if v.tp and v.seg == v.pts.size() - 1:
				v.seg = 0
				v.t = 0.0
			a = v.pts[v.seg]
			b = v.pts[(v.seg + 1) % v.pts.size()]
			L = maxf(1.0, a.distance_to(b))
		var pos := a.lerp(b, v.t / L)
		v.x = pos.x
		v.y = pos.y
		v.horiz = absf(b.x - a.x) >= absf(b.y - a.y)
		v.dx = signf(b.x - a.x) if v.horiz else signf(b.y - a.y)
		if v.cool > 0 or p.st == "bail":
			continue
		var hw: float = (v.L if v.horiz else v.D) / 2.0
		var hh: float = (v.D if v.horiz else v.L) / 2.0
		var inside: bool = absf(p.x - v.x) < hw + 4 and absf(p.y - v.y) < hh + 4
		if inside and p.z < v.H - 2 and p.st != "air":
			v.cool = 2.0
			popup("VORSICHT!", Color("#ff6b81"), 11.0)
			bail()
		elif p.st == "air" and absf(p.x - v.x) < hw + 6 and absf(p.y - v.y) < hh + 6 and p.z > v.H + 4:
			v.cool = 3.0
			add_trick({"bus": "Bus-Sprung", "tug": "Schlepper-Hop", "car": "Auto-Sprung"}.get(v.kind, "Fahrzeug-Sprung"), 500 if v.kind != "bus" else 1200, "hurdle")
			Prog.add("hurdles")
			stars(v.x, v.y, v.H + 10, 10, Color("#ffd166"))


func _living(dt: float) -> void:
	if not vehicles.is_empty():
		_move_vehicles(dt)
	if mode == "adv":
		_recycle_walkers(dt)
	_wframe += 1
	var wi := 0
	for w in walkers:
		wi += 1
		var fx: float = absf(p.x - w.x)
		var fy: float = absf(p.y - w.y)
		if fx > 900 or fy > 600:
			# weit weg: nur jedes 4. Bild bewegen (gleiche Strecke)
			w.acc = w.get("acc", 0.0) + dt
			if (_wframe + wi) % 4 != 0:
				continue
			_move_walker(w, w.acc)
			w.acc = 0.0
			continue
		_move_walker(w, dt + w.get("acc", 0.0))
		w.acc = 0.0
		if w.cool > 0 or p.st == "bail":
			continue
		var d := Vector2(p.x - w.x, p.y - w.y).length()
		if (p.st == "ground" or p.st == "manual") and d < 11 and p.s > 40:
			w.cool = 2.5; w.stun = 1.5
			popup("PASSANT!", Color("#ff6b81"), 10.0)
			bail()
		elif p.st == "air" and d < 20 and p.z > 22:
			w.cool = 2.5; w.stun = 0.8
			add_trick("Hürdenlauf", 300, "hurdle")
			Prog.add("hurdles")
			stars(w.x, w.y, 30, 6, Color("#ffd166"))
			popup("HÜRDENLAUF!", Color("#ffd166"), 9.0)
	if active and p.st != "bail":
		gim.tick(dt)
	# Schalter / Geheimtore
	var lp := level.global_position
	for sw in geo.switches:
		if sw.on or p.st == "bail":
			continue
		var sx: float = sw.global_position.x - lp.x
		var sy: float = sw.global_position.y - lp.y
		if Vector2(p.x - sx, p.y - sy).length() < 14 and p.z < sw.ground_z + 30 and p.z > sw.ground_z - 6:
			_open_gate(sw, sx, sy)
	# Level-Events (nur Karriere / Free Skate / Score)
	if dbl > 0:
		dbl -= dt
	for c in drops:
		c.t -= dt
		if Vector2(p.x - c.x, p.y - c.y).length() < 14 and absf(p.z - c.z) < 20 and p.st != "bail":
			c.t = 0
			Save.d.cash += int(c.v)
			run.cash += int(c.v)
			Audio.play("collect")
			popup("+" + CC.money(c.v), Color("#3ddc97"), 8.0)
			stars(c.x, c.y, c.z, 4, Color("#3ddc97"))
	drops = drops.filter(func(c): return c.t > 0)
	if not (rule in ["career", "free", "score", "adv"] and mode != "daily") or challenge:
		return
	if ev.is_empty():
		ev_next -= dt
		if ev_next <= 0:
			_start_event()
	else:
		ev.t -= dt
		if ev.t <= 0:
			if ev.kind == "gold":
				toast("Gold-Kante verschwunden", Color("#bdb7d6"))
			ev = {}
			ev_next = randf_range(28, 42)


func _start_event(force := "") -> void:
	var kinds := ["gold", "double", "rain"]
	var kind: String = force if force != "" else kinds[randi() % 3]
	if kind == "gold":
		var cands: Array = []
		for g in geo.grinds:
			if g.len > 50 and Vector2((g.x1 + g.x2) / 2 - p.x, (g.y1 + g.y2) / 2 - p.y).length() < 520:
				cands.append(g)
		if cands.is_empty():
			kind = "double"
		else:
			ev = {"kind": "gold", "t": 25.0, "g": cands[randi() % cands.size()], "max": 25.0}
			toast("GOLD-KANTE! Grinde die goldene Kante: +1.500", Color("#ffd166"))
	if kind == "double":
		dbl = 15.0
		ev = {"kind": "double", "t": 15.0, "max": 15.0}
		toast("DOPPELTE PUNKTE für 15 Sekunden!", Color("#7cf3ff"))
	elif kind == "rain":
		ev = {"kind": "rain", "t": 15.0, "max": 15.0}
		_scatter_cash(p.x, p.y, 10, 60, 190, 15.0, 20)
		toast("GELDREGEN! Sammel die Scheine ein", Color("#3ddc97"))
	Audio.play("goal")
	flash = 0.25 if Save.d.get("flash", true) else 0.06; flash_col = Color(1, 0.9, 0.5)


func _scatter_cash(cx: float, cy: float, n: int, r0: float, r1: float, life: float, val: int) -> void:
	var tries := 0
	var made := 0
	while made < n and tries < 200:
		tries += 1
		var a := randf() * TAU
		var r := randf_range(r0, r1)
		var x := cx + cos(a) * r
		var y := cy + sin(a) * r
		var g := geo.ground_at(x, y)
		if g.h >= CC.WALL or CC.HAZ.has(geo.mat_at(x, y)):
			continue
		drops.append({"x": x, "y": y, "z": g.h + 10, "t": life, "v": val})
		made += 1


func _open_gate(sw, sx: float, sy: float) -> void:
	sw.on = true
	sw.queue_redraw()
	for b in geo.boxes:
		if b.gate == sw.gate_id:
			b.H = 0
			if b.node:
				b.node.visible = false
				b.node.set_meta("cull_hide", true)
			dust(b.x + b.w / 2.0, b.y + b.h / 2.0, 0, 14)
			ring(b.x + b.w / 2.0, b.y + b.h / 2.0, 0, 40, Color("#ffd166"), 0.6)
	Prog.add("secrets")
	big_moment(0.1, 0.12, 0.5, Color(1, 0.85, 0.4))
	confetti(sx, sy, sw.ground_z + 10, 24)
	popup("GEHEIMTOR OFFEN!", Color("#ffd166"), 13.0)
	toast("Ein Tor hat sich geöffnet – such den Geheimraum!", Color("#ffd166"))
	if sw.stash != Vector2i.ZERO:
		_scatter_cash(sw.stash.x, sw.stash.y, sw.stash_cash, 0, 50, 999.0, 50)
	Audio.play("goal")
	Prog.check()


func _load_online_ghost() -> void:
	var b := board
	var txt: String = await Net.top_ghost(b)
	if txt != "" and active and board == b:
		var g := Ghost.decode(txt)
		if g.samples.size() > 10:
			ghost = g
			ghost_label = "Tagesbester"


func grav() -> float:
	return CC.G * (0.6 if mods.has("moon") else 1.0) * gim.grav_mul()


func stop() -> void:
	active = false
	Audio.set_grind(false)
	Audio.set_roll(0)


# ---------- Combo ----------

func add_trick(nm: String, pts: float, cat := "") -> Dictionary:
	if not tut.is_empty():
		tut.flag[cat] = true
	if mods.has("grind"):
		pts *= 2.0 if cat == "grind" else 0.5
	if mods.has("flip"):
		pts *= 2.0 if (cat == "flip" or cat == "grab") else 0.5
	if mods.has("spin") and cat == "spin":
		pts *= 3.0
	if dbl > 0:
		pts *= 2.0
	var reps := 0
	for t in combo.tricks:
		if t.name == nm:
			reps += 1
	var f := maxf(0.25, 1.0 - 0.25 * reps)
	var e := {"name": nm, "pts": pts * f, "f": f}
	combo.tricks.append(e)
	trick_log.append(nm)
	if trick_log.size() > 24:
		trick_log.pop_front()
	if mode == "adv":
		Adv.on_trick(nm)
	if cat in ["flip", "grab", "grind", "lip", "manual"]:
		if cat == "flip":
			Prog.add("flips")
		var base := nm.trim_prefix("Fakie ")
		if Prog.add_unique("trick_names", base):
			run.new_tricks = int(run.get("new_tricks", 0)) + 1
			if Prog.stat("trick_kinds") > 3:
				popup("NEUER TRICK!", Color("#b28dff"), 8.0)
	recalc()
	Audio.play("trick")
	return e


func recalc() -> void:
	var s := 0.0
	for t in combo.tricks:
		s += t.pts
	combo.base = s


func bank_combo() -> void:
	if combo.tricks.is_empty():
		return
	var mult: int = combo.tricks.size()
	var total: int = int(round(combo.base)) * mult
	run.score += total
	if int(run.get("bails", 0)) == 0:
		run.clean = run.score
	run.best_combo = maxi(run.best_combo, total)
	if rule == "combo" and total > 0:
		_combo_over = true
	var rating := ""
	if total >= 40000:
		rating = "LEGENDÄR!"
	elif total >= 15000:
		rating = "KRANK!"
	elif total >= 5000:
		rating = "STARK!"
	var prev_best := int(Prog.stat("best_combo"))
	last_combo = {"text": "+" + CC.fmt(total), "tricks": combo.tricks, "t": 2.4, "bad": false, "sub": "", "rating": rating}
	if total > prev_best and prev_best >= 1500 and tut.is_empty():
		toast("NEUER COMBO-REKORD!", Color("#7cf3ff"))
		Audio.play("special", 0.6)
	if not tut.is_empty() and mult >= 3:
		tut.flag["combo3"] = true
	for g in level.goals:
		if g.type == "line" and not run.lines.has(g.tag):
			var ok := true
			for part in g.tag.split("+"):
				if not combo.get("tags", {}).has(part):
					ok = false
			if ok:
				run.lines[g.tag] = true
				popup("LINIE GESCHAFFT!", Color("#7cf3ff"), 13.0)
	if total >= 8000:
		Audio.play("cheer", clampf(0.45 + total / 60000.0, 0.45, 1.0))
		p.cheer_t = maxf(p.cheer_t, 1.0)
	var was := special_on
	spec = minf(1.0, spec + total / 4500.0)
	if spec >= 1.0 and not was:
		special_on = true
		popup("SPECIAL!", Color("#ffd166"), 14.0)
		Audio.play("special")
		ring(p.x, p.y, p.z, 50, Color("#ff6b81"), 0.6)
		confetti(p.x, p.y, p.z, 24)
		big_moment(0.05, 0.05, 0.4, Color("#ffd166"))
	if mode == "adv":
		Adv.on_combo(total)
	if online and total >= 1500:
		var names := []
		for tq in combo.tricks.slice(maxi(0, combo.tricks.size() - 3)):
			names.append(tq.name)
		MP.send_combo(total, " + ".join(names))
	combo = {"tricks": [], "base": 0.0, "tags": {}}
	Audio.bank(mult)
	Prog.maxv("best_combo", run.best_combo)
	Prog.check()
	if total >= 2000:
		ring(p.x, p.y, p.z, 36, Color("#ffd166"))
		stars(p.x, p.y, p.z, 8 if total < 10000 else 16, Color("#ffd166"))
		popup("+" + CC.fmt(total), Color("#ffd166"), 12.0 if total < 10000 else 15.0)
		big_moment(0.04, 0.03, 0.0)
	if total >= 10000:
		confetti(p.x, p.y, p.z, 40)
		big_moment(0.07, 0.06, 0.35, Color("#ffd166"))
	check_goals()


const TAG_COL := {"flip": Color("#7cf3ff"), "grab": Color("#ffd166"), "grind": Color("#3ddc97"), "lip": Color("#ff9ad5"), "manual": Color("#c9a7ff")}


func tag_trick(nm: String, kind: String) -> void:
	trick_tag = {"t": 1.0, "max": 1.0, "n": Loc.T(nm), "col": TAG_COL.get(kind, Color.WHITE)}


func popup(text: String, col: Color, size := 9.0) -> void:
	# über dem Kopf und über dem Tricknamen (die Sprite-Figur ist größer)
	var up := 98.0 if view != null and view.canvas.sprites_on() else 40.0
	popups.append({"text": Loc.T(text), "x": p.x, "y": p.y, "z": p.z + up, "t": 1.4, "max": 1.4, "col": col, "size": size})


# ---------- Effekte ----------

func ring(x: float, y: float, z: float, r: float, col: Color, dur := 0.45) -> void:
	rings.append({"x": x, "y": y, "z": z, "r": r, "t": dur, "max": dur, "col": col})


func stars(x: float, y: float, z: float, n: int, col: Color) -> void:
	for i in n:
		var a := randf() * TAU
		var sp := randf_range(50, 130)
		parts.append({"x": x, "y": y, "z": z + 8, "vx": cos(a) * sp, "vy": sin(a) * sp * 0.6, "vz": randf_range(40, 140), "life": randf_range(0.45, 0.8), "max": 0.8, "col": col, "g": 220.0, "s": 3, "type": "star"})


func confetti(x: float, y: float, z: float, n: int) -> void:
	var cols := [Color("#ff6b81"), Color("#ffd166"), Color("#7cf3ff"), Color("#3ddc97"), Color("#b28dff")]
	for i in n:
		parts.append({"x": x + randf_range(-10, 10), "y": y + randf_range(-6, 6), "z": z + 20, "vx": randf_range(-90, 90), "vy": randf_range(-50, 50), "vz": randf_range(80, 220), "life": randf_range(1.0, 1.8), "max": 1.8, "col": cols[i % 5], "g": 160.0, "s": 2, "type": "conf"})


func big_moment(stop: float, zoom: float, fl: float, col := Color.WHITE) -> void:
	if not Save.d.get("flash", true):
		fl *= 0.25
	hitstop = maxf(hitstop, stop)
	zoom_kick = maxf(zoom_kick, zoom)
	if fl > flash:
		flash = fl
		flash_col = col


func toast(text: String, col := Color("#ffd166")) -> void:
	toasts.append({"text": text, "t": 3.2, "col": col})


func goal_done(g: SkateGoal) -> bool:
	match g.type:
		"score": return run.score >= g.value
		"skate": return run.letters.size() >= 5
		"items": return run.items >= 5
		"tape": return run.tape
		"combo": return run.best_combo >= g.value
		"gap": return run.gaps.has(g.tag)
		"grind": return run.grinds.has(g.tag)
		"grindtime": return run.grind_time.get(g.tag, 0.0) >= g.value
		"manual": return run.max_manual >= g.value
		"spin": return run.max_spin >= g.value
		"air": return run.max_air >= g.value
		"lip": return run.lips.has(g.tag)
		"line": return run.lines.has(g.tag)
		"clean": return int(run.get("clean", 0)) >= g.value
		"race": return run.get("race_ok", false)
		"smash": return int(run.get("smash", 0)) >= g.value
		"bull": return run.get("bull", false)
		"bell": return run.get("bell", false)
		"bumper": return int(run.get("bumpers", 0)) >= g.value
	return false


func check_goals() -> void:
	if not active or mode != "career":
		return
	var lid := level.level_id
	if not Save.d.goals.has(lid):
		Save.d.goals[lid] = {}
	for g in level.goals:
		if g and not Save.d.goals[lid].has(g.id) and goal_done(g):
			var before := Save.total_goals()
			Save.d.goals[lid][g.id] = true
			_career_unlocks(lid, before)
			Save.d.cash += g.cash
			run.cash += g.cash
			run.goals_new.append(g)
			toast("ZIEL: " + g.text + "   +" + CC.money(g.cash))
			_sig_unlock_check()
			Stats.ev("goal", lid, mode, 0, {"g": g.id})
			confetti(p.x, p.y, p.z, 30)
			big_moment(0.0, 0.0, 0.25, Color("#3ddc97"))
			p.cheer_t = 1.4
			Audio.play("goal")
			Audio.play("cash")
			Save.persist()


func main_ui_story(lid: String) -> void:
	var mn := get_tree().get_first_node_in_group("main")
	if mn and mn.ui:
		mn.ui.story_pending = lid


## Neue Crew-Mitglieder und Kapitel-Boards nach einem Ziel
func _career_unlocks(lid: String, before: int) -> void:
	var now_n := Save.total_goals()
	for i in Story.CHAR_NEED.size():
		if before < Story.CHAR_NEED[i] and now_n >= Story.CHAR_NEED[i]:
			toast(Loc.RAW + Data.CHARS[i].name + (" is now in your crew!" if Loc.lang == "en" else " ist jetzt in deiner Crew!"), Color("#7cf3ff"))
	if Save.goals_done(lid) >= level.goals.size():
		for bi in Data.BOARDS.size():
			if Data.BOARDS[bi].get("lvl", "") == lid and not Save.has_int("boards", bi):
				Save.d.boards.append(bi)
				toast(Loc.RAW + (("Chapter complete! Board “%s” unlocked" if Loc.lang == "en" else "Kapitel komplett! Board „%s“ freigeschaltet") % Loc.T(Data.BOARDS[bi].name)), Color("#ff9ff3"))


## Signature-Trick eines Crew-Mitglieds gerade freigeschaltet? Dann melden und in den Special-Slot legen.
func _sig_unlock_check() -> void:
	var tr := {}
	for q in Data.sig_tricks():
		if Save.total_goals() == int(q.need):
			tr = q
	if tr.is_empty():
		return
	var sl: Dictionary = Save.char_save(Data.ch().id).slots
	sl["special"][tr.sub] = tr.id
	toast("SIGNATURE-TRICK FREI: " + tr.n + "  (Special-Slot " + tr.sub.capitalize() + ")", Color("#ff9ff3"))
	popup("SIGNATURE!", Color("#ff9ff3"), 14.0)
	confetti(p.x, p.y, p.z, 40)
	Audio.play("special")


func check_gaps() -> void:
	for gp in geo.gaps:
		if CC.in_arr(gp.a, p.takeoff_x, p.takeoff_y) and CC.in_arr(gp.b, p.x, p.y):
			add_trick(gp.name, gp.pts, "gap")
			combo.tags[gp.name] = true
			if mode == "adv":
				Adv.on_gap(gp.name)
			var first_ever := Prog.add_unique("gap_names", level.level_id + ":" + gp.name)
			if first_ever and tut.is_empty():
				run.gaps[gp.name] = true
				var gf := Data.gaps_found(level.level_id)
				popup("NEUER GAP!", Color("#7cf3ff"), 13.0)
				toast(Loc.T("Gap entdeckt: ") + Loc.T(gp.name) + "  (%d/%d)" % [gf.x, gf.y], Color("#7cf3ff"))
				stars(p.x, p.y, p.z, 12, Color("#7cf3ff"))
				Audio.play("special", 0.5)
				if gf.y > 0 and gf.x == gf.y:
					popup("ALLE GAPS!", Color("#ffd166"), 15.0)
					confetti(p.x, p.y, p.z, 50)
					big_moment(0.07, 0.06, 0.35, Color("#7cf3ff"))
			elif not run.gaps.has(gp.name):
				run.gaps[gp.name] = true
				popup("GAP: " + gp.name, Color("#ffd166"))
			else:
				popup(Loc.T(gp.name) + "!", Color("#ffd166"))
	check_goals()


# ---------- Tricks ----------

func is_fakie() -> bool:
	return absf(CC.norm(p.hd - p.m)) > PI / 2


func want_grind() -> bool:
	return Ctl.held.grind or now - last_press.grind < Data.DF().gbuf


func special_grind_tap() -> bool:
	return special_on and now - prev_press.grind < 0.6 and now - last_press.grind < 0.35


const FLIP_DUR := {"tre": 0.46, "hard": 0.46, "shove": 0.32, "flip2": 0.5, "flip3": 0.62, "shove3": 0.55, "bodyflip": 0.5, "body": 0.45, "north": 0.45}


func try_flip() -> void:
	if p.st != "air":
		return
	if special_on and p.flip != null and not p.flip.get("special", false) and p.flip.t < 0.3 and now - prev_press.flip < 0.32:
		var sp = Data.slot_trick("special", "flip")
		if sp:
			combo.tricks.erase(p.flip.e)
			var a: String = sp.a if sp.a != "" else "under"
			p.flip = {"id": sp.id, "kind": a, "t": 0.0, "dur": 0.8 if a == "mctwist" else 0.62, "special": true, "e": add_trick(sp.n, sp.p, "flip")}
			if a == "mctwist":
				p.auto_spin = PI * 3 * (1.0 if p.hd > 0 else -1.0)
			popup(Loc.T(sp.n).to_upper() + "!", Color("#ff6b81"), 13.0)
			Prog.add("specials")
			Audio.play("special")
			ring(p.x, p.y, p.z, 40, Color("#ff6b81"))
			big_moment(0.04, 0.04, 0.3, Color("#ff6b81"))
		return
	if p.flip != null or p.grab != null:
		p.queued = {"k": "flip", "dir": Ctl.dir_key(), "t": now}
		return
	_start_flip(Ctl.dir_key())


func _start_flip(dk: String) -> void:
	var tr = Data.slot_trick("flip", dk)
	if tr == null:
		return
	var kind: String = tr.a if tr.a != "" else "flip"
	p.flip = {"id": tr.id, "kind": kind, "t": 0.0, "dur": FLIP_DUR.get(kind, 0.4), "dk": dk, "e": add_trick(("Fakie " if p.fakie_air else "") + tr.n, tr.p, "flip")}
	tag_trick(tr.n, "flip")
	Audio.play("flick")


# ---------- Wände: Wallride & Wallplant ----------

const WR_MAX := 1.15        ## längster Wallride (s)

## Wand in der Luft berührt: Grind-Taste = Wallride, Ollie kurz davor/danach = Wallplant
func _wall_contact(hx: bool, hy: bool) -> bool:
	var v := Vector2(p.vx, p.vy)
	var n := Vector2(-signf(p.vx), 0) if hx else Vector2(0, -signf(p.vy))
	if n == Vector2.ZERO:
		return false
	var vin := -v.dot(n)
	if vin < 35:
		return false
	var gq := geo.ground_at(p.x, p.y)
	var floor_h := 0.0 if gq.h >= CC.WALL else gq.h
	if p.z - floor_h < 7:
		return false
	var wq := geo.ground_at(p.x - n.x * 10, p.y - n.y * 10)
	if wq.h < p.z + 10:
		return false
	var tv := Vector2(-n.y, n.x)
	var along := v.dot(tv)
	if absf(along) < 20:
		along = Vector2(cos(p.hd), sin(p.hd)).dot(tv) * 60.0
	if now - p.air_ollie_t < 0.3:
		# Wallplant: abstoßen, Schwung nach oben
		var out := tv * along * 0.55 + n * maxf(vin * 0.75, 95.0)
		p.vx = out.x; p.vy = out.y
		p.vz = maxf(p.vz, 175.0)
		p.air_ollie_t = -9.0
		p.hd = atan2(out.y, out.x)
		add_trick("Wallplant", 300, "wall")
		Audio.play("wallhit", 0.9)
		combo.tags["wallplant"] = true
		popup("WALLPLANT", Color("#ffd166"), 10.0)
		Audio.play("pop", 1.0, 0.8)
		Audio.play("bump", 0.7)
		dust(p.x, p.y, p.z, 8)
		Ctl.rumble(0.3, 0.2, 0.12)
		return true
	if want_grind() and p.flip == null:
		var dirv := tv * signf(along)
		var spd := maxf(absf(along), maxf(vin * 0.6, 150.0))
		p.wr = {"n": n, "t": dirv, "spd": minf(spd, 330.0), "time": 0.0, "side": signf(dirv.x * n.y - dirv.y * n.x),
			"e": add_trick("Wallride", 120, "wall")}
		p.grab = null
		p.vz = maxf(p.vz, 70.0)
		p.vx = dirv.x * spd; p.vy = dirv.y * spd
		p.hd = atan2(dirv.y, dirv.x)
		combo.tags["wallride"] = true
		Audio.grind_material("concrete")
		Audio.set_grind(true)
		Audio.play("wallhit", 0.6, 1.2)
		dust(p.x, p.y, p.z, 4)
		return true
	return false


func _up_wallride(dt: float) -> void:
	var w: Dictionary = p.wr
	w.time += dt
	p.vz -= grav() * 0.32 * dt
	p.z += p.vz * dt
	p.peak = maxf(p.peak, p.z - p.z0)
	var nx: float = p.x + w.t.x * w.spd * dt
	var ny: float = p.y + w.t.y * w.spd * dt
	w.spd = maxf(90.0, w.spd - 40.0 * dt)
	w.e.pts += 240.0 * dt * w.e.f
	recalc()
	if randf() < dt * 14:
		dust(p.x - w.n.x * 3, p.y - w.n.y * 3, p.z + 4, 1)
	var gq := geo.ground_at(nx, ny)
	var floor_h := 0.0 if gq.h >= CC.WALL else gq.h
	var still_wall := geo.ground_at(nx - w.n.x * 10, ny - w.n.y * 10).h > p.z + 4
	if _blk(gq) or not still_wall or w.time > WR_MAX or p.z <= floor_h + 3:
		_wall_off(false)
		return
	p.x = nx; p.y = ny
	p.vx = w.t.x * w.spd; p.vy = w.t.y * w.spd


## Wallride beenden: mit Ollie (Wallie) oder einfach abfallen
func _wall_off(jump: bool) -> void:
	var w: Dictionary = p.wr
	p.wr = null
	Audio.set_grind(false)
	var v: Vector2 = w.t * w.spd * 0.95 + w.n * (85.0 if jump else 35.0)
	p.vx = v.x; p.vy = v.y
	if jump:
		p.vz = maxf(p.vz, 185.0)
		add_trick("Wallie", 220, "wall")
		Audio.play("pop")
		dust(p.x, p.y, p.z, 6)
	p.trick_end_t = now


## Material unter dem Skater (Rampe, Kiste oder Bodenzone) – für Geräusche
func v_len() -> float:
	return Vector2(p.vx, p.vy).length() if p.st == "air" else p.s


func surface_mat() -> String:
	var gq := geo.ground_at(p.x, p.y)
	if gq.ramp != null:
		return gq.ramp.mat
	if gq.box != null:
		return {"container": "metal", "crate": "wood", "deck": "wood", "bench": "wood", "table": "wood", "snowbox": "snow"}.get(gq.box.kind, "concrete")
	return geo.mat_at(p.x, p.y)


func _air_steer(dt: float) -> void:
	var k := Ctl.dir_vec()
	if k == Vector2.ZERO:
		return
	var v := Vector2(p.vx, p.vy)
	if p.vert_ramp:
		# an der Rampe nur seitlich treiben lassen
		var u: Vector2 = p.vert_ramp.dirv()
		var lat := k - u * k.dot(u)
		v += lat * AIR_ACC * 0.6 * dt
		p.vx = v.x; p.vy = v.y
		return
	var s0 := v.length()
	v += k * AIR_ACC * dt
	var cap := maxf(s0, 70.0)
	if v.length() > cap:
		v = v.normalized() * cap
	p.vx = v.x; p.vy = v.y


## Richtung kurz nach dem Knopf gedrückt? Dann den passenden Trick nehmen (bis 0,09 s)
func _late_dir() -> void:
	var dk := Ctl.dir_key()
	if dk == "":
		return
	var sw := Ctl.swipe_fresh()
	var win := 0.26 if sw else 0.12
	# Wisch-Geste (Touch) überschreibt auch eine schon gehaltene Joystick-Richtung
	var fdk: String = p.flip.get("dk", "x") if p.flip != null else "x"
	var gdk: String = p.grab.get("dk", "x") if p.grab != null else "x"
	if p.flip != null and not p.flip.get("special", false) and (fdk == "" or (sw and fdk != dk)) and p.flip.t < win:
		var tr = Data.slot_trick("flip", dk)
		if tr and tr.id != p.flip.id:
			combo.tricks.erase(p.flip.e)
			var kind: String = tr.a if tr.a != "" else "flip"
			p.flip = {"id": tr.id, "kind": kind, "t": p.flip.t, "dur": FLIP_DUR.get(kind, 0.4), "dk": dk, "e": add_trick(("Fakie " if p.fakie_air else "") + tr.n, tr.p, "flip")}
			tag_trick(tr.n, "flip")
			recalc()
	elif p.grab != null and not p.grab.get("special", false) and (gdk == "" or (sw and gdk != dk)) and p.grab.t < win:
		var tg = Data.slot_trick("grab", dk)
		if tg and tg.id != p.grab.id:
			combo.tricks.erase(p.grab.e)
			p.grab = {"id": tg.id, "name": tg.n, "t": p.grab.t, "dk": dk, "rate": 150 + tg.p * 0.4, "e": add_trick(tg.n, tg.p, "grab")}
			tag_trick(tg.n, "grab")
			recalc()


func try_grab() -> void:
	if p.st != "air":
		return
	if special_on and p.grab != null and not p.grab.get("special", false) and p.grab.t < 0.3 and now - prev_press.grab < 0.32:
		var sp = Data.slot_trick("special", "grab")
		if sp:
			combo.tricks.erase(p.grab.e)
			p.grab = {"id": sp.id, "name": sp.n, "t": 0.0, "special": true, "rate": sp.get("rate", 400), "e": add_trick(sp.n, sp.p, "grab")}
			popup(Loc.T(sp.n).to_upper() + "!", Color("#ff6b81"), 13.0)
			Prog.add("specials")
			Audio.play("special")
			ring(p.x, p.y, p.z, 40, Color("#ff6b81"))
			big_moment(0.04, 0.04, 0.3, Color("#ff6b81"))
		return
	if p.flip != null or p.grab != null:
		p.queued = {"k": "grab", "dir": Ctl.dir_key(), "t": now}
		return
	_start_grab(Ctl.dir_key())


func _start_grab(dk: String) -> void:
	var tr = Data.slot_trick("grab", dk)
	if tr == null:
		return
	p.grab = {"id": tr.id, "name": tr.n, "t": 0.0, "dk": dk, "rate": 150 + tr.p * 0.4, "e": add_trick(tr.n, tr.p, "grab")}
	tag_trick(tr.n, "grab")
	Audio.play("whoosh", 0.3, 1.3)


## Beim Absprung (Ollie, Rampe, Kante): auf dem Boden vorgemerkten Trick ausführen, gehaltenen Grab starten
func _launch_tricks(win: float) -> void:
	var qd = p.queued
	p.queued = null
	if p.st != "air":
		return
	if qd != null and qd.get("ground", false) and (now - qd.t < win or (Ctl.held.ollie and now - qd.t < 1.0)):
		if qd.k == "flip": _start_flip(qd.dir if qd.dir != "" else Ctl.dir_key())
		else: _start_grab(qd.dir if qd.dir != "" else Ctl.dir_key())
	elif Ctl.held.grab:
		try_grab()


## Zeit bis zum Aufsetzen (Boden unter der Flugbahn, grob)
func _air_left() -> float:
	var g := grav()
	var gq := geo.ground_at(p.x + p.vx * 0.1, p.y + p.vy * 0.1)
	var tz := maxf(0.0, p.z - (0.0 if gq.h >= CC.WALL else gq.h))
	return (p.vz + sqrt(maxf(0.0, p.vz * p.vz + 2.0 * g * tz))) / g


## Vorgemerkten Trick direkt anhängen (Kickflip → Heelflip in einem Sprung), wenn noch Zeit in der Luft ist
func _chain() -> void:
	var qd = p.queued
	p.queued = null
	if qd == null or qd.get("ground", false) or now - qd.t > 0.5 or p.st != "air":
		return
	if _air_left() < 0.24:
		return
	if qd.k == "flip": _start_flip(qd.dir if qd.dir != "" else Ctl.dir_key())
	else: _start_grab(qd.dir if qd.dir != "" else Ctl.dir_key())


# ---------- Physik ----------

func cur_vel() -> Vector2:
	if p.st == "ground" or p.st == "manual":
		return Vector2(cos(p.m) * p.s, sin(p.m) * p.s)
	if p.st == "grind":
		var r: LevelGeo.Grind = p.gr.r
		return Vector2(r.ux * p.gr.sgn * p.gr.spd, r.uy * p.gr.sgn * p.gr.spd)
	return Vector2(p.vx, p.vy)


func takeoff(vz: float, vx: float, vy: float) -> void:
	if p.st == "ground" and p.land_win > 0:
		bank_combo()
	if p.st == "grind":
		Audio.set_grind(false)
	p.fakie_air = is_fakie() if (p.st == "ground" or p.st == "manual") else false
	p.coy_charge = p.charge
	p.st = "air"; p.vz = vz; p.vx = vx; p.vy = vy; p.takeoff_x = p.x; p.takeoff_y = p.y; p.z0 = p.z; p.peak = 0
	p.spin = 0; p.auto_spin = 0; p.flip = null; p.grab = null; p.vert_ramp = null; p.land_win = 0; p.man = null; p.gr = null; p.lip = null; p.charge = 0; p.air_at = now
	p.wr = null
	p.popped = false


## Sichtbaren Sprung an eine neue Stelle ausgleichen: die Figur gleitet in rund 0,1 s hinüber (nur Darstellung)
func _glide(x: float, y: float, z: float) -> void:
	var d := Vector2(p.x - x, (p.y - p.z) - (y - z))
	if d.length() < 40.0:
		vis_off += d


func place_on_ramp(r: LevelGeo.Ramp, t: float) -> void:
	var ox := p.x
	var oy := p.y
	var oz := p.z
	if r.dir == "W": p.x = r.x + r.w * (1 - t)
	elif r.dir == "E": p.x = r.x + r.w * t
	elif r.dir == "S": p.y = r.y + r.h * t
	else: p.y = r.y + r.h * (1 - t)
	p.z = r.height_at(t)
	vis_off += Vector2(ox - p.x, (oy - oz) - (p.y - p.z)).limit_length(26.0)


func vert_launch(r: LevelGeo.Ramp, bonus: float) -> void:
	var u := r.dirv()
	var vx := cos(p.m) * p.s
	var vy := sin(p.m) * p.s
	var dot := vx * u.x + vy * u.y
	var into := maxf(0, dot)
	var tx := vx - dot * u.x
	var ty := vy - dot * u.y
	place_on_ramp(r, 0.985)
	if want_grind() and Vector2(tx, ty).length() < 70 and bonus == 0:
		start_lip(r)
		return
	var z := p.z
	takeoff(into * PS.vertMul + bonus, tx, ty)
	p.vert_ramp = r
	p.z0 = r.H
	p.z = z
	_launch_tricks(0.9)


func ollie() -> void:
	if p.st == "lip":
		drop_in()
		return
	var vx := 0.0
	var vy := 0.0
	var extra := 0.0
	if p.st == "grind":
		var r: LevelGeo.Grind = p.gr.r
		var k := Ctl.dir_vec()
		vx = r.ux * p.gr.sgn * p.gr.spd + k.x * 55
		vy = r.uy * p.gr.sgn * p.gr.spd + k.y * 55
	else:
		vx = cos(p.m) * p.s
		vy = sin(p.m) * p.s
		var gn := geo.ground_at(p.x, p.y)
		if gn.ramp:
			var sa := geo.slope_along(gn.ramp, p.x, p.y, p.m)
			if gn.ramp.vert and sa > 0 and gn.ramp.t_at(p.x, p.y) > 0.6:
				vert_launch(gn.ramp, 30 + 18 * p.charge)
				Audio.play("pop")
				return
			extra = minf(40, maxf(0, sa) * p.s * 0.8)
	takeoff(PS.ollie + PS.ollieC * p.charge + extra, vx, vy)
	p.popped = true
	if not tut.is_empty():
		tut.flag["ollie"] = true
	Audio.play("pop")
	dust(p.x, p.y, p.z, 6)
	_launch_tricks(0.25)


func start_lip(r: LevelGeo.Ramp) -> void:
	if p.st == "ground" and p.land_win > 0:
		bank_combo()
	if p.st == "air":
		award_air()
	var u := r.dirv()
	place_on_ramp(r, 0.985)
	var sp = Data.slot_trick("special", "lip") if special_grind_tap() else null
	var tr = sp if sp else Data.slot_trick("lip", Ctl.dir_key())
	if tr == null:
		tr = Data.TRICKS.rocktofakie
	if sp:
		popup(Loc.T(sp.n).to_upper() + "!", Color("#ff6b81"), 13.0)
		Prog.add("specials")
		Audio.play("special")
		big_moment(0.04, 0.04, 0.3, Color("#ff6b81"))
	p.st = "lip"; p.vx = 0; p.vy = 0; p.vz = 0; p.flip = null; p.grab = null; p.vert_ramp = null
	p.lip = {"id": tr.id, "r": r, "t": 0.0, "fakie": tr.get("fk", 0) == 1, "e": add_trick(tr.n, tr.p, "lip"), "ang": atan2(u.y, u.x)}
	if sp == null:
		tag_trick(tr.n, "lip")
	p.hd = atan2(u.y, u.x)
	p.bal = randf_range(-0.1, 0.1); p.bal_v = randf_range(-0.3, 0.3); p.wind = 0
	run.lips[r.tag if r.tag != "" else "*"] = true
	combo.tags[r.tag if r.tag != "" else "*"] = true
	check_goals()
	Audio.play("land", 0.4)


func drop_in() -> void:
	var r: LevelGeo.Ramp = p.lip.r
	var u := r.dirv()
	place_on_ramp(r, 0.93)
	p.st = "ground"; p.m = atan2(-u.y, -u.x); p.s = 95
	p.hd = p.m + PI if p.lip.fakie else p.m
	p.lip = null
	Audio.play("land", 0.5)
	dust(p.x, p.y, p.z, 4)
	if p.man_buf != null and now - p.man_buf.t < 0.4:
		start_manual(p.man_buf.nose)
		return
	if not combo.tricks.is_empty():
		p.land_win = 0.15


func start_grind(r: LevelGeo.Grind) -> void:
	award_air()
	var sp = Data.slot_trick("special", "grind") if special_grind_tap() else null
	var tr = sp if sp else Data.slot_trick("grind", Ctl.dir_key())
	if tr == null:
		tr = Data.TRICKS.fiftyfifty
	if sp:
		popup(Loc.T(sp.n).to_upper() + "!", Color("#ff6b81"), 13.0)
		Prog.add("specials")
		Audio.play("special")
		big_moment(0.04, 0.04, 0.3, Color("#ff6b81"))
	if sp == null:
		tag_trick(tr.n, "grind")
	var perp: bool = tr.get("perp", 0) == 1
	var vd := p.vx * r.ux + p.vy * r.uy
	var sgn := signf(vd)
	if absf(vd) < 20:
		sgn = signf(cos(p.hd) * r.ux + sin(p.hd) * r.uy)
		if sgn == 0: sgn = 1
	var tt := clampf((p.x - r.x1) * r.ux + (p.y - r.y1) * r.uy, 0, r.len)
	p.st = "grind"; p.flip = null; p.grab = null; p.vert_ramp = null
	p.gr = {"id": tr.id, "r": r, "sgn": sgn, "t": tt, "spd": maxf(absf(vd), 95), "T": 0.0, "rate": tr.get("rate", 150), "e": add_trick(tr.n, tr.p, "grind"),
		"bang": atan2(r.uy * sgn, r.ux * sgn) + (PI / 2 if perp else 0.0)}
	p.hd = atan2(r.uy * sgn, r.ux * sgn)
	_glide(r.x1 + r.ux * tt, r.y1 + r.uy * tt, r.hat(tt))
	p.x = r.x1 + r.ux * tt; p.y = r.y1 + r.uy * tt; p.z = r.hat(tt); p.vz = 0
	Audio.grind_material(_grind_mat(r))
	Ctl.rumble(0.25, 0.0, 0.08)
	p.bal = randf_range(-0.1, 0.1); p.bal_v = randf_range(-0.3, 0.3); p.wind = 0
	run.grinds[r.tag] = true
	combo.tags[r.tag] = true
	if ev.get("kind", "") == "gold" and ev.g == r:
		add_trick("Gold-Kante", 1500, "gold")
		Prog.add("golds")
		big_moment(0.12, 0.14, 0.6, Color(1, 0.85, 0.3))
		confetti(p.x, p.y, p.z, 30)
		popup("GOLD-KANTE!", Color("#ffd166"), 14.0)
		ev = {}
		ev_next = randf_range(28, 42)
	if rule == "graffiti" and not tags.has(r.obj):
		tags[r.obj] = true
		run.score += 500
		popup("GETAGGT! +500", Color("#ff4fd8"), 11.0)
		ring(p.x, p.y, p.z, 26, Color("#ff4fd8"), 0.5)
		Audio.play("collect", 0.7)
	check_gaps()
	Audio.play("land", 0.4)
	Audio.set_grind(true)


func _grind_mat(r: LevelGeo.Grind) -> String:
	if r.kind == "rail":
		if r.look == "hubba": return "concrete"
		if r.look in ["log", "board"]: return "wood"
		return "metal"
	if r.kind == "coping": return "metal"
	var gq := geo.ground_at(r.x1 + r.ux * 2 + r.uy * 3, r.y1 + r.uy * 2 - r.ux * 3)
	if gq.box and gq.box.kind in ["bench", "table", "deck", "crate", "cabin"]: return "wood"
	return "concrete"


## Lande-Klang nach Untergrund
func _land_pitch() -> float:
	var m := geo.mat_at(p.x, p.y)
	var gq := geo.ground_at(p.x, p.y)
	if gq.ramp:
		if gq.ramp.mat != "":
			m = gq.ramp.mat
	match m:
		"wood", "planks": return 0.82
		"metal", "steel": return 1.22
		"grass", "snow": return 0.7
	return 1.0


func start_manual(nose: bool) -> void:
	p.st = "manual"
	p.man = {"nose": nose, "t": 0.0, "e": add_trick("Nose Manual" if nose else "Manual", 120 if nose else 100, "manual")}
	tag_trick("Nose Manual" if nose else "Manual", "manual")
	combo.tags["manual"] = true
	p.man_buf = null
	p.bal = randf_range(-0.1, 0.1); p.bal_v = randf_range(-0.3, 0.3); p.wind = 0; p.land_win = 0


func manual_req(nose: bool) -> void:
	if p.st == "ground":
		start_manual(nose)
	elif p.st == "air":
		p.man_buf = {"t": now, "nose": nose}


func balance(dt: float, input: float, t: float, K: float) -> bool:
	var d := (1 + t * 0.3) * K
	if randf() < dt * 1.5:
		p.wind = (randf() - 0.5) * 2.4 * d
	p.bal_v += (p.bal * 2.6 * d + p.wind) * dt + input * 6 * dt
	p.bal_v *= 1 - 0.8 * dt
	var was := absf(p.bal)
	p.bal += p.bal_v * dt
	if was <= 0.72 and absf(p.bal) > 0.72:
		Audio.play("ui", 0.5, 0.7)
		Ctl.rumble(0.25, 0.0, 0.08)
	if absf(p.bal) >= 1:
		bail()
		return false
	return true


func award_air() -> void:
	var deg := int(round(absf(p.spin) / PI)) * 180
	if deg >= 180:
		add_trick(("FS " if p.spin > 0 else "BS ") + str(deg), deg / 180.0 * 150 * (1.5 if deg >= 540 else 1.0), "spin")
		if deg >= 360:
			popup(str(deg) + "!", Color("#7cf3ff"))
		p.last_spin = deg
	else:
		p.last_spin = 0
	p.spin = 0


func bail() -> void:
	if p.st != "bail":
		run.bails = int(run.get("bails", 0)) + 1
	if mode == "adv" and p.st != "bail":
		Adv.on_bail(v_len() > 170)
	p.wr = null
	Audio.set_grind(false)
	Audio.play(["bail", "bail2", "bail3"][randi() % 3])
	var lost: int = int(round(combo.base)) * combo.tricks.size()
	if rule == "combo" and lost > 0:
		_combo_over = true
	last_combo = {"text": "BAIL!", "sub": (CC.fmt(lost) + " Punkte verloren") if lost else "", "t": 2.0, "bad": true, "tricks": []}
	combo = {"tricks": [], "base": 0.0, "tags": {}}
	if not mods.has("special"):
		special_on = false
		spec = 0
	var v := cur_vel()
	p.vx = v.x * 0.6; p.vy = v.y * 0.6
	p.vdir = v.angle() if v.length() > 12 else p.hd
	if p.st != "air":
		p.vz = 0
	p.board = {"x": p.x, "y": p.y, "z": p.z, "vx": v.x * 1.1, "vy": v.y * 1.1, "vz": 90.0, "rot": p.hd, "vr": 12.0}
	stars(p.x, p.y, p.z, 6, Color("#ffd166"))
	big_moment(0.07, 0.0, 0.0)
	Prog.add("bails")
	Ctl.rumble(0.6, 0.9, 0.35)
	p.bail_hard = v.length() > 170 or p.st == "air" and p.z - geo.ground_at(p.x, p.y).h > 30
	# vorwärts, wenn man in Fahrtrichtung fällt; seitlich bei schiefen Landungen
	var side := absf(CC.norm(p.hd - atan2(v.y, v.x))) > 0.9 and absf(CC.norm(p.hd - atan2(v.y, v.x))) < 2.2
	p.bail_k = (2 + randi() % 2) if side else (0 if randf() < 0.65 else 1)
	p.st = "bail"; p.bail_t = BAIL_T; p.flip = null; p.grab = null; p.gr = null; p.lip = null; p.man = null; p.land_win = 0; p.vert_ramp = null
	shake = 0.3


const BAIL_T := 1.5


func recover() -> void:
	if p.hazard:
		p.x = p.resp_x; p.y = p.resp_y; p.hazard = false
	p.x = clampf(p.x, 20, geo.W - 20)
	p.y = clampf(p.y, 20, geo.H - 20)
	var gn := geo.ground_at(p.x, p.y)
	if gn.h >= CC.WALL:
		p.x = p.resp_x; p.y = p.resp_y
		gn = geo.ground_at(p.x, p.y)
	p.z = 0.0 if gn.h >= CC.WALL else gn.h
	p.st = "ground"; p.s = 0; p.board = null; p.crouch = 0; p.charge = 0; p.hd = p.m; p.safe_x = p.x; p.safe_y = p.y


func hazard_hit(mat: String) -> void:
	if mat == "water":
		Audio.play("splash")
	burst(p.x, p.y, p.z, Color("#ff8c2a") if mat == "lava" else (Color("#9fd6ff") if mat == "water" else Color("#555577")))
	p.hazard = true
	bail()
	last_combo.text = "PLATSCH!" if mat == "water" else ("AUTSCH!" if mat == "lava" else "ABSTURZ!")


func land(gn: LevelGeo.Ground) -> void:
	var vx := p.vx
	var vy := p.vy
	var pump := false
	if gn.ramp:
		var r := gn.ramp
		var t := clampf(r.t_at(p.x, p.y), 0, 1)
		var sl := r.slope(t)
		var u := r.dirv()
		var conv: float = absf(p.vz) * clampf(sl / 1.6, 0, 1) / PS.vertMul
		if p.vert_ramp == r:
			conv = minf(PS.pumpCap, conv * 1.06)
			pump = true
		vx -= u.x * conv
		vy -= u.y * conv
	var sp := Vector2(vx, vy).length()
	var m := 0.0
	if sp > 8:
		m = atan2(vy, vx)
	elif gn.ramp:
		var u2 := gn.ramp.dirv()
		m = atan2(-u2.y, -u2.x)
	else:
		m = p.hd
	if int(Save.d.diff) == 0 and p.flip == null:
		var a := CC.norm(p.hd - m)
		var b := CC.norm(p.hd - m - PI)
		if absf(a) < 1.2 and absf(a) > 0.1: p.hd = m
		elif absf(b) < 1.2 and absf(b) > 0.1: p.hd = m + PI
	var d := absf(CC.norm(p.hd - m))
	var tol: float = PS.landTol
	p.z = gn.h
	if (sp > 8 and d > tol and d < PI - tol) or (Data.DF().flipBail and p.flip != null and p.flip.t < p.flip.dur * 0.8):
		p.m = m; p.s = sp
		bail()
		return
	var mat := geo.mat_at(p.x, p.y)
	if CC.HAZ.has(mat) and gn.h < 2:
		p.m = m; p.s = sp
		hazard_hit(mat)
		return
	var impact := -p.vz
	p.land_imp = impact
	# Wackelige Landung: Brett nicht ganz gerade aufgesetzt → Tempo und Combo-Punkte weg, Skater rudert
	var sketchy := sp > 8 and int(Save.d.diff) > 0 and d > tol * 0.5 and d < PI - tol * 0.5
	award_air()
	# Perfekte Landung: Trick erst kurz vor dem Aufsetzen beendet und gerade gelandet
	var late := now - p.trick_end_t
	if p.trick_end_t >= p.air_at and late < 0.3 and (d < 0.32 or d > PI - 0.32):
		add_trick("Perfekte Landung", 150, "bonus")
		Prog.add("perfects")
		sp += 45
		popup("PERFEKT!", Color("#7cf3ff"), 13.0)
		ring(p.x, p.y, gn.h, 30, Color("#7cf3ff"), 0.5)
		stars(p.x, p.y, gn.h, 10, Color("#7cf3ff"))
		big_moment(0.05, 0.04, 0.18, Color("#7cf3ff"))
		Audio.play("collect", 0.6)
	elif sketchy:
		p.sketch_t = 0.55
		sp *= 0.72
		if not combo.tricks.is_empty():
			combo.base *= 0.75
			popup("WACKELIG  −25%", Color("#ffae4a"), 10.0)
		else:
			popup("WACKELIG", Color("#ffae4a"), 9.0)
		Audio.play("wallhit", 0.45, 0.8)
		Prog.add("sketchy")
	if impact > 230:
		ring(p.x, p.y, gn.h, 18 + minf(24, impact / 25), Color(1, 1, 1, 0.8), 0.35)
		shake = maxf(shake, minf(0.25, impact / 1400))
	if impact > 330:
		# große Landung: kurzer Stopp, mehr Staub, auf Metall Funken
		big_moment(0.0, 0.02, 0.0)
		dust(p.x, p.y, gn.h, 10)
		if Audio.surf(surface_mat()) == "metal":
			for i in 8:
				spark(p.x, p.y, gn.h, randf_range(-1, 1), randf_range(-1, 1))
	check_gaps()
	if p.last_spin:
		run.max_spin = maxi(run.max_spin, p.last_spin)
	run.max_air = maxf(run.max_air, p.peak)
	p.m = m; p.s = sp; p.vz = 0; p.st = "ground"; p.vert_ramp = null; p.flip = null; p.grab = null; p.land_t = 0.12
	p.queued = null; p.fakie_t = 0.0
	p.hd = m + PI if d > PI / 2 else m
	Audio.play("land", 0.7 if pump else 1.0, _land_pitch() * randf_range(0.95, 1.05))
	var sk := Audio.surf(surface_mat())
	if sk == "wood": Audio.play("land_wood", 0.75, randf_range(0.92, 1.08))
	elif sk == "metal": Audio.play("land_metal", 0.55, randf_range(0.92, 1.08))
	Ctl.rumble(clampf(impact / 600.0, 0.1, 0.6), clampf((impact - 200.0) / 600.0, 0.0, 0.7), 0.12)
	dust(p.x, p.y, p.z, 7)
	if p.man_buf != null and now - p.man_buf.t < Data.DF().manWin + 0.1:
		start_manual(p.man_buf.nose)
		return
	p.man_buf = null
	if not combo.tricks.is_empty():
		p.land_win = 0.15
	check_goals()
	if now - p.pop_buf < 0.2 and p.st == "ground" and active:
		p.pop_buf = -9.0
		ollie()


func up_ground(dt: float, manual: bool) -> void:
	var gnow := geo.ground_at(p.x, p.y)
	var mat := geo.mat_at(p.x, p.y)
	if mods.has("ice") and not CC.HAZ.has(mat):
		mat = "ice"
	var fr: float = CC.FRIC.get(mat, 1.0)
	var ice := mat == "ice"
	var max_s: float = PS.maxPush * (1.1 if special_on else 1.0)
	var D := Data.DF()
	p.pushing = false
	if not manual:
		var dv := Ctl.dir_vec()
		if dv != Vector2.ZERO:
			var want := atan2(dv.y, dv.x)
			var diff := CC.norm(want - p.m)
			if p.s < 30:
				# (fast) im Stand: Fahrtrichtung sofort, der Körper dreht sich schnell hinterher (Kickturn)
				p.m = want
				p.fakie_t = 1.0
				if p.s < max_s:
					p.s = minf(max_s, p.s + (60.0 if ice else float(D.acc)) * dt)
					p.pushing = true
			else:
				# Lenken: Drehgeschwindigkeit baut sich in Sekundenbruchteilen auf und läuft vor dem Ziel sanft aus.
				# schnell = etwas weitere Kurven, langsam = enger; Kehrtwende = kräftiger Slide-Carve, bremst nur leicht
				var k := clampf(p.s / max_s, 0.0, 1.2)
				var back := absf(diff) > 2.3
				var top := 1.6 if ice else float(D.turn) * (1.45 if back else lerpf(1.6, 1.15, k))
				if absf(diff) > 2.9 and absf(p.tw) > 0.4:
					diff = absf(diff) * signf(p.tw)        # fast genau rückwärts: Drehrichtung beibehalten statt zu zittern
				var want_tw := clampf(diff * 15.0, -top, top)
				p.tw = move_toward(p.tw, want_tw, (12.0 if ice else 75.0) * dt)
				var stp: float = p.tw * dt
				p.m += stp if absf(stp) < absf(diff) else diff
				if back:
					p.s = maxf(0, p.s - (60.0 if ice else 80.0) * dt)
					if p.s > 80 and randf() < 0.35:
						dust(p.x, p.y, p.z, 1)
				elif p.s < max_s:
					# Schub auch in der Kurve, je gerader desto mehr
					var grip := clampf(cos(diff) * 1.15, 0.0, 1.0)
					if grip > 0.0:
						p.s = minf(max_s, p.s + (60.0 if ice else float(D.acc)) * grip * dt)
						p.pushing = true
		if dv == Vector2.ZERO or p.s < 30:
			p.tw = move_toward(p.tw, 0.0, 60.0 * dt)
		if Ctl.held.ollie:
			p.charge = minf(1, p.charge + dt * CHARGE_RATE)
		var tc := (0.4 + 0.6 * p.charge) if Ctl.held.ollie else 0.0
		p.crouch += (tc - p.crouch) * minf(1, dt * 14)
	elif Ctl.held.ollie:
		p.charge = minf(1, p.charge + dt * CHARGE_RATE)
	if p.s > max_s:
		p.s -= 35 * dt
	else:
		p.s = maxf(0, p.s - (0.0 if p.pushing else (8.0 if manual else 14.0) * fr) * dt)
	if mat.begins_with("conv"):
		var cd: Vector2 = {"convE": Vector2(1, 0), "convW": Vector2(-1, 0), "convN": Vector2(0, -1), "convS": Vector2(0, 1)}.get(mat, Vector2.ZERO)
		var vx := cos(p.m) * p.s + 70 * dt * 8 * cd.x
		var vy := sin(p.m) * p.s + 70 * dt * 8 * cd.y
		p.s = Vector2(vx, vy).length()
		if p.s > 1:
			p.m = atan2(vy, vx)
	if gnow.ramp:
		var r := gnow.ramp
		var t := clampf(r.t_at(p.x, p.y), 0, 1)
		var sl := r.slope(t)
		var u := r.dirv()
		var ax := -CC.GR * sl * u.x
		var ay := -CC.GR * sl * u.y
		var cm := cos(p.m)
		var sm := sin(p.m)
		if p.s < 4 and sl > 0.05:
			p.m = atan2(ay, ax)
			p.s = 4
		else:
			p.s += (ax * cm + ay * sm) * dt
			if p.s > 15:
				p.m += (-ax * sm + ay * cm) / p.s * dt
		if p.s < 0:
			p.s = -p.s
			p.m += PI
	if is_fakie() and not manual:
		p.fakie_t += dt
		if p.fakie_t > 0.2:
			# Revert: in einer kurzen Drehung wieder vorwärts fahren
			var dr := CC.norm(p.m - p.hd)
			p.hd += signf(dr) * minf(absf(dr), 11.0 * dt)
			if not is_fakie():
				p.fakie_t = 0.0
				if p.land_win > 0 and not combo.tricks.is_empty():
					add_trick("Revert", 100, "bonus")
					p.land_win = maxf(p.land_win, 0.45)
	else:
		p.fakie_t = 0.0
		var tgt := p.m + PI if is_fakie() else p.m
		p.hd += CC.norm(tgt - p.hd) * minf(1, dt * 14)
	var cm2 := cos(p.m)
	var sm2 := sin(p.m)
	var nx := p.x + cm2 * p.s * dt
	var ny := p.y + sm2 * p.s * dt
	if gnow.ramp and gnow.ramp.vert:
		var r2 := gnow.ramp
		if r2.in_lat(nx, ny) and r2.t_at(nx, ny) >= 1:
			vert_launch(r2, 0)
			return
	var gn := geo.ground_at(nx, ny)
	if gn.h > p.z + 5:
		var v0 := Vector2(cm2, sm2) * p.s
		var v1 := v0
		if geo.ground_at(nx, p.y).h > p.z + 5:
			v1.x = 0; nx = p.x
		if geo.ground_at(p.x, ny).h > p.z + 5:
			v1.y = 0; ny = p.y
		var share := v1.length() / maxf(p.s, 1.0)       # Anteil der Bewegung an der Wand entlang
		if share > 0.34:
			# schräg getroffen: an der Wand entlanggleiten und das meiste Tempo behalten
			if p.s > 150 and share < 0.8:
				Audio.play("bump", 0.5)
			p.s *= lerpf(share, 1.0, 0.72)
			p.m = v1.angle()
		else:
			if p.s > 110:
				Audio.play("bump")
			v1 = v0 * -0.22 if v1 == Vector2.ZERO else Vector2(v1.x if v1.x != 0 else -v0.x * 0.22, v1.y if v1.y != 0 else -v0.y * 0.22)
			p.s = v1.length()
			if p.s > 1:
				p.m = v1.angle()
		gn = geo.ground_at(nx, ny)
		if gn.h > p.z + 5:
			nx = p.x; ny = p.y; gn = gnow
	var along := geo.slope_along(gnow.ramp, p.x, p.y, p.m) if gnow.ramp else 0.0
	p.x = nx; p.y = ny
	if gn.h < p.z - 3:
		takeoff(p.s * along * 2.2 if along > 0 else 0.0, cos(p.m) * p.s, sin(p.m) * p.s)
		_launch_tricks(0.6 if along > 0 else 0.3)
		return
	p.z = gn.h
	var m2 := geo.mat_at(p.x, p.y)
	if CC.HAZ.has(m2) and p.z < 2:
		hazard_hit(m2)


func _blk(g: LevelGeo.Ground) -> bool:
	return g.h >= CC.WALL or (g.box != null and g.h > p.z + 5)


func up_air(dt: float) -> void:
	if p.wr != null:
		_up_wallride(dt)
		return
	var pz := p.z
	p.vz -= grav() * dt
	p.z += p.vz * dt
	p.peak = maxf(p.peak, p.z - p.z0)
	var nx := p.x + p.vx * dt
	var ny := p.y + p.vy * dt
	if p.vert_ramp:
		var r := p.vert_ramp
		if r.in_lat(nx, ny):
			if r.t_at(nx, ny) > 0.985:
				if r.dir == "W": nx = r.x + r.w * 0.015
				elif r.dir == "E": nx = r.x + r.w * 0.985
				elif r.dir == "S": ny = r.y + r.h * 0.985
				else: ny = r.y + r.h * 0.015
		else:
			p.vert_ramp = null
	if _blk(geo.ground_at(nx, ny)):
		var hx := _blk(geo.ground_at(nx, p.y))
		var hy := _blk(geo.ground_at(p.x, ny))
		if (hx or hy) and _wall_contact(hx, hy):
			return
		if hx:
			nx = p.x; p.vx = 0
		if hy:
			ny = p.y; p.vy = 0
		if _blk(geo.ground_at(nx, ny)):
			nx = p.x; ny = p.y
	p.x = nx; p.y = ny
	# Drehen mit eigenen Tasten (Q/E, LB/RB, LT/RT), Richtungstasten lenken in der Luft
	var sp := (1 if Ctl.held.get("spinr", false) else 0) - (1 if Ctl.held.get("spinl", false) else 0)
	_air_steer(dt)
	if p.auto_spin != 0:
		var a := signf(p.auto_spin) * minf(absf(p.auto_spin), 9 * dt)
		p.hd += a; p.spin += a; p.auto_spin -= a
		if absf(p.auto_spin) < 1e-3:
			p.auto_spin = 0
	elif sp != 0:
		var a2: float = sp * PS.spin * dt
		var half0 := int(absf(p.spin) / PI)
		p.hd += a2; p.spin += a2
		if int(absf(p.spin) / PI) > half0 or absf(p.spin) < absf(a2) * 1.5:
			Audio.play("whoosh", 0.45, 0.9 + 0.12 * half0)
	else:
		var T = null
		if p.vert_ramp:
			var u := p.vert_ramp.dirv()
			T = atan2(-u.y, -u.x)
		elif Vector2(p.vx, p.vy).length() > 15:
			T = atan2(p.vy, p.vx)
		if T != null:
			var d := CC.norm(p.hd - T)
			var d2 := CC.norm(p.hd - T - PI)
			var dd := d if absf(d) < absf(d2) else d2
			var easy := int(Save.d.diff) <= 1
			if absf(dd) < (1.6 if easy else 1.05):
				# losgelassene Drehung läuft von selbst bis zur nächsten geraden Landung weiter
				var fix := clampf(dd * (11.0 if easy else 7.0), -9.0, 9.0) * dt
				p.hd -= fix
				if p.spin != 0:
					p.spin -= fix
	p.crouch += ((1.0 if p.grab != null else 0.55) - p.crouch) * minf(1, dt * 10)
	if p.flip != null or p.grab != null:
		_late_dir()
	if p.flip != null:
		var fast := 1.0
		if int(Save.d.diff) <= 1 and p.vz < 0:
			var rest := _air_left()
			fast = clampf((float(p.flip.dur) - p.flip.t) / maxf(rest - 0.03, 0.02), 1.0, 2.4 if int(Save.d.diff) == 0 else 1.7)
		p.flip.t += dt * fast
		if p.flip.t >= p.flip.dur:
			p.flip = null
			p.trick_end_t = now
			_chain()
	if p.grab != null:
		if Ctl.held.grab:
			p.grab.t += dt
			p.grab.e.pts += p.grab.rate * p.grab.e.f * dt
			recalc()
		else:
			p.grab = null
			p.trick_end_t = now
			_chain()
	if p.vz < 0 and want_grind():
		if p.vert_ramp and pz >= p.vert_ramp.H and p.z <= p.vert_ramp.H + 2 and Vector2(p.vx, p.vy).length() < 60:
			start_lip(p.vert_ramp)
			return
		var best: LevelGeo.Grind = null
		var bd: float = Data.DF().snap
		for r in geo.grinds:
			var tt := (p.x - r.x1) * r.ux + (p.y - r.y1) * r.uy
			if tt < -2 or tt > r.len + 2:
				continue
			var rh := r.hat(tt)
			if not (p.z <= rh + 12 and pz >= rh - 1):
				continue
			var dd2 := absf((p.x - r.x1) * r.uy - (p.y - r.y1) * r.ux)
			if dd2 < bd:
				bd = dd2
				best = r
		if best:
			start_grind(best)
			return
	var g2 := geo.ground_at(p.x, p.y)
	if g2.h < CC.WALL and p.z <= g2.h and (p.vz <= 0 or p.z < g2.h - 1):
		land(g2)


func up_grind(dt: float) -> void:
	var gr: Dictionary = p.gr
	var r: LevelGeo.Grind = gr.r
	gr.t += gr.sgn * gr.spd * dt
	# schräge Rail: bergab schneller, bergauf langsamer
	var dz: float = 0.0 if r.h2 < 0 else (r.h2 - r.h) / r.len * gr.sgn
	gr.spd = clampf(gr.spd - 8 * dt - dz * grav() * 0.85 * dt, 80, 520)
	# Rail-Ende: an eine anschließende Rail übergeben (Kurven, Rutschen), sonst abspringen
	if gr.t < 0 or gr.t > r.len:
		var nxt := _grind_next(r, gr.sgn)
		if not nxt.is_empty():
			var nr: LevelGeo.Grind = nxt.r
			gr.t = nxt.t + nxt.sgn * absf(gr.t - (r.len if gr.t > r.len else 0.0))
			gr.sgn = nxt.sgn; gr.r = nr; r = nr
			gr.bang = atan2(r.uy * gr.sgn, r.ux * gr.sgn) + (gr.bang - p.hd)
			p.hd = atan2(r.uy * gr.sgn, r.ux * gr.sgn)
			run.grinds[r.tag] = true
			combo.tags[r.tag] = true
	gr.T += dt
	gr.e.pts += gr.rate * gr.e.f * dt
	recalc()
	run.grind_time[r.tag] = maxf(run.grind_time.get(r.tag, 0.0), gr.T)
	if mode == "adv":
		Adv.on_grind(r.tag, dt)
	run.grind_total = run.get("grind_total", 0.0) + dt
	run.max_grind = maxf(run.get("max_grind", 0.0), gr.T)
	if gr.T > 1 and randf() < dt * 2:
		check_goals()
	p.x = r.x1 + r.ux * clampf(gr.t, 0, r.len)
	p.y = r.y1 + r.uy * clampf(gr.t, 0, r.len)
	p.z = r.hat(gr.t)
	if Ctl.held.ollie:
		p.charge = minf(1, p.charge + dt * CHARGE_RATE)
	p.crouch += (((0.5 + 0.5 * p.charge) if Ctl.held.ollie else 0.3) - p.crouch) * minf(1, dt * 12)
	if randf() < 0.5:
		spark(p.x - r.ux * gr.sgn * 6, p.y - r.uy * gr.sgn * 6, p.z, -r.ux * gr.sgn, -r.uy * gr.sgn)
	if not balance(dt, (1.0 if Ctl.held.right else 0.0) - (1.0 if Ctl.held.left else 0.0), gr.T, PS.railK):
		return
	if gr.t < 0 or gr.t > r.len:
		takeoff(40, r.ux * gr.sgn * gr.spd, r.uy * gr.sgn * gr.spd)


## Anschluss-Rail am Ende von r (Fahrtrichtung sgn): gleiche Stelle, gleiche Höhe, Knick < 55°
func _grind_next(r: LevelGeo.Grind, sgn: float) -> Dictionary:
	if r.kind != "rail":
		return {}
	var ex := r.x2 if sgn > 0 else r.x1
	var ey := r.y2 if sgn > 0 else r.y1
	var ez := r.hat(r.len if sgn > 0 else 0.0)
	var ux := r.ux * sgn
	var uy := r.uy * sgn
	for g in geo.grinds_in(ex - 4, ey - 4, ex + 4, ey + 4):
		if g == r or g.kind != "rail":
			continue
		for e in [[g.x1, g.y1, 0.0, 1.0], [g.x2, g.y2, g.len, -1.0]]:
			if absf(e[0] - ex) > 3 or absf(e[1] - ey) > 3:
				continue
			if absf(g.hat(e[2]) - ez) > 4:
				continue
			if g.ux * e[3] * ux + g.uy * e[3] * uy < 0.57:
				continue
			return {"r": g, "t": e[2], "sgn": e[3]}
	return {}


func up_lip(dt: float) -> void:
	var lp: Dictionary = p.lip
	lp.t += dt
	lp.e.pts += 150 * lp.e.f * dt
	recalc()
	if Ctl.held.ollie:
		p.charge = minf(1, p.charge + dt * CHARGE_RATE)
	balance(dt, (1.0 if Ctl.held.up else 0.0) - (1.0 if Ctl.held.down else 0.0), lp.t, PS.manK)


func up_manual(dt: float) -> void:
	var mn: Dictionary = p.man
	mn.t += dt
	mn.e.pts += (130 if mn.nose else 110) * mn.e.f * dt
	recalc()
	run.max_manual = maxf(run.max_manual, mn.t)
	if mn.t > 1 and randf() < dt * 2:
		check_goals()
	if not balance(dt, (1.0 if Ctl.held.up else 0.0) - (1.0 if Ctl.held.down else 0.0), mn.t, PS.manK):
		return
	up_ground(dt, true)


func up_bail(dt: float) -> void:
	p.bail_t -= dt
	var f := pow(0.2, dt)
	p.vx *= f; p.vy *= f
	var nx := p.x + p.vx * dt
	var ny := p.y + p.vy * dt
	var gn := geo.ground_at(nx, ny)
	if gn.h > p.z + 5:
		nx = p.x; ny = p.y; p.vx = 0; p.vy = 0
	p.x = nx; p.y = ny
	var g2 := geo.ground_at(p.x, p.y)
	var gh := 0.0 if g2.h >= CC.WALL else g2.h
	if p.z > gh:
		p.vz -= CC.G * dt
		p.z += p.vz * dt
		if p.z <= gh:
			p.z = gh; p.vz = 0
			dust(p.x, p.y, p.z, 6)
			Audio.play("land", 0.6)
	else:
		p.z = gh; p.vz = 0
	var b = p.board
	if b != null:
		b.vz -= CC.G * dt
		var bx: float = b.x + b.vx * dt
		var by: float = b.y + b.vy * dt
		if geo.ground_at(bx, by).h > b.z + 5:
			b.vx *= -0.4; b.vy *= -0.4; bx = b.x; by = b.y
		b.x = bx; b.y = by; b.z += b.vz * dt
		var bg := geo.ground_at(b.x, b.y).h
		var bgh := 0.0 if bg >= CC.WALL else bg
		if b.z <= bgh:
			b.z = bgh
			b.vz = -b.vz * 0.35 if absf(b.vz) > 80 else 0.0
			var ff := pow(0.3, dt)
			b.vx *= ff; b.vy *= ff
		b.rot += b.vr * dt
		b.vr *= pow(0.3, dt)
	if p.bail_t <= 0:
		recover()


# ---------- Partikel & Items ----------

func add_part(q: Dictionary) -> void:
	parts.append(q)


## Fahrtwind: helle Striche hinter dem Skater bei hohem Tempo
func wind_fx(dt: float) -> void:
	var v := cur_vel()
	var sp := v.length()
	if sp < 270 or p.st == "bail" or randf() > dt * (sp - 250) * 0.12:
		return
	var u := v / sp
	var side := Vector2(-u.y, u.x) * randf_range(-10, 10)
	parts.append({"x": p.x - u.x * 10 + side.x, "y": p.y - u.y * 10 + side.y, "z": p.z + randf_range(4, 26), "vx": -u.x * 90, "vy": -u.y * 90, "vz": 0.0,
		"life": 0.22, "max": 0.22, "col": Color(1, 1, 1, 0.5), "g": 0.0, "s": 1, "type": "streak", "dx": u.x * 8, "dy": u.y * 8})


func dust(x: float, y: float, z: float, n: int) -> void:
	for i in n:
		parts.append({"x": x + randf_range(-6, 6), "y": y + randf_range(-3, 3), "z": z, "vx": randf_range(-40, 40), "vy": randf_range(-20, 20), "vz": randf_range(10, 50), "life": randf_range(0.3, 0.6), "max": 0.6, "col": Color("#e6e0f4"), "g": 120.0, "s": 2})


func spark(x: float, y: float, z: float, dx: float, dy: float) -> void:
	parts.append({"x": x, "y": y, "z": z, "vx": dx * randf_range(40, 120) + randf_range(-30, 30), "vy": dy * randf_range(40, 120) + randf_range(-30, 30), "vz": randf_range(30, 110), "life": randf_range(0.15, 0.35), "max": 0.35, "col": Color("#ffd166") if randf() < 0.5 else Color("#ff9f43"), "g": 500.0, "s": 1})


func burst(x: float, y: float, z: float, col: Color) -> void:
	for i in 16:
		var a := i / 16.0 * TAU
		parts.append({"x": x, "y": y, "z": z, "vx": cos(a) * 70, "vy": sin(a) * 40, "vz": randf_range(20, 90), "life": 0.55, "max": 0.55, "col": col, "g": 120.0, "s": 2})


func collect_items() -> void:
	var lp := level.global_position
	for it in pickups:
		if it.got:
			continue
		var ix: float = it.global_position.x - lp.x
		var iy: float = it.global_position.y - lp.y
		var dx := p.x - ix
		var dy := p.y - iy
		if dx * dx + dy * dy < 130 and absf(p.z - it.z) < 14:
			it.got = true
			it.queue_redraw()
			Audio.play("collect")
			burst(ix, iy, it.z, Color("#ffd166"))
			if it.kind == "collectible" and mode == "adv":
				Adv.found(str(it.name))
			elif it.kind == "collectible":
				run.items += 1
				popup(Loc.T(level.collect_name).to_upper() + " " + str(run.items) + "/5", Color("#ffd166"))
			elif it.kind == "tape":
				run.tape = true
				Prog.add_unique("tapes_found", level.level_id)
				popup("GOLDENES KUGELLAGER!", Color("#ffd166"))
			else:
				run.letters[it.letter] = true
				popup(it.letter + "!", Color("#7cf3ff"))
			check_goals()


# ---------- Eingabe ----------

func game_event(e: Dictionary) -> void:
	var a: String = e.a
	if mode == "adv" and not Adv.ko.is_empty():
		return
	if p.st == "ride":
		if e.d and a == "ollie":
			gim.on_jump()
			p.skip_release = true
		elif e.d and a == "grab":
			gim.on_grab()
		return
	if e.d:
		prev_press[a] = last_press.get(a, -9.0)
		last_press[a] = now
		if a == "ollie" and p.st == "air":
			p.air_ollie_t = now
			if p.wr != null:
				_wall_off(true)
				p.skip_release = true
				return
		if a == "flip":
			if p.st == "air" and p.wr == null: try_flip()
			elif p.st in ["ground", "manual", "grind", "lip"]: p.queued = {"k": "flip", "dir": Ctl.dir_key(), "t": now, "ground": true}
		elif a == "grab":
			if p.st == "air": try_grab()
			elif p.st in ["ground", "manual", "grind", "lip"]: p.queued = {"k": "grab", "dir": Ctl.dir_key(), "t": now, "ground": true}
		elif a == "down" and now - last_press.get("up", -9.0) < 0.3 and p.st in ["ground", "air"]: manual_req(false)
		elif a == "up" and now - last_press.get("down", -9.0) < 0.3 and p.st in ["ground", "air"]: manual_req(true)
	elif a == "ollie":
		if p.skip_release:
			p.skip_release = false
			return
		if p.ollied:
			p.ollied = false
			return
		if p.st in ["ground", "manual", "grind", "lip"]:
			ollie()
		elif p.st == "air" and p.wr == null:
			if not p.popped and now - p.air_at < 0.16 and p.vz > -160:
				# Kanten-Toleranz: knapp nach dem Abrollen über eine Kante zählt der Ollie noch
				p.vz = maxf(p.vz, 0.0) + PS.ollie + PS.ollieC * p.coy_charge
				p.popped = true
				p.charge = 0
				Audio.play("pop")
				dust(p.x, p.y, p.z, 5)
				_launch_tricks(0.25)
			else:
				# Eingabepuffer: kurz vor der Landung losgelassen → Ollie direkt nach dem Aufsetzen
				p.pop_buf = now


# ---------- Schritt ----------

## Läuft einmal pro Bild (nicht im festen Physik-Takt): Spielerphysik in kleinen Teilschritten,
## die Welt (Passanten, Fahrzeuge, Kamera, Effekte) einmal pro Bild → kein Ruckeln durch ungleich viele Physikschritte.
func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	if not active or (paused and not online):
		return
	if paused:
		# online läuft die Welt weiter (andere Spieler), nur du stehst
		MP.tick(dt, p)
		return
	if countdown > 0:
		var before := int(ceil(countdown))
		countdown -= dt
		var after := int(ceil(countdown))
		if after != before:
			Audio.play("ui" if after > 0 else "goal")
			if after <= 0:
				popup("LOS!", Color("#3ddc97"), 18.0)
		MP.tick(dt, p)
		return
	vis_off *= pow(0.00005, dt)          # klingt in ~0,15 s ab
	if vis_off.length() < 0.3:
		vis_off = Vector2.ZERO
	if hitstop > 0:
		# große Momente: kurze Zeitlupe statt Standbild, damit die Bewegung nie stockt
		hitstop -= dt
		dt *= 0.3
	step(dt)


func step(dt: float) -> void:
	var n := maxi(1, ceili(dt * 120.0 - 0.001))
	var sub := dt / n
	for i in n:
		if not _sim(sub) or not active:
			return
	if not active:
		return
	_world(dt)


## Ein Physik-Teilschritt des Spielers. false = Lauf beendet.
func _sim(dt: float) -> bool:
	now += dt
	if rule in ["career", "score", "graffiti", "combo"] and time_left > 0:
		time_left -= dt
		if time_left <= 0:
			time_left = 0
			popup("ZEIT!", Color("#ff6b81"))
	if special_on and not mods.has("special"):
		spec -= dt / 30
		if spec <= 0:
			spec = 0
			special_on = false
	if p.cheer_t > 0:
		p.cheer_t -= dt
	if p.sketch_t > 0:
		p.sketch_t -= dt
	if p.land_t > 0:
		p.land_t -= dt
	match p.st:
		"ground": up_ground(dt, false)
		"air": up_air(dt)
		"grind": up_grind(dt)
		"manual": up_manual(dt)
		"lip": up_lip(dt)
		"bail": up_bail(dt)
		"ride": gim.up_ride(dt)
	# Eingrenzung: nie außerhalb der Welt oder in Objekten
	if p.st != "bail" and p.st != "ride":
		var gq := geo.ground_at(p.x, p.y)
		if gq.h >= CC.WALL or (gq.box != null and p.z < gq.h - 6):
			p.x = p.safe_x; p.y = p.safe_y; p.vx = 0; p.vy = 0
			if p.st == "ground" or p.st == "manual":
				p.s *= 0.3
		else:
			p.safe_x = p.x; p.safe_y = p.y
			if p.st == "ground" and gq.ramp == null and absf(p.z - gq.h) < 1 and not (gq.h < 2 and CC.HAZ.has(geo.mat_at(p.x, p.y))):
				p.resp_t -= dt
				if p.resp_t <= 0:
					p.resp_t = 0.4
					var ok := true
					for o in [[24, 0], [-24, 0], [0, 24], [0, -24]]:
						var go := geo.ground_at(p.x + o[0], p.y + o[1])
						if absf(go.h - gq.h) > 2 or (go.h < 2 and CC.HAZ.has(geo.mat_at(p.x + o[0], p.y + o[1]))):
							ok = false
					if ok:
						p.resp_x = p.x; p.resp_y = p.y
	if p.st == "ground" and p.land_win > 0:
		p.land_win -= dt
		if p.land_win <= 0:
			p.land_win = 0
			bank_combo()
	if p.st != "bail":
		collect_items()
	var timed := rule in ["career", "score", "graffiti", "combo"]
	if timed and time_left <= 0 and p.st == "ride":
		gim.force_exit()
	if timed and time_left <= 0 and p.st == "ground" and p.land_win <= 0:
		bank_combo()
		end_run()
		return false
	if rule == "combo" and _combo_over and p.st == "ground" and p.bail_t <= 0:
		end_run()
		return false
	if rule == "combo" and _combo_over and p.st == "bail" and p.bail_t < 0.5:
		end_run()
		return false
	if rule == "race":
		race_ms = int(now * 1000)
		if cp_idx < race_cp.size():
			var cp: Vector2 = race_cp[cp_idx]
			if Vector2(p.x, p.y).distance_to(cp) < 26:
				cp_idx += 1
				ring(cp.x, cp.y, 0, 30, Color("#3ddc97"), 0.5)
				popup("CHECKPOINT %d/%d" % [cp_idx, race_cp.size()], Color("#3ddc97"), 11.0)
				Audio.play("collect")
				if cp_idx >= race_cp.size():
					bank_combo()
					end_run()
					return false
		if now > 300:
			end_run()
			return false
	rec_t += dt
	if rec_t >= 1.0 / Ghost.RATE:
		rec_t -= 1.0 / Ghost.RATE
		if rec.samples.size() < 6000:
			rec.add(p)
	return true


## Tutorial-Schritte: [Text, Bedingung]
const TUT := [
	["Fahren: Halte eine Richtung (%s) – dein Skater rollt los.", "dist"],
	["Ollie: Halte %s gedrückt und lass los – je länger du hältst, desto höher springst du.", "air"],
	["Flip: Spring und drück in der Luft %s. Mit Richtung gibt es andere Flips.", "flip"],
	["Grab: Spring und halte in der Luft %s – je länger, desto mehr Punkte.", "grab"],
	["Drehen: Halte in der Luft %s oder %s für einen Spin (mindestens 180°). Mit den Richtungstasten lenkst du in der Luft.", "spin"],
	["Grind: Spring auf eine Kante oder Rail und drück %s, kurz bevor du landest. Leuchtet die Rail, passt es.", "grind"],
	["Manual: Drück schnell %s und dann %s – so verbindest du Tricks.", "manual"],
	["Rampe: Fahr eine Beckenwand hoch. Tricks kannst du schon beim Hochfahren drücken.", "vert"],
	["Combo: Lande eine Combo mit mindestens 3 Tricks (Manuals verbinden!).", "combo3"],
]


func _touch_swipe() -> bool:
	return bool(Save.d.get("touch", {}).get("swipe", true))


func tut_text() -> String:
	if tut.is_empty():
		return ""
	var i: int = tut.i
	if i >= TUT.size():
		return Loc.T("Geschafft! Du kennst jetzt die Grundlagen. Ab in die Karriere!")
	var tpl: String = Loc.T(TUT[i][0])
	match TUT[i][1]:
		"dist":
			if Ctl.last_dev == "touch":
				return Loc.T("Fahren: Zieh den Joystick links in eine Richtung – dein Skater rollt los.")
			return tpl % (Ctl.hint("left") + "/" + Ctl.hint("right") + "/" + Ctl.hint("up") + "/" + Ctl.hint("down"))
		"air":
			if Ctl.last_dev == "touch":
				return Loc.T("Ollie: Halte OLLIE gedrückt und lass los – je länger du hältst, desto höher springst du.")
			return tpl % Ctl.hint("ollie")
		"flip":
			if Ctl.last_dev == "touch" and _touch_swipe():
				return Loc.T("Flip: Spring und tipp in der Luft auf FLIP. Wisch auf dem Knopf in eine Richtung für andere Flips.")
			return tpl % Ctl.hint("flip")
		"grab": return tpl % Ctl.hint("grab")
		"spin":
			if Ctl.last_dev == "touch":
				return Loc.T("Drehen: Halte in der Luft ⟲ oder ⟳ für einen Spin (mindestens 180°). Mit dem Joystick lenkst du in der Luft.")
			return tpl % [Ctl.hint("spinl"), Ctl.hint("spinr")]
		"grind": return tpl % Ctl.hint("grind")
		"manual":
			if Ctl.last_dev == "touch":
				return Loc.T("Manual: Tipp auf MANUAL – so verbindest du Tricks.")
			return tpl % [Ctl.hint("up"), Ctl.hint("down")]
	return tpl


func _tut_tick(dt: float) -> void:
	if tut.is_empty():
		return
	if tut.i >= TUT.size():
		# nach kurzem Jubel direkt weiter in die Karriere (erstes Kapitel mit Story-Intro)
		if tut.done_t > 0:
			tut.done_t -= dt
			if tut.done_t <= 0:
				var m = get_tree().get_first_node_in_group("main")
				if m and m.has_method("tut_to_career"):
					m.tut_to_career()
		return
	var ok := false
	match TUT[tut.i][1]:
		"dist":
			if p.st == "ground": tut.dist += p.s * dt
			ok = tut.dist > 260
		"air": ok = p.st == "air" and tut.flag.get("ollie", false)
		"flip": ok = tut.flag.get("flip", false)
		"grab": ok = tut.flag.get("grab", false)
		"spin": ok = tut.flag.get("spin", false)
		"grind": ok = p.st == "grind"
		"manual": ok = p.st == "manual"
		"vert": ok = p.st in ["air", "lip"] and (p.vert_ramp != null or p.st == "lip") and p.z > 30
		"combo3": ok = tut.flag.get("combo3", false)
	if ok:
		tut.i += 1
		tut.flag = {}
		Audio.play("goal")
		Audio.play("cash", 0.6)
		popup("✓  +" + CC.money(25), Color("#3ddc97"), 16.0)
		Save.d.cash += 25
		p.cheer_t = 0.9
		if tut.i >= TUT.size():
			Save.d.tut_done = true
			Save.d.cash += 200
			Save.persist()
			confetti(p.x, p.y, p.z, 40)
			toast(Loc.T("Tutorial geschafft!") + "  +" + CC.money(200), Color("#3ddc97"))
			tut.done_t = 4.5


## Einmal pro Bild: Welt, Kamera, Effekte
func _world(dt: float) -> void:
	_tut_tick(dt)
	_living(dt)
	if not active:
		return
	if mode == "adv":
		Adv.tick(dt)
	if online:
		MP.cur_score = live_score()
		MP.tick(dt, p)
	# Vorausblick mit geglättetem Tempo: Abprallen, Landen und Kehrtwenden reißen die Kamera nicht mehr herum
	cam_v = cam_v.lerp(cur_vel(), minf(1.0, dt * 4.0))
	var v := cam_v
	var vs := vis()
	# Kamera schaut bei Tempo weiter voraus (mehr Sicht auf Rails und Landungen), in der Luft Richtung Landepunkt
	var la := clampf(v.length() / 260.0, 0.0, 1.0)
	var tx := p.x + v.x * lerpf(0.3, 0.48, la) - vs.x / 2
	var ty := p.y - p.z * (0.45 if p.st == "air" else 0.6) + v.y * lerpf(0.25, 0.4, la) - vs.y / 2 + 14
	# hohe Sprünge: etwas herauszoomen, damit Landung und Umgebung sichtbar bleiben
	var hz := 0.0
	if p.st == "air" or p.st == "lip":
		var gq := geo.ground_at(p.x, p.y)
		var fh := 0.0 if gq.h >= CC.WALL else gq.h
		hz = clampf((p.z - fh - 40.0) / 160.0, 0.0, 1.0) * 0.13
	hz = maxf(hz, clampf((v.length() - 230.0) / 200.0, 0.0, 1.0) * 0.04)
	if Save.d.get("camzoom", true) == false:
		hz = 0.0
	zoom_out += (hz - zoom_out) * minf(1, dt * (2.2 if hz > zoom_out else 1.4))
	# beim Grinden/Manual ruhiger nachführen, in der Luft schneller
	var follow := 7.0 if p.st == "air" else (5.0 if p.st in ["grind", "manual"] else 6.0)
	cam.x += (tx - cam.x) * minf(1, dt * follow)
	cam.y += (ty - cam.y) * minf(1, dt * follow)
	clamp_cam()
	for q in parts:
		q.vz -= q.g * dt
		q.x += q.vx * dt
		q.y += q.vy * dt
		q.z = maxf(0, q.z + q.vz * dt)
		q.life -= dt
	parts = parts.filter(func(q): return q.life > 0)
	if parts.size() > 500:
		parts = parts.slice(parts.size() - 500)
	trick_tag.t = maxf(0.0, trick_tag.t - dt)
	for q in popups:
		q.z += 26 * dt
		q.t -= dt
	popups = popups.filter(func(q): return q.t > 0)
	for q in toasts:
		q.t -= dt
	toasts = toasts.filter(func(q): return q.t > 0)
	if last_combo != null:
		last_combo.t -= dt
	if shake > 0:
		shake -= dt
	v = cur_vel()
	var spd := v.length()
	if p.trail.size() > 6:
		p.trail.pop_front()
	if spd > 190 or special_on:
		p.trail.append(Vector3(p.x, p.y, p.z))
	elif not p.trail.is_empty():
		p.trail.pop_front()
	Audio.set_roll(minf(1, p.s / 260) if (p.st == "ground" or p.st == "manual") else 0.0, surface_mat())
	if (p.st == "ground" or p.st == "air" or p.st == "grind") and (spd > 220 or special_on) and randf() < dt * 30:
		var a := atan2(v.y, v.x) + randf_range(-0.25, 0.25)
		parts.append({"x": p.x + randf_range(-14, 14), "y": p.y + randf_range(-10, 10), "z": p.z + randf_range(4, 40), "vx": -cos(a) * 30, "vy": -sin(a) * 30, "vz": 0.0, "life": 0.25, "max": 0.25, "col": Color(1, 1, 1, 0.5) if not special_on else Color(1, 0.82, 0.4, 0.7), "g": 0.0, "s": 1, "type": "streak", "dx": cos(a) * 14, "dy": sin(a) * 14})
	for q in rings:
		q.t -= dt
	rings = rings.filter(func(q): return q.t > 0)
	zoom_kick = maxf(0, zoom_kick - dt * 0.4)
	flash = maxf(0, flash - dt * 2.2)
	var amb: String = geo.th.amb
	if amb != "none" and randf() < dt * (40.0 if amb == "snow" else (14.0 if amb == "sparks" else 6.0)):
		ambient(amb)
	_life_fx(dt)
	wind_fx(dt)


func clamp_cam() -> void:
	var vs := vis()
	cam.x = clampf(cam.x, 0, maxf(0, geo.W - vs.x))
	cam.y = clampf(cam.y, -CC.TOP + 8, maxf(-CC.TOP + 8, geo.H - vs.y))


## Lebendige Umgebung: Vogelschwärme mit Schatten (draußen), Schmetterlinge über Wiesen, Staub im Licht (drinnen)
var birds: Array = []
var _bird_t := 4.0
const OUTDOOR := ["park", "pool", "school", "docks", "canal", "roof", "winter", "garage", "apron"]


func _life_fx(dt: float) -> void:
	var thn: String = level.theme
	var vs := vis()
	if thn in OUTDOOR and not geo.th.night:
		_bird_t -= dt
		if _bird_t <= 0:
			_bird_t = randf_range(9, 20)
			var n := randi_range(3, 7)
			var from_left := randf() < 0.5
			var by := cam.y + randf_range(0.1, 0.8) * vs.y
			var bx := cam.x - 60 if from_left else cam.x + vs.x + 60
			var sp := randf_range(70, 110) * (1 if from_left else -1)
			var vy := randf_range(-15, 15)
			var white := thn == "docks"
			for i in n:
				birds.append({"x": bx - i * 14 * signf(sp) + randf_range(-6, 6), "y": by + (i % 3) * 9 + randf_range(-4, 4), "z": randf_range(130, 170),
					"vx": sp, "vy": vy, "ph": randf() * TAU, "life": (vs.x + 200) / absf(sp), "white": white})
	for b in birds:
		b.x += b.vx * dt; b.y += b.vy * dt; b.ph += dt * 9.0; b.life -= dt
	birds = birds.filter(func(b): return b.life > 0)
	# Schmetterlinge über Gras
	if thn in ["park", "pool", "school"] and randf() < dt * 0.8:
		var x := cam.x + randf_range(0, vs.x)
		var y := cam.y + randf_range(0, vs.y)
		if geo.mat_at(x, y) == "grass":
			parts.append({"x": x, "y": y, "z": randf_range(6, 16), "vx": randf_range(-14, 14), "vy": randf_range(-8, 8), "vz": 0.0, "life": 6.0, "max": 6.0,
				"col": [Color("#ffd166"), Color("#f4f1e8"), Color("#c9a7ff"), Color("#7cc4ff")][randi() % 4], "g": 0.0, "s": 1, "type": "fly", "ph": randf() * TAU})
	# Staubkörnchen drinnen
	if thn in ["mall", "hangar", "airport"] and randf() < dt * 3.0:
		parts.append({"x": cam.x + randf_range(0, vs.x), "y": cam.y + randf_range(0, vs.y), "z": randf_range(10, 60), "vx": randf_range(-3, 3), "vy": randf_range(-2, 2), "vz": randf_range(-1, 1),
			"life": 5.0, "max": 5.0, "col": Color(1, 0.95, 0.8, 0.35), "g": 0.0, "s": 1, "type": "mote"})


func ambient(a: String) -> void:
	var vs := vis()
	var x := cam.x + randf_range(0, vs.x)
	var y := cam.y + randf_range(-20, vs.y)
	match a:
		"snow": parts.append({"x": x, "y": y, "z": randf_range(60, 120), "vx": randf_range(-12, 4), "vy": randf_range(4, 14), "vz": -20.0, "life": 4.0, "max": 4.0, "col": Color.WHITE, "g": 0.0, "s": 1})
		"dust": parts.append({"x": x, "y": y, "z": randf_range(10, 80), "vx": randf_range(-6, 6), "vy": randf_range(-4, 4), "vz": randf_range(-3, 3), "life": 3.0, "max": 3.0, "col": Color(1, 240 / 255.0, 200 / 255.0, 0.6), "g": 0.0, "s": 1})
		"leaves": parts.append({"x": x, "y": y, "z": randf_range(40, 90), "vx": randf_range(10, 24), "vy": randf_range(-4, 8), "vz": -10.0, "life": 4.0, "max": 4.0, "col": [Color("#e0a040"), Color("#c45a2a"), Color("#7cc46a"), Color("#e0b23a")][randi() % 4], "g": 0.0, "s": 2, "type": "leaf", "ph": randf() * TAU})
		"sparks": parts.append({"x": x, "y": y, "z": randf_range(20, 60), "vx": randf_range(-20, 20), "vy": randf_range(-10, 10), "vz": randf_range(20, 60), "life": 1.2, "max": 1.2, "col": Color("#ffd166") if randf() < 0.5 else Color("#ff8c2a"), "g": 60.0, "s": 1})


## Aktueller Stand für die Live-Rangliste (höher = besser)
func live_score() -> int:
	match rule:
		"combo": return run.best_combo
		"race": return cp_idx
	return run.score


func end_run() -> void:
	stop()
	match rule:
		"combo": final_score = run.best_combo
		"race": final_score = maxi(0, 1000000 - race_ms) if cp_idx >= race_cp.size() else cp_idx
		_: final_score = run.score
	if challenge:
		MP.send_fin(final_score)
		Prog.add("challenges")
	Prog.maxv("max_spin", run.max_spin)
	Prog.maxv("max_air", run.max_air)
	Prog.maxv("max_manual", run.max_manual)
	Prog.maxv("max_grind", run.get("max_grind", 0.0))
	Prog.add("grind_total", run.get("grind_total", 0.0))
	if board != "" and final_score > int(Save.d.best.get(board, 0)):
		Save.d.best[board] = final_score
		run.new_best = true
		Ghost.save_local(board, rec.encode())
	run.prog = Prog.finish_run(self)
	Prog.pop_notes()
	Save.d.stats_runs = int(Save.d.get("stats_runs", 0)) + 1
	if mode == "career" and level and Story.CH.has(level.level_id) and not Story.seen(level.level_id, "outro"):
		var need := 8 if level.level_id == "giesserei" else 5
		if Save.goals_done(level.level_id) >= need:
			main_ui_story(level.level_id)
	Stats.level_end(final_score, run.goals_new.size(), true)
	Save.persist()
	Audio.play("goal")
	run_ended.emit()
	if board != "" and final_score > 0 and run.new_best:
		_post_online()


func _post_online() -> void:
	if str(Save.d.get("name", "")).length() < 2:
		Net.ask_name()
	if str(Save.d.get("name", "")).length() < 2:
		post_state = "Kein Name – nicht eingetragen"
		return
	post_state = "Wird eingetragen …"
	var gh := rec.encode() if mode == "daily" else ""
	var ok: bool = await Net.post(board, "career" if board.begins_with("park-") else mode, final_score, Data.CHARS[Data.stil()].id, gh, now)
	if ok:
		post_state = "In der Bestenliste eingetragen!"
	elif Net.last_post == "implausible":
		post_state = "Ergebnis nicht plausibel – nicht eingetragen"
	elif Net.last_post == "too_fast" or Net.last_post == "limit":
		post_state = "Zu viele Einträge – später nochmal"
	else:
		post_state = "Bestenliste gerade nicht erreichbar"
	if ok:
		Net.load_top(board)
