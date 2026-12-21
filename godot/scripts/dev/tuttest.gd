extends Node

func _ready() -> void:
	_run.call_deferred()


func _f(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _tap(a: String, hold := 3) -> void:
	Ctl.press(a); await _f(hold); Ctl.release(a)


func _run() -> void:
	var main = get_parent()
	Save.d.diff = 1
	await _f(5)
	main.start_level(0, "tutorial")
	await _f(10)
	var g = main.game
	print("TUT start i=", g.tut.i, " text=", g.tut_text())
	Ctl.press("up"); await _f(150); Ctl.release("up")
	print("TUT after ride i=", g.tut.i, " dist=", g.tut.get("dist"), " pos=", Vector2(g.p.x, g.p.y), " s=", g.p.s, " mode=", g.mode)
	await _tap("ollie", 4); await _f(40)
	print("TUT after ollie i=", g.tut.i)
	g.p.s = 150
	await _tap("ollie", 4); await _f(4); await _tap("flip", 2); await _f(50)
	print("TUT after flip i=", g.tut.i)
	await _tap("ollie", 4); await _f(4); Ctl.press("grab"); await _f(20); Ctl.release("grab"); await _f(40)
	print("TUT after grab i=", g.tut.i, " text=", g.tut_text())
	Loc.set_lang("en")
	print("TUT en: ", g.tut_text())
	Loc.set_lang("de")
	# Abschluss simulieren: alle Schritte erledigt → nach kurzer Zeit weiter in die Karriere
	g.tut.i = g.TUT.size() - 1
	g.tut.flag["combo3"] = true
	await _f(5)
	print("TUT done i=", g.tut.i, " done_t=", g.tut.done_t, " cash=", Save.d.cash)
	await _f(320)
	print("TUT handoff state=", main.state, " story=", main.ui.story_lid, " pmode=", main.ui.pmode)
	get_tree().quit()
