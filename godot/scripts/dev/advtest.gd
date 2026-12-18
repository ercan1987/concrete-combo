extends Node
## Test des Adventure-Modus: Laden, Figuren, Auftrag annehmen/erledigen, Bereichswechsel, Aufzug.


func _ready() -> void:
	_run.call_deferred()


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _near(g, nid: String) -> void:
	for n in Adv.npcs:
		if n.npc_id == nid:
			var lp: Vector2 = g.level.global_position
			g.p.x = n.global_position.x - lp.x + 20
			g.p.y = n.global_position.y - lp.y
			g.p.s = 0
			return
	print("NPC fehlt: ", nid)


func _run() -> void:
	var main = get_parent()
	Save.d.erase("adv")
	await _w(0.3)
	var t0 := Time.get_ticks_msec()
	Adv.start()
	await _w(1.5)
	var g = main.game
	print("ADV area=", Adv.area, " state=", main.state, " load_ms=", Time.get_ticks_msec() - t0, " npcs=", Adv.npcs.size(), " portals=", Adv.portals.size(),
		" grinds=", g.geo.grinds.size(), " boxes=", g.geo.boxes.size(), " walkers=", g.walkers.size(), " pos=", Vector2(g.p.x, g.p.y))
	print("markers lena=", Adv.marker("lena"), " brandt=", Adv.marker("brandt"), " timo=", Adv.marker("timo"))
	_near(g, "lena"); await _w(0.3)
	print("near=", Adv.near_npc.npc_id if Adv.near_npc else "none")
	Adv.talk()
	print("dialog=", Adv.dialog.who, " lines=", Adv.dialog.lines.size())
	for i in 4:
		Adv.dialog_input("next")
	print("welcome=", Adv.quest_state("welcome"), " obj=", Adv.objective())
	Adv.on_grind("Check-in", 2.5)
	print("after grind step=", Adv.q("welcome").get("i"), " marker lena=", Adv.marker("lena"))
	_near(g, "lena"); await _w(0.3)
	Adv.talk(); for i in 4: Adv.dialog_input("next")
	print("welcome=", Adv.quest_state("welcome"), " cash=", Save.d.cash, " brandt=", Adv.marker("brandt"))
	# Quest mit Zeitlimit annehmen: Last Call
	_near(g, "okafor"); await _w(0.3)
	Adv.talk(); for i in 5: Adv.dialog_input("next")
	print("lastcall=", Adv.quest_state("lastcall"), " obj=", Adv.objective())
	# Rolltreppe nach oben
	g.p.x = 1940; g.p.y = 1180; g.p.s = 50; g.p.st = "ground"
	await _w(1.8)
	g = main.game
	print("AREA ", Adv.area, " pos=", Vector2(g.p.x, g.p.y), " npcs=", Adv.npcs.size(), " wp=", Adv.waypoint())
	_near(g, "berger"); await _w(0.3)
	Adv.talk(); for i in 4: Adv.dialog_input("next")
	print("lastcall=", Adv.quest_state("lastcall"))
	# Aufzug zum Parkdeck
	g.p.x = 292; g.p.y = 1536; g.p.s = 0; g.p.st = "ground"
	await _w(0.6)
	print("elevator dialog=", Adv.dialog.get("choices", []))
	Adv.dialog_input(0)
	await _w(1.8)
	g = main.game
	print("AREA ", Adv.area, " pos=", Vector2(g.p.x, g.p.y), " npcs=", Adv.npcs.size())
	# Rampe runter
	g.p.x = 100; g.p.y = 1500; g.p.s = 60; g.p.st = "ground"
	await _w(1.8)
	g = main.game
	print("AREA ", Adv.area, " pos=", Vector2(g.p.x, g.p.y))
	for k in 240:
		Ctl.press("up") if k % 80 < 50 else Ctl.release("up")
		if k % 60 == 20: Ctl.press("ollie")
		if k % 60 == 30: Ctl.release("ollie")
		await get_tree().physics_frame
	print("ride ok st=", g.p.st, " score=", g.run.score, " done=", Adv.done_count())
	# Durchsage & Überflug erzwingen
	Adv._ann_next = 0; Adv._fly_next = 0
	await _w(0.5)
	print("announce=", Adv.announce, " fly=", not Adv.flyover.is_empty())
	# neue Aufträge: Kaffee
	_near(g, "nele"); await _w(0.3)
	print("nele marker=", Adv.marker("nele"))
	Adv.talk(); for i in 4: Adv.dialog_input("next")
	print("coffee=", Adv.quest_state("coffee"), " quests total=", AirportData.QUESTS.size())
	var bags := 0
	for w in g.walkers: if w.get("bag", false): bags += 1
	print("walkers with bags=", bags, "/", g.walkers.size())
	print("ADV DONE")
	get_tree().quit()
