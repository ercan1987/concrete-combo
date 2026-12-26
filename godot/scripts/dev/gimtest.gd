extends Node
## --gimtest [level-id]: prüft in jedem Level jedes Spaß-Objekt (Trampolin, Lüfter, Drehscheibe, Bumper, Zerbrechliches,
## Tauben, Hau den Lukas, Zünder, Rohrpost, Kanone) und fährt das Fahrzeug-Rennen mit einem Autopiloten ab.
## Aufruf: Godot --headless --path . --fixed-fps 60 -- --gimtest

var only := ""
var kinds := ""


func _ready() -> void:
	var ua := OS.get_cmdline_user_args()
	var i := ua.find("--gimtest")
	if i >= 0 and i + 1 < ua.size() and not ua[i + 1].begins_with("--"):
		only = ua[i + 1]
		if i + 2 < ua.size() and not ua[i + 2].begins_with("--"):
			kinds = ua[i + 2]
	_run.call_deferred()


func _f(n: int) -> void:
	for k in n:
		await get_tree().process_frame


func _put(g, x: float, y: float, m: float, s: float) -> void:
	var p = g.p
	g.gim.force_exit()
	p.st = "ground"
	p.x = x; p.y = y
	var gq: LevelGeo.Ground = g.geo.ground_at(x, y)
	p.z = 0.0 if gq.h >= CC.WALL else gq.h
	p.m = m; p.hd = m; p.s = s
	p.vx = 0; p.vy = 0; p.vz = 0
	p.safe_x = x; p.safe_y = y
	p.flip = null; p.grab = null; p.gr = null; p.man = null; p.lip = null; p.wr = null
	p.bail_t = 0


## Anfahrt aus der freiesten Richtung: erste Richtung, deren Strecke eben und frei ist
func _approach(g, q: Vector2, gz: float, dist: float) -> float:
	for a in [PI, 0.0, PI / 2, -PI / 2, PI * 0.75, -PI * 0.75, PI * 0.25, -PI * 0.25]:
		var ok := true
		for k in range(4, int(dist) + 1, 4):
			var x := q.x + cos(a) * k; var y := q.y + sin(a) * k
			var gq: LevelGeo.Ground = g.geo.ground_at(x, y)
			if gq.h >= CC.WALL or absf(gq.h - gz) > 1.5 or gq.ramp != null:
				ok = false
				break
		if ok:
			return a
	return PI


func _go(g, q: Vector2, gz: float, dist: float, s: float) -> void:
	var a := _approach(g, q, gz, dist + 6)
	_put(g, q.x + cos(a) * dist, q.y + sin(a) * dist, a + PI, s)


func _run() -> void:
	var main = get_parent()
	Save.d.diff = 1
	var total_bad := 0
	for li in Data.level_info.size():
		var lid: String = Data.level_info[li].id
		if only != "" and lid != only:
			continue
		var tl := Time.get_ticks_msec()
		main.start_level(li, "free")
		print("  load ", lid, " ", Time.get_ticks_msec() - tl, " ms")
		await _f(20)
		var g = main.game
		var res := {}
		var bad: Array = []
		for gm in g.gim.list:
			var q: Vector2 = g.gim.gpos(gm)
			var k: String = gm.kind
			if kinds != "" and not kinds.contains(k):
				continue
			var ok := false
			gm.st["cool"] = 0.0
			match k:
				"tramp":
					_put(g, q.x, q.y + gm.size.y / 2.0 + 14, -PI / 2, 120)
					var peak := 0.0
					for f in 70:
						await _f(1)
						peak = maxf(peak, g.p.z - gm.ground_z)
					ok = peak > 80
				"fan":
					_put(g, q.x, q.y, 0, 0)
					var peak := 0.0
					for f in 90:
						await _f(1)
						peak = maxf(peak, g.p.z - gm.ground_z)
					ok = peak > 100
				"spin":
					_put(g, q.x + gm.size.x * 0.6, q.y, PI / 2, 10)
					g.p.z = gm.ground_z
					await _f(40)
					ok = g.p.s > 90 or g.p.st == "air"
				"bumper":
					var n0 := int(g.run.get("bumpers", 0))
					_go(g, q, gm.ground_z, 40, 180)
					await _f(30)
					ok = int(g.run.get("bumpers", 0)) > n0
				"smash":
					var n0 := int(g.run.get("smash", 0))
					_go(g, q, gm.ground_z, 44, 200)
					await _f(30)
					ok = int(g.run.get("smash", 0)) > n0
				"birds":
					_go(g, q, gm.ground_z, 70, 160)
					await _f(40)
					ok = gm.st.get("gone", false)
				"bell":
					g.run.bell = false
					_go(g, q, gm.ground_z, 40, 300)
					await _f(100)
					ok = g.run.get("bell", false)
					if not ok:
						print("   bell dbg p=", Vector2(g.p.x, g.p.y), " z=", g.p.z, " st=", g.p.st, " meter=", gm.st.get("tgt", -1), " q=", q)
				"fuse":
					_go(g, q, gm.ground_z, 30, 120)
					await _f(30)
					ok = gm.st.get("used", false)
					if not ok:
						print("   fuse dbg p=", Vector2(g.p.x, g.p.y), " z=", g.p.z, " gz=", gm.ground_z, " st=", g.p.st, " s=", g.p.s, " q=", q)
					g.gim.lowgrav = 0.0
				"tube":
					var to: Vector2 = Vector2(gm.target) - g.level.global_position
					_go(g, q, gm.ground_z, 24, 80)
					var started := false
					for f in 240:
						await _f(1)
						if g.p.st == "ride":
							started = true
						if started and g.p.st == "ground":
							break
					ok = started and Vector2(g.p.x, g.p.y).distance_to(to) < 40 and g.p.st == "ground"
				"cannon":
					var nb := int(g.run.get("cannon", 0))
					g.run.bull = false
					_go(g, q, gm.ground_z, 26, 80)
					await _f(30)
					var entered: bool = g.p.st == "ride"
					# auf die Mitte des Schwenks warten (sin = 0) und feuern
					var t0: float = g.gim.ride.get("t", 0.0) if entered else 0.0
					var wait := int(ceil((PI / 1.7 - fmod(t0, PI / 1.7)) * 60.0))
					await _f(wait)
					g.gim.on_jump()
					for f in 200:
						await _f(1)
						if g.p.st != "air" and g.p.st != "ride":
							break
					await _f(4)
					ok = entered and int(g.run.get("cannon", 0)) > nb and gm.st.has("tx")
					res["cannon_bull"] = res.get("cannon_bull", 0) + (1 if g.run.get("bull", false) else 0)
				"car":
					ok = await _drive(g, gm, res)
			if not res.has(k):
				res[k] = [0, 0]
			res[k][1] += 1
			if ok:
				res[k][0] += 1
			else:
				bad.append("%s@%d,%d" % [k, int(q.x), int(q.y)])
		Ctl.ana_on = false
		var line := "GIM %-10s" % lid
		for k in res:
			if res[k] is Array:
				line += " %s=%d/%d" % [k, res[k][0], res[k][1]]
			else:
				line += " %s=%s" % [k, str(res[k])]
		print(line)
		if not bad.is_empty():
			print("   FEHL: ", ", ".join(bad))
		total_bad += bad.size()
	print("GIM DONE bad=%d" % total_bad)
	get_tree().quit()


## Autopilot: lenkt zum nächsten Tor, meldet Zeit gegen Zeitlimit
func _drive(g, gm, res: Dictionary) -> bool:
	var q: Vector2 = g.gim.gpos(gm)
	_go(g, q, gm.ground_z, 34, 80)
	await _f(30)
	if g.p.st != "ride" or g.gim.race.is_empty():
		res["race"] = "kein Start (gates=%d)" % gm.get_meta("course").get("gates", []).size()
		return false
	var rc: Dictionary = g.gim.race
	var gates: Array = rc.gates
	var lim: float = rc.limit
	Ctl.ana_on = true
	var stuck := 0
	var lastp := Vector2(g.p.x, g.p.y)
	var path: Array = gm.get_meta("course").path
	var pi := 0
	for f in int(lim * 2.2 * 60):
		if g.gim.race.is_empty():
			break
		# dem Streckenpfad folgen (nächster Punkt voraus, 3 Zellen Vorschau)
		var me := Vector2(g.p.x, g.p.y)
		var bi := pi
		if me.distance_to(path[pi]) > 120:
			# zurückgesetzt: nächsten Pfadpunkt neu suchen
			for j in path.size():
				if me.distance_to(path[j]) < me.distance_to(path[pi]):
					pi = j
		for j in range(maxi(0, pi - 4), mini(pi + 30, path.size())):
			if me.distance_to(path[j]) < me.distance_to(path[bi]) - 1.0:
				bi = j
		pi = bi
		var tgt: Vector2 = path[mini(pi + 2, path.size() - 1)] if me.distance_to(path[pi]) < 20 else path[pi]
		var d := tgt - me
		Ctl.ana = d.normalized()
		# vor Kurven bremsen (Gegenrichtung drücken)
		var far: Vector2 = path[mini(pi + 7, path.size() - 1)]
		var hv := Vector2(cos(gm.st.hd), sin(gm.st.hd))
		if gm.st.s > 170 and absf(hv.angle_to(far - me)) > 0.7 and absf(hv.angle_to(d)) < 0.5:
			Ctl.ana = -hv
		await _f(1)
		if f % 300 == 0:
			print("   car t=", f / 60, " p=", Vector2(g.p.x, g.p.y).round(), " z=", g.p.z, " s=", gm.st.s, " air=", gm.st.air, " gate=", g.gim.race.get("i", -1), " pi=", pi, "/", path.size(), " st=", g.p.st)
		if f % 30 == 0:
			if Vector2(g.p.x, g.p.y).distance_to(lastp) < 6:
				stuck += 1
				if stuck == 3:
					var st2: Dictionary = gm.st
					print("   DBG free_n=", g.gim._car_free(g.p.x, g.p.y - 4, st2.z, Vector2(0, -4)), " free_s=", g.gim._car_free(g.p.x, g.p.y + 4, st2.z, Vector2(0, 4)), " z=", st2.z, " mat=", g.geo.mat_at(g.p.x, g.p.y - 11), " h=", g.geo.ground_at(g.p.x, g.p.y - 11).h, " air=", st2.air, " rev=", st2.get("rev", 0))
					for yy in range(-60, 61, 6):
						var ln := ""
						for xx in range(-90, 61, 5):
							var gq3: LevelGeo.Ground = g.geo.ground_at(g.p.x + xx, g.p.y + yy)
							var ch := "."
							if gq3.h >= CC.WALL: ch = "#"
							elif gq3.ramp != null: ch = "r" if gq3.h < 15 else "R"
							elif gq3.h > 12: ch = "B"
							elif gq3.h > 0: ch = "b"
							for pq in path:
								if Vector2(g.p.x + xx, g.p.y + yy).distance_to(pq) < 3.5: ch = "o"
							if xx == 0 and yy == 0: ch = "@"
							ln += ch
						print("   MAP ", ln)
				if stuck % 4 == 1:
					var row := ""
					for o in [Vector2(-24, 0), Vector2(24, 0), Vector2(0, -24), Vector2(0, 24), Vector2(-16, -16), Vector2(16, 16), Vector2(16, -16), Vector2(-16, 16)]:
						row += " %d" % int(g.geo.ground_at(g.p.x + o.x, g.p.y + o.y).h)
					var grid := ""
					for yy in range(-16, 17, 8):
						grid += " |"
						for xx in range(-16, 17, 8):
							var gq2: LevelGeo.Ground = g.geo.ground_at(g.p.x + xx, g.p.y + yy)
							grid += " %d%s" % [int(gq2.h), g.geo.mat_at(g.p.x + xx, g.p.y + yy).substr(0, 2)]
					print("   grid", grid)
					print("   STUCK p=", Vector2(g.p.x, g.p.y).round(), " hd=", snappedf(gm.st.hd, 0.1), " tgt=", path[mini(pi + 2, path.size() - 1)], " z=", gm.st.z, " h W E N S NW SE NE SW:", row)
			lastp = Vector2(g.p.x, g.p.y)
	Ctl.ana_on = false
	Ctl.ana = Vector2.ZERO
	var t: float = g.run.get("race_t", -1.0)
	print("   race end: ride=", g.gim.ride.get("kind", "-"), " st=", g.p.st, " p=", Vector2(g.p.x, g.p.y).round(), " toasts=", g.toasts.map(func(x): return x.text))
	res["race"] = "%.1fs/%ds Tore %d stuck %d" % [t, int(lim), gates.size(), stuck]
	g.gim.force_exit()
	return t > 0
