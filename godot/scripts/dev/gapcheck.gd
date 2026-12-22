extends Node
## Gezielte Gap-Prüfung (--gapcheck) für Gaps, die der allgemeine Gap-Test nicht anfahren kann.
## [Level, Gap, Start, z, Richtung(Grad), Tempo, Absprung-Achse ("x"/"y"), Absprung-Wert, Taste]
const CASES := [
	[0, "Terrassen-Transfer", Vector2(330, 110), 56.0, 0.0, 170.0, "x", 432.0, "right"],
	[1, "Tribünen-Drop", Vector2(1440, 200), 36.0, 90.0, 180.0, "y", 226.0, "down"],
	[4, "Spine-Transfer", Vector2(640, 590), 0.0, 0.0, 280.0, "x", 806.0, "right"],
	[4, "Spine-Transfer", Vector2(1000, 590), 0.0, 180.0, 280.0, "x", -834.0, "left"],
	[2, "Hütten-Drop", Vector2(1712, 700), 30.0, 270.0, 200.0, "y", -652.0, "up"],
	[9, "Schlacken-Transfer", Vector2(1060, 385), 0.0, 0.0, 260.0, "x", 1150.0, "right"],
]
## Verschiebung der alten Levelteile in den großen Welten
const OFFS := {0: Vector2(1380, 0), 1: Vector2(0, 1750), 2: Vector2(2700, 0), 3: Vector2(1200, 850), 5: Vector2(2700, 1800),
	6: Vector2(1400, 0), 7: Vector2(0, 1950), 8: Vector2(1250, 0), 9: Vector2(1300, 1850)}
func _ready() -> void:
	_run.call_deferred()
func _f(n: int) -> void:
	for i in n:
		await get_tree().process_frame
func _run() -> void:
	var main = get_parent()
	Save.d.diff = 1
	await _f(5)
	for c in CASES:
		main.start_level(c[0], "free")
		await _f(12)
		var g = main.game
		var ok := false
		for spd_k in [1.0, 0.85, 1.15]:
			Ctl.release_all()
			await _f(2)
			g.run.gaps.erase(c[1])
			var off: Vector2 = OFFS.get(c[0], Vector2.ZERO)
			g.p.st = "ground"; g.p.x = c[2].x + off.x; g.p.y = c[2].y + off.y; g.p.z = c[3]; g.p.m = deg_to_rad(c[4]); g.p.hd = g.p.m; g.p.s = c[5] * spd_k
			g.p.vx = 0; g.p.vy = 0; g.p.flip = null; g.p.grab = null
			Ctl.press(c[8]); Ctl.press("ollie")
			var released := false
			var flew := false
			var n := 0
			while n < 300:
				await _f(1); n += 1
				var v: float = g.p.x if c[6] == "x" else g.p.y
				var thr: float = c[7]
				var oa: float = off.x if c[6] == "x" else off.y
				thr = thr + oa if thr >= 0 else thr - oa
				if not released and ((thr >= 0 and v >= thr) or (thr < 0 and v <= -thr)):
					Ctl.release("ollie"); released = true
				if g.p.st == "air": flew = true
				if released and flew and g.p.st != "air": break
			Ctl.release_all()
			if g.run.gaps.has(c[1]):
				ok = true
				break
		print("GC %s: %s (Landung %d,%d st=%s)" % [c[1], "OK" if ok else "NEIN", g.p.x, g.p.y, g.p.st])
	# Seilrutsche bis zum Ende, dann Landung
	main.start_level(7, "free")
	await _f(12)
	var g = main.game
	for r in g.geo.grinds:
		if r.tag == "Seilrutsche":
			g.p.st = "air"; g.p.x = r.x1 + r.ux * 3; g.p.y = r.y1 + r.uy * 3; g.p.z = r.hat(3) + 1
			g.p.vx = r.ux * 150; g.p.vy = r.uy * 150; g.p.vz = -10
			g.start_grind(r)
			var n := 0
			while g.p.st == "grind" and n < 600:
				g.p.bal = 0.0; g.p.bal_v = 0.0
				await _f(1); n += 1
			while g.p.st == "air" and n < 900:
				await _f(1); n += 1
			print("GC Seilrutschen-Abgang: %s (Landung %d,%d,%d st=%s)" % ["OK" if g.run.gaps.has("Seilrutschen-Abgang") else "NEIN", g.p.x, g.p.y, g.p.z, g.p.st])
	print("GC DONE")
	get_tree().quit()
