extends Node
## Wand-Test (--walltest): Wallride, Wallie und Wallplant an der Level-Wand.
func _ready() -> void:
	_run.call_deferred()
func _f(n: int) -> void:
	for i in n:
		await get_tree().process_frame
func _setup(g, hold_grind: bool) -> void:
	Ctl.release_all()
	g.p.st = "ground"; g.p.x = 300; g.p.y = 300; g.p.z = 0; g.p.m = -PI / 2 + 0.6; g.p.hd = g.p.m; g.p.s = 200
	g.p.wr = null
	await _f(2)
func _run() -> void:
	var main = get_parent()
	Save.d.diff = 1
	await _f(5)
	main.start_level(2, "free")   # Docks: Wand oben
	await _f(10)
	var g = main.game
	# 1) Wallride
	await _setup(g, true)
	g.p.y = 120
	Ctl.press("ollie"); await _f(20); Ctl.release("ollie")
	Ctl.press("grind")
	var saw := false
	var t := 0
	while t < 200 and g.p.st != "bail":
		await _f(1); t += 1
		if g.p.wr != null: saw = true
		if saw and g.p.wr == null: break
	Ctl.release("grind")
	print("WT wallride saw=%s st=%s tricks=%s" % [saw, g.p.st, g.trick_log.slice(-3)])
	await _f(90)
	# 2) Wallie
	await _setup(g, true)
	g.p.y = 120
	Ctl.press("ollie"); await _f(20); Ctl.release("ollie")
	Ctl.press("grind")
	t = 0
	while t < 120 and g.p.wr == null:
		await _f(1); t += 1
	await _f(15)
	Ctl.release("grind")
	Ctl.press("ollie"); await _f(2); Ctl.release("ollie")
	await _f(2)
	print("WT wallie vz=%.0f tricks=%s" % [g.p.vz, g.trick_log.slice(-3)])
	await _f(90)
	# 3) Wallplant
	await _setup(g, false)
	g.p.y = 120
	Ctl.press("ollie"); await _f(20); Ctl.release("ollie")
	t = 0
	while t < 60 and g.p.y > 40:
		await _f(1); t += 1
	Ctl.press("ollie"); await _f(2); Ctl.release("ollie")
	await _f(20)
	print("WT wallplant y=%.0f vy=%.0f tricks=%s" % [g.p.y, g.p.vy, g.trick_log.slice(-3)])
	print("WT DONE")
	get_tree().quit()
