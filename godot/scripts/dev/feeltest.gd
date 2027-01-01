extends Node
## --feeltest: wackelige Landung, Signature-Freischaltung, Statistik-Versand
func _ready() -> void:
	_run.call_deferred()
func _f(n: int) -> void:
	for i in n:
		await get_tree().process_frame
func _run() -> void:
	var main = get_parent()
	Save.d.diff = 1
	Save.d.look = Look.vorlage("kai")
	await _f(5)
	main.start_level(0, "free")
	await _f(12)
	var g = main.game
	# 1) wackelig: Blick 0.14 rad neben der Fahrtrichtung landen
	for off in [0.0, 0.7, 0.95, 1.2]:
		g.p.st = "air"; g.p.x = 950; g.p.y = 720; g.p.z = 20; g.p.vz = -200; g.p.vx = 0; g.p.vy = -200
		g.p.hd = -PI / 2 + off; g.p.m = -PI / 2; g.p.flip = null; g.p.grab = null; g.p.sketch_t = 0.0
		g.combo = {"tricks": [], "base": 0.0, "tags": {}}
		g.add_trick("Kickflip", 100, "flip")
		var hd0 := 0.0
		for i in 30:
			if g.p.st == "air": hd0 = g.p.hd
			await _f(1)
			if g.p.st != "air" and g.p.sketch_t > 0: break
		print("FT landung off=%.2f hd_vor=%.2f st=%s sketch=%.2f tol=%.2f" % [off, hd0 + PI / 2, g.p.st, g.p.sketch_t, g.PS.landTol])
		await _f(80)
	# 2) Signature
	var keep: Dictionary = Save.d.goals.duplicate(true)
	Save.d.goals = {"x": {"a": true, "b": true, "c": true, "d": true, "e": true, "f": true}}
	print("FT sig kai owns=%s" % Data.owns_trick("sig_kai"))
	g._sig_unlock_check()
	print("FT sig slot=%s" % Save.char_save("me").slots.special.flip)
	Save.d.char = 1
	print("FT sig als mila owns=%s" % Data.owns_trick("sig_kai"))
	Save.d.look = Look.vorlage("kai")
	Save.d.goals = keep
	# 3) Statistik
	Stats.set_consent(true)
	Stats.level_start("freibad", "free")
	Stats.ev("goal", "freibad", "free", 0, {"g": "test"})
	Stats.level_end(1234, 1, true)
	await _f(240)
	print("FT stats aid=%s queue=%d" % [Stats.aid(), Stats.queue.size()])
	Stats.set_consent(false)
	print("FT DONE")
	get_tree().quit()
