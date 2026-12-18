extends Node2D
## Flugverkehr im Erdgeschoss: Flugzeuge landen, rollen zum Gate, parken, werden zurückgeschoben und starten.
## Daten (Landebahn, Rollweg, Abstellpositionen) kommen aus AirportLayout.

const LIVERIES := [
	{"body": Color("#f3f5fa"), "stripe": Color("#d64550"), "tail": Color("#d64550"), "name": "CC"},
	{"body": Color("#f3f5fa"), "stripe": Color("#2f62c8"), "tail": Color("#1f3f8a"), "name": "BL"},
	{"body": Color("#f3f5fa"), "stripe": Color("#2f9e6b"), "tail": Color("#f2b13c"), "name": "GR"},
	{"body": Color("#e9e2d6"), "stripe": Color("#7a3fb8"), "tail": Color("#7a3fb8"), "name": "VI"},
	{"body": Color("#2a2f45"), "stripe": Color("#ffd166"), "tail": Color("#ffd166"), "name": "NX"},
]

var game
var planes: Array = []          ## {pos, hd, alt, spd, path, i, state, stand, timer, scale, liv, node, shadow}
var stands: Array = []          ## [{"x","y","plane"}]
var _sched := 8.0
var _bonus_cool := 0.0


func setup(g) -> void:
	game = g
	add_to_group("air_traffic")
	stands = []
	for s in AirportLayout.STANDS:
		stands.append({"x": float(s.x), "y": float(s.y), "plane": null})
	# Zu Beginn stehen schon Flugzeuge an den meisten Gates
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for st in stands:
		if rng.randf() < 0.85:
			var pl := _make(Vector2(st.x, st.y), PI / 2, 0.0, rng.randi() % LIVERIES.size(), rng.randf_range(0.85, 1.15))
			pl.state = "parked"
			pl.timer = rng.randf_range(20, 160)
			pl.stand = st
			st.plane = pl


func _make(pos: Vector2, hd: float, alt: float, liv: int, sc: float) -> Dictionary:
	var pl := {"pos": pos, "hd": hd, "alt": alt, "spd": 0.0, "path": [], "i": 0, "state": "", "stand": null, "timer": 0.0, "scale": sc, "liv": liv, "rev": false}
	var sh := Node2D.new()
	sh.set_script(load("res://scripts/adventure/plane_view.gd"))
	sh.set("pl", pl)
	sh.set("shadow", true)
	sh.z_as_relative = false
	sh.z_index = -7
	add_child(sh)
	var nd := Node2D.new()
	nd.set_script(load("res://scripts/adventure/plane_view.gd"))
	nd.set("pl", pl)
	game.level.get_node("Objects").add_child(nd)
	pl.node = nd
	pl.shadow = sh
	planes.append(pl)
	return pl


func _remove(pl: Dictionary) -> void:
	if is_instance_valid(pl.node): pl.node.queue_free()
	if is_instance_valid(pl.shadow): pl.shadow.queue_free()
	planes.erase(pl)


## Wegpunkt: [x, y, Tempo, Höhe, rückwärts?]
func _wp(x: float, y: float, spd: float, alt := 0.0, rev := false) -> Array:
	return [Vector2(x, y), spd, alt, rev]


func _depart(pl: Dictionary) -> void:
	var st: Dictionary = pl.stand
	var L := AirportLayout
	var path := [
		_wp(st.x, L.PUSH_Y, 18, 0, true),                 # zurückschieben
		_wp(st.x, L.TAXI_Y, 55),                           # zum Rollweg
		_wp(L.HOLD_X, L.TAXI_Y, 70),                       # zum Anfang der Bahn
		_wp(L.HOLD_X, L.RWY_Y, 40),                        # auf die Bahn
		_wp(L.HOLD_X + 400, L.RWY_Y, 90),
		_wp(L.LIFTOFF_X, L.RWY_Y, 300),                    # Startlauf
		_wp(L.LIFTOFF_X + 2500, L.RWY_Y - 200, 340, 260),  # Steigflug
		_wp(L.W + 1500, L.RWY_Y - 500, 380, 600),
	]
	st.plane = null
	pl.stand = null
	pl.path = path
	pl.i = 0
	pl.state = "move"
	pl.spd = 0.0


func _arrive(st: Dictionary) -> void:
	var L := AirportLayout
	var pl := _make(Vector2(-1800, L.RWY_Y - 300), 0.0, 420.0, randi() % LIVERIES.size(), randf_range(0.85, 1.15))
	pl.spd = 320.0
	pl.path = [
		_wp(L.TOUCH_X, L.RWY_Y, 260, 0),                   # Landeanflug, Aufsetzen
		_wp(L.EXIT_X, L.RWY_Y, 60),                        # Ausrollen
		_wp(L.EXIT_X, L.TAXI_Y, 50),                       # abbiegen
		_wp(st.x, L.TAXI_Y, 70),                           # zum Gate rollen
		_wp(st.x, st.y, 25),                               # einparken
	]
	pl.state = "move"
	pl.stand = st
	st.plane = pl


func _moving() -> int:
	var n := 0
	for pl in planes:
		if pl.state == "move":
			n += 1
	return n


func _process(dt: float) -> void:
	if game == null or not game.active:
		return
	if game.paused:
		dt = 0.0
	_bonus_cool = maxf(0, _bonus_cool - dt)
	# Zeitplan: abwechselnd Starts und Landungen
	_sched -= dt
	if _sched <= 0 and _moving() < 3:
		_sched = randf_range(22, 40)
		var free := stands.filter(func(s): return s.plane == null)
		var ready := planes.filter(func(p): return p.state == "parked" and p.timer <= 0)
		if (randf() < 0.5 or ready.is_empty()) and not free.is_empty():
			_arrive(free[randi() % free.size()])
		elif not ready.is_empty():
			_depart(ready[randi() % ready.size()])
	for pl in planes.duplicate():
		match pl.state:
			"parked":
				pl.timer -= dt
			"move":
				_step(pl, dt)
		_collide(pl)


func _step(pl: Dictionary, dt: float) -> void:
	if pl.i >= pl.path.size():
		if pl.stand != null:
			pl.state = "parked"
			pl.timer = randf_range(60, 180)
			pl.hd = PI / 2
		else:
			_remove(pl)
		return
	var wp: Array = pl.path[pl.i]
	var tgt: Vector2 = wp[0]
	var to := tgt - Vector2(pl.pos)
	var d := to.length()
	# Tempo und Höhe weich angleichen
	var want: float = wp[1]
	pl.spd = move_toward(pl.spd, want, (60.0 if want > pl.spd else 45.0) * dt)
	var step: float = pl.spd * dt
	if d > 0.5:
		var rev: bool = wp[3]
		var dir := to / d
		var want_hd := dir.angle() + (PI if rev else 0.0)
		pl.hd = lerp_angle(pl.hd, want_hd, minf(1.0, dt * (1.2 if pl.alt > 5 else 2.2)))
		# erst ausrichten, dann rollen (außer beim Fliegen/Zurückschieben)
		var ang := absf(wrapf(want_hd - pl.hd, -PI, PI))
		if ang > 0.35 and pl.alt < 5 and not rev:
			step *= 0.15
		pl.pos = Vector2(pl.pos) + dir * minf(step, d)
		var prev_alt: float = pl.path[pl.i - 1][2] if pl.i > 0 else pl.alt
		var tgt_alt: float = wp[2]
		if absf(tgt_alt - pl.alt) > 0.1:
			pl.alt = move_toward(pl.alt, tgt_alt, absf(tgt_alt - prev_alt) / maxf(1.0, d / maxf(1.0, step)) + 0.5 * dt * 60)
	if d <= maxf(step, 4.0):
		pl.pos = tgt
		pl.alt = float(wp[2])
		pl.i += 1


## Am Boden: Reinfahren = Sturz, Drüberspringen = Bonus
func _collide(pl: Dictionary) -> void:
	if pl.alt > 6 or game.p.st == "bail":
		return
	var rel := (Vector2(game.p.x, game.p.y) - Vector2(pl.pos)).rotated(-float(pl.hd)) / (float(pl.scale) * 0.85)
	var on_body: bool = absf(rel.x) < 190 and absf(rel.y) < 20
	var on_eng: bool = rel.x > -30 and rel.x < 40 and absf(rel.y) > 60 and absf(rel.y) < 100
	if not (on_body or on_eng):
		return
	if game.p.st == "air" and game.p.z > 46:
		if _bonus_cool <= 0:
			_bonus_cool = 4.0
			game.add_trick("Flugzeug-Sprung", 5000, "hurdle")
			game.popup("FLUGZEUG-SPRUNG!", Color("#ffd166"), 14.0)
			game.big_moment(0.1, 0.1, 0.4, Color(1, 0.85, 0.4))
			Prog.add("hurdles")
	elif game.p.z < 40:
		game.popup("AUTSCH!", Color("#ff6b81"), 12.0)
		Adv.pending_hit = 28.0
		game.bail()
