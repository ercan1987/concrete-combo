extends Node
## Park-Editor im Spiel: Bauteile setzen, drehen, verlängern, löschen, Probefahrt, Teilen-Code.

var main
var ui
var d := {}                 ## Park-Daten
var nodes: Array = []       ## Node je Bauteil (parallel zu d.p)
var cur := Vector2(640, 448)
var pidx := 0                 ## gewähltes Bauteil
var rot := 0
var lens := {}              ## gewählte Länge je Bauteil
var overlay: Node2D
var rep_t := 0.0
var rep_dir := ""
var menu_open := false
var msel := 0
var last_tap_cell := Vector2(-1, -1)
var hover := false
var cam_t := Vector2.ZERO        ## Kamera-Ziel (linke obere Ecke)
var mouse_px := Vector2(-1, -1)

const EMENU := ["Weiterbauen", "Probefahrt (Free Skate)", "Score-Lauf (2 Min.)", "Online veröffentlichen", "Teilen-Code / Link", "Park-Code laden", "Theme wechseln", "Größe ändern", "Umbenennen", "Park leeren", "Hauptmenü"]


func begin() -> void:
	main = get_tree().get_first_node_in_group("main")
	ui = main.ui
	var saved = Save.d.get("park", null)
	d = Park.clean(saved) if saved is Dictionary else Park.new_park()
	_rebuild_level()
	cur = Vector2(snapped(d.w / 2.0, 16), snapped(d.h / 2.0, 16))
	var vs := _vs()
	cam_t = cur - vs / 2
	hover = false
	menu_open = false
	main.state = "editor"


func load_code(code: String) -> bool:
	var nd := Park.decode(code)
	if nd.is_empty():
		return false
	d = nd
	_store()
	return true


func _store() -> void:
	Save.d["park"] = d
	Save.persist()


func _rebuild_level() -> void:
	main.set_level(Park.build(d))
	nodes = []
	var lv: SkateLevel = main.level
	# Nodes den Daten zuordnen (gleiche Reihenfolge wie beim Bauen)
	var groups := {"Ramps": lv.get_node("Ramps").get_children(), "Objects": lv.get_node("Objects").get_children(), "Pickups": lv.get_node("Pickups").get_children()}
	var idx := {"Ramps": 0, "Objects": 0, "Pickups": 0}
	var letters := 0
	for e in d.p:
		var par := Park.parent_of(e)
		if str(e[0]) == "letter":
			letters += 1
			if letters > 5:
				nodes.append(null)
				continue
		var arr: Array = groups[par]
		nodes.append(arr[idx[par]] if idx[par] < arr.size() else null)
		idx[par] += 1
	overlay = Node2D.new()
	overlay.z_index = 60
	overlay.z_as_relative = false
	overlay.set_script(load("res://scripts/editor/editor_overlay.gd"))
	overlay.set("ed", self)
	lv.add_child(overlay)


func cur_piece() -> Dictionary:
	return Park.PIECES[pidx]


func cur_len() -> int:
	var q := cur_piece()
	if not q.has("len"):
		return 0
	return int(lens.get(q.id, q.len[2]))


func preview() -> Array:
	var q := cur_piece()
	return [q.id, int(cur.x), int(cur.y), rot % int(q.rots), cur_len()]


func valid(e: Array) -> bool:
	var fp := Park.footprint(e)
	return fp.position.x >= 16 and fp.position.y >= 16 and fp.end.x <= d.w - 16 and fp.end.y <= d.h - 16


func place() -> void:
	var q := cur_piece()
	if q.t == "start":
		d.start = [int(cur.x), int(cur.y), rot % 4]
		main.level.get_node("Start").position = cur
		_store()
		ui.flash("Startpunkt gesetzt")
		Audio.play("collect")
		return
	if d.p.size() >= Park.MAX_PIECES:
		ui.flash("Maximal %d Bauteile" % Park.MAX_PIECES); Audio.play("deny"); return
	var e := preview()
	if not valid(e):
		ui.flash("Passt hier nicht hin"); Audio.play("deny"); return
	if q.t == "pickup":
		var n := 0
		for o in d.p:
			if str(o[0]) == "letter": n += 1
		if n >= 5:
			ui.flash("Alle 5 Buchstaben G-R-I-N-D sind gesetzt"); Audio.play("deny"); return
	d.p.append(e)
	_store()
	if q.t == "pickup":
		_rebuild_level()
	else:
		var node := Park.make_node(e)
		main.level.get_node(Park.parent_of(e)).add_child(node)
		nodes.append(node)
	Audio.play("land")


func remove_at(p: Vector2) -> void:
	for i in range(d.p.size() - 1, -1, -1):
		var fp := Park.footprint(d.p[i]).grow(4)
		if fp.has_point(p):
			var was_letter := str(d.p[i][0]) == "letter"
			d.p.remove_at(i)
			_store()
			if was_letter:
				_rebuild_level()
			else:
				if nodes[i] != null:
					nodes[i].queue_free()
				nodes.remove_at(i)
			Audio.play("bail")
			return
	Audio.play("deny")


func pick(i: int) -> void:
	pidx = posmod(i, Park.PIECES.size())
	rot = rot % int(cur_piece().rots)
	Audio.play("ui")


func rotate() -> void:
	rot = (rot + 1) % int(cur_piece().rots)
	Audio.play("ui")


func change_len(dl: int) -> void:
	var q := cur_piece()
	if not q.has("len"):
		return
	lens[q.id] = clampi(cur_len() + dl * 16, q.len[0], q.len[1])
	Audio.play("ui")


func move(dx: int, dy: int) -> void:
	hover = false
	cur.x = clampf(cur.x + dx * 16, 16, d.w - 16)
	cur.y = clampf(cur.y + dy * 16, 16, d.h - 16)
	keep_visible()


func _vs() -> Vector2:
	return main.get_viewport().get_visible_rect().size


## Cursor im sichtbaren Bereich halten (oben/unten liegen die Leisten)
func keep_visible() -> void:
	var vs := _vs()
	var k := vs.y / 270.0
	var top := 34.0 * k
	var bot := 58.0 * k
	var side := 48.0
	if cur.x < cam_t.x + side: cam_t.x = cur.x - side
	if cur.x > cam_t.x + vs.x - side: cam_t.x = cur.x - vs.x + side
	if cur.y - 40 < cam_t.y + top: cam_t.y = cur.y - 40 - top
	if cur.y > cam_t.y + vs.y - bot: cam_t.y = cur.y - vs.y + bot


func test(mode := "free") -> void:
	_store()
	main.start_level(-1, mode, {"park": d})


func share() -> void:
	var code := Park.encode(d)
	var link := "https://ercan1987.github.io/concrete-combo/?park=" + code
	DisplayServer.clipboard_set(link)
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.prompt('Link zu deinem Park (ist schon kopiert):', %s)" % JSON.stringify(link), true)
	ui.flash("Park-Link kopiert (%d Zeichen)" % link.length())


var publishing := false


## Park in die Community-Liste stellen – andere finden ihn unter Extras › Community-Parks
func publish() -> void:
	if publishing:
		return
	if d.p.size() < 6:
		ui.flash("Bau erst etwas mehr – mindestens 6 Teile")
		Audio.play("deny")
		return
	if str(Save.d.get("name", "")).length() < 2:
		Net.ask_name()
	if str(Save.d.get("name", "")).length() < 2:
		ui.flash("Ohne Namen geht's nicht")
		return
	_store()
	publishing = true
	ui.flash("Wird veröffentlicht …")
	var code: String = await Net.publish_park(d)
	publishing = false
	if code == "":
		match Net.last_publish:
			"limit": ui.flash("Heute schon 10 Parks veröffentlicht – morgen wieder")
			"bad_name": ui.flash("Name des Parks passt nicht")
			_: ui.flash("Veröffentlichen gerade nicht möglich")
		Audio.play("deny")
		return
	Save.d["park_code"] = code
	Save.persist()
	var link := "https://ercan1987.github.io/concrete-combo/?cp=" + code
	DisplayServer.clipboard_set(link)
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.prompt(%s, %s)" % [JSON.stringify(Loc.T("Veröffentlicht! Park-Code %s – Link ist schon kopiert:") % code.to_upper()), JSON.stringify(link)], true)
	ui.flash(Loc.T("Online! Code %s – Link kopiert") % code.to_upper())
	ui.msg_t = 5.0
	Audio.play("goal")


func import_code() -> void:
	var txt := ""
	if OS.has_feature("web"):
		var r = JavaScriptBridge.eval("window.prompt('Park-Code oder Link einfügen:', '') || ''", true)
		txt = str(r) if r != null else ""
	else:
		txt = DisplayServer.clipboard_get()
	if txt.strip_edges() == "":
		return
	if load_code(txt):
		_rebuild_level()
		ui.flash("Park „%s“ geladen" % d.name)
	else:
		ui.flash("Code nicht erkannt")
		Audio.play("deny")


func rename() -> void:
	if not OS.has_feature("web"):
		return
	var r = JavaScriptBridge.eval("window.prompt('Name des Parks:', %s) || ''" % JSON.stringify(d.name), true)
	var nm := str(r).strip_edges().left(24) if r != null else ""
	if nm != "":
		d.name = nm
		_store()
		_rebuild_level()


func menu_act(i: int) -> void:
	match i:
		0: menu_open = false
		1: menu_open = false; test("free")
		2: menu_open = false; test("score")
		3: publish()
		4: share()
		5: import_code()
		6:
			d.theme = Park.THEMES[(Park.THEMES.find(d.theme) + 1) % Park.THEMES.size()]
			_store(); _rebuild_level()
		7:
			var si := 0
			for k in Park.SIZES.size():
				if int(Park.SIZES[k][0]) == int(d.w): si = k
			var nz: Array = Park.SIZES[(si + 1) % Park.SIZES.size()]
			d.w = nz[0]; d.h = nz[1]
			d = Park.clean(d)
			var keep: Array = []
			for e in d.p:
				if valid(e): keep.append(e)
			d.p = keep
			cur = cur.clamp(Vector2(16, 16), Vector2(d.w - 16, d.h - 16))
			_store(); _rebuild_level()
			ui.flash("Größe %d × %d" % [d.w, d.h])
		8: rename()
		9:
			d.p = []
			_store(); _rebuild_level()
			ui.flash("Park geleert")
		10:
			menu_open = false
			main.go("menu")
	Audio.play("ui")


## Bildschirm-Pixel → Weltpunkt
func world_at(screen_px: Vector2) -> Vector2:
	return main.get_viewport().get_canvas_transform().affine_inverse() * screen_px - main.level.global_position


func snap(p: Vector2) -> Vector2:
	return Vector2(clampf(snapped(p.x, 16), 16, d.w - 16), clampf(snapped(p.y, 16), 16, d.h - 16))


func on_mouse_move(screen_px: Vector2) -> void:
	mouse_px = screen_px
	if menu_open:
		return
	hover = true
	cur = snap(world_at(screen_px))


func on_world_tap(screen_px: Vector2, right := false) -> void:
	if menu_open:
		return
	var p := snap(world_at(screen_px))
	if right:
		remove_at(world_at(screen_px))
		return
	if ui.is_touch and p != cur:
		cur = p   # Touch: erst Cursor setzen, zweiter Tipp setzt das Teil
		keep_visible()
		Audio.play("ui")
		return
	cur = p
	place()


func event(e: Dictionary, tap) -> void:
	if not e.d:
		if e.a == rep_dir:
			rep_dir = ""
		return
	var a: String = e.a
	if menu_open:
		if a == "up": msel = posmod(msel - 1, EMENU.size()); Audio.play("ui")
		elif a == "down": msel = (msel + 1) % EMENU.size(); Audio.play("ui")
		elif a in ["ok", "ollie"]: menu_act(msel)
		elif a in ["pause", "back", "grab"]: menu_open = false
		elif tap is int: msel = tap; menu_act(tap)
		elif tap is String and tap == "ed_menu": menu_open = false
		return
	if tap is String:
		match tap:
			"ed_prev": pick(pidx - 1)
			"ed_next": pick(pidx + 1)
			"ed_rot": rotate()
			"ed_minus": change_len(-1)
			"ed_plus": change_len(1)
			"ed_place": place()
			"ed_del": remove_at(cur)
			"ed_test": test("free")
			"ed_menu": menu_open = true; msel = 0; Audio.play("ui")
			_:
				if tap.begins_with("ed_pc"):
					pick(int(tap.substr(5)))
		return
	if e.a == "tap":
		on_world_tap(Vector2(e.x + ui.ox, e.y) * ui.s)
		return
	if e.a == "tap2":
		on_world_tap(Vector2(e.x + ui.ox, e.y) * ui.s, true)
		return
	match a:
		"left": move(-1, 0); rep_dir = a; rep_t = 0.28
		"right": move(1, 0); rep_dir = a; rep_t = 0.28
		"up": move(0, -1); rep_dir = a; rep_t = 0.28
		"down": move(0, 1); rep_dir = a; rep_t = 0.28
		"ok", "ollie": place()
		"back": remove_at(cur)
		"flip": pick(pidx + 1)
		"grab": pick(pidx - 1)
		"grind", "restart": rotate()
		"pause": menu_open = true; msel = 0; Audio.play("ui")


func _unhandled_key_input(ev: InputEvent) -> void:
	if main == null or main.state != "editor" or not (ev is InputEventKey) or not ev.pressed:
		return
	match ev.keycode:
		KEY_Q: pick(pidx - 1)
		KEY_E: pick(pidx + 1)
		KEY_PLUS, KEY_EQUAL, KEY_KP_ADD: change_len(1)
		KEY_MINUS, KEY_KP_SUBTRACT: change_len(-1)
		KEY_DELETE, KEY_X: remove_at(cur)
		KEY_T: test("free")
		KEY_C: share()
		KEY_V: import_code()


func _process(dt: float) -> void:
	if main == null or main.state != "editor" or menu_open:
		return
	# Maus am Bildrand schiebt die Ansicht
	if hover and mouse_px.x >= 0 and not ui.is_touch:
		var sz: Vector2 = ui.size
		var pan := Vector2.ZERO
		if mouse_px.x < sz.x * 0.04: pan.x = -1
		elif mouse_px.x > sz.x * 0.96: pan.x = 1
		if mouse_px.y < sz.y * 0.05: pan.y = -1
		elif mouse_px.y > sz.y * 0.95: pan.y = 1
		if pan != Vector2.ZERO:
			cam_t += pan * 360 * dt
		cur = snap(world_at(mouse_px))
	if rep_dir != "" and Ctl.held.get(rep_dir, false):
		rep_t -= dt
		if rep_t <= 0:
			rep_t = 0.06
			match rep_dir:
				"left": move(-1, 0)
				"right": move(1, 0)
				"up": move(0, -1)
				"down": move(0, 1)
	else:
		rep_dir = ""


# ---------- Oberfläche (virtuelle 480×270-Koordinaten der UI) ----------

func draw_ui() -> void:
	var VW: float = ui.VW
	var q := cur_piece()
	ui.R(0, 0, VW, 22, Color(0.04, 0.03, 0.1, 0.82))
	ui.ut("PARK-EDITOR", 8, 5, 11, Color("#ffd166"))
	ui.ut("%s · %s · %d/%d Teile" % [d.name, Park.THEME_NAMES.get(d.theme, d.theme), d.p.size(), Park.MAX_PIECES], 96, 7, 7, Color(1, 1, 1, 0.8), "left", 600)
	ui.btn("ed_menu", "Menü", VW - 66, 3, 60, 16, false)
	ui.btn("ed_test", "▶ Testen", VW - 132, 3, 62, 16, false)
	# Bauteil-Leiste
	var y0 := 270.0 - 46
	ui.R(0, y0, VW, 46, Color(0.04, 0.03, 0.1, 0.86))
	var n := Park.PIECES.size()
	var bw := minf(44.0, (VW - 12) / n)
	for i in n:
		var pq: Dictionary = Park.PIECES[i]
		var on := i == pidx
		ui.btn("ed_pc%d" % i, "", 6 + i * bw, y0 + 3, bw - 2, 18, on)
		ui.ut(_short(pq.name), 6 + i * bw + (bw - 2) / 2, y0 + 7, 5.5, ui.INK if on else Color(1, 1, 1, 0.75), "center", 600, true)
	var rx := 6.0
	ui.btn("ed_prev", "‹", rx, y0 + 25, 18, 17, false); rx += 20
	ui.ut(q.name, rx + 2, y0 + 27, 9, Color("#7cf3ff"))
	rx += 92
	ui.btn("ed_next", "›", rx, y0 + 25, 18, 17, false); rx += 24
	if int(q.rots) > 1:
		ui.btn("ed_rot", _rot_name(q), rx, y0 + 25, 74, 17, false); rx += 78
	if q.has("len"):
		ui.btn("ed_minus", "-", rx, y0 + 25, 18, 17, false); rx += 20
		ui.ut("%d px" % cur_len(), rx + 22, y0 + 28, 8, Color.WHITE, "center"); rx += 44
		ui.btn("ed_plus", "+", rx, y0 + 25, 18, 17, false); rx += 24
	ui.btn("ed_place", "Setzen", VW - 112, y0 + 25, 52, 17, true)
	ui.btn("ed_del", "Löschen", VW - 58, y0 + 25, 52, 17, false)
	if not ui.is_touch:
		ui.ut("Pfeile/WASD bewegen · Leertaste setzen · Q/E Teil · R drehen · +/- Länge · Entf löschen · T testen · Esc Menü",
			VW / 2, 25, 6, Color(1, 1, 1, 0.55), "center", 600)
	if menu_open:
		ui.R(0, 0, VW, 270, Color(0.04, 0.03, 0.1, 0.7))
		var mx: float = VW / 2 - 100
		ui.panel(mx, 30, 200, 20 + EMENU.size() * 19, 0.95)
		for i in EMENU.size():
			ui.btn(i, EMENU[i], mx + 10, 40 + i * 19, 180, 17, msel == i)


const SHORT := {"Quarterpipe": "QP", "Vert-Wand": "Vert", "Bank-Rampe": "Bank", "Plattform": "Podest", "Sitzbank": "Sitz", "Pflanzkübel": "Kübel",
	"Laterne": "Lampe", "Buchstabe": "GRIND", "Startpunkt": "Start", "Hütchen": "Hütchen"}


func _short(nm: String) -> String:
	return SHORT.get(nm, nm.left(7))


func _rot_name(q: Dictionary) -> String:
	if q.t == "ramp":
		return ["Kante links", "Kante oben", "Kante rechts"][rot % 3]
	if q.t == "start":
		return ["Blick rechts", "Blick unten", "Blick links", "Blick oben"][rot % 4]
	return "waagrecht" if rot % 2 == 0 else "senkrecht"
