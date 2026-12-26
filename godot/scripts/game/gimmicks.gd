class_name Gimmicks
extends RefCounted
## Logik der Spaß-Objekte (SkateGimmick): Trampolin, Lüfter, Drehscheibe, Bumper, Zerbrechliches, Tauben,
## Hau den Lukas, Zünder, Rohrpost, Kanone und Fahrzeuge mit Tore-Rennen.
## Fahrten (Fahrzeug, Kanone, Rohrpost) setzen den Spieler in den Zustand "ride".

const CANNON_VZ := 330.0
const CANNON_V := 300.0
const CAR_GRID := 24
const GATE_STEP := 220.0
const COURSE_R := 950.0     ## Rennstrecke bleibt in diesem Umkreis um den Startplatz

var g                       ## Spiel (game.gd)
var list: Array = []
var ride := {}              ## laufende Fahrt {"kind", "gm", …}
var race := {}              ## laufendes Rennen {"gm", "gates", "i", "t", "limit"}
var lowgrav := 0.0
var turbo := 0.0
var _turbo_base := 0.0
var shot := {}              ## letzter Kanonenschuss {"gm", "t"}
var _bounce_t := -9.0
var _chain := 0
var _motor_t := 0.0
var _near: Array = []
var _near_t := 0.0
var _near_pos := Vector2(-1e9, -1e9)
var _jump_req := false


func setup(game) -> void:
	g = game
	list = g.geo.gimmicks
	ride = {}; race = {}; lowgrav = 0.0; turbo = 0.0; shot = {}; _chain = 0; _near = []; _near_t = 0.0; _near_pos = Vector2(-1e9, -1e9)
	var lp: Vector2 = g.level.global_position
	for gm in list:
		gm.st = {}
		if gm.kind == "car":
			if not gm.has_meta("home"):
				gm.set_meta("home", gm.position)
			gm.position = gm.get_meta("home")
			gm.st = {"hd": gm.dir, "s": 0.0, "vz": 0.0, "idle": 0.0, "air": false}
		var gq: LevelGeo.Ground = g.geo.ground_at(gm.global_position.x - lp.x, gm.global_position.y - lp.y)
		gm.ground_z = 0.0 if gq.h >= CC.WALL else gq.h
		if gm.kind == "car":
			gm.st.z = gm.ground_z
		elif gm.kind == "cannon":
			_aim_cannon(gm)
		gm.queue_redraw()
	for gm in list:
		if gm.kind == "car" and not gm.has_meta("course"):
			gm.set_meta("course", _stored_course(gm))


## Vorberechnete Strecke (scripts/game/courses_data.gd, erzeugt mit --courses); passt der Startplatz nicht, wird beim Einsteigen neu gerechnet
func _stored_course(gm) -> Dictionary:
	var lid: String = g.level.level_id
	var d: Dictionary = CoursesData.C.get(lid, {})
	var home: Vector2 = gm.get_meta("home") - g.level.global_position
	if d.is_empty() or Vector2(d.home[0], d.home[1]).distance_to(home) > 2.0:
		return {"lazy": true}
	var gates: Array = []
	for q in d.gates:
		gates.append(Vector2(q[0], q[1]))
	var pts: Array = []
	for q in d.get("path", []):
		pts.append(Vector2(q[0], q[1]))
	return {"gates": gates, "limit": float(d.limit), "len": float(d.len), "path": pts}


func gpos(gm) -> Vector2:
	return gm.global_position - g.level.global_position


func _on_floor(gm) -> bool:
	return g.p.st == "ground" and absf(g.p.z - gm.ground_z) < 4


# ======================================================================= Takt
func tick(dt: float) -> void:
	var p = g.p
	lowgrav = maxf(0.0, lowgrav - dt)
	if turbo > 0:
		turbo -= dt
		if turbo <= 0:
			g.PS.maxPush = _turbo_base
			g.toast("Turbo vorbei", Color("#bdb7d6"))
	if not shot.is_empty():
		shot.t += dt
		if p.st == "ground" or p.st == "grind" or p.st == "manual" or shot.t > 6.0:
			_shot_land()
	# nur Objekte in der Nähe prüfen (Liste alle 0,5 s erneuern)
	_near_t -= dt
	if _near_t <= 0 or _near_pos.distance_to(Vector2(p.x, p.y)) > 150:
		_near_t = 0.5
		_near_pos = Vector2(p.x, p.y)
		_near = []
		for gm in list:
			if gpos(gm).distance_to(Vector2(p.x, p.y)) < 700 or gm.kind == "car":
				_near.append(gm)
	for gm in _near:
		var q: Vector2 = gpos(gm)
		gm.st["px"] = p.x + g.level.global_position.x
		gm.st["py"] = p.y + g.level.global_position.y
		var cd: float = gm.st.get("cool", 0.0)
		if cd > 0:
			gm.st["cool"] = cd - dt
		match gm.kind:
			"tramp": _tramp(gm, q, dt)
			"fan": _fan(gm, q, dt)
			"spin": _spin(gm, q, dt)
			"bumper": _bumper(gm, q, dt)
			"smash": _smash(gm, q, dt)
			"birds": _birds(gm, q, dt)
			"bell": _bell(gm, q, dt)
			"fuse": _fuse(gm, q)
			"tube": _tube_enter(gm, q)
			"cannon": _cannon_enter(gm, q)
			"car": _car_idle(gm, q, dt)


## Trick gutschreiben; am Boden öffnet sich ein kurzes Fenster, danach wird die Combo verbucht (wie nach einer Landung)
func _trick(nm: String, pts: float, cat: String) -> void:
	g.add_trick(nm, pts, cat)
	if g.p.st == "ground":
		g.p.land_win = maxf(g.p.land_win, 0.7)
	elif g.p.st == "ride":
		g.bank_combo()


func grav_mul() -> float:
	return 0.45 if lowgrav > 0 else 1.0


# ======================================================================= einfache Objekte
func _tramp(gm, q: Vector2, dt: float) -> void:
	gm.st["squash"] = maxf(0.0, gm.st.get("squash", 0.0) - dt * 4)
	var p = g.p
	if absf(p.x - q.x) > gm.size.x / 2.0 - 3 or absf(p.y - q.y) > gm.size.y / 2.0 - 3:
		return
	if not _on_floor(gm):
		return
	_chain = _chain + 1 if g.now - _bounce_t < 2.5 else 1
	_bounce_t = g.now
	var vz := 360.0 + minf(4, _chain - 1) * 45.0
	var v := Vector2(cos(p.m) * p.s, sin(p.m) * p.s)
	g.takeoff(vz, v.x * 0.8, v.y * 0.8)
	p.popped = true
	g.run.bounces = int(g.run.get("bounces", 0)) + 1
	gm.st["squash"] = 1.0
	Audio.play("boing", 1.0, 0.9 + _chain * 0.06)
	g.dust(p.x, p.y, p.z, 6)
	g.popup("BOING!" if _chain < 2 else "BOING ×%d!" % _chain, Color("#7cf3ff"), 10.0 + _chain)
	if _chain >= 3:
		_trick("Trampolin-Kette", 200 * _chain, "tramp")


func _fan(gm, q: Vector2, dt: float) -> void:
	var p = g.p
	var top := float(gm.param.to_int() if gm.param != "" else 160)
	var inside: bool = absf(p.x - q.x) < gm.size.x / 2.0 and absf(p.y - q.y) < gm.size.y / 2.0
	if not inside:
		gm.st["in"] = false
		return
	if p.st == "ground" and absf(p.z - gm.ground_z) < 4:
		var v := Vector2(cos(p.m) * p.s, sin(p.m) * p.s)
		g.takeoff(240, v.x * 0.5, v.y * 0.5)
		p.popped = true
	if p.st == "air" and p.z < gm.ground_z + top:
		p.vz = minf(p.vz + (g.grav() + 520.0) * dt, 230.0)
		p.vx *= 1.0 - dt * 1.5
		p.vy *= 1.0 - dt * 1.5
		if randf() < dt * 20:
			g.parts.append({"x": p.x + randf_range(-10, 10), "y": p.y, "z": p.z - 10, "vx": 0.0, "vy": 0.0, "vz": 120.0, "life": 0.4, "max": 0.4,
				"col": Color(0.85, 0.97, 1.0, 0.6), "g": 0.0, "s": 1, "type": "streak", "dx": 0.0, "dy": -8.0})
	if not gm.st.get("in", false):
		gm.st["in"] = true
		Audio.play("whoosh", 0.8, 0.8)
		g.popup("LÜFTER!", Color("#7cf3ff"), 9.0)


func _spin(gm, q: Vector2, dt: float) -> void:
	var r := float(gm.size.x)
	gm.st["ang"] = fmod(gm.st.get("ang", 0.0) + dt * 2.2, TAU)
	var p = g.p
	var d := Vector2(p.x - q.x, p.y - q.y)
	if d.length() > r or not _on_floor(gm):
		if gm.st.get("t", 0.0) > 0.8:
			_trick("Karussell", int(gm.st.t * 120), "spin")
			Audio.play("whoosh", 0.9, 1.2)
		gm.st["t"] = 0.0
		return
	var tang := atan2(d.y, d.x) + PI / 2
	var k := clampf(d.length() / r, 0.25, 1.0)
	var v := Vector2(cos(p.m) * p.s, sin(p.m) * p.s) + Vector2(cos(tang), sin(tang)) * 340.0 * k * dt
	p.s = minf(v.length(), 330.0)
	p.m = atan2(v.y, v.x)
	p.hd += 2.2 * dt
	gm.st["t"] = gm.st.get("t", 0.0) + dt
	if int(gm.st.t * 2) != int((gm.st.t - dt) * 2):
		g.popup("KARUSSELL!", Color("#ffd166"), 8.0)


func _bumper(gm, q: Vector2, dt: float) -> void:
	gm.st["hit"] = maxf(0.0, gm.st.get("hit", 0.0) - dt * 4)
	if gm.st.get("cool", 0.0) > 0:
		return
	var p = g.p
	var d := Vector2(p.x - q.x, p.y - q.y)
	if d.length() > 15 or p.z > gm.ground_z + 18 or p.st == "bail" or p.st == "ride":
		return
	var n := d.normalized() if d.length() > 0.5 else Vector2.RIGHT
	gm.st["cool"] = 0.25
	gm.st["hit"] = 1.0
	if p.st == "air":
		var v := Vector2(p.vx, p.vy)
		v = v - 2 * v.dot(n) * n if v.dot(n) < 0 else v
		v = v.normalized() * maxf(v.length() * 1.1, 220.0)
		p.vx = v.x; p.vy = v.y
	else:
		var v := Vector2(cos(p.m) * p.s, sin(p.m) * p.s)
		v = v - 2 * v.dot(n) * n if v.dot(n) < 0 else v + n * 60
		p.s = minf(maxf(v.length() * 1.15, 240.0), 360.0)
		p.m = atan2(v.y, v.x)
		if p.st in ["grind", "manual"]:
			p.st = "ground"
	p.x = q.x + n.x * 16; p.y = q.y + n.y * 16
	g.run.bumpers = int(g.run.get("bumpers", 0)) + 1
	_trick("Bumper", 150, "bumper")
	Audio.play("ding")
	g.ring(q.x, q.y, gm.ground_z + 10, 26, Color("#ffd166"), 0.35)
	g.stars(q.x, q.y, gm.ground_z + 16, 4, Color("#ff7ab0"))
	g.shake = maxf(g.shake, 0.08)


const SMASH_COL := {"melon": [Color("#3f9a4a"), Color("#ff4d5e")], "cones": [Color("#ff7a1a"), Color("#f4f1e8")], "tv": [Color("#5a5f78"), Color("#7cf3ff")],
	"bottles": [Color("#3ddc97"), Color("#7cc4ff")], "snowman": [Color("#f4f6ff"), Color("#ff7a1a")], "pumpkin": [Color("#ff8c2a"), Color("#ffd166")],
	"barrel": [Color("#2f7ad0"), Color("#d04a3a")], "": [Color("#b0793a"), Color("#7a4f22")]}


func _smash(gm, q: Vector2, dt: float) -> void:
	if gm.st.get("broken", false):
		gm.st["back"] = gm.st.get("back", 30.0) - dt
		if gm.st.back <= 0 and Vector2(g.p.x - q.x, g.p.y - q.y).length() > 120:
			gm.st["broken"] = false
			gm.queue_redraw()
		return
	var p = g.p
	var d := Vector2(p.x - q.x, p.y - q.y)
	var spd: float = g.cur_vel().length()
	if d.length() > 17 or p.z > gm.ground_z + 22 or p.st in ["bail", "ride"] or (p.st != "air" and spd < 80):
		return
	gm.st["broken"] = true
	gm.st["back"] = 30.0
	var cols: Array = SMASH_COL.get(gm.param, SMASH_COL[""])
	for i in 22:
		var a := randf() * TAU
		var sp := randf_range(40, 140)
		g.parts.append({"x": q.x, "y": q.y, "z": gm.ground_z + randf_range(4, 14), "vx": cos(a) * sp + cos(p.m) * spd * 0.3, "vy": sin(a) * sp + sin(p.m) * spd * 0.3,
			"vz": randf_range(60, 170), "life": randf_range(0.6, 1.1), "max": 1.1, "col": cols[i % cols.size()], "g": 420.0, "s": 2 if i % 3 == 0 else 1})
	g.run.smash = int(g.run.get("smash", 0)) + 1
	_trick("Zerstörung", 120, "smash")
	Audio.play("smash", 0.9)
	g.shake = maxf(g.shake, 0.1)
	if int(g.run.smash) % 10 == 0:
		g.popup("%d ZERLEGT!" % int(g.run.smash), Color("#ff8c2a"), 11.0)


func _birds(gm, q: Vector2, dt: float) -> void:
	if gm.st.get("gone", false):
		gm.st["back"] = gm.st.get("back", 40.0) - dt
		if gm.st.back <= 0 and Vector2(g.p.x - q.x, g.p.y - q.y).length() > 200:
			gm.st["gone"] = false
		return
	var p = g.p
	var d := Vector2(p.x - q.x, p.y - q.y)
	if d.length() > 46 or g.cur_vel().length() < 40:
		return
	gm.st["gone"] = true
	gm.st["back"] = 40.0
	var away := -d.normalized() if d.length() > 1 else Vector2.UP
	for i in 7:
		var a := atan2(away.y, away.x) + randf_range(-0.8, 0.8)
		var sp := randf_range(90, 150)
		g.birds.append({"x": q.x + randf_range(-20, 20), "y": q.y + randf_range(-10, 10), "z": randf_range(16, 40), "vx": cos(a) * sp, "vy": sin(a) * sp - 30,
			"ph": randf() * TAU, "life": 3.0, "white": i % 3 == 0})
	Audio.play("flap")
	_trick("Tauben-Schreck", 60, "birds")


func _bell(gm, q: Vector2, dt: float) -> void:
	var tgt: float = gm.st.get("tgt", 0.0)
	var m: float = gm.st.get("meter", 0.0)
	if gm.st.get("rise", false):
		m = minf(tgt, m + dt * 2.2)
		if m >= tgt - 0.001:
			gm.st["rise"] = false
			if tgt >= 0.97:
				gm.st["ring"] = 1.0
				Audio.play("bell")
				_trick("Hau den Lukas", 2000, "bell")
				g.run.bell = true
				g.confetti(q.x, q.y, gm.ground_z + 80, 30)
				g.popup("DING DONG!", Color("#ffd166"), 13.0)
			else:
				g.popup("%d %%  – mehr Tempo!" % int(tgt * 100), Color("#ff8c6a"), 9.0)
	else:
		m = maxf(0.0, m - dt * 0.5)
	gm.st["meter"] = m
	gm.st["ring"] = maxf(0.0, gm.st.get("ring", 0.0) - dt * 0.6)
	if gm.st.get("cool", 0.0) > 0:
		return
	var p = g.p
	if Vector2(p.x - q.x, p.y - q.y).length() > 15 or p.z > gm.ground_z + 6 or not (p.st in ["ground", "manual"]):
		return
	gm.st["cool"] = 2.0
	var power := clampf((p.s - 90.0) / 190.0, 0.05, 1.0)
	if p.land_t > 0:
		power = minf(1.0, power + 0.35)
	gm.st["tgt"] = power
	gm.st["rise"] = true
	Audio.play("bump")
	g.dust(q.x, q.y, gm.ground_z, 8)


const FUSE_TXT := {"moon": "MONDSCHWERKRAFT! 20 Sekunden lang fliegst du doppelt so hoch", "turbo": "TURBO! 15 Sekunden lang schneller",
	"party": "FEUERWERK! Doppelte Punkte für 15 Sekunden", "cash": "GELDREGEN! Sammel die Scheine ein"}


func _fuse(gm, q: Vector2) -> void:
	if gm.st.get("used", false):
		return
	var p = g.p
	if Vector2(p.x - q.x, p.y - q.y).length() > 14 or absf(p.z - gm.ground_z) > 14 or p.st in ["bail", "ride"]:
		return
	gm.st["used"] = true
	g.run.fuses = int(g.run.get("fuses", 0)) + 1
	Audio.play("fuse")
	g.toast(FUSE_TXT.get(gm.param, "BUMM!"), Color("#ff8c2a"))
	g.big_moment(0.05, 0.1, 0.4, Color(1, 0.6, 0.3))
	g.shake = maxf(g.shake, 0.25)
	match gm.param:
		"moon":
			lowgrav = 20.0
		"turbo":
			if turbo <= 0:
				_turbo_base = g.PS.maxPush
				g.PS.maxPush = _turbo_base * 1.35
			turbo = 15.0
			p.s = maxf(p.s, 260.0)
		"party":
			g.dbl = 15.0
			for k in 5:
				g.confetti(p.x + randf_range(-120, 120), p.y + randf_range(-80, 80), randf_range(80, 160), 30)
		"cash":
			g._scatter_cash(q.x, q.y, 14, 40, 200, 20.0, 25)


# ======================================================================= Rohrpost
func _tube_enter(gm, q: Vector2) -> void:
	if not ride.is_empty() or gm.st.get("cool", 0.0) > 0:
		return
	var p = g.p
	if Vector2(p.x - q.x, p.y - q.y).length() > 13 or not _on_floor(gm):
		return
	var to: Vector2 = Vector2(gm.target) - g.level.global_position
	var dist := q.distance_to(to)
	ride = {"kind": "tube", "gm": gm, "from": q, "to": to, "k": 0.0, "T": clampf(dist / 650.0, 0.7, 2.6), "z0": gm.ground_z}
	var tq: LevelGeo.Ground = g.geo.ground_at(to.x, to.y)
	ride.z1 = 0.0 if tq.h >= CC.WALL else tq.h
	ride.peak = clampf(dist * 0.12, 60.0, 220.0)
	_enter_ride()
	Audio.play("tube")
	g.popup("ROHRPOST!", Color("#7cf3ff"), 11.0)


func _up_tube(dt: float) -> void:
	var p = g.p
	ride.k += dt / ride.T
	var k: float = minf(1.0, ride.k)
	var e := k * k * (3 - 2 * k)
	var a: Vector2 = ride.from; var b: Vector2 = ride.to
	p.x = lerpf(a.x, b.x, e); p.y = lerpf(a.y, b.y, e)
	p.z = lerpf(ride.z0, ride.z1, e) + sin(PI * k) * ride.peak
	p.hd += dt * 9.0
	if randf() < dt * 40:
		g.parts.append({"x": p.x, "y": p.y, "z": p.z, "vx": 0.0, "vy": 0.0, "vz": 0.0, "life": 0.5, "max": 0.5, "col": Color(0.5, 0.9, 1.0, 0.7), "g": 0.0, "s": 2})
	if k >= 1.0:
		var d := (b - a).normalized()
		for gm2 in list:
			if gm2.kind == "tube" and gpos(gm2).distance_to(b) < 30:
				gm2.st["cool"] = 2.0
		_leave_ride()
		p.z = ride.z1
		p.st = "ground"
		p.m = atan2(d.y, d.x); p.hd = p.m
		p.s = 200.0
		ride = {}
		g.dust(p.x, p.y, p.z, 10)
		Audio.play("land")
		g.run.tubes = int(g.run.get("tubes", 0)) + 1


# ======================================================================= Kanone
func _cannon_path(gm, a: float) -> Array:
	var q: Vector2 = gpos(gm)
	var pts: Array = []
	var x: float = q.x; var y: float = q.y; var z: float = gm.ground_z + 14.0
	var vx := cos(a) * CANNON_V; var vy := sin(a) * CANNON_V; var vz := CANNON_VZ
	var dt := 1.0 / 30.0
	for i in 140:
		vz -= CC.G * dt
		x += vx * dt; y += vy * dt; z += vz * dt
		var gq: LevelGeo.Ground = g.geo.ground_at(x, y)
		var h: float = 0.0 if gq.h >= CC.WALL else gq.h
		pts.append(Vector3(x, y, z))
		if vz < 0 and z <= h:
			break
	return pts


## Richtung mit freier Landefläche suchen (Basisrichtung zuerst), Zielscheibe dort hinlegen
func _aim_cannon(gm) -> void:
	var best: float = gm.dir
	var found := false
	for k in 16:
		var a: float = gm.dir + (k / 2) * 0.39 * (1 if k % 2 == 0 else -1)
		var pts := _cannon_path(gm, a)
		var e: Vector3 = pts[pts.size() - 1]
		var ok := true
		var hc: float = g.geo.ground_at(e.x, e.y).h
		for o in [Vector2(0, 0), Vector2(24, 0), Vector2(-24, 0), Vector2(0, 24), Vector2(0, -24)]:
			var gq: LevelGeo.Ground = g.geo.ground_at(e.x + o.x, e.y + o.y)
			if gq.h >= CC.WALL or gq.ramp != null or (gq.h < 2 and CC.HAZ.has(g.geo.mat_at(e.x + o.x, e.y + o.y))) or absf(gq.h - hc) > 3:
				ok = false
		if ok:
			best = a; found = true
			break
	gm.st["base"] = best
	gm.st["aim"] = best
	var pts2 := _cannon_path(gm, best)
	var e2: Vector3 = pts2[pts2.size() - 1]
	if found:
		gm.st["tx"] = e2.x + g.level.global_position.x
		gm.st["ty"] = e2.y + g.level.global_position.y
		gm.st["tz"] = maxf(0.0, g.geo.ground_at(e2.x, e2.y).h)


func _cannon_enter(gm, q: Vector2) -> void:
	if not ride.is_empty() or gm.st.get("cool", 0.0) > 0:
		return
	var p = g.p
	if Vector2(p.x - q.x, p.y - q.y).length() > 14 or not _on_floor(gm):
		return
	ride = {"kind": "cannon", "gm": gm, "t": 0.0}
	gm.st["busy"] = true
	_enter_ride()
	p.x = q.x; p.y = q.y; p.z = gm.ground_z + 12
	Audio.play("bump")
	g.toast("KANONE: Sprungtaste feuert – triff die Zielscheibe!", Color("#ffd166"))


func _up_cannon(dt: float) -> void:
	var gm = ride.gm
	ride.t += dt
	var a: float = gm.st.base + sin(ride.t * 1.7) * 0.42
	gm.st["aim"] = a
	gm.st["path"] = _cannon_path(gm, a)
	var p = g.p
	p.hd = a; p.m = a
	if _jump_req or ride.t > 7.0:
		_jump_req = false
		var q: Vector2 = gpos(gm)
		gm.st["busy"] = false
		gm.st["cool"] = 2.0
		gm.st.erase("path")
		_leave_ride()
		ride = {}
		p.x = q.x; p.y = q.y; p.z = gm.ground_z + 14
		p.st = "ground"
		g.takeoff(CANNON_VZ, cos(a) * CANNON_V, sin(a) * CANNON_V)
		p.popped = true
		shot = {"gm": gm, "t": 0.0}
		Audio.play("boom")
		g.shake = maxf(g.shake, 0.3)
		g.big_moment(0.04, 0.1, 0.3, Color(1, 0.8, 0.5))
		for i in 14:
			var b := a + randf_range(-0.5, 0.5)
			g.parts.append({"x": q.x + cos(a) * 18, "y": q.y + sin(a) * 18, "z": gm.ground_z + 20, "vx": cos(b) * randf_range(30, 90), "vy": sin(b) * randf_range(30, 90),
				"vz": randf_range(10, 60), "life": 0.8, "max": 0.8, "col": Color(0.8, 0.8, 0.85, 0.7), "g": 0.0, "s": 2})
		g.run.cannon = int(g.run.get("cannon", 0)) + 1


func _shot_land() -> void:
	var gm = shot.gm
	shot = {}
	if not gm.st.has("tx") or g.p.st == "bail":
		return
	var t: Vector2 = Vector2(gm.st.tx, gm.st.ty) - g.level.global_position
	var d: float = t.distance_to(Vector2(g.p.x, g.p.y))
	if d < 26:
		_trick("Volltreffer", 3000, "bull")
		g.run.bull = true
		g.popup("VOLLTREFFER!", Color("#ff4d5e"), 14.0)
		g.confetti(g.p.x, g.p.y, g.p.z + 10, 36)
		Audio.play("cheer")
	elif d < 60:
		_trick("Zielscheibe", 800, "bull")
		g.popup("KNAPP DANEBEN", Color("#ffd166"), 10.0)


# ======================================================================= Fahrzeug + Rennen
const CAR_NAME := {"cart": "Einkaufswagen", "kart": "Kart", "forklift": "Gabelstapler", "sled": "Motorschlitten", "mower": "Rasenmäher", "golf": "Golfwagen"}


func _car_idle(gm, q: Vector2, dt: float) -> void:
	if not ride.is_empty() and ride.gm == gm:
		return
	# allein gelassen: nach einer Weile zurück nach Hause
	if gm.position.distance_to(gm.get_meta("home")) > 4:
		gm.st["idle"] = gm.st.get("idle", 0.0) + dt
		if gm.st.idle > 20.0 and Vector2(g.p.x - q.x, g.p.y - q.y).length() > 260:
			gm.position = gm.get_meta("home")
			gm.st.hd = gm.dir; gm.st.s = 0.0; gm.st.idle = 0.0
			var hq: Vector2 = gpos(gm)
			var gq: LevelGeo.Ground = g.geo.ground_at(hq.x, hq.y)
			gm.ground_z = 0.0 if gq.h >= CC.WALL else gq.h
			gm.st.z = gm.ground_z
	if gm.st.get("cool", 0.0) > 0 or not ride.is_empty():
		return
	var p = g.p
	if Vector2(p.x - q.x, p.y - q.y).length() > 16 or absf(p.z - gm.st.z) > 8 or not (p.st in ["ground", "manual"]):
		return
	ride = {"kind": "car", "gm": gm}
	gm.st["busy"] = true
	gm.st.s = minf(p.s, 120.0)
	gm.st.idle = 0.0
	_enter_ride()
	Audio.play("horn")
	var home: Vector2 = gm.get_meta("home")
	var course: Dictionary = gm.get_meta("course")
	if course.get("lazy", false):
		course = _build_course(gm)
		gm.set_meta("course", course)
	if gm.position.distance_to(home) < 30 and not course.get("gates", []).is_empty() and g.mode != "tutorial":
		race = {"gm": gm, "gates": course.gates, "i": 0, "t": 0.0, "limit": float(course.limit)}
		g.toast("%s-RENNEN: %d Tore, Ziel unter %d s  (Sprungtaste = aussteigen)" % [CAR_NAME.get(gm.param, "Fahrzeug").to_upper(), course.gates.size(), int(course.limit)], Color("#3ddc97"))
	else:
		g.toast("%s: Richtung = fahren, L = hupen, Sprungtaste = aussteigen" % CAR_NAME.get(gm.param, "Fahrzeug"), Color("#3ddc97"))


func _up_car(dt: float) -> void:
	var gm = ride.gm
	var p = g.p
	var st: Dictionary = gm.st
	var q: Vector2 = gpos(gm)
	var vmax := 290.0 if gm.param != "forklift" else 240.0
	var dv: Vector2 = Ctl.dir_vec()
	var s: float = st.s
	var hd0: float = st.hd
	if st.get("rev", 0.0) > 0:
		# festgefahren: kurz automatisch zurücksetzen
		st.rev -= dt
		s = -90.0
		dv = Vector2.ZERO
	if not st.air:
		if dv != Vector2.ZERO:
			var want := atan2(dv.y, dv.x)
			var diff := CC.norm(want - st.hd)
			if absf(diff) > 2.4 and s > 40:
				s = maxf(0.0, s - 420.0 * dt)
			else:
				var rate := 3.0 * clampf(absf(s) / 90.0, 0.35, 1.0)
				st.hd += clampf(diff, -rate * dt, rate * dt)
				if absf(diff) < 1.3:
					s = minf(vmax, s + 240.0 * dt)
				elif s > 150:
					# Arcade-Hilfe: in engen Kurven selbst bremsen
					s -= 260.0 * dt
		elif st.get("rev", 0.0) <= 0:
			s = move_toward(s, 0.0, 90.0 * dt)
	var nx := q.x + cos(st.hd) * s * dt
	var ny := q.y + sin(st.hd) * s * dt
	var gq: LevelGeo.Ground = g.geo.ground_at(nx, ny)
	var h: float = 0.0 if gq.h >= CC.WALL else gq.h
	var mvv := Vector2(nx - q.x, ny - q.y)
	var blocked: bool = mvv.length() > 0.001 and not _car_free(nx, ny, st.z, mvv)
	if blocked:
		# an Wänden entlanggleiten statt abprallen
		var xfirst := absf(nx - q.x) >= absf(ny - q.y)
		for k in 2:
			if blocked and (k == 0) == xfirst and absf(nx - q.x) > 0.01 and _car_free(nx, q.y, st.z, Vector2(nx - q.x, 0)):
				ny = q.y; blocked = false
			elif blocked and (k == 0) != xfirst and absf(ny - q.y) > 0.01 and _car_free(q.x, ny, st.z, Vector2(0, ny - q.y)):
				nx = q.x; blocked = false
		if blocked and mvv.length() > 0.2:
			# schmales Hindernis (Laterne, Pfosten) genau voraus: seitlich daran vorbeischieben
			var perp := Vector2(-mvv.y, mvv.x).normalized()
			for side in [1.0, -1.0]:
				var tq: Vector2 = q + perp * side * 1.5 + mvv * 0.6
				if blocked and _car_free(tq.x, tq.y, st.z, tq - q):
					nx = tq.x; ny = tq.y; blocked = false
		if not blocked:
			s *= 1.0 - 1.5 * dt
			gq = g.geo.ground_at(nx, ny)
			h = 0.0 if gq.h >= CC.WALL else gq.h
	if blocked:
		st.blk = st.get("blk", 0.0) + dt
		if st.blk > 0.5 and absf(s) < 60 and dv != Vector2.ZERO:
			st.rev = 0.45
			st.blk = 0.0
	else:
		st.blk = 0.0
	if blocked:
		if absf(s) > 120:
			Audio.play("bump")
			g.shake = maxf(g.shake, 0.12)
			g.dust(nx, ny, st.z, 6)
		s = -s * 0.3
		nx = q.x; ny = q.y
		h = st.z if not st.air else h
	q = Vector2(nx, ny)
	if st.air:
		st.vz -= g.grav() * dt
		st.z += st.vz * dt
		if st.z <= h:
			st.z = h; st.air = false; st.vz = 0.0
			Audio.play("land", 0.9, 0.8)
			g.dust(q.x, q.y, h, 8)
			if st.get("airt", 0.0) > 0.35:
				_trick("Fahrzeug-Sprung", int(st.airt * 600), "carjump")
			st.airt = 0.0
		else:
			st.airt = st.get("airt", 0.0) + dt
	elif h < st.z - 3.0:
		st.air = true
		var up := 0.0
		if gq.ramp == null:
			var bq: LevelGeo.Ground = g.geo.ground_at(q.x - cos(st.hd) * 8, q.y - sin(st.hd) * 8)
			if bq.ramp != null:
				up = minf(260.0, s * 0.7)
		st.vz = up
	else:
		st.z = h
	# Gefahr unter dem Fahrzeug
	if not st.air and h < 2 and CC.HAZ.has(g.geo.mat_at(q.x, q.y)):
		g.popup("PLATSCH!", Color("#7cc4ff"), 12.0)
		Audio.play("splash")
		_car_exit(false)
		gm.position = gm.get_meta("home")
		st.hd = gm.dir; st.s = 0.0
		var hq: Vector2 = gpos(gm)
		var hg: LevelGeo.Ground = g.geo.ground_at(hq.x, hq.y)
		gm.ground_z = 0.0 if hg.h >= CC.WALL else hg.h
		st.z = gm.ground_z
		g.hazard_hit("water")
		return
	# im Rennen festgefahren: nach 4 s zurück ans letzte Tor
	if not race.is_empty() and race.gm == gm and Ctl.dir_vec() != Vector2.ZERO:
		if q.distance_to(st.get("ref", Vector2(-1e9, -1e9))) > 45.0:
			st.ref = q
			st.stuck_t = 0.0
		st.stuck_t = st.get("stuck_t", 0.0) + dt
		race.since = race.get("since", 0.0) + dt
		if st.stuck_t > 4.0 or race.since > 14.0:
			race.since = 0.0
			st.stuck_t = 0.0
			st.rev = 0.0
			var gts: Array = race.gates
			var back: Vector2 = gts[race.i - 1] if race.i > 0 else Vector2(gm.get_meta("home")) - g.level.global_position
			var nxt: Vector2 = gts[race.i]
			q = back
			var bq: LevelGeo.Ground = g.geo.ground_at(q.x, q.y)
			h = 0.0 if bq.h >= CC.WALL else bq.h
			st.z = h
			st.hd = (nxt - back).angle()
			s = 0.0
			st.ref = q
			g.popup("ZURÜCK ZUM LETZTEN TOR", Color("#ffd166"), 10.0)
			g.dust(q.x, q.y, h, 12)
	else:
		st.stuck_t = 0.0
	st.s = s
	gm.position = q + g.level.global_position
	gm.ground_z = h
	p.x = q.x; p.y = q.y; p.z = st.z + 7.0
	p.m = st.hd; p.hd = st.hd; p.s = absf(s)
	p.safe_x = p.x; p.safe_y = p.y
	_motor_t -= dt
	if _motor_t <= 0:
		_motor_t = 0.45
		Audio.play("motor", 0.35 + absf(s) / vmax * 0.4, 0.7 + absf(s) / vmax * 0.7)
	if absf(s) > 200 and randf() < dt * 20:
		g.dust(q.x - cos(st.hd) * 12, q.y - sin(st.hd) * 12, st.z, 1)
	# Rennen
	if not race.is_empty() and race.gm == gm:
		race.t += dt
		var gates: Array = race.gates
		var hit := -1
		for j in range(race.i, mini(race.i + 4, gates.size())):
			if q.distance_to(gates[j]) < 48:
				hit = j
				break
		if hit > race.i:
			# Tore ausgelassen: je Tor 3 Sekunden Strafe (wie beim Torlauf)
			var miss: int = hit - race.i
			race.t += 3.0 * miss
			g.popup("TOR VERPASST +%d s" % (3 * miss), Color("#ff6b81"), 10.0)
			race.i = hit
		var gp: Vector2 = gates[race.i]
		if hit >= 0:
			race.i += 1
			race.since = 0.0
			Audio.play("gate", 1.0, 1.0 + race.i * 0.02)
			g.ring(gp.x, gp.y, h, 34, Color("#3ddc97"), 0.5)
			if race.i >= gates.size():
				_race_finish()
			else:
				g.popup("TOR %d/%d" % [race.i, gates.size()], Color("#3ddc97"), 9.0)
		elif race.t > race.limit * 2.5:
			g.toast("Rennen abgebrochen – zu langsam", Color("#ff6b81"))
			race = {}


## Fahrzeug passt an diese Stelle (Kreis mit Radius 11 um den Mittelpunkt, Stufen bis 12 px)
func _car_free(x: float, y: float, z: float, mv := Vector2.ZERO) -> bool:
	for o: Vector2 in [Vector2.ZERO, Vector2(11, 0), Vector2(-11, 0), Vector2(0, 11), Vector2(0, -11), Vector2(8, 8), Vector2(-8, 8), Vector2(8, -8), Vector2(-8, -8)]:
		# nur die Vorderkante in Bewegungsrichtung prüfen (Dinge, die man schon berührt, halten nicht fest)
		if mv != Vector2.ZERO and o.dot(mv.normalized()) < -5.0:
			continue
		var cq: LevelGeo.Ground = g.geo.ground_at(x + o.x, y + o.y)
		# Kanten bis 12 px nimmt das Fahrzeug, Rampen auch steiler (dann fliegt es oben ab)
		if cq.h >= CC.WALL or cq.h - z > (26.0 if cq.ramp != null else 12.0):
			return false
		# Wasser, Lava, Abgrund: Bordstein-Effekt, das Fahrzeug fährt nicht hinein (auf gleicher Höhe)
		if cq.h < 2 and CC.HAZ.has(g.geo.mat_at(x + o.x, y + o.y)):
			return false
	return true


## Stoßen die vorderen Ecken (in Fahrtrichtung a) an eine Wand oder ein zu hohes Hindernis?
func _car_hits(gm, x: float, y: float, a: float, z: float) -> bool:
	for side in [-1.0, 1.0]:
		var cx: float = x + cos(a) * gm.size.x * 0.5 + cos(a + PI / 2) * side * gm.size.y * 0.45
		var cy: float = y + sin(a) * gm.size.x * 0.5 + sin(a + PI / 2) * side * gm.size.y * 0.45
		var cq: LevelGeo.Ground = g.geo.ground_at(cx, cy)
		if cq.h >= CC.WALL or cq.h - z > 12.0:
			return true
	return false


func _race_finish() -> void:
	var gm = race.gm
	var t: float = race.t
	var lid: String = g.level.level_id
	if not Save.d.has("gim_best"):
		Save.d.gim_best = {}
	var best: float = float(Save.d.gim_best.get(lid, 9999.0))
	var rec := t < best
	if rec:
		Save.d.gim_best[lid] = t
		Save.persist()
	var ok: bool = t <= race.limit
	g.run.race_t = t
	if ok:
		g.run.race_ok = true
	_trick("Rennsieg" if ok else "Ziel", 4000 if ok else 1500, "race")
	if ok:
		g.toast("ZIEL! %.1f s – unter %d s!" % [t, int(race.limit)], Color("#3ddc97"))
	else:
		g.toast("ZIEL! %.1f s (Zielzeit: unter %d s)" % [t, int(race.limit)], Color("#ffd166"))
	if rec:
		g.toast("NEUE BESTZEIT!", Color("#7cf3ff"))
	g.confetti(g.p.x, g.p.y, g.p.z + 20, 40)
	Audio.play("goal")
	if ok:
		Audio.play("cheer")
	race = {}


func _car_exit(jump: bool) -> void:
	var gm = ride.gm
	var p = g.p
	gm.st["busy"] = false
	gm.st["cool"] = 1.5
	gm.st["idle"] = 0.0
	var s: float = gm.st.s
	var hd: float = gm.st.hd
	gm.st.s = 0.0
	_leave_ride()
	ride = {}
	if not race.is_empty():
		g.toast("Rennen abgebrochen", Color("#ff6b81"))
		race = {}
	if jump:
		p.st = "ground"
		p.z = gm.st.z + 7
		g.takeoff(230, cos(hd) * absf(s) * 0.8, sin(hd) * absf(s) * 0.8)
		p.popped = true
	else:
		p.st = "ground"
		p.z = gm.st.z


# ======================================================================= Fahrt-Zustand
func _enter_ride() -> void:
	var p = g.p
	if p.st == "ground" and p.land_win > 0:
		g.bank_combo()
	p.st = "ride"
	p.flip = null; p.grab = null; p.gr = null; p.man = null; p.lip = null; p.wr = null
	p.charge = 0; p.crouch = 0
	p.skip_release = Ctl.held.get("ollie", false)
	_jump_req = false


func _leave_ride() -> void:
	pass


func up_ride(dt: float) -> void:
	if ride.is_empty():
		g.p.st = "ground"
		return
	match ride.kind:
		"car": _up_car(dt)
		"cannon": _up_cannon(dt)
		"tube": _up_tube(dt)


## Sprungtaste während einer Fahrt
func on_jump() -> void:
	if ride.is_empty():
		return
	match ride.kind:
		"car": _car_exit(true)
		"cannon": _jump_req = true


func on_grab() -> void:
	if not ride.is_empty() and ride.kind == "car":
		Audio.play("horn")
		for w in g.walkers:
			if Vector2(w.x - g.p.x, w.y - g.p.y).length() < 120:
				w.stun = 0.6


## Fahrt sofort beenden (Zeit um, Neustart)
func force_exit() -> void:
	if ride.is_empty():
		return
	match ride.kind:
		"car": _car_exit(false)
		"cannon":
			ride.gm.st["busy"] = false
			ride = {}
			g.p.st = "ground"
		"tube":
			ride.k = 1.0
			_up_tube(0.0)


func hud_lines() -> Array:
	var out: Array = []
	if not race.is_empty():
		out.append([Loc.T("Rennen") + "  %.1f s / %d s" % [race.t, int(race.limit)], Color("#3ddc97") if race.t <= race.limit else Color("#ff6b81")])
		out.append([Loc.T("Tor") + " %d/%d" % [race.i + 1, race.gates.size()], Color(1, 1, 1, 0.8)])
	if lowgrav > 0:
		out.append([Loc.T("Mondschwerkraft") + " %d s" % int(ceil(lowgrav)), Color("#c9a7ff")])
	if turbo > 0:
		out.append([Loc.T("Turbo") + " %d s" % int(ceil(turbo)), Color("#ff8c2a")])
	return out


# ======================================================================= Rennstrecke bauen
## Strecke für das Fahrzeug: befahrbares Raster ab dem Startplatz, 7 weit auseinanderliegende Ankerpunkte im Kreis,
## dazwischen kürzeste Wege; alle GATE_STEP Pixel ein Tor, das letzte Tor ist wieder am Start.
## Prüfpunkte je Rasterzelle: 5 × 5 im Abstand von 10 px (findet auch schmale Ledges, hält Abstand zu Hindernissen)
const _OFFS := [Vector2(-20, -20), Vector2(-10, -20), Vector2(0, -20), Vector2(10, -20), Vector2(20, -20), Vector2(-20, -10), Vector2(-10, -10), Vector2(0, -10), Vector2(10, -10), Vector2(20, -10), Vector2(-20, 0), Vector2(-10, 0), Vector2(10, 0), Vector2(20, 0), Vector2(-20, 10), Vector2(-10, 10), Vector2(0, 10), Vector2(10, 10), Vector2(20, 10), Vector2(-20, 20), Vector2(-10, 20), Vector2(0, 20), Vector2(10, 20), Vector2(20, 20)]


func _build_course(gm) -> Dictionary:
	var best := {}
	for r in [COURSE_R, COURSE_R * 0.8, COURSE_R * 0.65, COURSE_R * 0.5]:
		var c := _build_course_r(gm, r)
		if c.get("gates", []).is_empty():
			continue
		if best.is_empty() or c.len < best.len:
			best = c
		if c.len <= 8600.0:
			return c
	return best if not best.is_empty() else {"gates": [], "limit": 0}


func _build_course_r(gm, radius: float) -> Dictionary:
	var geo: LevelGeo = g.geo
	var C := CAR_GRID
	var cw := int(geo.W / C); var chh := int(geo.H / C)
	var hs := PackedFloat32Array(); hs.resize(cw * chh)
	for yy in chh:
		for xx in cw:
			var x := xx * C + C / 2.0; var y := yy * C + C / 2.0
			var h := -1.0
			var gq: LevelGeo.Ground = geo.ground_at(x, y)
			if gq.h < CC.WALL and not (gq.h < 2 and CC.HAZ.has(geo.mat_at(x, y))):
				h = gq.h
				for o in _OFFS:
					var oq: LevelGeo.Ground = geo.ground_at(x + o.x, y + o.y)
					if oq.h >= CC.WALL or absf(oq.h - gq.h) > 8 or (oq.h < 2 and CC.HAZ.has(geo.mat_at(x + o.x, y + o.y))):
						h = -1.0
						break
			hs[yy * cw + xx] = h
	var home: Vector2 = gm.get_meta("home") - g.level.global_position
	var s0 := Vector2i(clampi(int(home.x / C), 0, cw - 1), clampi(int(home.y / C), 0, chh - 1))
	if hs[s0.y * cw + s0.x] < 0:
		var bestd := 1e9
		for dy in range(-3, 4):
			for dx in range(-3, 4):
				var c := s0 + Vector2i(dx, dy)
				if c.x >= 0 and c.y >= 0 and c.x < cw and c.y < chh and hs[c.y * cw + c.x] >= 0 and dx * dx + dy * dy < bestd:
					bestd = dx * dx + dy * dy; s0 = c
	var reach := _bfs(hs, cw, chh, s0)
	var cells: Array = []
	var R2 := float(radius / C) * float(radius / C)
	for i in reach.dist.size():
		if reach.dist[i] >= 0 and Vector2(i % cw - s0.x, i / cw - s0.y).length_squared() < R2 and reach.dist[i] * C < radius * 1.25:
			cells.append(i)
	if cells.size() < 200:
		return {"gates": [], "limit": 0}
	# Ankerpunkte: weit voneinander entfernt (Farthest-Point-Sampling, deterministisch)
	var anchors: Array = [s0]
	var mind := PackedFloat32Array(); mind.resize(cells.size())
	for k in cells.size():
		var c: int = cells[k]
		mind[k] = Vector2(c % cw - s0.x, c / cw - s0.y).length()
	for n in 4:
		var bi := 0
		for k in cells.size():
			if mind[k] > mind[bi]: bi = k
		var c: int = cells[bi]
		var a := Vector2i(c % cw, c / cw)
		anchors.append(a)
		for k in cells.size():
			var c2: int = cells[k]
			mind[k] = minf(mind[k], Vector2(c2 % cw - a.x, c2 / cw - a.y).length())
	# im Kreis um den Schwerpunkt sortieren, ab dem Start
	var cen := Vector2.ZERO
	for a in anchors: cen += Vector2(a)
	cen /= anchors.size()
	var rest: Array = anchors.slice(1)
	var a0 := atan2(s0.y - cen.y, s0.x - cen.x)
	rest.sort_custom(func(u, v): return fposmod(atan2(u.y - cen.y, u.x - cen.x) - a0, TAU) < fposmod(atan2(v.y - cen.y, v.x - cen.x) - a0, TAU))
	var order: Array = [s0] + rest + [s0]
	var path: Array = []
	for i in order.size() - 1:
		var seg := _bfs_path(hs, cw, chh, order[i], order[i + 1])
		if seg.is_empty():
			continue
		if not path.is_empty():
			seg.pop_front()
		path.append_array(seg)
	# kurze Sackgassen herausschneiden: kehrt der Weg nach wenigen Zellen über dieselbe Zelle zurück, fällt das Stück weg (keine Wenden auf engem Raum)
	var clean: Array = []
	var seen := {}
	for c in path:
		var key: int = c.y * cw + c.x
		if seen.has(key) and c != path[path.size() - 1] and clean.size() - int(seen[key]) < 16:
			var k: int = seen[key]
			for j in range(k + 1, clean.size()):
				seen.erase(clean[j].y * cw + clean[j].x)
			clean.resize(k + 1)
		else:
			seen[key] = clean.size()
			clean.append(c)
	path = clean
	if path.size() < 10:
		return {"gates": [], "limit": 0}
	var gates: Array = []
	var acc := 0.0
	var total := 0.0
	var prev: Vector2 = Vector2(path[0]) * C + Vector2(C, C) / 2.0
	for i in range(1, path.size()):
		var pt: Vector2 = Vector2(path[i]) * C + Vector2(C, C) / 2.0
		var d := pt.distance_to(prev)
		acc += d; total += d
		prev = pt
		if acc >= GATE_STEP and i < path.size() - 4 and i > 2:
			# nur auf geraden Stücken (keine Richtungsänderung zwei Zellen davor und danach)
			var da: Vector2i = path[i] - path[i - 2]
			var db: Vector2i = path[i + 2] - path[i]
			if da == db:
				acc = 0.0
				gates.append(pt)
	gates.append(Vector2(path[path.size() - 1]) * C + Vector2(C, C) / 2.0)
	var limit := ceilf((total / 150.0 + 10.0) / 5.0) * 5.0
	var pts: Array = []
	for c in path:
		pts.append(Vector2(c) * C + Vector2(C, C) / 2.0)
	return {"gates": gates, "limit": limit, "len": total, "path": pts}


func _nb(hs: PackedFloat32Array, cw: int, chh: int, c: Vector2i) -> Array:
	var out: Array = []
	var h0: float = hs[c.y * cw + c.x]
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var q: Vector2i = c + d
		if q.x < 0 or q.y < 0 or q.x >= cw or q.y >= chh:
			continue
		var h1: float = hs[q.y * cw + q.x]
		if h1 < 0 or h1 - h0 > 10.0 or h0 - h1 > 40.0:
			continue
		out.append(q)
	return out


func _bfs(hs: PackedFloat32Array, cw: int, chh: int, s0: Vector2i) -> Dictionary:
	var dist := PackedInt32Array(); dist.resize(cw * chh); dist.fill(-1)
	dist[s0.y * cw + s0.x] = 0
	var qu: Array = [s0]
	var head := 0
	while head < qu.size():
		var c: Vector2i = qu[head]; head += 1
		for q in _nb(hs, cw, chh, c):
			var i: int = q.y * cw + q.x
			if dist[i] < 0:
				dist[i] = dist[c.y * cw + c.x] + 1
				qu.append(q)
	return {"dist": dist}


func _bfs_path(hs: PackedFloat32Array, cw: int, chh: int, a: Vector2i, b: Vector2i) -> Array:
	var prev := PackedInt32Array(); prev.resize(cw * chh); prev.fill(-2)
	prev[a.y * cw + a.x] = -1
	var qu: Array = [a]
	var head := 0
	var bi := b.y * cw + b.x
	while head < qu.size():
		var c: Vector2i = qu[head]; head += 1
		if c == b:
			break
		for q in _nb(hs, cw, chh, c):
			var i: int = q.y * cw + q.x
			if prev[i] == -2:
				prev[i] = c.y * cw + c.x
				qu.append(q)
	if prev[bi] == -2:
		return []
	var out: Array = []
	var i := bi
	while i != -1:
		out.push_front(Vector2i(i % cw, i / cw))
		i = prev[i]
	return out
