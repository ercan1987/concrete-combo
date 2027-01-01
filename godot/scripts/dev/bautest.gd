extends Node
## Prüft den Baukasten „Mein Skater“: alte Spielstände, Code hin und zurück, jedes Teil an beiden Körpern,
## Kaufen / nicht genug Geld / Ablegen beim Verlassen, Bedienung per Tippen und per Tastatur, Mitspieler online.

var main
var ui
var bau
var fehler := 0


func _ready() -> void:
	_run.call_deferred()


func _pruef(name: String, ok: bool, info := "") -> void:
	if not ok: fehler += 1
	print("BAU %s %s %s" % ["ok    " if ok else "FEHLER", name, info])


func _f(n: int) -> void:
	for i in n: await get_tree().process_frame


func _tap(id: String) -> void:
	await _f(2)
	for r in ui.rects:
		if str(r.id) == id:
			bau.event(null, false, false, id)
			await _f(2)
			return
	_pruef("Knopf %s ist da" % id, false)


func _run() -> void:
	main = get_parent()
	ui = main.ui
	bau = ui.bau
	await _f(5)
	# 1. alter Spielstand: fünf Skater mit Upgrades und Outfits
	Save.d.erase("look"); Save.d.erase("stil"); Save.d.erase("teile")
	Save.d.char = 1
	Save.d.cash = 100
	Save.d.chars = {"kai": {"up": {"air": 2, "speed": 1}, "skin": 1, "skins": [0, 1]}, "mila": {"up": {"air": 1, "spin": 3}, "skin": 0, "skins": [0], "slots": Data.DEFAULT_SLOTS.duplicate(true)}}
	Save.d.chars.mila.slots.flip["up"] = "PROBE"
	var me: Dictionary = Save.char_save("me")
	_pruef("beste Upgrades übernommen", int(me.up.get("air", 0)) == 2 and int(me.up.get("spin", 0)) == 3 and int(me.up.get("speed", 0)) == 1, str(me.up))
	_pruef("Outfit-Geld zurück", int(Save.d.cash) == 100 + int(Data.CHARS[0].skins[1].cost), str(Save.d.cash))
	_pruef("Trickset des letzten Skaters", me.slots.flip.get("up", "") == "PROBE")
	_pruef("sieht aus wie der letzte Skater (Mila)", Look.code(Look.mein()) == Look.code(Look.vorlage("mila")))
	me.slots.flip["up"] = Data.DEFAULT_SLOTS.flip.get("up", "")
	var geld := int(Save.d.cash)
	Save.char_save("me")
	_pruef("Geld nur einmal zurück", int(Save.d.cash) == geld)
	# 2. Code hin und zurück, auch nach JSON
	var rng := RandomNumberGenerator.new(); rng.seed = 5
	var gut := true
	for i in 300:
		var l := Look.zufall(rng, false)
		var j := Look.ganz(JSON.parse_string(JSON.stringify(l)))
		if Look.code(Look.lesen(Look.code(l))) != Look.code(l) or Look.code(j) != Look.code(l): gut = false
		if l.k == "w" and l.top == "frei": gut = false
	_pruef("300 Zufallsfiguren: Code hin und zurück", gut, "Länge %d" % Look.code(Look.mein()).length())
	for c in ["", "1", "x", "1!!!", "1ZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZ", "1zu"]:
		var l := Look.lesen(c)
		if not l.is_empty(): PixelSkater.bild(l, Rect2i(-30, -70, 60, 75), "ride", 2, true, true)
	_pruef("kaputte Codes aus dem Netz schaden nicht", true)
	# 3. jedes Teil an beiden Körpern zeichnen; jedes muss etwas ändern
	var n := 0
	var gleich := []
	for k in ["m", "w"]:
		var basis := Look.vorlage("kai"); basis.k = k; basis.hals = ""; basis.top = "tshirt"; basis.hose = "kurz"
		var leer := PixelSkater.bild(basis, Rect2i(-40, -84, 80, 92), "ride", 3, true, true).get_data()
		var hint := PixelSkater.bild(basis, Rect2i(-40, -84, 80, 92), "ride", 10, true, true).get_data()
		for f in Look.FELDER:
			if f[1] == "farbe" or f[1] == "haut" or f[0] == "k": continue
			for w in (f[2] if f[1] == "id" else [1]):
				if str(basis[f[0]]) == str(w) or (k == "w" and str(w) == "frei"): continue
				var l := basis.duplicate()
				l[f[0]] = w
				if f[0] == "hosem": l.hose = "dreiviertel"
				n += 1
				if PixelSkater.bild(l, Rect2i(-40, -84, 80, 92), "ride", 3, true, true).get_data() == leer and PixelSkater.bild(l, Rect2i(-40, -84, 80, 92), "ride", 10, true, true).get_data() == hint:
					gleich.append("%s/%s:%s" % [k, f[0], str(w)])
	_pruef("%d Teile gezeichnet, jedes ist zu sehen" % n, gleich.is_empty(), str(gleich))
	# 4. Bedienung: jeder Reiter, jedes Teil per Tippen
	Save.d.cash = 1000
	Save.d.teile = []
	bau.oeffnen()
	await _f(3)
	_pruef("Baukasten offen", main.state == "chars")
	for r in bau.REITER.size():
		await _tap("rt%d" % r)
		for i in bau.teile().size():
			await _tap("tl%d" % i)
		for i in bau.REITER[r][2].size():
			await _tap("fa%d_3" % i)
	_pruef("alle Reiter, Teile und Farben angetippt", true)
	# 5. Kaufen
	Save.d.look = Look.vorlage("kai"); bau.sicher = Save.d.look.duplicate(); Save.d.teile = []; Save.d.cash = 1000
	await _tap("rt5")
	var kr := -1; var bi := -1
	for i in bau.teile().size():
		if bau.teile()[i].w == "krone": kr = i
		if int(bau.teile()[i].preis) > 0 and int(bau.teile()[i].preis) <= 1000 and bi < 0: bi = i
	await _tap("tl%d" % kr)
	_pruef("Krone anprobiert", Save.d.look.hut == "krone")
	await _tap("buy")
	_pruef("zu wenig Geld: nicht gekauft", int(Save.d.cash) == 1000 and (Save.d.teile as Array).is_empty())
	bau.event(null, false, true, null)
	await _f(2)
	_pruef("beim Verlassen wieder abgelegt", Save.d.look.hut == "" and main.state == "menu", Save.d.look.hut)
	bau.oeffnen(); await _tap("rt5"); await _tap("tl%d" % bi)
	var e: Dictionary = bau.teile()[bi]
	var pr := Look.preis("hut", e.w)
	await _tap("buy")
	_pruef("gekauft: %s" % e.name, int(Save.d.cash) == 1000 - pr and (Save.d.teile as Array).has("hut:" + e.w) and Look.preis("hut", e.w) == 0)
	await _tap("back")
	_pruef("bleibt an", Save.d.look.hut == e.w)
	# 6. Vorlage mit ungekauften Teilen verschenkt nichts
	bau.oeffnen(); await _tap("rt0")
	for i in bau.teile().size():
		if bau.teile()[i].w == "ritter": await _tap("tl%d" % i)
	_pruef("Vorlage König: kostet noch", not bau.offen().is_empty(), str(bau.offen()))
	await _tap("back")
	_pruef("Vorlage König: ohne Kauf keine Krone", Look.mein().hut != "krone" and bau.offen().is_empty())
	# 7. Tastatur
	bau.oeffnen()
	for i in 400:
		bau.event(["left", "right", "up", "down", "down", "right"][rng.randi() % 6], rng.randf() < 0.1, false, null)
		if i % 8 == 0: await _f(1)
	_pruef("400 zufällige Tastendrücke", main.state == "chars", "Reiter %d Zone %d" % [bau.reiter, bau.zone])
	for i in 60:
		bau.zufall()
		if i % 3 == 0: await _f(1)
	_pruef("60-mal Zufall", bau.offen().is_empty())
	await _tap("back")
	# 8. Fahrstil
	bau.oeffnen(); await _tap("rt1"); await _tap("st3")
	_pruef("Fahrstil gewechselt", Data.stil() == 3 and Data.ch().stats == Data.CHARS[3].stats)
	await _tap("back")
	# Allererster Start: Baukasten, dann Tutorial
	Save.d.tut_done = false; Save.d.onboarded = false; Save.d.stats_runs = 0
	main.state = "title"
	ui.ui_event({"d": true, "a": "ok"})
	await _f(3)
	_pruef("erster Start öffnet den Baukasten", main.state == "chars" and bau.danach == "tutorial")
	await _tap("zuf"); await _tap("back")
	for i in 400:
		if main.state == "play": break
		await _f(1)
	_pruef("erster Start führt ins Tutorial", main.state == "play" and main.game.mode == "tutorial", main.state)
	# 9. Mitspieler mit eigenem Aussehen
	var cv := RigCanvas.new(); add_child(cv)
	cv.rig.setup(Data.ME, 0, 0)
	cv.rig.look = Look.lesen(Look.code(Look.vorlage("hase")))
	for i in 20:
		cv.rig.update(0.016, {"st": "air", "vz": 0.0, "hd": i * 0.4, "flip": {"id": "kickflip", "t": i / 20.0, "ph": i / 20.0}}); cv.redraw()
		await _f(1)
	_pruef("Mitspieler gezeichnet", cv.sprites_on())
	print("BAU FERTIG, Fehler: %d" % fehler)
	get_tree().quit(1 if fehler > 0 else 0)
