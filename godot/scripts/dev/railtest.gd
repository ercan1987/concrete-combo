extends Node
## Rail-Test (--railtest): fährt die besonderen Rails aller Level komplett ab (schräg, verkettet, lang).
const CASES := [
	[0, "Rutsche", Vector2(1476, 70)], [1, "Große Hubba", Vector2(694, 200)], [1, "Altbautreppe-Handlauf", Vector2(358, 356)],
	[1, "Funbox-Rail", Vector2(992, 630)], [2, "Kranbrücke", Vector2(952, 108)], [2, "Gangway", Vector2(722, 856)],
	[3, "Rolltreppe-Handlauf", Vector2(696, 426)], [3, "Galerie-Geländer", Vector2(300, 257)], [4, "Hubba-Treppe-Handlauf", Vector2(960, 876)],
	[5, "Arkaden-Handlauf", Vector2(796, 200)], [5, "Combo-Rail", Vector2(920, 1010)], [6, "Kanalrohr", Vector2(700, 640)],
	[6, "Fußgängersteg", Vector2(300, 800)], [7, "Seilrutsche", Vector2(1440, 560)], [7, "Planke", Vector2(880, 650)],
	[8, "Kinked Rail", Vector2(222, 640)], [8, "Rainbow Rail", Vector2(620, 700)], [8, "Down-Rail", Vector2(262, 890)],
	[9, "Laufsteg-Träger", Vector2(700, 124)], [9, "Rinnen-Rail", Vector2(700, 576)],
]
func _ready() -> void:
	_run.call_deferred()
func _f(n: int) -> void:
	for i in n:
		await get_tree().process_frame
func _run() -> void:
	var main = get_parent()
	Save.d.diff = 1
	await _f(5)
	var cur := -1
	for c in CASES:
		if c[0] != cur:
			main.start_level(c[0], "free")
			await _f(12)
			cur = c[0]
		var g = main.game
		var best: LevelGeo.Grind = null
		var bd := 1e9
		var at_start := true
		for r in g.geo.grinds:
			if r.tag != c[1]: continue
			for e in [[Vector2(r.x1, r.y1), true], [Vector2(r.x2, r.y2), false]]:
				var d: float = (e[0] as Vector2).distance_to(c[2])
				if d < bd: bd = d; best = r; at_start = e[1]
		if best == null:
			print("RT %s: NICHT GEFUNDEN" % c[1])
			continue
		var t0 := 3.0 if at_start else best.len - 3.0
		var sg := 1.0 if at_start else -1.0
		Ctl.release_all()
		g.p.st = "air"; g.p.x = best.x1 + best.ux * t0; g.p.y = best.y1 + best.uy * t0; g.p.z = best.hat(t0) + 1
		g.p.vx = best.ux * sg * 150; g.p.vy = best.uy * sg * 150; g.p.vz = -10; g.p.flip = null; g.p.grab = null
		g.p.m = atan2(g.p.vy, g.p.vx); g.p.hd = g.p.m
		g.combo = {"tricks": [], "base": 0.0, "tags": {}}
		g.start_grind(best)
		var segs := {}
		var T := 0.0
		var vmax := 0.0
		var vmin := 1e9
		var n := 0
		while g.p.st == "grind" and n < 1500:
			segs[g.p.gr.r] = true
			T = g.p.gr.T; vmax = maxf(vmax, g.p.gr.spd); vmin = minf(vmin, g.p.gr.spd)
			g.p.bal = 0.0; g.p.bal_v = 0.0
			await _f(1); n += 1
		var total := 0
		for r in g.geo.grinds:
			if r.tag == c[1]: total += 1
		print("RT %-22s segs=%d/%d T=%.2f v=%d..%d ende=(%d,%d,%d) st=%s" % [c[1], segs.size(), total, T, vmin, vmax, g.p.x, g.p.y, g.p.z, g.p.st])
		await _f(40)
	print("RT DONE")
	get_tree().quit()
