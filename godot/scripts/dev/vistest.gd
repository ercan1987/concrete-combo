extends Node
## --vistest: prüft Nachladen/Ausblenden großer Level (Anzahl sichtbarer/gemalter Teile)
func _ready() -> void:
	_run.call_deferred()
func _f(n: int) -> void:
	for i in n:
		await get_tree().process_frame
func _count(lv: Node) -> String:
	var tot := 0; var vis := 0; var done := 0; var blocks := 0
	var st: Array = [lv]
	while not st.is_empty():
		var n: Node = st.pop_back()
		for c in n.get_children():
			if c is SkatePiece:
				tot += 1
				if c.visible: vis += 1
				if c._lazy_done: done += 1
				if c is SkateBlock: blocks += 1
			if c.get_child_count() > 0: st.append(c)
	return "teile=%d sichtbar=%d gemalt=%d blocks=%d queue=%d" % [tot, vis, done, blocks, SkatePiece.lazy_queue.size()]
func _run() -> void:
	var main = get_parent()
	main.start_level(4, "free")
	await _f(30)
	print("VIS start ", _count(main.level), " lazy=", SkatePiece.lazy_mode, " cull=", SkatePiece.cull_on)
	main._dbg("ov:0.4267,2000,0")
	await _f(30)
	print("VIS ov ", _count(main.level), " view=", SkatePiece.view)
	get_tree().quit()
