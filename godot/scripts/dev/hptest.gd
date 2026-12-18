extends Node
## Adventure-Test (--hptest): Gesundheit, Gegenstände, Aufzug, Rettungsdienst.
func _ready() -> void:
	_run.call_deferred()
func _f(n: int) -> void:
	for i in n:
		await get_tree().process_frame
func _run() -> void:
	var main = get_parent()
	await _f(5)
	Save.d.erase("adv")
	Save.d.cash = 5000
	Adv.start()
	await _f(30)
	var g = main.game
	print("HP start=%d items=%d area=%s" % [Adv.hp(), Adv.items.size(), Adv.area])
	var kinds := {}
	for it in Adv.items: kinds[it.kind] = kinds.get(it.kind, 0) + 1
	print("HP items kinds=", kinds)
	# Gegenstand einsammeln
	Adv.set_hp(40)
	var it: Dictionary = Adv.items[0]
	g.p.x = it.x - 30; g.p.y = it.y; g.p.s = 0; g.p.st = "ground"; g.p.z = 0
	await _f(3)
	g.p.x = it.x; g.p.y = it.y
	await _f(5)
	print("HP after %s pickup=%d (gone=%s)" % [it.kind, Adv.hp(), not Adv.item_here(it)])
	# Aufzug EG → Parkdeck: davor stehen bleiben
	var lp: Vector2 = g.level.global_position
	var lift = null
	for po in Adv.portals:
		if po.kind == "elevator" and lift == null: lift = po
	var lpos: Vector2 = lift.global_position - lp
	print("HP lift at ", lpos, " size ", lift.size)
	await _f(100)
	g.p.x = lpos.x + 35; g.p.y = lpos.y + 46 + 30; g.p.s = 0; g.p.st = "ground"; g.p.z = 0; g.p.vx = 0; g.p.vy = 0
	var t := 0
	while t < 200 and Adv.area == "eg":
		await _f(1); t += 1
		if t % 25 == 1: print("HP lift dbg t=%d pos=(%d,%d) st=%s s=%d portal=%s elev=%s el_t=%.2f block=%s cool=%.2f" % [t, g.p.x, g.p.y, g.p.st, g.p.s, Adv.elev_portal != null, Adv.elev_portal, Adv.elev_t, Adv._lift_block, Adv._portal_cool])
	await _f(40)
	g = main.game
	print("HP lift area=%s frames=%d pos=(%d,%d)" % [Adv.area, t, g.p.x, g.p.y])
	await _f(150)
	print("HP still area=%s (kein Hin und Her)" % Adv.area)
	# Stürze bis zur Bewusstlosigkeit
	var n := 0
	while Adv.ko.is_empty() and n < 30:
		g.p.st = "ground"; g.p.s = 200
		g.bail()
		n += 1
		print("HP bail %d hp=%d" % [n, Adv.hp()])
		await _f(100)
	print("HP ko=%s after %d bails" % [not Adv.ko.is_empty(), n])
	t = 0
	while t < 700 and main.state == "play":
		await _f(1); t += 1
	print("HP end state=%s cash=%d hp=%d area=%s msg=%s" % [main.state, Save.d.cash, Adv.hp(), Adv.S().area, main.ui.msg])
	print("HPTEST DONE")
	get_tree().quit()
