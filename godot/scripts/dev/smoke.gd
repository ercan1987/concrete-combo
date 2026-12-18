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
	print("SMOKE DONE")
	get_tree().quit()
