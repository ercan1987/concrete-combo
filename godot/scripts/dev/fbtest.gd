extends Node
## Freibad-Test (--fbtest): Rutsche, Bretter, schräge Handläufe, Turmtreppe, Bänke, Flachstelle, Schalter/Tor.
func _ready() -> void:
	_run.call_deferred()
func _f(n: int) -> void:
	for i in n:
		await get_tree().process_frame
func _put(g, x: float, y: float, z: float, ang: float, spd: float) -> void:
	Ctl.release_all()
	g.p.st = "ground"; g.p.x = x; g.p.y = y; g.p.z = z; g.p.m = ang; g.p.hd = ang; g.p.s = spd
	g.p.vx = 0; g.p.vy = 0; g.p.vz = 0; g.p.flip = null; g.p.grab = null; g.p.wr = null
	g.combo = {"tricks": [], "base": 0.0, "tags": {}}
	await _f(2)
func _seg(g, tag: String, near: Vector2) -> LevelGeo.Grind:
	var best: LevelGeo.Grind = null
	var bd := 1e9
	for r in g.geo.grinds:
		if r.tag != tag: continue
		var d := Vector2(r.x1, r.y1).distance_to(near)
		if d < bd: bd = d; best = r
	return best
## Grind von Hand starten und bis zum Ende fahren (Balance wird vom Test gehalten)
func _ride(g, r: LevelGeo.Grind, t0: float, vx: float, vy: float, z0: float) -> Dictionary:
	await _put(g, r.x1 + r.ux * t0, r.y1 + r.uy * t0, z0, atan2(vy, vx), 0)
	g.p.st = "air"; g.p.vx = vx; g.p.vy = vy; g.p.vz = -10; g.p.z = r.hat(t0) + 1
	g.start_grind(r)
	var segs := {}
	var v0: float = g.p.gr.spd
	var vmax := v0
	var T := 0.0
	var n := 0
	while g.p.st == "grind" and n < 900:
		var gd: Dictionary = g.p.gr
		segs[gd.r] = true
		vmax = maxf(vmax, gd.spd)
		T = gd.T
		g.p.bal = 0.0; g.p.bal_v = 0.0
		await _f(1); n += 1
	return {"segs": segs.size(), "T": T, "v0": v0, "vmax": vmax, "end": Vector3(g.p.x, g.p.y, g.p.z), "st": g.p.st}
func _until_land(g, maxf_: int) -> void:
	var n := 0
	while g.p.st == "air" and n < maxf_:
		await _f(1); n += 1
	await _f(3)
func _run() -> void:
	var main = get_parent()
	Save.d.diff = 1
	await _f(5)
	main.start_level(0, "free")
	await _f(15)
	var g = main.game
	# 1) Rutsche komplett
	var s0 := _seg(g, "Rutsche", Vector2(1476, 70))
	var res := await _ride(g, s0, 2.0, -20, -60, 114)
	await _until_land(g, 300)
	print("FB slide segs=%d T=%.2f v0=%.0f vmax=%.0f end=%s st=%s grindtime=%.2f gaps=%s" % [res.segs, res.T, res.v0, res.vmax, res.end, g.p.st, g.run.grind_time.get("Rutsche", 0.0), g.run.gaps.keys()])
	# 2) 3-m-Brett → Turmsprung
	var b3 := _seg(g, "3-Meter-Brett", Vector2(1400, 214))
	res = await _ride(g, b3, 4.0, -170, 0, 80)
	await _until_land(g, 300)
	print("FB board3 T=%.2f end=%s st=%s z=%.0f gaps=%s" % [res.T, res.end, g.p.st, g.p.z, g.run.gaps.keys()])
	# 3) Turm-Handlauf bergab (von oben nach Süden)
	var hl := _seg(g, "Turm-Handlauf", Vector2(1595, 460))
	res = await _ride(g, hl, hl.len - 4.0, 0, 120, hl.hat(hl.len - 4.0))
	print("FB handrail_down T=%.2f v0=%.0f vmax=%.0f end=%s" % [res.T, res.v0, res.vmax, res.end])
	# 4) Turmtreppe hochfahren (mit Anschieben)
	await _put(g, 1560, 520, 0, -PI / 2, 180)
	Ctl.press("up")
	var zmax := 0.0
	var n := 0
	while n < 400 and g.p.st != "bail":
		await _f(1); n += 1
		zmax = maxf(zmax, g.p.z)
		if g.p.y < 130: break
	Ctl.release("up")
	print("FB stairs y=%.0f z=%.0f zmax=%.0f s=%.0f st=%s" % [g.p.y, g.p.z, zmax, g.p.s, g.p.st])
	# 5) Beckenbank → Umgang → Drop-in über den Rand
	await _put(g, 955, 730, 0, -PI / 2, 200)
	Ctl.press("up")
	zmax = 0.0; n = 0
	var minz_in := 999.0
	while n < 400 and g.p.st != "bail":
		await _f(1); n += 1
		zmax = maxf(zmax, g.p.z)
		if g.p.y < 470: minz_in = minf(minz_in, g.p.z)
		if g.p.y < 300: break
	Ctl.release("up")
	print("FB bank_dropin y=%.0f z=%.0f zmax=%.0f minz_in_pool=%.0f st=%s" % [g.p.y, g.p.z, zmax, minz_in, g.p.st])
	# 6) Flachstelle: aus dem Becken rausfahren
	await _put(g, 954, 380, 0, PI / 2, 220)
	Ctl.press("down")
	n = 0
	while n < 300 and g.p.st != "bail":
		await _f(1); n += 1
		if g.p.y > 560: break
	Ctl.release("down")
	print("FB exit y=%.0f z=%.0f st=%s" % [g.p.y, g.p.z, g.p.st])
	# 7) Kiosk-Bank hoch auf das Dach → Schalter → Tor
	await _put(g, 640, 795, 0, 0, 190)
	Ctl.press("right")
	n = 0
	var gate_h := -1.0
	while n < 300 and g.p.st != "bail":
		await _f(1); n += 1
		if g.p.x > 930: break
	Ctl.release("right")
	for b in g.geo.boxes:
		if b.gate == "pumpe": gate_h = b.H
	print("FB kiosk x=%.0f z=%.0f gateH=%.0f st=%s" % [g.p.x, g.p.z, gate_h, g.p.st])
	# 8) Tribünen-Handlauf: Grind bergab
	var th := _seg(g, "Tribünen-Handlauf", Vector2(447, 412))
	res = await _ride(g, th, th.len - 4.0, 0, 120, th.hat(th.len - 4.0))
	print("FB tribune_rail T=%.2f v0=%.0f vmax=%.0f end=%s" % [res.T, res.v0, res.vmax, res.end])
	# 9) Westbank hoch auf den West-Umgang
	await _put(g, 380, 460, 0, 0, 200)
	Ctl.press("right")
	n = 0
	while n < 200 and g.p.st != "bail":
		await _f(1); n += 1
		if g.p.x > 500: break
	Ctl.release("right")
	print("FB westbank x=%.0f z=%.0f st=%s" % [g.p.x, g.p.z, g.p.st])
	print("FB DONE")
	get_tree().quit()
