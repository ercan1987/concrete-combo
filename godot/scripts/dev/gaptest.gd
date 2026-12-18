extends Node
## Gap-Test (--gaptest): versucht jeden neuen Gap mit verschiedenen Anläufen zu springen.
const NEW := ["Kassen-Drop", "Kiosk-Überflug", "Podest-Pyramide", "Hafenbecken-Sprung", "Kübel-Kette", "Springbrunnen-Sprung",
	"Treppen-Monster", "Plaza-Sprung", "Kanal-Sprung", "Schacht-Sprung", "Holzpodest-Drop", "Förderband-Sprung"]
func _ready() -> void:
	_run.call_deferred()
func _f(n: int) -> void:
	for i in n:
		await get_tree().process_frame
func _run() -> void:
	var main = get_parent()
	Save.d.diff = 1
	await _f(5)
	for li in Data.LEVELS.size():
		main.start_level(li, "free")
		await _f(6)
		var g = main.game
		for gp in g.geo.gaps:
			if not gp.name in NEW or gp.has("done"):
				continue
			var a := Rect2(gp.a[0], gp.a[1], gp.a[2], gp.a[3])
			var b := Rect2(gp.b[0], gp.b[1], gp.b[2], gp.b[3])
			var dirv := (b.get_center() - a.get_center()).normalized()
			var ok := false
			var tries := 0
			for spd in [200.0, 260.0, 320.0]:
				for back in [90.0, 160.0, 240.0, 30.0]:
					for side in [-0.25, 0.0, 0.25]:
						if ok: break
						tries += 1
						Ctl.release_all()
						await _f(3)
						g.p.takeoff_x = -999; g.p.takeoff_y = -999
						g.run.gaps.erase(gp.name)
						var c: Vector2 = a.get_center() + Vector2(-dirv.y, dirv.x) * side * minf(a.size.x, a.size.y)
						var st: Vector2 = c - dirv * back
						st = Vector2(clampf(st.x, 24, g.geo.W - 24), clampf(st.y, 24, g.geo.H - 24))
						var gq: LevelGeo.Ground = g.geo.ground_at(st.x, st.y)
						g.p.st = "ground"; g.p.x = st.x; g.p.y = st.y; g.p.z = gq.h if gq.h < CC.WALL else 0.0
						g.p.m = dirv.angle(); g.p.hd = g.p.m; g.p.s = spd; g.p.vx = 0; g.p.vy = 0; g.p.wr = null
						g.p.flip = null; g.p.grab = null; g.p.bail_t = 0
						await _f(1)
						var key := "right" if absf(dirv.x) > absf(dirv.y) and dirv.x > 0 else ("left" if absf(dirv.x) > absf(dirv.y) else ("down" if dirv.y > 0 else "up"))
						Ctl.press(key)
						Ctl.press("ollie")
						var t := 0
						var released := false
						var rt := 0
						var flew := false
						while t < 260:
							await _f(1); t += 1
							if not released and (a.has_point(Vector2(g.p.x, g.p.y)) and (Vector2(g.p.x, g.p.y) - c).dot(dirv) > -4):
								Ctl.release("ollie"); released = true; rt = t
							if g.p.st == "air" and not released:
								released = true; rt = t; Ctl.release("ollie")
							if g.p.st == "air": flew = true
							if released and flew and g.p.st in ["ground", "bail", "grind", "manual"]:
								break
							if released and not flew and t > rt + 30:
								break
						Ctl.release_all()
						if gp.name == "Holzpodest-Drop" and back < 40:
							print("  try %s spd=%d back=%d start=%s takeoff=(%d,%d) land=(%d,%d) st=%s A=%s B=%s" % [gp.name, spd, back, st, g.p.takeoff_x, g.p.takeoff_y, g.p.x, g.p.y, g.p.st, a, b])
						g.p.s = 0
						if g.run.gaps.has(gp.name):
							ok = true
			gp.done = true
			print("GAP %s %s: %s (%d Versuche)" % [main.level.level_id, gp.name, "OK" if ok else "NICHT GESCHAFFT", tries])
	print("GAPTEST DONE")
	get_tree().quit()
