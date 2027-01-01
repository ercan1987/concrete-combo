extends Node
## Bilder vom Baukasten: --looktest <ordner> [menue|reihe|schirme]
##   menue  jeden Reiter öffnen und fotografieren (menue_<nr>.png)
##   reihe  Vorlagen und Zufallsfiguren in verschiedenen Haltungen nebeneinander (reihe_<nr>.png)

var main


func _shot(f: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(f)


func _ready() -> void:
	main = get_parent()
	var a := OS.get_cmdline_user_args()
	var i := a.find("--looktest")
	var dir: String = a[i + 1]
	var was: String = a[i + 2] if a.size() > i + 2 else "alles"
	await get_tree().create_timer(0.5).timeout
	Save.d.cash = 1500
	if was in ["menue", "alles"]:
		Save.d.erase("look")
		main.ui.bau.oeffnen()
		for r in main.ui.bau.REITER.size():
			main.ui.bau._reiter(r)
			var t0 := Time.get_ticks_usec()
			for k in 40:
				await get_tree().process_frame
			print("LT Reiter %d  %.1f ms je Bild" % [r, (Time.get_ticks_usec() - t0) / 40000.0])
			await _shot("%s/menue_%02d.png" % [dir, r])
	if was in ["reihe", "alles"]:
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		var looks := []
		for v in Look.VORLAGEN: looks.append(Look.vorlage(v))
		while looks.size() < 32: looks.append(Look.zufall(rng, false))
		for q in [["ganz", Rect2i(-30, -72, 62, 78)], ["kopf", Rect2i(-17, -73, 40, 34)]]:
			var t1 := Time.get_ticks_usec()
			for k in 10: PixelSkater.bild(looks[k], q[1], "ride", 2, q[0] == "ganz", true)
			print("LT Vorschaubild %s %.1f ms" % [q[0], (Time.get_ticks_usec() - t1) / 10000.0])
		var lay := CanvasLayer.new()
		lay.layer = 90
		add_child(lay)
		var bg := ColorRect.new()
		bg.color = Color("#3d8246")
		bg.size = Vector2(1280, 720)
		lay.add_child(bg)
		var cvs := []
		for n in 32:
			var cv := RigCanvas.new()
			add_child(cv)
			cv.rig.setup(Data.ME, 0, n % Data.BOARDS.size())
			cv.rig.look = looks[n]
			cvs.append(cv)
			var sp := Sprite2D.new()
			sp.texture = cv.get_texture()
			sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			sp.centered = false
			sp.region_enabled = true
			sp.region_rect = Rect2(RigCanvas.ORIGIN - Vector2(40, 84), Vector2(80, 90))
			sp.position = Vector2((n % 8) * 80, (n / 8) * 90)
			lay.add_child(sp)
		var Z := [{"st": "idle", "speed": 0.0}, {"st": "air", "vz": 0.0, "grab": {"id": "method", "t": 0.5}}, {"st": "air", "vz": 0.0, "flip": {"id": "kickflip", "ph": 0.4}}, {"st": "ground", "speed": 200.0, "charge": 0.9}]
		for z in Z.size():
			for k in 30:
				for n in 32:
					var st: Dictionary = Z[z].duplicate(true)
					st.hd = n * TAU / 8.0 if z == 0 else 1.0 + n * 0.8
					if z == 1: st.grab.id = ["method", "indy", "japan", "madonna", "rocket", "airwalkg", "stiffy", "benihana"][n % 8]
					cvs[n].rig.update(0.016, st)
					cvs[n].redraw()
				await get_tree().process_frame
			await _shot("%s/reihe_%d.png" % [dir, z])
	if was in ["schirme", "alles"]:
		Save.d.look = Look.vorlage("hase")
		for st in ["title", "menu", "shop", "tricks", "profile", "levels", "cloud", "daily"]:
			main.state = st
			for k in 50: await get_tree().process_frame
			await _shot("%s/schirm_%s.png" % [dir, st])
	print("LT fertig")
	get_tree().quit()
