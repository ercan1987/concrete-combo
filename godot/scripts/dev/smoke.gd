extends Node
## Automatischer Test (nur mit Startparameter --smoke): spielt jedes Level kurz mit Zufallseingaben.

var main
var levels := []


func _ready() -> void:
	main = get_parent()
	_run.call_deferred()


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


func _run() -> void:
	await _wait(5)
	var keys := ["left", "right", "up", "down", "ollie", "flip", "grab", "grind"]
	for li in Data.LEVELS.size():
		var t0 := Time.get_ticks_msec()
		main.start_level(li, "career")
		await _wait(4)
		var t1 := Time.get_ticks_msec()
		var g = main.game
		var states := {}
		var bad := 0
		var down := {}
		for i in 900:
			if i % 3 == 0:
				var k: String = keys[randi() % keys.size()]
				if down.get(k, false):
					Ctl.release(k); down[k] = false
				else:
					Ctl.press(k); down[k] = true
			await get_tree().physics_frame
			states[g.p.st] = true
			var gq: LevelGeo.Ground = g.geo.ground_at(g.p.x, g.p.y)
			if gq.h >= CC.WALL and g.p.st != "bail":
				bad += 1
		for k in down:
			if down[k]: Ctl.release(k)
		print("LEVEL %d %s load=%dms states=%s bad=%d score=%d grinds=%d ramps=%d boxes=%d" % [li, main.level.level_id, t1 - t0, states.keys(), bad, g.run.score, g.geo.grinds.size(), g.geo.ramps.size(), g.geo.boxes.size()])
	for m in ["combo", "graffiti", "race", "daily"]:
		var opts := {"daily": Modes.daily()} if m == "daily" else {}
		for rep in 2:
			main.start_level(Modes.daily().level if m == "daily" else 0, m, opts)
			await _wait(4)
			var g = main.game
			for i in 400:
				if i % 3 == 0:
					var k: String = keys[randi() % keys.size()]
					if Ctl.held.get(k, false): Ctl.release(k)
					else: Ctl.press(k)
				await get_tree().physics_frame
			for k in keys: Ctl.release(k)
			if g.active:
				g.time_left = 0.01
				if g.rule == "race" or g.rule == "combo":
					g.end_run()
			await _wait(60)
			print("MODE %s rep=%d rule=%s board=%s state=%s final=%d ghost=%s samples=%d tags=%d cp=%d" % [m, rep, g.rule, g.board, main.state, g.final_score, g.ghost != null, g.rec.samples.size(), g.tags.size(), g.cp_idx])
	# Park-Editor
	var ed = main.editor
	Save.d.erase("park")
	ed.begin()
	await _wait(5)
	for i in Park.PIECES.size():
		ed.pick(i)
		ed.cur = Vector2(200 + (i % 6) * 150, 200 + (i / 6) * 160)
		ed.rot = i % 3
		ed.place()
		await _wait(1)
	ed.remove_at(Vector2(200 + 10, 200 + 10))
	var code: String = Park.encode(ed.d)
	var back := Park.decode(code)
	print("PARK pieces=%d code_len=%d roundtrip=%s nodes=%d" % [ed.d.p.size(), code.length(), JSON.stringify(back.p) == JSON.stringify(Park.clean(ed.d).p), ed.nodes.size()])
	for th in Park.THEMES:
		ed.menu_act(5)
		await _wait(2)
	ed.test("free")
	await _wait(10)
	var g2 = main.game
	print("PARK RUN state=%s level=%s grinds=%d ramps=%d boxes=%d walkers=%d board='%s'" % [main.state, main.level.level_id, g2.geo.grinds.size(), g2.geo.ramps.size(), g2.geo.boxes.size(), g2.walkers.size(), g2.board])
	for k in 300:
		Ctl.press("up") if k % 60 < 40 else Ctl.release("up")
		if k % 50 == 10: Ctl.press("ollie")
		if k % 50 == 20: Ctl.release("ollie")
		await get_tree().physics_frame
	print("PARK RUN2 st=%s score=%d" % [g2.p.st, g2.run.score])
	main.ui.pause_act(2)
	await _wait(5)
	print("PARK BACK state=%s pieces=%d" % [main.state, ed.d.p.size()])
	print("SMOKE DONE")
	get_tree().quit()
