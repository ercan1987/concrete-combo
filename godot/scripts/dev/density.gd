extends Node
## --density: Leveldesign-Analyse je Level. Misst, wie viel befahrbare Fläche weit weg von jeder Skate-Möglichkeit
## liegt („tote Zonen“), zählt Rails/Ledges/Rampen/Gaps und gibt eine grobe Karte aus.
##   .  befahrbar, Feature in Reichweite     #  tote Zone (> 170 px bis zum nächsten Feature)
##   ~  Wasser/Lava/Abgrund                  ,  Gras/Kies (bremst)        B  Gebäude/hohe Blöcke

const CELL := 20
const REACH := 170.0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var only := ""
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			only = a
	var total_dead := 0.0
	var n := 0
	for li in Data.level_info.size():
		var info = Data.level_info[li]
		if only != "" and info.id != only:
			continue
		var lv: SkateLevel = load("res://scenes/levels/%s.tscn" % info.id).instantiate()
		add_child(lv)
		await get_tree().process_frame
		var r := _analyze(lv)
		total_dead += r.dead
		n += 1
		print("DENS %-10s tot=%4.1f%%  rails=%d (%dpx)  ledges=%d  rampen=%d  gaps=%d  boden=%d%%" % [info.id, r.dead * 100, r.rails, r.rail_len, r.ledges, r.ramps, r.gaps, int(r.floor * 100)])
		for line in r.map:
			print("     ", line)
		lv.queue_free()
		await get_tree().process_frame
	print("DENS DONE mittel_tot=%.1f%%" % (total_dead / maxf(1, n) * 100))
	get_tree().quit()


func _collect(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is SkatePiece or c is SkateZone or c is SkateGap:
			out.append(c)
		_collect(c, out)


func _analyze(lv: SkateLevel) -> Dictionary:
	var W := int(lv.size.x)
	var H := int(lv.size.y)
	var gw := ceili(float(W) / CELL)
	var gh := ceili(float(H) / CELL)
	var kind := PackedByteArray()   # 0 Boden, 1 Gefahr, 2 Bremsboden, 3 Gebäude
	kind.resize(gw * gh)
	var feats: Array = []           # Liste von Segmenten [a, b]
	var pieces: Array = []
	_collect(lv, pieces)
	var rails := 0; var rail_len := 0.0; var ledges := 0; var ramps := 0; var gaps := 0
	var blocks: Array = []
	for c in pieces:
		var p: Vector2 = lv.to_local(c.global_position)
		if c is SkateZone:
			var z := c as SkateZone
			var k := 0
			if z.surface in ["water", "lava", "void"]:
				k = 1
			elif z.surface in ["grass", "gravel"]:
				k = 2
			_fill(kind, gw, gh, Rect2(p, Vector2(z.size)), k)
		elif c is SkateBlock:
			blocks.append(Rect2(p, Vector2((c as SkateBlock).size)))
		elif c is SkateGap:
			gaps += 1
		elif c is SkateRail:
			var rl := c as SkateRail
			if rl.kind == "cable":
				continue
			rails += 1
			rail_len += Vector2(rl.end).length()
			feats.append([p, p + Vector2(rl.end)])
		elif c is SkateRamp:
			ramps += 1
			var r := Rect2(p, Vector2((c as SkateRamp).size))
			_rect_feats(feats, r)
		elif c is SkateBox:
			var b := c as SkateBox
			var r := Rect2(p, Vector2(b.size))
			if b.base_h > 0:
				continue
			if b.height >= 60 and minf(r.size.x, r.size.y) > 60:
				_fill(kind, gw, gh, r, 3)
				continue
			if b.height >= 4:
				ledges += 1
				_rect_feats(feats, r)
	for br in blocks:
		_fill(kind, gw, gh, br, 3)
	# Distanzfeld grob über Zellen
	var dead := 0; var floor_cells := 0
	var deadmask := PackedByteArray(); deadmask.resize(gw * gh)
	for gy in gh:
		for gx in gw:
			var i := gy * gw + gx
			if kind[i] == 1 or kind[i] == 3:
				continue
			floor_cells += 1
			var c := Vector2((gx + 0.5) * CELL, (gy + 0.5) * CELL)
			var near := false
			for f in feats:
				if Geometry2D.get_closest_point_to_segment(c, f[0], f[1]).distance_to(c) < REACH:
					near = true
					break
			if not near or kind[i] == 2:
				dead += 1
				deadmask[i] = 1
	# Karte: 100-px-Zellen
	var map: Array = []
	var step := 5
	for my in range(0, gh, step):
		var line := ""
		for mx in range(0, gw, step):
			var cnt := {0: 0, 1: 0, 2: 0, 3: 0, "d": 0}
			for yy in range(my, mini(gh, my + step)):
				for xx in range(mx, mini(gw, mx + step)):
					var i := yy * gw + xx
					cnt[kind[i]] += 1
					if deadmask[i] == 1 and kind[i] == 0:
						cnt["d"] += 1
			var tot := step * step
			if cnt[1] > tot / 2: line += "~"
			elif cnt[3] > tot / 2: line += "B"
			elif cnt[2] > tot / 2: line += ","
			elif cnt["d"] > tot / 2: line += "#"
			else: line += "."
		map.append(line)
	return {"dead": float(dead) / maxf(1, floor_cells), "floor": float(floor_cells) / (gw * gh), "rails": rails, "rail_len": int(rail_len),
		"ledges": ledges, "ramps": ramps, "gaps": gaps, "map": map}


func _fill(kind: PackedByteArray, gw: int, gh: int, r: Rect2, k: int) -> void:
	for gy in range(maxi(0, int(r.position.y / CELL)), mini(gh, ceili(r.end.y / CELL))):
		for gx in range(maxi(0, int(r.position.x / CELL)), mini(gw, ceili(r.end.x / CELL))):
			kind[gy * gw + gx] = k


func _rect_feats(feats: Array, r: Rect2) -> void:
	var a := r.position; var b := Vector2(r.end.x, r.position.y); var c := r.end; var d := Vector2(r.position.x, r.end.y)
	feats.append([a, b]); feats.append([b, c]); feats.append([c, d]); feats.append([d, a])
