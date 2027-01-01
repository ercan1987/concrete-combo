extends RefCounted
## Online-Bildschirme: Raumliste, Raum (Spieler, Bereit, Host-Einstellungen, Chat) und Challenge-Ergebnis.

var ui
var main
var sel := 0              ## Auswahl in der Raumliste (Räume + Aktionen)
var quick_lvl := 0
var rsel := 0             ## Auswahl im Raum
var _won_round := -1

const ACTIONS := ["create", "code", "quick", "name"]


func _init(u) -> void:
	ui = u
	main = u.main


func room_list() -> Array:
	var arr: Array = MP.rooms.values()
	arr.sort_custom(func(a, b): return a.n > b.n if a.n != b.n else str(a.nm) < str(b.nm))
	return arr


func open_browser() -> void:
	MP.lobby_open()
	sel = 0
	main.go("online")


func _ask(q: String, def := "") -> String:
	if OS.has_feature("web"):
		var r = JavaScriptBridge.eval("window.prompt(%s, %s) || ''" % [JSON.stringify(q), JSON.stringify(def)], true)
		return str(r).strip_edges() if r != null else ""
	return def


func _need_name() -> void:
	if str(Save.d.get("name", "")).length() < 2:
		Net.ask_name()


func create() -> void:
	_need_name()
	MP.lobby_close()
	MP.create_room()
	rsel = 0
	main.go("room")


func join(code: String) -> void:
	_need_name()
	MP.lobby_close()
	MP.join_room(code)
	rsel = 0
	main.go("room")


func join_code() -> void:
	var t := _ask("Raum-Code (5 Zeichen):").to_upper()
	var c := ""
	for ch in t:
		if ch in "ABCDEFGHJKLMNPQRSTUVWXYZ0123456789":
			c += ch
	if c.length() >= 4:
		join(c.left(8))
	elif t != "":
		ui.flash("Code nicht erkannt")


func quick() -> void:
	_need_name()
	MP.lobby_close()
	var lid: String = Data.level_info[quick_lvl].get("id", "hangar")
	MP.join_quick(lid)
	main.start_level(quick_lvl, "free", {"online": true})


func leave_room() -> void:
	MP.leave()
	open_browser()


# ---------- Eingaben ----------

func event(st: String, nav: String, ok: bool, back: bool, tap) -> void:
	match st:
		"online": _ev_browser(nav, ok, back, tap)
		"room": _ev_room(nav, ok, back, tap)
		"cresult": _ev_cresult(nav, ok, back, tap)


func _ev_browser(nav: String, ok: bool, back: bool, tap) -> void:
	var rl := room_list()
	var n := rl.size() + ACTIONS.size()
	if nav == "up": sel = posmod(sel - 1, n); Audio.play("ui")
	elif nav == "down": sel = (sel + 1) % n; Audio.play("ui")
	elif (nav == "left" or nav == "right") and sel == rl.size() + 2:
		quick_lvl = posmod(quick_lvl + (1 if nav == "right" else -1), Data.level_info.size()); Audio.play("ui")
	elif back or (tap is String and tap == "back"):
		MP.lobby_close(); main.go("menu")
	elif ok:
		_activate(sel, rl)
	elif tap is int:
		if sel == tap: _activate(tap, rl)
		else: sel = tap; Audio.play("ui")
	elif tap is String:
		match tap:
			"create": create()
			"code": join_code()
			"quick": quick()
			"name": Net.ask_name()
			"ql": quick_lvl = posmod(quick_lvl - 1, Data.level_info.size()); Audio.play("ui")
			"qr": quick_lvl = (quick_lvl + 1) % Data.level_info.size(); Audio.play("ui")


func _activate(i: int, rl: Array) -> void:
	if i < rl.size():
		var r: Dictionary = rl[i]
		if int(r.n) >= MP.MAX_PLAYERS:
			ui.flash("Der Raum ist voll"); Audio.play("deny"); return
		join(str(r.id))
		return
	match ACTIONS[i - rl.size()]:
		"create": create()
		"code": join_code()
		"quick": quick()
		"name": Net.ask_name()


func _ev_room(nav: String, ok: bool, back: bool, tap) -> void:
	var host := MP.is_host()
	if tap is String:
		match tap:
			"leave": leave_room(); return
			"ready": MP.set_ready(not MP.me.r); Audio.play("ui"); return
			"start": _start(); return
			"join_run": _join_running(); return
			"recall": MP.host_back(); Audio.play("ui"); return
			"chat": ui.open_chat(); return
			"rename":
				var nm := Chat.filter(_ask("Name des Raums:", MP.cfg.nm)).left(24)
				if nm != "": MP.set_cfg("nm", nm)
				return
			"priv": MP.set_cfg("p", not MP.cfg.p); Audio.play("ui"); return
			"lvl-": if host: MP.set_cfg("l", posmod(int(MP.cfg.l) - 1, Data.level_info.size())); Audio.play("ui"); return
			"lvl+": if host: MP.set_cfg("l", (int(MP.cfg.l) + 1) % Data.level_info.size()); Audio.play("ui"); return
			"mode-": if host: MP.set_cfg("m", _cycle_mode(-1)); Audio.play("ui"); return
			"mode+": if host: MP.set_cfg("m", _cycle_mode(1)); Audio.play("ui"); return
			"copy":
				DisplayServer.clipboard_set(MP.room_code)
				ui.flash("Code %s kopiert" % MP.room_code); return
		if tap.begins_with("mute:"):
			MP.toggle_mute(tap.substr(5)); Audio.play("ui")
		return
	if back:
		leave_room()
		return
	if host:
		if nav == "left": MP.set_cfg("l", posmod(int(MP.cfg.l) - 1, Data.level_info.size())); Audio.play("ui")
		elif nav == "right": MP.set_cfg("l", (int(MP.cfg.l) + 1) % Data.level_info.size()); Audio.play("ui")
		elif nav == "up": MP.set_cfg("m", _cycle_mode(-1)); Audio.play("ui")
		elif nav == "down": MP.set_cfg("m", _cycle_mode(1)); Audio.play("ui")
		elif ok: _start()
	else:
		if ok:
			if MP.cfg.s == "play" and MP.cfg.m == "free": _join_running()
			else: MP.set_ready(not MP.me.r); Audio.play("ui")


func _cycle_mode(d: int) -> String:
	var i := MP.MODES.find(MP.cfg.m)
	return MP.MODES[posmod(i + d, MP.MODES.size())]


func _start() -> void:
	if MP.cfg.s == "play" and MP.cfg.m == "free":
		_join_running(); return
	var err := MP.host_start()
	if err != "":
		ui.flash(err); Audio.play("deny")


func _join_running() -> void:
	if MP.cfg.s == "play" and MP.cfg.m == "free":
		main.start_level(int(MP.cfg.l), "free", {"online": true})


func _ev_cresult(nav: String, ok: bool, back: bool, tap) -> void:
	if tap is String:
		match tap:
			"back_room":
				if MP.is_host(): MP.host_back()
				main.go("room")
			"leave": leave_room()
		return
	if ok and MP.is_host():
		MP.host_back(); main.go("room")
	elif back:
		main.go("room")


# ---------- Zeichnen ----------

func _mode_name(m: String) -> String:
	return str(Modes.INFO.get(m, {"name": m}).name)


func _status_line() -> String:
	match MP.status:
		"online": return ""
		"verbinde": return "Verbinde …"
		"fehler": return "Keine Verbindung – versuche erneut …"
	return ""


func draw_browser() -> void:
	ui.header("Online")
	ui.btn("back", "‹ Zurück", 380, 8, 84, 18, false)
	var stl := _status_line()
	if stl != "": ui.ut(stl, 100, 14, 8, Color("#ff6b81") if MP.status == "fehler" else Color("#ffd166"), "left", 600)
	var rl := room_list()
	ui.panel(16, 32, 288, 214, 0.9)
	ui.ut("Offene Räume", 26, 38, 9, Color("#7cc4ff"))
	ui.ut("Spieler", 290, 40, 7, Color(1, 1, 1, 0.5), "right", 600)
	if rl.is_empty():
		ui.ut("Gerade ist kein Raum offen." if MP.status == "online" else "Lade Raumliste …", 26, 60, 8, Color(1, 1, 1, 0.7), "left", 600)
		ui.ut("Erstelle einen und lade Freunde ein!", 26, 72, 8, Color(1, 1, 1, 0.7), "left", 600)
	for i in mini(rl.size(), 9):
		var r: Dictionary = rl[i]
		var y := 52.0 + i * 21
		var on := sel == i
		ui.btn(i, "", 22, y, 276, 19, on)
		var col: Color = ui.INK if on else Color.WHITE
		var sub: Color = ui.INK if on else Color(1, 1, 1, 0.6)
		ui.ut(str(r.nm), 28, y + 1, 8, col, "left", 700, true)
		ui.ut("%s · %s · Host %s%s" % [Data.level_info[int(r.l)].name, _mode_name(str(r.m)), r.h, "  · läuft" if r.s == "play" else ""], 28, y + 11, 6, sub, "left", 600, true)
		ui.ut("%d/%d" % [int(r.n), MP.MAX_PLAYERS], 290, y + 5, 9, Color("#ff6b81") if int(r.n) >= MP.MAX_PLAYERS else col, "right", 700, true)
	var base := rl.size()
	var ax := 314.0
	ui.btn("create", "+ Raum erstellen", ax, 32, 150, 22, sel == base)
	ui.btn("code", "Mit Code beitreten", ax, 58, 150, 20, sel == base + 1)
	ui.panel(ax, 84, 150, 62, 0.9)
	ui.ut("Schnell-Session", ax + 8, 88, 8, Color("#7cc4ff"))
	ui.btn("ql", "‹", ax + 6, 102, 16, 16, false)
	ui.ut(Data.level_info[quick_lvl].name, ax + 75, 105, 7, Color.WHITE, "center", 600)
	ui.btn("qr", "›", ax + 128, 102, 16, 16, false)
	ui.btn("quick", "Free Skate mit allen", ax + 6, 124, 138, 18, sel == base + 2)
	var nm := str(Save.d.get("name", ""))
	ui.btn("name", "Name: " + (nm if nm.length() >= 2 else "festlegen"), ax, 152, 150, 18, sel == base + 3)
	ui.ut("Eigene Räume: bis %d Spieler," % MP.MAX_PLAYERS, ax, 178, 7, Color(1, 1, 1, 0.65), "left", 600)
	ui.ut("Free Skate oder Challenges.", ax, 188, 7, Color(1, 1, 1, 0.65), "left", 600)
	ui.ut("Private Räume nur per Code.", ax, 198, 7, Color(1, 1, 1, 0.65), "left", 600)


func draw_room() -> void:
	var c: Dictionary = MP.cfg
	var host := MP.is_host()
	ui.ut(str(c.nm), 16, 8, 14, Color("#ffd166"))
	ui.ut("Code: %s%s" % [MP.room_code, "   · privat" if c.get("p", false) else ""], 16, 26, 8, Color("#7cf3ff"), "left", 600)
	ui.btn("copy", "Kopieren", 110, 23, 46, 13, false)
	var stl := _status_line()
	if stl != "": ui.ut(stl, 230, 26, 7, Color("#ffd166"), "left", 600)
	if host:
		ui.btn("rename", "Umbenennen", 322, 6, 70, 14, false)
		ui.btn("priv", "Privat: " + ("An" if c.get("p", false) else "Aus"), 396, 6, 70, 14, bool(c.get("p", false)))
	# Spieler
	ui.panel(16, 40, 210, 176, 0.9)
	ui.ut("Spieler %d/%d" % [MP.peers.size() + 1, MP.MAX_PLAYERS], 24, 44, 8, Color("#7cc4ff"))
	var hid := MP.host_id()
	var rows := [{"id": MP.uid, "n": MP.my_name(), "c": Data.ME, "k": Data.stil(), "r": MP.me.r, "me": true}]
	for k in MP.peers:
		var pe: Dictionary = MP.peers[k]
		rows.append({"id": k, "n": pe.get("n", "?"), "c": int(pe.get("c", 0)), "k": int(pe.get("k", 0)), "r": pe.get("r", false), "me": false})
	for i in rows.size():
		var r: Dictionary = rows[i]
		var y := 58.0 + i * 19
		ui.R(22, y, 198, 17, Color(1, 1, 1, 0.06) if not r.me else Color(1, 0.82, 0.4, 0.12))
		var is_h: bool = r.id == hid
		ui.ut(str(r.n), 28, y + 2, 8, Color("#ffd166") if is_h else Color.WHITE)
		ui.ut(Data.STILE[clampi(int(r.k), 0, 4)] if int(r.c) >= Data.ME else Data.CHARS[clampi(int(r.c), 0, 4)].name, 28 + ui.tw(str(r.n), 8) + 6, y + 4, 6, Color(1, 1, 1, 0.5), "left", 600)
		if is_h:
			ui.ut("Host", 214, y + 4, 7, Color("#ffd166"), "right", 600)
		elif r.r:
			ui.ut("Bereit ✓", 214, y + 4, 7, Color("#3ddc97"), "right", 600)
		else:
			ui.ut("nicht bereit", 214, y + 4, 7, Color(1, 1, 1, 0.45), "right", 600)
		if not r.me:
			ui.btn("mute:" + str(r.id), "Stumm" if MP.muted.has(r.id) else "Mute", 128, y + 3, 30, 11, MP.muted.has(r.id))
	# Einstellungen
	ui.panel(234, 40, 230, 72, 0.9)
	ui.ut("Level", 242, 46, 7, Color("#7cc4ff"))
	if host: ui.btn("lvl-", "‹", 290, 43, 14, 14, false)
	ui.ut(Data.level_info[int(c.l)].name, 362, 46, 8, Color.WHITE, "center")
	if host: ui.btn("lvl+", "›", 444, 43, 14, 14, false)
	ui.ut("Modus", 242, 66, 7, Color("#7cc4ff"))
	if host: ui.btn("mode-", "‹", 290, 63, 14, 14, false)
	ui.ut(_mode_name(c.m), 362, 66, 8, Color("#ffd166") if c.m != "free" else Color.WHITE, "center")
	if host: ui.btn("mode+", "›", 444, 63, 14, 14, false)
	ui.ut(str(Modes.INFO.get(c.m, {}).get("desc", "")), 242, 84, 6.5, Color(1, 1, 1, 0.7), "left", 600)
	ui.ut("Challenge: alle müssen bereit sein, mind. 2 Spieler" if c.m != "free" else "Free Skate: jeder kann jederzeit einsteigen", 242, 96, 6.5, Color(1, 1, 1, 0.55), "left", 600)
	# Chat
	ui.panel(234, 116, 230, 100, 0.9)
	var lines: Array = MP.chat_log.slice(maxi(0, MP.chat_log.size() - 7))
	var y2 := 120.0
	for e in lines:
		if e.get("sys", false):
			ui.ut(str(e.m).left(60), 240, y2, 6.5, e.get("col", Color(0.62, 0.65, 0.78)), "left", 600)
		else:
			var nm: String = e.n + ": "
			ui.ut(nm, 240, y2, 7, Color("#ffd166") if e.get("me", false) else Color("#7cf3ff"))
			ui.ut(str(e.m).left(48), 240 + ui.tw(nm, 7), y2, 7, Color.WHITE, "left", 600)
		y2 += 11
	if Ctl.typing:
		ui.chat_edit.position = Vector2((238 + ui.ox) * ui.s, 198 * ui.s)
		ui.chat_edit.size = Vector2(222 * ui.s, 14 * ui.s)
		ui.chat_edit.add_theme_font_size_override("font_size", int(7 * ui.s))
	else:
		ui.btn("chat", "Chat schreiben (T)", 240, 198, 218, 14, false)
	# Aktionen
	ui.btn("leave", "Verlassen", 16, 224, 90, 22, false)
	var running: bool = c.s == "play"
	if running and c.m == "free":
		ui.btn("join_run", "▶ Einsteigen – Session läuft", 234, 224, 230, 22, true)
		if host: ui.btn("recall", "Alle zurückholen", 112, 224, 116, 22, false)
	elif running:
		ui.ut("Challenge läuft – warte auf das Ende der Runde …", 234, 230, 7, Color("#ffd166"), "left", 600)
	elif host:
		var blk := MP.start_block()
		ui.btn("start", "▶ Starten" if blk == "" else "Starten", 234, 224, 230, 22, blk == "", "", blk != "")
		if blk != "":
			ui.ut(blk.left(70), 234, 250, 6.5, Color("#ff6b81"), "left", 600)
	else:
		ui.btn("ready", "Bereit ✓" if MP.me.r else "Bereit?", 234, 224, 230, 22, MP.me.r)
		ui.ut("Der Host startet, sobald alle bereit sind.", 234, 250, 6.5, Color(1, 1, 1, 0.6), "left", 600)


func draw_cresult() -> void:
	var rule: String = main.game.rule
	ui.header("Challenge – " + _mode_name(rule))
	ui.ut(Data.level_info[clampi(int(MP.cfg.l), 0, Data.level_info.size() - 1)].name, 16, 30, 8, Color("#7cc4ff"), "left", 600)
	var rk := MP.ranking()
	var fin := MP.all_finished()
	ui.panel(16, 44, 300, 180, 0.92)
	for i in rk.size():
		var r: Dictionary = rk[i]
		var y := 52.0 + i * 21
		var col := Color("#ffd166") if i == 0 and fin else (Color.WHITE if r.done else Color(1, 1, 1, 0.6))
		ui.R(22, y, 288, 19, Color(1, 0.82, 0.4, 0.14) if r.me else Color(1, 1, 1, 0.05))
		ui.ut("%d." % (i + 1), 28, y + 3, 10, col)
		ui.ut(str(r.n), 50, y + 3, 10, col)
		var v: String = "läuft … " + (("CP %d" % int(r.s)) if rule == "race" else CC.fmt(int(r.s))) if not r.done else ui.score_txt(int(r.s), rule)
		if r.done and rule == "race" and int(r.s) < 1000:
			v = "nicht im Ziel (CP %d)" % int(r.s)
		ui.ut(v, 304, y + 4, 9, col, "right")
	if fin and rk.size() > 1 and rk[0].me and _won_round != MP.round_no:
		_won_round = MP.round_no
		Prog.add("wins")
		Save.d.cash += 300
		Save.persist()
		ui.flash("SIEG! +" + CC.money(300))
		Audio.play("goal")
	ui.ut("Alle im Ziel!" if fin else "Warte auf die anderen …", 330, 52, 10, Color("#3ddc97") if fin else Color("#ffd166"))
	if MP.is_host():
		ui.btn("back_room", "Zurück in den Raum", 330, 180, 134, 22, fin)
		ui.ut("Holt alle zurück" if fin else "Beendet die Runde für alle", 330, 206, 6.5, Color(1, 1, 1, 0.6), "left", 600)
	else:
		ui.ut("Der Host holt alle zurück in den Raum.", 330, 180, 7, Color(1, 1, 1, 0.7), "left", 600)
		ui.btn("back_room", "Schon mal zum Raum", 330, 196, 134, 18, false)
	ui.btn("leave", "Raum verlassen", 330, 224, 134, 18, false)

