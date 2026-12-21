extends Node
## --bottest: Testfahrer fährt jedes Karriere-Level mit zufälligen Eingaben ab (Fahren, Ollies, Flips,
## Grabs, Grinds, Manuals, Drehungen) und meldet Abstürze, ungültige Positionen, Festhängen und Leistung.
## Aufruf: Godot --headless --path . --fixed-fps 60 -- --bottest [Sekunden je Level]

var secs := 40.0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.is_valid_float():
			secs = float(a)
	_run.call_deferred()


func _f(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _run() -> void:
	var main = get_parent()
	Save.d.diff = 1
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var problems := 0
	for li in Data.level_info.size():
		var lid: String = Data.level_info[li].id
		main.start_level(li, "free")
		await _f(20)
		var g = main.game
		if g == null or not g.active:
			print("BOT ", lid, " START FEHLER")
			problems += 1
			continue
		var frames := int(secs * 60)
		var held := ""
		var hold_left := 0
		var still := 0
		var max_still := 0
		var last := Vector2(g.p.x, g.p.y)
		var bails := 0
		var grinds := 0
		var manuals := 0
		var airs := 0
		var bad := 0
		var best := 0
		var prev_st := ""
		var t0 := Time.get_ticks_usec()
		var worst := 0
		for f in frames:
			# Richtung wechseln
			if hold_left <= 0:
				if held != "":
					Ctl.release(held)
				held = ["up", "down", "left", "right", "up", "right", "left"][rng.randi() % 7]
				Ctl.press(held)
				hold_left = rng.randi_range(30, 140)
			hold_left -= 1
			# Tricks auslösen
			var r := rng.randf()
			if g.p.st == "ground" and r < 0.02:
				Ctl.press("ollie")
				await _f(rng.randi_range(2, 25))
				Ctl.release("ollie")
			elif g.p.st == "air" and r < 0.05:
				var a: String = ["flip", "grab", "grind", "spinl", "spinr"][rng.randi() % 5]
				Ctl.press(a)
				await _f(rng.randi_range(2, 14))
				Ctl.release(a)
			elif g.p.st == "ground" and r < 0.025:
				Ctl.press("up"); await _f(2); Ctl.release("up"); Ctl.press("down"); await _f(2); Ctl.release("down")
			var fs := Time.get_ticks_usec()
			await _f(1)
			worst = maxi(worst, Time.get_ticks_usec() - fs)
			if not g.active:
				break
			var pos := Vector2(g.p.x, g.p.y)
			if not (is_finite(g.p.x) and is_finite(g.p.y) and is_finite(g.p.z)) or pos.x < -50 or pos.y < -50 or pos.x > g.geo.W + 50 or pos.y > g.geo.H + 50:
				bad += 1
				if bad == 1:
					print("BOT ", lid, " UNGÜLTIGE POSITION ", pos, " z=", g.p.z, " st=", g.p.st)
			if pos.distance_to(last) < 0.05 and g.p.st != "bail":
				still += 1
				max_still = maxi(max_still, still)
			else:
				still = 0
			last = pos
			if g.p.st != prev_st:
				match g.p.st:
					"bail": bails += 1
					"grind": grinds += 1
					"manual": manuals += 1
					"air": airs += 1
				prev_st = g.p.st
			best = maxi(best, int(g.run.get("best_combo", 0)))
		if held != "":
			Ctl.release(held)
		for a in ["ollie", "flip", "grab", "grind", "spinl", "spinr", "up", "down"]:
			Ctl.release(a)
		var ms := (Time.get_ticks_usec() - t0) / 1000.0 / maxf(1, frames)
		var stuck := max_still > 360
		if stuck or bad > 0:
			problems += 1
		print("BOT %-10s air=%d grind=%d manual=%d bail=%d best=%d still_max=%.1fs %s %s frame=%.2fms worst=%.1fms" % [lid, airs, grinds, manuals, bails, best, max_still / 60.0,
			"FESTGEHANGEN" if stuck else "", "UNGÜLTIG" if bad > 0 else "", ms, worst / 1000.0])
		main.go("menu")
		await _f(5)
	print("BOT DONE problems=", problems)
	get_tree().quit()
