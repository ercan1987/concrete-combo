extends Node
## Steuerungstest: Revert nach 180, Trick-Puffer am Boden, Trick-Kette in der Luft, Kickturn im Stand.

var main
var g


func _ready() -> void:
	main = get_parent()
	_run.call_deferred()


func _f(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _flat_spot() -> void:
	# freie, ebene Stelle suchen
	for y in range(200, int(g.geo.H) - 200, 40):
		for x in range(200, int(g.geo.W) - 400, 40):
			var ok := true
			for dx in range(0, 360, 30):
				for dy in [-40, 0, 40]:
					var gq: LevelGeo.Ground = g.geo.ground_at(x + dx, y + dy)
					if gq.h != 0 or gq.ramp != null or CC.HAZ.has(g.geo.mat_at(x + dx, y + dy)):
						ok = false
			if ok:
				g.p.x = x; g.p.y = y; g.p.z = 0; g.p.st = "ground"
				return


func _reset(s: float) -> void:
	_flat_spot()
	g.p.m = 0; g.p.hd = 0; g.p.s = s; g.p.flip = null; g.p.grab = null; g.p.queued = null
	Ctl.release_all()


func _run() -> void:
	await _f(5)
	main.start_level(0, "free")
	await _f(10)
	g = main.game
	Save.d.diff = 1
	# 1) 180 in der Luft → fakie landen → Revert
	_reset(160)
	Ctl.press("ollie"); await _f(3); Ctl.release("ollie")
	await _f(2)
	Ctl.press("spinr")
	var t := 0
	while g.p.st == "air" and t < 200:
		await _f(1); t += 1
		if absf(g.p.spin) >= PI * 0.95:
			Ctl.release("spinr")
	Ctl.release("spinr")
	var landed_fakie: bool = g.is_fakie()
	print("CT spin=%.0f° st=%s fakie_after_land=%s" % [rad_to_deg(g.p.spin), g.p.st, landed_fakie])
	await _f(40)
	print("CT after 0.66s fakie=%s hd-m=%.0f° tricks=%s" % [g.is_fakie(), rad_to_deg(CC.norm(g.p.hd - g.p.m)), str(g.combo.tricks.map(func(e): return e.n))])
	await _f(40)
	# 2) Flip auf dem Boden gedrückt, während Ollie geladen wird
	_reset(150)
	Ctl.press("ollie"); await _f(6)
	Ctl.press("flip"); await _f(2); Ctl.release("flip")
	await _f(10)
	Ctl.release("ollie"); await _f(3)
	print("CT ground-buffer flip=", g.p.flip.id if g.p.flip != null else "none", " st=", g.p.st)
	# 3) Kette: zweiter Flip während des ersten
	await _f(60)
	_reset(170)
	Ctl.press("ollie"); await _f(28); Ctl.release("ollie")
	await _f(3)
	Ctl.press("flip"); await _f(2); Ctl.release("flip")
	await _f(8)
	Ctl.press("left"); Ctl.press("flip"); await _f(2); Ctl.release("flip"); Ctl.release("left")
	var seen := {}
	t = 0
	while g.p.st == "air" and t < 200:
		if g.p.flip != null: seen[g.p.flip.id] = true
		await _f(1); t += 1
	print("CT chain flips=", seen.keys(), " land_st=", g.p.st)
	# 4) Kickturn im Stand
	await _f(60)
	_reset(0)
	g.p.hd = 0; g.p.m = 0
	Ctl.press("left"); await _f(30); Ctl.release("left")
	print("CT standstill left: m=%.0f° hd=%.0f° fakie=%s s=%.0f" % [rad_to_deg(g.p.m), rad_to_deg(g.p.hd), g.is_fakie(), g.p.s])
	# 5) Kehrtwende bei Tempo
	_reset(220)
	Ctl.press("left")
	var tt := 0
	while absf(CC.norm(g.p.m - PI)) > 0.2 and tt < 300:
		await _f(1); tt += 1
	Ctl.release("left")
	print("CT u-turn frames=%d speed_after=%.0f fakie=%s" % [tt, g.p.s, g.is_fakie()])
	# 6) Flip beim Hochfahren der Quarterpipe drücken → beim Absprung ausgeführt
	var qp: LevelGeo.Ramp = null
	for r in g.geo.ramps:
		if r.vert and r.dir == "W" and r.h > 120:
			qp = r
			break
	if qp:
		Ctl.release_all()
		g.p.st = "ground"; g.p.z = 0; g.p.flip = null; g.p.grab = null; g.p.queued = null
		g.p.x = qp.x + qp.w + 90; g.p.y = qp.y + qp.h / 2.0; g.p.m = PI; g.p.hd = PI; g.p.s = 300
		var pressed := false
		var got := "none"
		for i in 120:
			await _f(1)
			var gq: LevelGeo.Ground = g.geo.ground_at(g.p.x, g.p.y)
			if not pressed and gq.ramp == qp:
				Ctl.press("flip"); await _f(1); Ctl.release("flip"); pressed = true
			if g.p.st == "air" and g.p.flip != null:
				got = g.p.flip.id
				break
		print("CT ramp-flip pressed=%s flip=%s st=%s" % [pressed, got, g.p.st])
	print("CT DONE")
	get_tree().quit()
