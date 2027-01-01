extends Node
## Hauptszene: Zustände (Titel, Menüs, Laden, Spielen, Ergebnis), Level laden, Kamera, Eingabe verteilen.

@onready var world: Node2D = $World
@onready var cam: Camera2D = $Cam
@onready var game = $Game
@onready var ui = $UILayer/UI
@onready var touch = $TouchLayer/Touch

var state := "title"
var level: SkateLevel
var level_idx := 0
var load_req = null
var direct_level := ""   ## gesetzt, wenn ein Level direkt mit F6 gestartet wurde
var _t := 0.0
var editor: Node
var last_opts := {}


func _enter_tree() -> void:
	add_to_group("main")


func _ready() -> void:
	process_priority = -200   ## Eingaben vor der Spielphysik verteilen
	# Steam-/Desktop-Version: beim allerersten Start im Vollbild
	if OS.has_feature("steam") and not Save.d.has("window_set"):
		Save.d.window = 2
		Save.d.window_set = true
		Save.persist()
	apply_window.call_deferred()
	var cs := Node.new()
	cs.name = "CamStep"
	cs.set_script(load("res://scripts/game/cam_step.gd"))
	cs.set("main", self)
	add_child(cs)
	editor = Node.new()
	editor.name = "ParkEditor"
	editor.set_script(load("res://scripts/editor/park_editor.gd"))
	add_child(editor)
	game.run_ended.connect(_on_run_ended)
	MP.go.connect(_on_mp_go)
	MP.back_to_room.connect(_on_mp_back)
	MP.room_closed.connect(_on_mp_closed)
	if direct_level != "":
		var i := Data.LEVELS.find(direct_level)
		level_idx = maxi(0, i)
		_load_level_scene(direct_level)
		game.setup(level, "free")
		state = "play"
		return
	_load_level_scene(Data.LEVELS[0])
	_web_hooks()
	_fs_setup()
	_url_park.call_deferred()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--mptest2="):
			var mt2 := Node.new()
			mt2.set_script(load("res://scripts/dev/mptest2.gd"))
			add_child(mt2)
		if a.begins_with("--mptest="):
			var mt := Node.new()
			mt.set_script(load("res://scripts/dev/mptest.gd"))
			add_child(mt)
	if "--looktest" in OS.get_cmdline_user_args():
		var lkt := Node.new()
		lkt.set_script(load("res://scripts/dev/looktest.gd"))
		add_child(lkt)
	if "--bautest" in OS.get_cmdline_user_args():
		var bt := Node.new()
		bt.set_script(load("res://scripts/dev/bautest.gd"))
		add_child(bt)
	if "--trickshow" in OS.get_cmdline_user_args():
		var tsw := Node.new()
		tsw.set_script(load("res://scripts/dev/trickshow.gd"))
		add_child(tsw)
	if "--steuertest" in OS.get_cmdline_user_args():
		var stt := Node.new()
		stt.set_script(load("res://scripts/dev/steuertest.gd"))
		add_child(stt)
	if "--ctltest" in OS.get_cmdline_user_args():
		var ct := Node.new()
		ct.set_script(load("res://scripts/dev/ctltest.gd"))
		add_child(ct)
	if "--fbtest" in OS.get_cmdline_user_args():
		var fb := Node.new()
		fb.set_script(load("res://scripts/dev/fbtest.gd"))
		add_child(fb)
	if "--railtest" in OS.get_cmdline_user_args():
		var rt := Node.new()
		rt.set_script(load("res://scripts/dev/railtest.gd"))
		add_child(rt)
	if "--gapcheck" in OS.get_cmdline_user_args():
		var gc := Node.new()
		gc.set_script(load("res://scripts/dev/gapcheck.gd"))
		add_child(gc)
	if "--exittest" in OS.get_cmdline_user_args():
		var et := Node.new()
		et.set_script(load("res://scripts/dev/exittest.gd"))
		add_child(et)
	if "--reach" in OS.get_cmdline_user_args():
		var rc := Node.new()
		rc.set_script(load("res://scripts/dev/reach.gd"))
		add_child(rc)
	if "--vistest" in OS.get_cmdline_user_args():
		var vt := Node.new()
		vt.set_script(load("res://scripts/dev/vistest.gd"))
		add_child(vt)
	if "--density" in OS.get_cmdline_user_args():
		var dn := Node.new()
		dn.set_script(load("res://scripts/dev/density.gd"))
		add_child(dn)
		return
	if "--courses" in OS.get_cmdline_user_args():
		var crs := Node.new()
		crs.set_script(load("res://scripts/dev/courses.gd"))
		add_child(crs)
		return
	if "--gimtest" in OS.get_cmdline_user_args():
		var gt := Node.new()
		gt.set_script(load("res://scripts/dev/gimtest.gd"))
		add_child(gt)
		return
	if "--pxtest" in OS.get_cmdline_user_args():
		var pxt := Node.new()
		pxt.set_script(load("res://scripts/dev/pxtest.gd"))
		add_child(pxt)
		return
	if "--bottest" in OS.get_cmdline_user_args():
		var bt := Node.new()
		bt.set_script(load("res://scripts/dev/bottest.gd"))
		add_child(bt)
	if "--feeltest" in OS.get_cmdline_user_args():
		var ft := Node.new()
		ft.set_script(load("res://scripts/dev/feeltest.gd"))
		add_child(ft)
	if "--walltest" in OS.get_cmdline_user_args():
		var wt := Node.new()
		wt.set_script(load("res://scripts/dev/walltest.gd"))
		add_child(wt)
	if "--hptest" in OS.get_cmdline_user_args():
		var ht := Node.new()
		ht.set_script(load("res://scripts/dev/hptest.gd"))
		add_child(ht)
	if "--gaptest" in OS.get_cmdline_user_args():
		var gt := Node.new()
		gt.set_script(load("res://scripts/dev/gaptest.gd"))
		add_child(gt)
	if "--audit" in OS.get_cmdline_user_args():
		var au := Node.new()
		au.set_script(load("res://scripts/dev/audit.gd"))
		add_child(au)
	if "--jumptest" in OS.get_cmdline_user_args():
		var jt := Node.new()
		jt.set_script(load("res://scripts/dev/jumptest.gd"))
		add_child(jt)
	if "--loctest" in OS.get_cmdline_user_args():
		var lt := Node.new()
		lt.set_script(load("res://scripts/dev/loctest.gd"))
		add_child(lt)
	if "--uitest" in OS.get_cmdline_user_args():
		var u := Node.new()
		u.set_script(load("res://scripts/dev/uitest.gd"))
		add_child(u)
	if "--stest" in OS.get_cmdline_user_args():
		var st := Node.new()
		st.set_script(load("res://scripts/dev/stest.gd"))
		add_child(st)
	if "--tuttest" in OS.get_cmdline_user_args():
		var tt := Node.new()
		tt.set_script(load("res://scripts/dev/tuttest.gd"))
		add_child(tt)
	if "--perftest" in OS.get_cmdline_user_args():
		var pt := Node.new()
		pt.set_script(load("res://scripts/dev/perftest.gd"))
		add_child(pt)
	if "--advtest" in OS.get_cmdline_user_args():
		var at := Node.new()
		at.set_script(load("res://scripts/dev/advtest.gd"))
		add_child(at)
	if "--smoke" in OS.get_cmdline_user_args():
		var sm := Node.new()
		sm.set_script(load("res://scripts/dev/smoke.gd"))
		add_child(sm)
	cam.position = Vector2(level.size.x / 2.0 - 320, level.size.y / 2.0 - 180)


func _load_level_scene(path: String) -> void:
	game.stop()
	if level:
		level.queue_free()
		world.remove_child(level)
	var ps: PackedScene = load(path)
	level = ps.instantiate()
	SkatePiece.cull_off()
	# Große Welten: Teile erst malen, wenn die Kamera in die Nähe kommt, und Unsichtbares ausblenden
	var big: bool = level.size.x * level.size.y > 5000000
	SkatePiece.lazy_reset()
	if big:
		SkatePiece.lazy_mode = true
	world.add_child(level)
	if big:
		SkatePiece.lazy_mode = false
		SkatePiece.cull_build(level)
		var sn := level.start_node()
		var sp: Vector2 = (sn.position if sn else Vector2(level.size) / 2.0) + level.global_position
		SkatePiece.lazy_pump(Rect2(sp - Vector2(900, 640), Vector2(1800, 1280)), 0)


func set_level(n: SkateLevel) -> void:
	game.stop()
	SkatePiece.cull_off()
	if level:
		level.queue_free()
		world.remove_child(level)
	level = n
	world.add_child(level)


var is_fs := false
var _fs_t := 0.0

const FS_JS := """
(function(){
  if (window.ccFSInit) return; window.ccFSInit = true;
  window.ccFS = false; window.ccWantFS = false;
  window.ccFSCan = !!(document.fullscreenEnabled || document.webkitFullscreenEnabled);
  function upd(){ window.ccFS = !!(document.fullscreenElement || document.webkitFullscreenElement); }
  document.addEventListener('fullscreenchange', upd); document.addEventListener('webkitfullscreenchange', upd);
  window.ccDoFS = function(){
    var d = document, e = d.documentElement;
    try {
      if (!(d.fullscreenElement || d.webkitFullscreenElement)) {
        var r = (e.requestFullscreen || e.webkitRequestFullscreen).call(e, {navigationUI: 'hide'});
        var lock = function(){ try { if (screen.orientation && screen.orientation.lock) screen.orientation.lock('landscape').catch(function(){}); } catch(x){} };
        if (r && r.then) r.then(lock).catch(function(){}); else lock();
      } else { (d.exitFullscreen || d.webkitExitFullscreen).call(d); }
    } catch (x) {}
  };
  // echter Nutzer-Klick im Browser (für Browser, die das verlangen)
  document.addEventListener('pointerup', function(){ if (window.ccWantFS) { window.ccWantFS = false; window.ccDoFS(); } }, true);
  document.addEventListener('touchend', function(){ if (window.ccWantFS) { window.ccWantFS = false; window.ccDoFS(); } }, true);
})();
"""


func _fs_setup() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval(FS_JS, true)


func fs_supported() -> bool:
	if OS.has_feature("web"):
		return bool(JavaScriptBridge.eval("window.ccFSCan === true", true))
	return true


## Vollbild an/aus (Browser: Fullscreen-API + Querformat auf dem Handy)
func toggle_fullscreen() -> void:
	if OS.has_feature("web"):
		if not fs_supported():
			ui.flash("Vollbild: im Browser-Menü „Zum Home-Bildschirm“ hinzufügen")
			ui.msg_t = 4.0
			return
		JavaScriptBridge.eval("window.ccDoFS(); window.ccWantFS = !window.ccFS;", true)
	else:
		var m := DisplayServer.window_get_mode()
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if m == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)


## Park aus dem Link (?park=CC1-…) öffnen
func _url_park() -> void:
	if not OS.has_feature("web"):
		return
	var r = JavaScriptBridge.eval("new URLSearchParams(location.search).get('park') || ''", true)
	var code := str(r) if r != null else ""
	var cp = JavaScriptBridge.eval("new URLSearchParams(location.search).get('cp') || ''", true)
	var cps := str(cp).strip_edges().to_lower() if cp != null else ""
	if cps.length() == 6:
		JavaScriptBridge.eval("history.replaceState(null, '', location.pathname)", true)
		ui.comm.play_code(cps, "free")
		return
	if code.begins_with("CC1-") and editor.load_code(code):
		JavaScriptBridge.eval("history.replaceState(null, '', location.pathname)", true)
		editor.begin()
		ui.flash("Geteilter Park „%s“ geladen – ▶ Testen zum Fahren" % editor.d.name)
		ui.msg_t = 5.0


func start_level(i: int, m: String, opts := {}) -> void:
	last_opts = opts
	level_idx = i
	load_req = {"i": i, "m": m, "t": 0, "opts": opts}
	state = "loading"
	game.paused = false
	Ctl.release_all()
	touch.release_all()


func restart() -> void:
	start_level(level_idx, game.mode, last_opts)


const WINDOWS := [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(0, 0)]


func window_label() -> String:
	var w: Vector2i = WINDOWS[int(Save.d.get("window", 0)) % WINDOWS.size()]
	return "Vollbild" if w.x == 0 else "%d × %d" % [w.x, w.y]


func cycle_window() -> void:
	Save.d.window = (int(Save.d.get("window", 0)) + 1) % WINDOWS.size()
	Save.d.window_set = true
	apply_window()


func apply_window() -> void:
	if OS.has_feature("web") or OS.has_feature("mobile") or DisplayServer.get_name() == "headless":
		return
	var w: Vector2i = WINDOWS[int(Save.d.get("window", 0)) % WINDOWS.size()]
	if w.x == 0:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_size(w)
		var sc := DisplayServer.screen_get_size()
		DisplayServer.window_set_position((sc - w) / 2)


func go(s: String) -> void:
	if state == "play" and s in ["menu", "levels", "title"] and game and game.run:
		Stats.level_end(int(game.run.get("score", 0)), game.run.get("goals_new", []).size(), false)
	# Karriere-Story: Kapitel-Ende nach dem Ergebnis-Bildschirm zeigen
	if state == "result" and s != "play" and s != "loading" and ui.story_pending != "":
		var lid: String = ui.story_pending
		ui.story_pending = ""
		ui.story_open(lid, "outro", -1, s)
		return
	# Einmalige Frage nach der anonymen Statistik – erst nach dem ersten gespielten Level
	if s == "menu" and not Stats.asked() and int(Save.d.get("stats_runs", 0)) >= 1:
		s = "consent"
	state = s
	Audio.play("ui")


func pause_game() -> void:
	if state == "play" and not game.paused:
		game.paused = true
		ui.psel = 0
		Audio.set_grind(false)
		Audio.set_roll(0)
		Ctl.release_all()
		touch.release_all()


func _on_mp_go(g: Dictionary) -> void:
	var m: String = str(g.get("m", "free"))
	Ctl.typing = false
	ui.chat_edit.visible = false
	start_level(int(g.get("l", 0)), m, {"online": true, "challenge": m != "free"})


func _on_mp_back() -> void:
	if state in ["play", "result", "cresult", "loading"]:
		game.paused = false
		game.stop()
		state = "room"
		ui.flash("Der Host hat alle in den Raum geholt")


func _on_mp_closed(reason: String) -> void:
	if state in ["room", "play", "cresult"]:
		game.stop()
		ui.onl.open_browser()
	ui.flash(reason)


func _on_run_ended() -> void:
	if game.challenge:
		state = "cresult"
		return
	state = "result"
	ui.rsel = 0
	ui.rt = Time.get_ticks_msec()
	var ups: Array = game.run.get("prog", {}).get("ups", [])
	if not ups.is_empty():
		var u: Dictionary = ups[-1]
		ui.flash("LEVEL %d!  +%s%s" % [u.level, CC.money(u.cash), ("  · " + u.item) if u.item != "" else ""])
		ui.msg_t = 4.0


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		pause_game()


func _process(d: float) -> void:
	_t += d
	_fs_t -= d
	if _fs_t <= 0:
		_fs_t = 0.5
		if OS.has_feature("web"):
			is_fs = bool(JavaScriptBridge.eval("window.ccFS === true", true))
		else:
			is_fs = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	# Eingabe-Ereignisse verteilen
	while not Ctl.events.is_empty():
		var e: Dictionary = Ctl.events.pop_front()
		if e.a == "mute" and e.d:
			var on: bool = not (Save.d.music or Save.d.sfx)
			Save.d.music = on
			Save.d.sfx = on
			Save.persist()
			Audio.set_volumes()
			continue
		if state == "editor":
			editor.event(e, ui.tap_hit(e) if e.a == "tap" else null)
			continue
		if state == "play" and game.mode == "adv" and not Adv.ko.is_empty():
			continue
		if state == "play" and not game.paused:
			if e.a == "pause" and e.d:
				pause_game()
			elif e.a == "restart" and e.d:
				if not game.online: restart()
			elif (e.a == "talk" or e.a == "ok") and e.d and game.mode == "adv" and Adv.near_npc != null:
				Adv.talk()
			elif (e.a == "chat" or e.a == "ok") and e.d:
				if game.online: ui.open_chat()
			elif e.a in Ctl.ACTS:
				game.game_event(e)
		else:
			ui.ui_event(e)
	if state == "loading":
		load_req.t += 1
		if load_req.t == 1:
			PixelSkater.load_net(Look.mein().k, true)
		if load_req.t == 2:
			if load_req.opts.has("park"):
				set_level(Park.build(load_req.opts.park))
			elif load_req.opts.has("adv"):
				SkatePiece.lazy_reset()
				SkatePiece.lazy_mode = true
				set_level(load(AirportData.AREAS[load_req.opts.adv].scene).instantiate())
				SkatePiece.lazy_mode = false
				SkatePiece.cull_build(level)
			else:
				_load_level_scene(Data.LEVELS[load_req.i])
			game.setup(level, load_req.m, load_req.opts)
			state = "play"
			ui.rt = 0


## Kamera: läuft nach der Spielphysik (CamStep, Priorität -50), damit Kamera und Skater im selben Bild stimmen
var _lazy_at := Vector2(-99999, -99999)
var _lazy_more := false


func update_cam(d: float) -> void:
	var vs := get_viewport().get_visible_rect().size
	if state == "play" or state == "result":
		var c: Vector2 = game.cam
		if game.shake > 0 and Save.d.get("shake", true):
			c += Vector2(randf_range(-3, 3), randf_range(-3, 3)) * game.shake * 3
		var z: float = 1.0 + game.zoom_kick - game.zoom_out
		# Rand: beim Herauszoomen nicht über den Levelrand hinaus zeigen
		var ext := vs * (1.0 / z - 1.0) / 2.0
		c.x = clampf(c.x, ext.x, maxf(ext.x, level.size.x - vs.x - ext.x))
		c.y = clampf(c.y, -CC.TOP + ext.y, maxf(-CC.TOP + ext.y, level.size.y - vs.y - ext.y))
		if dbg_ov > 0:
			cam.zoom = Vector2(dbg_ov, dbg_ov); cam.position = dbg_ov_pos
		else:
			cam.zoom = Vector2(z, z)
			# auf Bildschirm-Pixel runden (nicht auf Spiel-Pixel) → flüssiges Scrollen ohne Ruckeln
			var px: float = maxf(1.0, get_window().size.x / vs.x)
			cam.position = ((c + vs * (1.0 - 1.0 / z) / 2.0) * px).round() / px
	elif state == "editor" and level:
		cam.zoom = Vector2.ONE
		var ec: Vector2 = editor.cam_t
		ec = Vector2(clampf(ec.x, -40, maxf(-40, level.size.x - vs.x + 40)), clampf(ec.y, -CC.TOP - 40, maxf(-CC.TOP, level.size.y - vs.y + 70)))
		editor.cam_t = ec
		cam.position = cam.position.lerp(ec, minf(1, d * 10)).round()
	elif level:
		cam.zoom = Vector2.ONE
		Audio.set_roll(0)
		var W := level.size.x
		var H := level.size.y
		cam.position = Vector2(clampf(W / 2.0 - vs.x / 2 + sin(_t * 0.11) * (W / 2.0 - vs.x / 2), 0, maxf(0, W - vs.x)),
			clampf(H / 2.0 - vs.y / 2 + sin(_t * 0.17) * (H / 2.0 - vs.y / 2), -CC.TOP + 8, maxf(-CC.TOP + 8, H - vs.y))).round()
	SkatePiece.view = Rect2(cam.position - Vector2(48, 48), vs / cam.zoom + Vector2(96, 140))
	SkatePiece.cull_update(SkatePiece.view.grow(320))
	# große Welten: wartende Teile rund um die Kamera nachmalen (Zeitbudget je Bild)
	if not SkatePiece.lazy_queue.is_empty() and level and (game == null or game.mode != "adv"):
		# zuerst alles rund um die Kamera, danach im Hintergrund den Rest der Welt (kein Aufpoppen später)
		var lc := SkatePiece.view.get_center()
		_lazy_at = lc
		_lazy_more = SkatePiece.lazy_pump(Rect2(lc - Vector2(1100, 800), Vector2(2200, 1600)), 6000)
		if not _lazy_more:
			SkatePiece.lazy_pump(Rect2(level.global_position - Vector2(200, 300), Vector2(level.size) + Vector2(400, 600)), 3000)


# ---------- Test-Hooks im Browser (window.cc.start(i), window.cc.info()) ----------
var _js_cbs := []


func _web_hooks() -> void:
	if not OS.has_feature("web"):
		return
	var win = JavaScriptBridge.get_interface("window")
	var cc = JavaScriptBridge.create_object("Object")
	var c1 = JavaScriptBridge.create_callback(func(args): start_level(int(args[0]), "free" if args.size() < 2 else str(args[1])))
	var c2 = JavaScriptBridge.create_callback(func(_args): JavaScriptBridge.get_interface("window").ccInfoStr = JSON.stringify(_info()))
	var c3 = JavaScriptBridge.create_callback(func(args): state = str(args[0]))
	var c4 = JavaScriptBridge.create_callback(func(args): get_tree().change_scene_to_file(str(args[0])))
	var c5 = JavaScriptBridge.create_callback(func(args): _dbg(str(args[0])))
	_js_cbs = [c1, c2, c3, c4, c5]
	cc.dbg = c5
	cc.scene = c4
	cc.start = c1
	cc.info = c2
	cc.go = c3
	win.cc = cc


## Test-Hilfen (nur Browser-Konsole): tp:x,y · ev:gold|double|rain · walker
var dbg_ov := 0.0
var dbg_ov_pos := Vector2(0, -CC.TOP)


func _dbg(cmd: String) -> void:
	if cmd.begins_with("ov:"):
		var a := cmd.substr(3).split(",")
		dbg_ov = float(a[0])
		dbg_ov_pos = Vector2(float(a[1]), float(a[2])) if a.size() > 2 else Vector2(0, -CC.TOP)
		if dbg_ov > 0:
			SkatePiece.lazy_pump(Rect2(-100000, -100000, 200000, 200000), 0)
	elif cmd.begins_with("char:"):
		Save.d.look = Look.vorlage(["kai", "mila", "theo", "yuki", "bruno"][clampi(int(cmd.substr(5)), 0, 4)])
	elif cmd == "bail":
		game.bail()
	elif cmd.begins_with("hp:"):
		Adv.set_hp(float(cmd.substr(3)))
	elif cmd == "adv":
		Adv.start()
	elif cmd.begins_with("story:"):
		var a := cmd.split(":")
		ui.story_open(a[1], a[2], -1, "menu")
		ui.story_t = 20.0
	elif cmd.begins_with("msub:"):
		state = "menu"; ui.msub = int(cmd.substr(5)); ui.ssub = 1
	elif cmd == "commfake":
		Net.parks["new"] = {"t": Time.get_ticks_msec() / 1000.0 + 99999, "rows": []}
		var nm := ["Betonwüste", "Omas Garten", "Hubba Heaven", "Mega Funbox Mayhem", "Kleiner Spot", "Rail City", "Pool Party 2", "Treppenhaus"]
		for i in nm.size():
			Net.parks["new"].rows.append({"code": "k%dx7pa" % i, "name": nm[i], "author": ["Lena", "Mo", "skatefan", "Tobi_K"][i % 4], "theme": Park.THEMES[i % Park.THEMES.size()], "likes": 40 - i * 4, "plays": 300 - i * 31, "created": ""})
		Net.parks_state["new"] = "ok"
		ui.comm.tab = 0; ui.comm.sel = 1; ui.comm.focus = 1; ui.comm.asel = 1
		state = "community"
	elif cmd.begins_with("hud:"):
		ui.visible = cmd.ends_with("1")
	elif cmd.begins_with("set:"):
		var kv := cmd.substr(4).split("=")
		Save.d[kv[0]] = int(kv[1])
	elif cmd == "cheer":
		game.p.cheer_t = 1.4
	elif cmd.begins_with("tp:"):
		var a := cmd.substr(3).split(",")
		game.p.x = float(a[0]); game.p.y = float(a[1]); game.p.safe_x = game.p.x; game.p.safe_y = game.p.y
	elif cmd.begins_with("ev:"):
		game.ev = {}
		game._start_event(cmd.substr(3))
	elif cmd == "adv":
		Adv.start()
	elif cmd.begins_with("area:"):
		var a := cmd.split(":")
		Adv.go_area(a[1], a[2])
	elif cmd == "fx":
		Adv._ann_next = 0; Adv._fly_next = 0
	elif cmd == "map":
		ui.advui.big_map = not ui.advui.big_map
	elif cmd == "talk":
		Adv.talk()
	elif cmd == "next":
		Adv.dialog_input("next")
	elif cmd == "online":
		ui.onl.open_browser()
	elif cmd == "create":
		ui.onl.create()
	elif cmd.begins_with("join:"):
		ui.onl.join(cmd.substr(5))
	elif cmd == "code":
		JavaScriptBridge.eval("window.ccCode = %s" % JSON.stringify(MP.room_code), true)
	elif cmd == "walker" and not game.walkers.is_empty():
		var w: Dictionary = game.walkers[0]
		game.p.x = w.x + 50; game.p.y = w.y + 30


func _info() -> Dictionary:
	var d := {"state": state, "level": level.level_id if level else "", "fps": Engine.get_frames_per_second(),
		"audio": {"music": Audio.music.playing, "mpos": Audio.music.get_playback_position(), "track": Audio.idx, "on": Save.d.music, "sfx": Save.d.sfx,
			"vm": Save.d.get("vol_music", 8), "vs": Save.d.get("vol_sfx", 8), "buses": AudioServer.bus_count, "mix": AudioServer.get_mix_rate(),
			"master_db": AudioServer.get_bus_volume_db(0), "master_mute": AudioServer.is_bus_mute(0), "sfx_loaded": Audio._sfx.size(),
			"music_stream": Audio.music.stream != null,
			"amb": {"playing": Audio.ambs.has("pool") and Audio.ambs.pool.playing, "db": Audio.ambs.pool.volume_db if Audio.ambs.has("pool") else -80.0}}}
	if game.active:
		d.merge({"st": game.p.st, "x": game.p.x, "y": game.p.y, "z": game.p.z, "score": game.run.score, "paused": game.paused, "tricks": game.trick_log})
	if game.online and game.remotes:
		var rv := []
		for k in game.remotes.views:
			var v: Node2D = game.remotes.views[k]
			rv.append({"id": k, "vis": v.visible, "pos": [v.position.x, v.position.y], "inside": v.is_inside_tree(), "buf": MP.peers.get(k, {}).get("buf", []).size()})
		d.mp = {"status": MP.status, "peers": MP.peers.size(), "views": rv}
	return d


## Tutorial geschafft → nahtlos ins erste Karriere-Kapitel (mit Story-Intro beim ersten Mal)
func tut_to_career() -> void:
	if state != "play":
		return
	if game and game.run:
		Stats.level_end(int(game.run.get("score", 0)), 0, true)
	game.stop()
	ui.pmode = "career"
	var lid: String = Data.level_info[0].id
	if Story.CH.has(lid) and not Story.seen(lid, "intro"):
		ui.story_open(lid, "intro", 0)
	else:
		start_level(0, "career")
