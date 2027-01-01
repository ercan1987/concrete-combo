extends Node
## Geht alle Menübildschirme auf Englisch durch und listet Texte, die noch deutsch sind.

func _ready() -> void:
	_run.call_deferred()


func _f(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _run() -> void:
	var main = get_parent()
	var ui = main.ui
	Loc.set_lang("en")
	Loc.log_miss = true
	await _f(5)
	for st in ["title", "menu", "levels", "chars", "tricks", "music", "options", "keys", "credits", "cloud", "profile", "daily", "modes", "access", "touchopts", "shop"]:
		main.state = st
		await _f(4)
		if st == "shop" or st == "profile":
			for t in 4:
				if st == "profile": ui.ptab = t
				await _f(3)
	main.state = "shop"
	for t in ui.SHOPTABS.size():
		ui.tab = t
		await _f(3)
	for t in 4:
		main.state = "profile"
		ui.ptab = t
		await _f(3)
	for i in 10:
		main.start_level(i, "career")
		await _f(30)
		main.game.paused = true
		await _f(3)
		main.game.paused = false
		main.game.end_run()
		await _f(10)
	# Story-Bildschirme aller Kapitel
	for lid in Story.CH:
		for part in ["intro", "outro"]:
			ui.story_open(lid, part, -1, "menu")
			for k in Story.CH[lid][part].size():
				ui.story_t = 20.0
				await _f(2)
				if k < Story.CH[lid][part].size() - 1: ui.story_next()
			ui.story_next(true)
	print("STORY state=%s seen_freibad=%s" % [main.state, Story.seen("freibad", "intro")])
	main.state = "consent"
	await _f(3)
	# Menü mit offenem Extras-Untermenü
	main.state = "menu"
	ui.msub = 5
	for k in 4:
		ui.ssub = k
		await _f(2)
	ui.msub = -1
	# Community-Parks: leer, dann mit Testdaten
	Net.parks.clear()
	Net.parks_state["new"] = "fehler"
	ui.comm.tab = 0
	main.state = "community"
	await _f(3)
	Net.parks["new"] = {"t": Time.get_ticks_msec() / 1000.0 + 9999, "rows": []}
	for i in 14:
		Net.parks["new"].rows.append({"code": "abc%03d" % i, "name": "Testpark Nummer %d" % i, "author": "Tester", "theme": Park.THEMES[i % Park.THEMES.size()], "likes": i, "plays": i * 3, "created": ""})
	await _f(3)
	for k in 12:
		ui.comm.event("down", false, false, null)
	ui.comm.event("ok", true, false, null)
	await _f(3)
	print("COMM sel=%d scroll=%d focus=%d" % [ui.comm.sel, ui.comm.scroll, ui.comm.focus])
	ui.comm.event("back", false, true, null)
	ui.comm.event("flip", false, false, null)
	await _f(3)
	print("COMM tab=%d" % ui.comm.tab)
	ui.comm.tab = 0
	# Community-Park fahren: eigenes Board, Rückweg in die Liste
	var pd := Park.new_park()
	pd["code"] = "xyz234"
	main.start_level(-1, "score", {"park": pd})
	await _f(20)
	print("COMM RUN state=%s level=%s board=%s" % [main.state, main.level.level_id, main.game.board])
	main.game.paused = true
	await _f(3)
	ui.pause_act(2)
	await _f(3)
	print("COMM BACK state=%s" % main.state)
	main.editor.begin()
	await _f(3)
	main.editor.menu_open = true
	await _f(3)
	main.editor.menu_open = false
	Adv.start()
	await _f(60)
	for n in Adv.npcs:
		Adv.near_npc = n
		Adv.talk()
		for k in 8:
			await _f(2)
			if Adv.dialog.is_empty(): break
			Adv.dialog_input("next")
	main.game.paused = true
	await _f(5)
	var ks: Array = Loc.misses.keys()
	ks.sort()
	for k in ks:
		print("MISS ", k)
	print("UI DONE ", ks.size())
	get_tree().quit()
