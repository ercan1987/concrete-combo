extends Node
func _ready() -> void:
	_run.call_deferred()
func _f(n: int) -> void:
	for i in n:
		await get_tree().process_frame
func _run() -> void:
	var main = get_parent()
	for diff in [0, 1]:
		Save.d.diff = diff
		await _f(5)
		main.start_level(1, "free")
		await _f(10)
		var g = main.game
		for hold in [3, 15, 30, 50]:
			g.p.x = 300; g.p.y = 600; g.p.z = 0; g.p.s = 150; g.p.m = 0; g.p.hd = 0
			await _f(10)
			Ctl.press("ollie"); await _f(hold); Ctl.release("ollie")
			var mz := 0.0
			var t := 0
			await _f(2)
			var vx0: float = g.p.vx
			if hold == 30: Ctl.press("down")
			while g.p.st == "air" and t < 300:
				await _f(1); t += 1; mz = maxf(mz, g.p.z)
			var vy1: float = g.p.vy
			Ctl.release("down")
			print("JT diff=%d hold=%d frames max_z=%.1f air_frames=%d vx0=%.0f vy_end=%.0f" % [diff, hold, mz, t, vx0, vy1])
			await _f(20)
	get_tree().quit()
