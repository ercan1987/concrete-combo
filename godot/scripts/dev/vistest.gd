extends Node
## --vistest: prüft Nachladen/Ausblenden großer Level rund um den Spieler nach einem Sprung (Teleport)
func _ready() -> void:
	_run.call_deferred()
func _f(n: int) -> void:
	for i in n:
		await get_tree().process_frame
func _near(lv: Node, c: Vector2) -> String:
	var tot := 0; var vis := 0; var done := 0
	var st: Array = [lv]
	while not st.is_empty():
		var n: Node = st.pop_back()
		for ch in n.get_children():
			if ch is SkatePiece and not (ch is SkateZone) and (ch as Node2D).global_position.distance_to(c) < 500:
				tot += 1
				if ch.visible: vis += 1
				if ch._lazy_done or not SkatePiece.lazy_mode: done += 1
			if ch.get_child_count() > 0: st.append(ch)
	return "nah=%d sichtbar=%d gemalt=%d view=%s" % [tot, vis, done, SkatePiece.view]
func _run() -> void:
	var main = get_parent()
	for li in Data.LEVELS.size():
		main.start_level(li, "free")
		await _f(3)
		var t0 := Time.get_ticks_usec()
		var q := SkatePiece.lazy_queue.size()
		SkatePiece.lazy_pump(Rect2(-100000, -100000, 200000, 200000), 0)
		print("PAINT %s alle=%d Teile in %.0f ms" % [main.level.level_id, q, (Time.get_ticks_usec() - t0) / 1000.0])
	main.start_level(4, "free")
	await _f(30)
	for p in [Vector2(3500, 2300), Vector2(2450, 1700), Vector2(900, 400)]:
		main.game.p.x = p.x; main.game.p.y = p.y
		await _f(90)
		print("VIS ", p, " ", _near(main.level, p + main.level.global_position))
	get_tree().quit()
