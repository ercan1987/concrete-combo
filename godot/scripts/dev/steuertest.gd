extends Node
## --steuertest: misst, wie direkt und fehlerverzeihend sich die Steuerung verhält (Vergleich vor/nach Änderungen).
## Kurven, Kehrtwende, Wand streifen, späte Flips, krumme Drehungen, Sprünge der gezeichneten Figur beim Aufspringen auf Rails.

var main
var g


func _ready() -> void:
	main = get_parent()
	_run.call_deferred()


func _f(n: int) -> void:
	for i in n:
		await get_tree().process_frame


var spot := Vector2(-1, -1)
func _flat() -> void:
	if spot.x < 0:
		for y in range(200, int(g.geo.H) - 200, 40):
			for x in range(200, int(g.geo.W) - 500, 40):
				var ok := true
				for dx in range(-60, 420, 30):
					for dy in range(-120, 121, 40):
						var gq: LevelGeo.Ground = g.geo.ground_at(x + dx, y + dy)
						if gq.h != 0 or gq.ramp != null or CC.HAZ.has(g.geo.mat_at(x + dx, y + dy)):
							ok = false
				if ok and spot.x < 0:
					spot = Vector2(x, y)
	g.p.x = spot.x; g.p.y = spot.y; g.p.z = 0; g.p.st = "ground"


func _reset(s: float) -> void:
	Ctl.release_all()
	await _f(2)
	_flat()
	var p = g.p
	p.m = 0; p.hd = 0; p.s = s; p.flip = null; p.grab = null; p.queued = null; p.vx = 0; p.vy = 0; p.vz = 0; p.bail_t = 0; p.gr = null; p.land_win = 0; p.spin = 0; p.charge = 0
	p.pop_buf = -9.0
	g.combo = {"tricks": [], "base": 0.0, "tags": {}}
	g.ev = {}; g.walkers = []


func _run() -> void:
	await _f(5)
	main.start_level(0, "free")
	await _f(240)
	g = main.game
	for diff in [1, 0]:
		Save.d.diff = diff
		print("ST ---- ", Data.DIFFS[diff].name)
		# Kurve 90° und Kehrtwende
		for q in [["down", PI / 2, "Kurve 90°"], ["left", PI, "Kehrtwende"]]:
			await _reset(200)
			Ctl.press(q[0])
			var t := 0
			var lm: float = g.p.m
			var lw := 0.0
			var jerk := 0.0
			while absf(CC.norm(g.p.m - q[1])) > 0.15 and t < 200:
				await _f(1); t += 1
				var w := rad_to_deg(CC.norm(g.p.m - lm))
				jerk = maxf(jerk, absf(w - lw)); lw = w; lm = g.p.m
			print("ST %s: %.2f s, Tempo danach %.0f (von 200), Ruck beim Einlenken %.1f° je Bild" % [q[2], t / 60.0, g.p.s, jerk])
		# späte Flips: Ollie antippen, Flip n Bilder nach dem Absprung drücken
		var ok := PackedStringArray()
		for n in range(0, 40, 2):
			await _reset(160)
			Ctl.press("ollie"); await _f(8); Ctl.release("ollie"); await _f(1)
			await _f(n)
			if g.p.st != "air":
				break
			Ctl.press("flip"); await _f(2); Ctl.release("flip")
			while g.p.st == "air":
				await _f(1)
			ok.append("%d:%s" % [n, "ok" if g.p.st != "bail" else "STURZ"])
		print("ST Flip spät gedrückt (Bilder nach Absprung): ", " ".join(ok))
		# krumme Drehungen: Taste bei verschiedenen Winkeln loslassen
		ok = PackedStringArray()
		for deg in range(30, 360, 30):
			await _reset(160)
			Ctl.press("ollie"); await _f(45); Ctl.release("ollie"); await _f(1)
			Ctl.press("spinr")
			while g.p.st == "air":
				if absf(g.p.spin) >= deg_to_rad(deg): Ctl.release("spinr")
				await _f(1)
			Ctl.release("spinr")
			ok.append("%d°:%s" % [deg, "STURZ" if g.p.st == "bail" else ("wackelig" if g.p.sketch_t > 0 else "ok")])
		print("ST Drehung losgelassen bei: ", " ".join(ok))
		# Wand schräg anfahren
		for a in [20, 45, 70]:
			await _reset(0)
			var b = null
			for bx in g.geo.boxes:
				if bx.H > 14 and bx.w > 60 and bx.h > 16:
					var fr := true
					for dx in range(-60, int(bx.w) + 120, 10):
						for dy in range(4, 90, 10):
							var gq: LevelGeo.Ground = g.geo.ground_at(bx.x + dx, bx.y + bx.h + dy)
							if gq.h != 0 or gq.ramp != null: fr = false
					if fr:
						b = bx
						break
			if b == null:
				print("ST keine freie Wand")
				break
			g.p.x = b.x + 4; g.p.y = b.y + b.h + 24; g.p.z = 0; g.p.m = -deg_to_rad(a); g.p.hd = g.p.m; g.p.s = 200
			await _f(36)
			print("ST Wand %d°: Tempo %.0f von 200, Richtung %.0f° (0° = an der Wand entlang)" % [a, g.p.s, rad_to_deg(CC.norm(g.p.m))])
	# Aufspringen auf eine Rail: größter Versatz der gezeichneten Figur in einem Bild
	Save.d.diff = 1
	var worst := 0.0
	var n2 := 0
	for r in g.geo.grinds:
		if r.len < 80 or n2 >= 12:
			continue
		Ctl.release_all(); await _f(2)
		var p = g.p
		p.st = "air"; p.gr = null; p.bail_t = 0; p.flip = null; p.grab = null; p.vert_ramp = null; p.wr = null
		p.x = r.x1 + r.ux * 20 - r.uy * 11; p.y = r.y1 + r.uy * 20 + r.ux * 11; p.z = r.hat(20) + 12; p.vx = r.ux * 150; p.vy = r.uy * 150; p.vz = -60; p.hd = atan2(r.uy, r.ux); p.safe_x = p.x; p.safe_y = p.y; g.set("vis_off", Vector2.ZERO)
		if g.geo.ground_at(p.x, p.y).h >= p.z: continue
		Ctl.press("grind")
		var last := Vector2(p.x, p.y - p.z)
		for f in 14:
			await _f(1)
			var v: Vector2 = Vector2(p.x, p.y - p.z)
			if g.get("vis_off") != null: v += g.vis_off
			var ruck := (v - last).length() - 150.0 / 60.0
			if g.p.st in ["air", "grind"]:
				if ruck > 12: print("ST   Ruck %.1f Bild %d %s %s" % [ruck, f, r.tag, r.kind])
				worst = maxf(worst, ruck)
			last = v
		if p.st == "grind": n2 += 1
	print("ST Rail: %d Sprünge, größter Ruck %.1f Pixel in einem Bild" % [n2, worst])
	print("ST DONE")
	get_tree().quit()
