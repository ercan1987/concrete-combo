extends Node
## Level-Prüfung (--audit): Ziele, Sammelobjekte, Start, Gaps, Überlappungen, Grind-Enden, Sprunghöhen.

func _ready() -> void:
	_run.call_deferred()


func _f(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _run() -> void:
	var main = get_parent()
	await _f(5)
	var total := 0
	for li in Data.LEVELS.size():
		main.start_level(li, "career")
		await _f(4)
		var g = main.game
		var geo: LevelGeo = g.geo
		var lv = main.level
		var issues: Array = []
		var gtags := {}
		for r in geo.grinds: gtags[r.tag] = true
		var gapn := {}
		for gp in geo.gaps: gapn[gp.name] = true
		var rtags := {}
		for r in geo.ramps: rtags[r.tag] = true
		var btags := {}
		for b in geo.boxes: btags[b.tag] = true
		# Ziele
		for go in lv.goals:
			match go.type:
				"gap":
					if not gapn.has(go.tag): issues.append("Ziel '%s': Gap '%s' fehlt" % [go.text, go.tag])
				"grind", "grindtime":
					if not gtags.has(go.tag): issues.append("Ziel '%s': Grind-Tag '%s' fehlt" % [go.text, go.tag])
				"lip":
					if not rtags.has(go.tag) and not gtags.has(go.tag): issues.append("Ziel '%s': Lip-Tag '%s' fehlt" % [go.text, go.tag])
				"line":
					for part in go.tag.split("+"):
						if part != "manual" and not gapn.has(part) and not gtags.has(part):
							issues.append("Linie '%s': Teil '%s' gibt es nicht" % [go.text, part])
		# Start
		var sg := geo.ground_at(geo.start.x, geo.start.y)
		if sg.ramp != null or sg.h >= CC.WALL or (sg.box != null and sg.box.kind == "none"):
			issues.append("Start auf Hindernis (h=%d)" % sg.h)
		# Sammelobjekte
		var maxj := 75.0
		for it in geo.pickups:
			var p: Vector2 = it.global_position - lv.global_position
			var q := geo.ground_at(p.x, p.y)
			var mat := geo.mat_at(p.x, p.y)
			if q.h >= CC.WALL:
				issues.append("Pickup %s/%s in Wand bei %s" % [it.kind, it.letter, p])
			elif mat in ["water", "lava", "void"] and q.h < 2:
				issues.append("Pickup %s über %s bei %s (z=%d)" % [it.kind, mat, p, it.z])
			elif it.z - q.h > maxj:
				issues.append("Pickup %s zu hoch: z=%d über Boden %d bei %s" % [it.kind, it.z, q.h, p])
			elif q.box != null and q.box.kind == "none":
				issues.append("Pickup %s in Deko bei %s" % [it.kind, p])
		# Überlappende Kisten/Rampen (Fläche > 6 px in beide Richtungen)
		var rects: Array = []
		for b in geo.boxes:
			if b.kind != "none" and (b.node == null or b.node.base_h == 0): rects.append([Rect2(b.x, b.y, b.w, b.h), "Box " + b.tag, b.H])
		for r in geo.ramps:
			if r.B == 0: rects.append([Rect2(r.x, r.y, r.w, r.h), "Rampe " + r.tag + " " + r.dir, r.H])
		for i in rects.size():
			for j in range(i + 1, rects.size()):
				var a: Rect2 = rects[i][0]
				var b2: Rect2 = rects[j][0]
				var x := a.intersection(b2)
				if x.size.x > 6 and x.size.y > 6 and not (rects[i][1] == "Box Außenbereich" and rects[j][1] == "Box Außenbereich"):
					issues.append("Überlappung: %s %s ↔ %s %s" % [rects[i][1], a, rects[j][1], b2])
		# Deko auf Kisten/Rampen
		for b in geo.boxes:
			if b.kind == "none" and b.tag != "auf Deck":
				var c := Vector2(b.x + b.w / 2, b.y + b.h - 1)
				for r in rects:
					if r[1] != "Box Außenbereich" and (r[0] as Rect2).grow(-2).has_point(c):
						issues.append("Deko steckt in %s bei %s" % [r[1], c])
						break
		# Grind-Enden in höheren Wänden
		for r in geo.grinds:
			for e in [Vector2(r.x1, r.y1), Vector2(r.x2, r.y2)]:
				var q2 := geo.ground_at(e.x + r.ux * (1 if e == Vector2(r.x2, r.y2) else -1) * 6, e.y + r.uy * (1 if e == Vector2(r.x2, r.y2) else -1) * 6)
				if q2.h > r.h + 4 and q2.h < CC.WALL and q2.box and q2.box.kind == "none":
					issues.append("Grind '%s' endet in Deko bei %s" % [r.tag, e])
		# Gaps: Absprung/Landung erreichbar (nicht komplett Wand)
		for gp in geo.gaps:
			for k in ["a", "b"]:
				var rr: Array = gp[k]
				var q3 := geo.ground_at(rr[0] + rr[2] / 2.0, rr[1] + rr[3] / 2.0)
				if q3.h >= CC.WALL:
					issues.append("Gap '%s' %s liegt in Wand" % [gp.name, k])
		# Erreichbarkeit: Flutfüllung vom Start über befahrbaren Boden (16-px-Raster)
		var RC := 16
		var cw := int(geo.W / RC)
		var chh := int(geo.H / RC)
		var seen := PackedByteArray()
		seen.resize(cw * chh)
		var free_n := 0
		for yy in chh:
			for xx in cw:
				var gq := geo.ground_at(xx * RC + RC / 2.0, yy * RC + RC / 2.0)
				if gq.h >= CC.WALL:
					seen[yy * cw + xx] = 2
				else:
					free_n += 1
		var st := [Vector2i(int(geo.start.x / RC), int(geo.start.y / RC))]
		var reach_n := 0
		while not st.is_empty():
			var c2: Vector2i = st.pop_back()
			if c2.x < 0 or c2.y < 0 or c2.x >= cw or c2.y >= chh:
				continue
			var ix := c2.y * cw + c2.x
			if seen[ix] != 0:
				continue
			seen[ix] = 1
			reach_n += 1
			st.append(c2 + Vector2i(1, 0)); st.append(c2 + Vector2i(-1, 0)); st.append(c2 + Vector2i(0, 1)); st.append(c2 + Vector2i(0, -1))
		var unreach := free_n - reach_n
		if unreach * RC * RC > 40000:
			issues.append("Unerreichbare Fläche: %d px² (%.1f %%)" % [unreach * RC * RC, 100.0 * unreach / maxf(1, free_n)])
		for it in geo.pickups:
			var pp: Vector2 = it.global_position - lv.global_position
			var ci := int(pp.y / RC) * cw + int(pp.x / RC)
			if ci >= 0 and ci < seen.size() and seen[ci] == 0:
				issues.append("Pickup %s/%s nicht erreichbar bei %s" % [it.kind, it.letter, pp])
		print("SIZE %s %dx%d befahrbar %.1f Mpx²" % [lv.level_id, geo.W, geo.H, reach_n * RC * RC / 1e6])
		total += issues.size()
		print("AUDIT %s: %d Befunde" % [lv.level_id, issues.size()])
		for s in issues:
			print("   - ", s)
	print("AUDIT DONE total=", total)
	get_tree().quit()
