extends Node
## Test der Süd-Rampen: von Norden hineinfahren, Höhe erreichen, nicht festhängen.

func _ready() -> void:
	_run.call_deferred()


func _f(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _run() -> void:
	var main = get_parent()
	await _f(5)
	for li in Data.LEVELS.size():
		main.start_level(li, "free")
		await _f(8)
		var g = main.game
		for r in g.geo.ramps:
			if r.dir != "S":
				continue
			Ctl.release_all()
			g.p.st = "ground"; g.p.z = 0; g.p.flip = null; g.p.grab = null; g.p.queued = null
			g.p.x = r.x + r.w / 2.0; g.p.y = r.y - 30; g.p.m = PI / 2; g.p.hd = PI / 2; g.p.s = 160
			var mz := 0.0
			var sts := {}
			for i in 70:
				await _f(1)
				mz = maxf(mz, g.p.z)
				sts[g.p.st] = true
			print("STEST %s %s H=%d max_z=%.1f states=%s end=(%d,%d)" % [g.level.level_id, r.tag, r.H, mz, sts.keys(), g.p.x, g.p.y])
	print("STEST DONE")
	get_tree().quit()
