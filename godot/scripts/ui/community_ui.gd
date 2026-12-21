extends RefCounted
## Community-Parks: im Editor veröffentlichte Parks anderer Spieler ansehen, fahren, liken.
## Jeder Park hat eine eigene Online-Bestenliste für den 2-Minuten-Score-Lauf (Board „park-<code>“).

var ui
var main
const TABS := ["Neu", "Beliebt", "Park der Woche"]
const SORTS := ["new", "top", "week"]
const ACTS := ["▶  Free Skate", "▶  Score-Lauf (2 Min.)", "★  Gefällt mir", "Link kopieren"]
var tab := 0
var sel := 0
var scroll := 0
var focus := 0          ## 0 = Liste, 1 = Aktionen
var asel := 0
var busy := false
const ROWS := 10


func _init(u) -> void:
	ui = u
	main = u.main


func open() -> void:
	focus = 0
	sel = 0
	scroll = 0
	Net.load_parks(SORTS[tab])
	if not Save.d.get("comm_seen", false):
		Save.d.comm_seen = true
		Save.persist()
	main.go("community")


func rows() -> Array:
	return Net.park_rows(SORTS[tab])


func cur() -> Dictionary:
	var r := rows()
	return r[sel] if sel >= 0 and sel < r.size() else {}


func _set_tab(t: int) -> void:
	tab = posmod(t, TABS.size())
	sel = 0
	scroll = 0
	focus = 0
	Net.load_parks(SORTS[tab])
	Audio.play("ui")


func _fix_scroll() -> void:
	if sel < scroll:
		scroll = sel
	if sel >= scroll + ROWS:
		scroll = sel - ROWS + 1


## Park per Code laden und starten
func play_code(code: String, mode: String) -> void:
	if busy:
		return
	busy = true
	ui.flash("Park wird geladen …")
	var p: Dictionary = await Net.get_park(code)
	busy = false
	if p.is_empty():
		ui.flash("Park nicht gefunden")
		Audio.play("deny")
		return
	var d := Park.decode(str(p.data))
	if d.is_empty():
		ui.flash("Park-Daten beschädigt")
		Audio.play("deny")
		return
	d["code"] = str(p.code)
	d["author"] = str(p.author)
	main.start_level(-1, mode, {"park": d})


func act(i: int) -> void:
	var p := cur()
	if p.is_empty():
		return
	var code := str(p.code)
	match i:
		0: play_code(code, "free")
		1: play_code(code, "score")
		2:
			if Net.liked.has(code):
				ui.flash("Schon geliked")
				return
			var n: int = await Net.like_park(code)
			if n >= 0:
				ui.flash(Loc.T("★ Danke! Jetzt %d Likes") % n)
				Audio.play("goal")
			else:
				ui.flash("Gerade nicht möglich")
		3:
			var link := "https://ercan1987.github.io/concrete-combo/?cp=" + code
			DisplayServer.clipboard_set(link)
			if OS.has_feature("web"):
				JavaScriptBridge.eval("window.prompt(%s, %s)" % [JSON.stringify(Loc.T("Link zum Park (ist schon kopiert):")), JSON.stringify(link)], true)
			ui.flash("Link kopiert")


func enter_code() -> void:
	var txt := ""
	if OS.has_feature("web"):
		var r = JavaScriptBridge.eval("window.prompt(%s, '') || ''" % JSON.stringify(Loc.T("Park-Code (6 Zeichen) oder Link:")), true)
		txt = str(r).strip_edges() if r != null else ""
	if txt == "":
		return
	var i := txt.find("cp=")
	if i >= 0:
		txt = txt.substr(i + 3, 6)
	play_code(txt.to_lower(), "free")


func event(nav: String, ok: bool, back: bool, tap) -> void:
	var r := rows()
	if tap is String:
		match tap:
			"back": main.go("menu"); return
			"code": enter_code(); return
			"reload": Net.load_parks(SORTS[tab], true); Audio.play("ui"); return
		if tap.begins_with("tab"):
			_set_tab(int(tap.substr(3)))
			return
		if tap.begins_with("row"):
			var k := int(tap.substr(3))
			if k == sel and focus == 0:
				focus = 1
				asel = 0
			else:
				sel = k
				focus = 0
			Audio.play("ui")
			return
		if tap.begins_with("act"):
			asel = int(tap.substr(3))
			focus = 1
			act(asel)
			return
		if tap == "up": scroll = maxi(0, scroll - ROWS); return
		if tap == "dn": scroll = mini(maxi(0, r.size() - ROWS), scroll + ROWS); return
	if nav == "flip":
		_set_tab(tab + 1)
		return
	if focus == 0:
		if nav == "up" and r.size() > 0: sel = posmod(sel - 1, r.size()); _fix_scroll(); Audio.play("ui")
		elif nav == "down" and r.size() > 0: sel = (sel + 1) % r.size(); _fix_scroll(); Audio.play("ui")
		elif nav == "left": _set_tab(tab - 1)
		elif nav == "right" or ok:
			if r.size() > 0:
				focus = 1
				asel = 0
				Audio.play("ui")
		elif back: main.go("menu")
	else:
		if nav == "up": asel = posmod(asel - 1, ACTS.size()); Audio.play("ui")
		elif nav == "down": asel = (asel + 1) % ACTS.size(); Audio.play("ui")
		elif ok: act(asel)
		elif back or nav == "left": focus = 0; Audio.play("ui")


func draw() -> void:
	ui.header("Community-Parks", "Parks anderer Spieler")
	ui.btn("back", "‹ Zurück", 380, 8, 84, 18, false)
	ui.btn("code", "Code eingeben", 290, 8, 86, 18, false)
	var tx := 16.0
	for i in TABS.size():
		var w: float = [78.0, 78.0, 114.0][i]
		ui.btn("tab%d" % i, TABS[i], tx, 36, w, 18, tab == i)
		tx += w + 4
	ui.btn("reload", "↻", 296, 36, 22, 18, false)
	var r := rows()
	var stt: String = Net.parks_state.get(SORTS[tab], "")
	ui.panel(16, 58, 302, 206, 0.92)
	if r.is_empty():
		var t := "Lade …" if stt == "laden" else ("Gerade offline" if stt == "fehler" else "Noch keine Parks – bau einen im Park-Editor und veröffentliche ihn!")
		var yy := 70.0
		for part in ui._wrap(Loc.T(t), 280, 8):
			ui.ut(Loc.RAW + part, 26, yy, 8, Color(1, 1, 1, 0.7), "left", 600)
			yy += 12
	sel = clampi(sel, 0, maxi(0, r.size() - 1))
	for k in mini(ROWS, r.size() - scroll):
		var i := scroll + k
		var p: Dictionary = r[i]
		var y := 62 + k * 20
		var on := sel == i
		ui.R(20, y, 294, 18, Color(1, 209 / 255.0, 102 / 255.0, 0.28 if focus == 0 else 0.16) if on else Color(1, 1, 1, 0.04))
		ui.rects.append({"id": "row%d" % i, "x": 20, "y": y, "w": 294, "h": 18})
		ui.ut(Loc.RAW + "%d. %s" % [i + 1, str(p.name)], 25, y + 1, 8, Color("#ffd166") if on else Color.WHITE, "left", 700)
		ui.ut(Loc.RAW + "von %s · %s" % [str(p.author), Loc.T(Park.THEME_NAMES.get(str(p.theme), str(p.theme)))] if Loc.lang == "de" else Loc.RAW + "by %s · %s" % [str(p.author), Loc.T(Park.THEME_NAMES.get(str(p.theme), str(p.theme)))], 25, y + 10, 6, Color("#7cc4ff"), "left", 600)
		ui.ut(Loc.RAW + "★ %d   ▶ %d" % [int(p.likes), int(p.plays)], 308, y + 5, 7, Color("#ff9fb0"), "right", 700)
	if r.size() > ROWS:
		ui.btn("up", "▲", 296, 240, 18, 10, false)
		ui.btn("dn", "▼", 296, 252, 18, 10, false)
	# Details rechts
	var p := cur()
	ui.panel(324, 58, 140, 206, 0.92)
	if p.is_empty():
		return
	var yy := 64.0
	for part in ui._wrap(Loc.RAW + str(p.name), 128, 10):
		ui.ut(Loc.RAW + part, 330, yy, 10, Color("#ffd166"))
		yy += 13
	ui.ut(Loc.RAW + (("von " if Loc.lang == "de" else "by ") + str(p.author)), 330, yy, 7, Color("#7cc4ff"), "left", 600)
	yy += 10
	ui.ut(Loc.RAW + "Code: " + str(p.code).to_upper(), 330, yy, 7, Color(1, 1, 1, 0.7), "left", 600)
	yy += 13
	for i in ACTS.size():
		var lbl: String = ACTS[i]
		if i == 2 and Net.liked.has(str(p.code)):
			lbl = "★  Geliked"
		ui.btn("act%d" % i, lbl, 330, yy + i * 19, 128, 16, focus == 1 and asel == i, "", busy)
	yy += ACTS.size() * 19 + 4
	ui.leaderboard(330, yy, 128, "park-" + str(p.code), "score", 4)
