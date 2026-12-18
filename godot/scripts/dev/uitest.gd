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
	for st in ["title", "menu", "levels", "chars", "tricks", "music", "options", "keys", "credits", "cloud", "profile", "daily", "modes"]:
		main.state = st
		await _f(4)
		if st == "shop" or st == "profile":
			for t in 4:
				if st == "profile": ui.ptab = t
				await _f(3)
	main.state = "shop"
	for t in 4:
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
