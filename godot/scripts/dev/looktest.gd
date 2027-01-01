extends Node
## Bilder vom Baukasten: --looktest <ordner> [menue|reihe|schirme|film]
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
	if was == "film":
		await _film(dir)
	print("LT fertig")
	get_tree().quit()


## Ein Durchgang durch den Baukasten, 30 Bilder je Sekunde: film_0000.png …
func _film(dir: String) -> void:
	Loc.set_lang("de")
	Save.d.cash = 9000; Save.d.look = Look.vorlage("kai"); Save.d.name = "Ercan"
	var b = main.ui.bau
	b.oeffnen()
	var n := 0
	var R := func(name: String) -> int:
		for i in b.REITER.size():
			if b.REITER[i][0] == name: return i
		return 0
	var plan := [["", "", 20], ["k", "w", 18], ["#haut", 5, 10], ["#haut", 1, 14],
		["R", "Haare", 10], ["haar", "pferd", 12], ["haar", "afro", 12], ["haar", "iro", 12], ["haar", "ohren", 12], ["#haar1", 13, 8], ["#haar1", 27, 8], ["#haar1", 16, 12],
		["R", "Mütze", 10], ["hut", "cap", 12], ["hut", "pudel", 12], ["hut", "krone", 12], ["hut", "katze", 14],
		["R", "Oberteil", 10], ["top", "bomber", 12], ["top", "flanell", 12], ["top", "hoodie", 10], ["#top1", 24, 12],
		["R", "Muster", 10], ["topm", "camo", 12], ["topm", "flammen", 14],
		["R", "Hose", 10], ["hose", "shorts", 12], ["hose", "latz", 12], ["hose", "baggy", 12], ["#hose1", 5, 12],
		["R", "Rücken", 10], ["ruecken", "umhang", 14], ["ruecken", "fluegel", 20], ["T", "", 60], ["T", "", 6],
		["R", "Vorlagen", 14], ["Z", "", 20], ["Z", "", 20], ["Z", "", 20], ["Z", "", 20], ["Z", "", 20], ["Z", "", 20], ["Z", "", 30]]
	for s in plan:
		if s[0] == "R": b._reiter(R.call(s[1]))
		elif s[0] == "T": b.trick = not b.trick
		elif s[0] == "Z": b._rng.seed = 40 + n; b.zufall(); b.reiter = 1
		elif str(s[0]).begins_with("#"): b.farbe(str(s[0]).substr(1), s[1])
		elif s[0] != "":
			for f in Look.FELDER:
				if f[0] == s[0] and not (s[1] in f[2]): print("LT unbekannt ", s)
			b.nimm(s[0], s[1])
		for k in int(s[2]) * 2:
			b.blick += 0.012
			await get_tree().process_frame
			if k % 2 == 1:
				await _shot("%s/film_%04d.png" % [dir, n]); n += 1
