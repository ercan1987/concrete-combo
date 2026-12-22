extends Node
## --reach: Flutfüllung mit Höhenregel (hoch nur bis +26 px, runter immer) – wie viel der Welt erreicht man vom Start?
const RC := 16
func _ready() -> void:
	_run.call_deferred()
func _f(n: int) -> void:
	for i in n:
		await get_tree().process_frame
func _run() -> void:
	var main = get_parent()
	for li in Data.LEVELS.size():
		main.start_level(li, "free")
		await _f(8)
		var geo: LevelGeo = main.game.geo
		var cw := int(geo.W / RC); var chh := int(geo.H / RC)
		var hs := PackedFloat32Array(); hs.resize(cw * chh)
		var free_n := 0
		for yy in chh:
			for xx in cw:
				var g := geo.ground_at(xx * RC + RC / 2.0, yy * RC + RC / 2.0)
				var h: float = g.h
				if CC.HAZ.has(geo.mat_at(xx * RC + 8, yy * RC + 8)) and h < 1: h = -1.0
				hs[yy * cw + xx] = h
				if h >= 0 and h < CC.WALL: free_n += 1
		var seen := PackedByteArray(); seen.resize(cw * chh)
		var sx := int(geo.start.x / RC); var sy := int(geo.start.y / RC)
		var st := [Vector2i(sx, sy)]
		seen[sy * cw + sx] = 1
		var n := 0
		while not st.is_empty():
			var c: Vector2i = st.pop_back()
			n += 1
			var h0: float = hs[c.y * cw + c.x]
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q: Vector2i = c + d
				if q.x < 0 or q.y < 0 or q.x >= cw or q.y >= chh: continue
				var i := q.y * cw + q.x
				if seen[i]: continue
				var h1: float = hs[i]
				if h1 < 0 or h1 >= CC.WALL: continue
				if h1 > h0 + 26: continue
				seen[i] = 1
				st.append(q)
		# grobe Karte: 200-px-Zellen, '#' = kaum erreichbar
		print("REACH %s %.0f%% (%d/%d)" % [main.level.level_id, 100.0 * n / maxf(1, free_n), n, free_n])
		var step := 200 / RC
		for my in range(0, chh, step):
			var line := ""
			for mx in range(0, cw, step):
				var fr := 0; var rr := 0
				for yy in range(my, mini(chh, my + step)):
					for xx in range(mx, mini(cw, mx + step)):
						var h: float = hs[yy * cw + xx]
						if h >= 0 and h < CC.WALL:
							fr += 1
							if seen[yy * cw + xx]: rr += 1
				line += " " if fr < step * step / 4 else ("." if rr * 2 >= fr else "#")
			print("   ", line)
	print("REACH DONE")
	get_tree().quit()
