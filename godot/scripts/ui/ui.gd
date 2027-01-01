extends Control
## Menüs & HUD. Gezeichnet in einem virtuellen 480×270-Raster (wird scharf auf die Bildschirmgröße skaliert).

var main
var game

var sel := 0; var lsel := 0; var csel := 0; var tab := 0; var ssel := 0; var scroll := 0
var pmode := "career"; var psel := 0; var rsel := 0; var msg := ""; var msg_t := 0.0
var tcat := 0; var tslot := 0; var tfocus := 0; var tlist := 0; var jsel := 0; var rt := 0
var rects: Array = []
var _ncombo := 0
var _pop := 0.0

var s := 1.0       ## Pixel pro virtueller Einheit
var VW := 480.0
var VH := 270.0
var ox := 0.0      ## Versatz, um Menüs bei breiten Bildschirmen zu zentrieren
var t := 0.0
var is_touch := false

## Hauptmenü in Gruppen (Einträge ohne "sub" starten direkt)
const MAIN := [
	{"id": "Karriere", "icon": "★", "desc": "10 Kapitel: Die Crew kämpft mit Clips gegen das Skateverbot der Stadt. Schalte Spots, Crew-Mitglieder, Tricks und Boards frei."},
	{"id": "Adventure", "icon": "✈", "desc": "Open World: ein riesiger Flughafen mit Leuten, Aufträgen und Flugverkehr."},
	{"id": "Schnelles Spiel", "icon": "▶", "desc": "Ohne Druck fahren oder eine Challenge für zwischendurch.", "sub": ["Free Skate", "Spielmodi", "Tages-Challenge", "Tutorial"]},
	{"id": "Online", "icon": "◉", "desc": "Räume mit bis zu 8 Spielern, Free Skate oder Challenges, mit Chat."},
	{"id": "Skater & Shop", "icon": "♦", "desc": "Skater wählen, Tricks belegen, Upgrades, Outfits und Boards kaufen.", "sub": ["Skater wählen", "Trickset", "Shop"]},
	{"id": "Extras", "icon": "✚", "desc": "Eigene Parks bauen und teilen, Parks der Community fahren, Erfolge ansehen, Musik hören.", "sub": ["Park-Editor", "Community-Parks", "Profil & Erfolge", "Jukebox"]},
	{"id": "Optionen", "icon": "⚙", "desc": "Sprache, Schwierigkeit, Lautstärke, Tasten, Cloud-Spielstand."},
]
var msub := -1     ## geöffnetes Untermenü (Index in MAIN) oder -1
var ssub := 0      ## Auswahl im Untermenü
const MENU := ["Karriere", "Tutorial", "Adventure", "Tages-Challenge", "Spielmodi", "Free Skate", "Online", "Park-Editor", "Community-Parks", "Skater wählen", "Trickset", "Shop", "Profil & Erfolge", "Jukebox", "Optionen"]
const PTABS := ["Übersicht", "Erfolge", "Sponsoren"]
var ptab := 0
var pscroll := 0
const OPTS := ["lang", "diff", "vmus", "vsfx", "fx", "ghost", "land", "look", "access", "touch", "name", "keys", "cloud", "stats", "window", "credits"]
const OPT_LABEL := {"lang": "Sprache / Language", "diff": "Schwierigkeit", "vmus": "Musik-Lautstärke", "vsfx": "Effekt-Lautstärke",
	"ghost": "Ghost anzeigen", "land": "Landepunkt-Anzeige", "look": "Kai im neuen Look (Probe)", "vib": "Vibration", "name": "Name für Bestenliste", "keys": "Tastenbelegung",
	"window": "Fenstergröße", "credits": "Credits & Lizenzen", "cloud": "Cloud-Spielstand", "fx": "Grafik-Effekte", "touch": "Touch-Steuerung", "stats": "Anonyme Statistik", "access": "Barrierefreiheit"}
const OPT_HINT := {"diff": "", "vmus": "←/→ ändern", "vsfx": "←/→ ändern", "ghost": "Halbtransparenter Ghost deines Rekords",
	"land": "Ring am Boden zeigt beim Sprung, wo du landest: grün = sauber, rot = Sturz", "look": "Probe der neuen Pixelgrafik. Aus = alte Figur", "vib": "Gamepad rüttelt bei Landungen und Stürzen, Handy vibriert bei Stürzen",
	"name": "Wird in der Online-Bestenliste angezeigt", "keys": "Tasten und Gamepad-Knöpfe selbst belegen",
	"window": "Fenster oder Vollbild", "credits": "Wer das Spiel gemacht hat und die Lizenzen der verwendeten Schriften und der Engine",
	"fx": "Farbgebung, Leuchten und Wolkenschatten. Auf schwachen Geräten auf Mittel oder Aus stellen.", "lang": "Deutsch / English", "cloud": "Fortschritt online sichern und mit einem Code auf ein anderes Gerät holen",
	"touch": "Größe, Deckkraft und Seite der Knöpfe, Joystick-Art, Wisch-Tricks und Vibration beim Tippen",
	"access": "Farbsehschwäche-Modus, Bildschirmwackeln, Blitze, Textgröße und Vibration",
	"stats": "Hilft uns, das Spiel zu verbessern: welche Level gespielt werden, wie lange und welche Ziele klappen. Ohne Namen, jederzeit abschaltbar."}
const MODELIST := ["combo", "graffiti", "race"]
var osel := 0
var ksel := 0
var csel2 := 0
## Story-Szene (Karriere)
var story_pending := ""       ## Kapitel-Ende, das nach dem Ergebnis gezeigt wird
var story_lid := ""
var story_part := ""
var story_i := 0
var story_lvl := -1           ## danach dieses Level starten (-1 = nicht)
var story_after := "levels"   ## sonst in diesen Bildschirm
var story_t := 0.0
var kcap := ""   ## Aktion, für die gerade eine Taste erwartet wird
var cscroll := 0
var _credit_lines: Array = []
var msel := 0
var osel2 := 0                 ## Online-Bildschirm: gewähltes Level
var opriv := false             ## privater Raum mit Code?
var ocode := ""
var chat_edit: LineEdit
var onl
var advui
var comm
const SHOPTABS := ["Skills", "Tricks", "Outfits", "Boards"]
const PAUSE := ["Weiter", "Neustart", "Level-Auswahl", "Hauptmenü"]
const RESULT := ["Nochmal", "Level-Auswahl", "Shop", "Trickset", "Hauptmenü"]
const GRID := ["ul", "u", "ur", "l", "", "r", "dl", "d", "dr"]
const INK := Color("#0e0b22")


func _ready() -> void:
	main = get_tree().get_first_node_in_group("main")
	game = main.get_node("Game")
	is_touch = DisplayServer.is_touchscreen_available()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	jsel = Audio.idx
	onl = load("res://scripts/ui/online_ui.gd").new(self)
	advui = load("res://scripts/ui/adv_ui.gd").new(self)
	comm = load("res://scripts/ui/community_ui.gd").new(self)
	chat_edit = LineEdit.new()
	chat_edit.visible = false
	chat_edit.max_length = Chat.MAX_LEN
	chat_edit.placeholder_text = "Nachricht … (Enter senden, Esc abbrechen)"
	chat_edit.add_theme_font_override("font", Art.font_semi)
	chat_edit.text_submitted.connect(_chat_submit)
	chat_edit.gui_input.connect(_chat_key)
	add_child(chat_edit)


func open_chat() -> void:
	if not MP.active() or Ctl.typing:
		return
	Ctl.release_all()
	if is_touch and OS.has_feature("web"):
		var r = JavaScriptBridge.eval("window.prompt('Chat-Nachricht:', '') || ''", true)
		var t := str(r) if r != null else ""
		if t.strip_edges() != "":
			var err := MP.send_chat(t)
			if err != "": flash(err)
		return
	Ctl.typing = true
	chat_edit.text = ""
	chat_edit.visible = true
	chat_edit.grab_focus.call_deferred()


func _chat_submit(t: String) -> void:
	var err := MP.send_chat(t)
	if err != "":
		flash(err)
	_chat_close()


func _chat_close() -> void:
	chat_edit.release_focus()
	chat_edit.visible = false
	Ctl.typing = false


func _chat_key(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
		_chat_close()
		chat_edit.accept_event()


func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and (e.keycode == KEY_TAB or e.keycode == KEY_N) and main.state == "play" and game.mode == "adv" and not Ctl.typing:
		advui.big_map = not advui.big_map
		get_viewport().set_input_as_handled()
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_E and main.state == "play" and game.mode == "adv" and not game.paused and Adv.near_npc != null and game.p.st != "air":
		Adv.talk()
		get_viewport().set_input_as_handled()
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_F and not Ctl.typing and main.state != "editor":
		main.toggle_fullscreen()
		get_viewport().set_input_as_handled()
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_T and not Ctl.typing and ((main.state == "play" and game.online and not game.paused) or main.state == "room"):
		open_chat()
		get_viewport().set_input_as_handled()


func _process(d: float) -> void:
	t += d
	if main and main.touch:
		main.touch.preview = main.state == "touchopts"
	if msg_t > 0:
		msg_t -= d
	if s > 0:
		var mp := get_viewport().get_mouse_position()
		var vx := mp.x / s - ox
		var vy := mp.y / s
		hover = null
		for i in range(rects.size() - 1, -1, -1):
			var r: Dictionary = rects[i]
			if vx >= r.x and vx < r.x + r.w and vy >= r.y and vy < r.y + r.h:
				hover = r.id
				break
	queue_redraw()


# ---------- Zeichen-Helfer (virtuelle Koordinaten) ----------

func R(x: float, y: float, w: float, h: float, col: Color) -> void:
	draw_rect(Rect2((x + ox) * s, y * s, w * s, h * s), col)


func ut(str: String, x: float, y: float, size: float, col: Color, align := "left", wt := 700, no_stroke := false) -> void:
	str = Loc.T(str)
	var f: Font = Art.font_bold if wt >= 700 else Art.font_semi
	var px := int(round(size * s))
	if px < 4:
		return
	var w := f.get_string_size(str, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var X := (x + ox) * s
	if align == "center": X -= w / 2
	elif align == "right": X -= w
	var pos := Vector2(round(X), round(y * s + f.get_ascent(px) * 0.92))
	if not no_stroke:
		var ow := int(round(maxf(1.4, size * 0.28) * s))
		draw_string_outline(f, pos, str, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ow, Color(INK, col.a))
	draw_string(f, pos, str, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)


func tw(str: String, size: float, wt := 700) -> float:
	str = Loc.T(str)
	var f: Font = Art.font_bold if wt >= 700 else Art.font_semi
	return f.get_string_size(str, HORIZONTAL_ALIGNMENT_LEFT, -1, int(round(size * s))).x / s


## Abgerundetes Rechteck (Ecken 2 Einheiten abgeschrägt)
func RR(x: float, y: float, w: float, h: float, col: Color, r := 2.0) -> void:
	if w < r * 2 + 1 or h < r * 2 + 1:
		R(x, y, w, h, col); return
	R(x + r, y, w - r * 2, h, col)
	R(x, y + r, r, h - r * 2, col)
	R(x + w - r, y + r, r, h - r * 2, col)
	R(x + 1, y + 1, r - 1, r - 1, col); R(x + w - r, y + 1, r - 1, r - 1, col)
	R(x + 1, y + h - r, r - 1, r - 1, col); R(x + w - r, y + h - r, r - 1, r - 1, col)


## Senkrechter Farbverlauf in einem abgerundeten Rechteck
func grad(x: float, y: float, w: float, h: float, top: Color, bot: Color, r := 2.0) -> void:
	var n := clampi(int(h / 3), 2, 10)
	RR(x, y, w, h, bot, r)
	for i in n - 1:
		var k := float(i) / (n - 1)
		var yy := y + h * k
		var hh := h / n
		var c := top.lerp(bot, k)
		if i == 0:
			RR(x, yy, w, hh + 1, c, r)
		else:
			R(x + 1, yy, w - 2, hh + 1, c)


func panel(x: float, y: float, w: float, h: float, a := 0.88, edge := Color(124 / 255.0, 180 / 255.0, 1, 0.35)) -> void:
	RR(x + 2, y + 3, w, h, Color(0.02, 0.01, 0.06, 0.35 * a), 3)
	grad(x, y, w, h, Color(0.11, 0.1, 0.22, a), Color(0.05, 0.04, 0.13, a), 3)
	var e := edge
	R(x + 3, y, w - 6, 1, Color(e, e.a * 1.4)); R(x + 3, y + h - 1, w - 6, 1, Color(e, e.a * 0.6))
	R(x, y + 3, 1, h - 6, Color(e, e.a)); R(x + w - 1, y + 3, 1, h - 6, Color(e, e.a))
	R(x + 1, y + 1, 2, 1, Color(e, e.a)); R(x + w - 3, y + 1, 2, 1, Color(e, e.a))
	R(x + 4, y + 1, w - 8, 1, Color(1, 1, 1, 0.05 * a))


## Hintergrund abdunkeln: Verlauf (links/unten dunkler) + weiche Vignette statt flacher Fläche
func bg_dim(a: float) -> void:
	var c := Color(10 / 255.0, 8 / 255.0, 26 / 255.0)
	R(0, 0, VW, VH, Color(c, a * 0.75))
	var n := 12
	for i in n:
		var k := float(i) / n
		R(0, VH * k, VW, VH / n + 1, Color(c, a * 0.35 * k))
	for i in 8:
		var w := VW * 0.06 * (8 - i) / 8.0
		R(0, 0, w, VH, Color(c, 0.05))
		R(VW - w, 0, w, VH, Color(c, 0.05))
	R(0, 0, VW, 2, Color("#ffd166", 0.35))


## Kopfzeile eines Bildschirms: Titel + Akzentlinie
func header(title: String, subtitle := "") -> void:
	ut(title, 16, 9, 16, Color("#ffd166"))
	var w := tw(title, 16)
	R(16, 29, w, 2, Color("#ffd166"))
	R(16 + w + 3, 29, 30, 2, Color("#ff6b81"))
	R(16 + w + 36, 29, 10, 2, Color("#7cc4ff"))
	if subtitle != "":
		ut(subtitle, 16 + w + 54, 22, 8, Color(1, 1, 1, 0.6), "left", 600)


var _anim := {}      ## Button-Animation (0 = normal, 1 = gewählt)
var hover = null     ## Button unter der Maus


func btn(id, label: String, x: float, y: float, w: float, h: float, on: bool, sub := "", dis := false) -> void:
	var key := str(id) + "@" + str(int(x)) + "," + str(int(y))
	var hv: bool = hover != null and str(hover) == str(id) and not is_touch
	var a: float = _anim.get(key, 0.0)
	a = lerpf(a, 1.0 if on else (0.35 if hv else 0.0), 0.35)
	_anim[key] = a
	var dx: float = round(a * 3.0) if w < 300 else 0.0
	if on:
		RR(x + dx + 1, y + 2, w, h, Color(0, 0, 0, 0.35), 2)
		grad(x + dx, y, w, h, Color("#ffe08a"), Color("#ff9f43"), 2)
		R(x + dx + 2, y + 1, w - 4, 1, Color(1, 1, 1, 0.55))
		R(x + dx - 3, y + 2, 2, h - 4, Color("#ff6b81"))
	else:
		var base := Color(0.07, 0.06, 0.17, 0.55 if dis else 0.9)
		grad(x + dx, y, w, h, Color(base.r + 0.06 + a * 0.08, base.g + 0.05 + a * 0.08, base.b + 0.09 + a * 0.1, base.a), base, 2)
		R(x + dx + 2, y + h - 1, w - 4, 1, Color(124 / 255.0, 180 / 255.0, 1, 0.25 + a * 0.4))
	var fsz := clampf(h * 0.62, 6.5, 12.0)
	ut(label, x + dx + (9 if h >= 16 else 5), y + round(h / 2 - fsz * 0.58), fsz, INK if on else (Color(1, 1, 1, 0.4) if dis else Color.WHITE), "left", 700, on)
	if sub != "":
		var ssz := clampf(h * 0.48, 6.0, 9.0)
		ut(sub, x + dx + w - 8, y + round(h / 2 - ssz * 0.58), ssz, INK if on else Color("#ffd166"), "right", 700, on)
	rects.append({"id": id, "x": x, "y": y, "w": w, "h": h})


func bars(x: float, y: float, base: int, up: int, w: float) -> void:
	for i in 10:
		R(x + i * (w / 10), y, w / 10 - 1, 5, Color("#7cc4ff") if i < base else (Color("#ffd166") if i < base + up else Color(1, 1, 1, 0.15)))


func img(tex: Texture2D, x: float, y: float, w: float, h: float, region := Rect2(), mod := Color.WHITE) -> void:
	if region.size == Vector2.ZERO:
		draw_texture_rect(tex, Rect2((x + ox) * s, y * s, w * s, h * s), false, mod)
	else:
		draw_texture_rect_region(tex, Rect2((x + ox) * s, y * s, w * s, h * s), region, mod)


## Figur als lebendige Rig-Darstellung (gleiche Grafik wie im Spiel), dreht sich langsam.
## x/y = linke obere Ecke wie früher beim Porträt, h = Höhe.
func portrait_draw(ci: int, skin: int, x: float, y: float, h: float, key := "") -> void:
	var cx := x + h * 0.243
	rig_idle(key if key != "" else "p%d_%d_%d" % [ci, int(x), int(y)], ci, skin, cx, y, h)


const CHAR_COL := {"kai": "#4f8cff", "mila": "#ff6b9a", "theo": "#3ddc97", "yuki": "#b48cff", "bruno": "#ffa24c"}


func rig_idle(key: String, ci: int, skin: int, cx: float, y: float, h: float) -> void:
	if not _prev.has(key):
		var cv := RigCanvas.new()
		add_child(cv)
		_prev[key] = {"cv": cv, "setup": "", "ph": randf() * 6.0}
	var e: Dictionary = _prev[key]
	var cv: RigCanvas = e.cv
	var sk := "%d|%d|%d" % [ci, skin, int(Save.d.board)]
	if e.setup != sk:
		cv.rig.setup(ci, skin, int(Save.d.board))
		e.setup = sk
	var tt: float = t + float(e.ph)
	var st := {"st": "idle", "hd": 1.0 + sin(tt * 0.55) * 0.5, "speed": 0.0, "crouch": 0.0}
	var dt := get_process_delta_time()
	cv.rig.update(dt, st)
	cv.rig.update_hair(dt, Vector3.ZERO)
	cv.redraw()
	var tex := cv.get_texture()
	var rw := 44.0
	var rh := 74.0
	var sc := h / rh
	var src := Rect2(RigCanvas.ORIGIN - Vector2(rw / 2, rh - 12), Vector2(rw, rh))
	if cv.sprites_on():
		src = Rect2(RigCanvas.ORIGIN - Vector2(27, 76), Vector2(54, 90.8))      # Sprite-Figur ist größer
	draw_texture_rect_region(tex, Rect2((cx + ox - rw / 2 * sc) * s, y * s, rw * sc * s, h * s), src)


func frame_draw(ci: int, skin: int, fr: int, x: float, y: float, sc: float, left: bool) -> void:
	var tex := Art.skater_tex(ci, skin, int(Save.d.board))
	var f: Dictionary = Art.frames[fr]
	var dst := Rect2((x + ox) * s, y * s, f.w * sc * s, f.h * sc * s)
	if left:
		draw_set_transform(Vector2(dst.position.x * 2 + dst.size.x, 0), 0, Vector2(-1, 1))
	draw_texture_rect_region(tex, dst, Rect2(f.x, f.y, f.w, f.h))
	if left:
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)


# ---------- Animierte Skater-Vorschau ----------
var _prev := {}
const DEMO := [["flip", "kickflip"], ["grab", "method"], ["flip", "treflip"], ["grab", "japan"], ["flip", "hardflip"], ["grab", "sp_christ"],
	["flip", "impossible"], ["grab", "madonna"], ["flip", "bigspin"], ["grab", "airwalkg"], ["flip", "varial"], ["grab", "rocket"]]


func rig_preview(key: String, ci: int, skin: int, x: float, y: float, sc: float, phase: float, spin := true) -> void:
	if not _prev.has(key):
		var cv := RigCanvas.new()
		add_child(cv)
		_prev[key] = {"cv": cv, "setup": ""}
	var e: Dictionary = _prev[key]
	var cv: RigCanvas = e.cv
	var sk := "%d|%d|%d" % [ci, skin, int(Save.d.board)]
	if e.setup != sk:
		cv.rig.setup(ci, skin, int(Save.d.board))
		e.setup = sk
	var tt := t + phase
	var cyc := 1.25
	var n := int(tt / cyc)
	var ph := fmod(tt, cyc) / cyc
	var d: Array = DEMO[(n + int(phase * 3)) % DEMO.size()]
	var st := {"st": "air", "hd": (tt * 0.9) if spin else 0.4, "vz": 0.0}
	if ph < 0.75:
		if d[0] == "flip":
			st.flip = {"id": d[1], "ph": ph / 0.62}
			if ph > 0.62: st.erase("flip")
		else:
			st.grab = {"id": d[1], "t": ph * 1.2}
	cv.rig.update(get_process_delta_time(), st)
	cv.rig.update_hair(get_process_delta_time(), Vector3(0, 0, sin(ph * PI) * 10))
	cv.redraw()
	var tex := cv.get_texture()
	var bob := -sin(ph * PI) * 8 * sc
	draw_texture_rect_region(tex, Rect2((x + ox - 40 * sc) * s, (y - 72 * sc + bob) * s, 80 * sc * s, 90 * sc * s),
		Rect2(RigCanvas.ORIGIN - Vector2(46, 84), Vector2(92, 103.5)) if cv.sprites_on() else Rect2(RigCanvas.ORIGIN - Vector2(40, 72), Vector2(80, 90)))


func flash(m: String) -> void:
	msg = m
	msg_t = 2.0


# ---------- Logik ----------

func level_locked(i: int) -> bool:
	return Save.total_goals() < Data.UNLOCK[i]


func shop_rows() -> Array:
	var ch := Data.ch()
	var cs := Save.char_save(ch.id)
	var out := []
	if tab == 0:
		for st in Data.STATS:
			var v := Data.stat_val(ch, st[0])
			out.append({"label": st[1], "k": st[0], "v": v, "base": int(ch.stats[st[0]]), "up": int(cs.up.get(st[0], 0)), "cost": -1 if v >= 10 else Data.upgrade_cost(v)})
	elif tab == 1:
		var arr := []
		for id in Data.TRICKS:
			var tr: Dictionary = Data.TRICKS[id]
			if int(tr.c) > 0:
				arr.append(tr)
		var order := func(tt: String) -> int:
			for i in Data.TCATS.size():
				if Data.TCATS[i][0] == tt: return i
			return 9
		arr.sort_custom(func(a, b): return order.call(a.t) < order.call(b.t) or (order.call(a.t) == order.call(b.t) and a.c < b.c))
		for tr in arr:
			out.append({"label": tr.n, "tr": tr, "owned": Save.d.tricks.has(tr.id), "cost": int(tr.c)})
	elif tab == 2:
		for i in ch.skins.size():
			out.append({"label": ch.skins[i].name, "i": i, "owned": _has(cs.skins, i), "eq": int(cs.skin) == i, "cost": int(ch.skins[i].cost)})
	else:
		for i in Data.BOARDS.size():
			var b: Dictionary = Data.BOARDS[i]
			if int(b.cost) < 0 and not Save.has_int("boards", i):
				out.append({"label": b.name, "i": i, "owned": false, "eq": false, "cost": -1, "b": b, "sponsor": true, "story": b.get("lvl", "")})
			else:
				out.append({"label": b.name, "i": i, "owned": Save.has_int("boards", i), "eq": int(Save.d.board) == i, "cost": maxi(0, int(b.cost)), "b": b})
	return out


func _has(arr: Array, v: int) -> bool:
	for x in arr:
		if int(x) == v: return true
	return false


func shop_buy() -> void:
	var ch := Data.ch()
	var cs := Save.char_save(ch.id)
	var rows := shop_rows()
	if ssel >= rows.size():
		return
	var row: Dictionary = rows[ssel]
	var pay := func(c: int) -> bool:
		if int(Save.d.cash) < c:
			flash("Nicht genug Geld"); Audio.play("deny"); return false
		Save.d.cash = int(Save.d.cash) - c
		Audio.play("buy")
		return true
	if tab == 0:
		if row.cost < 0:
			flash("Schon auf Maximum"); Audio.play("deny"); return
		if pay.call(row.cost):
			cs.up[row.k] = int(cs.up.get(row.k, 0)) + 1
			flash(row.label + " verbessert!")
	elif tab == 1:
		if row.owned:
			flash("Schon gekauft – im Trickset zuweisen"); return
		if pay.call(row.cost):
			Save.d.tricks.append(row.tr.id)
			flash(row.label + " gekauft! Im Trickset zuweisen")
	elif tab == 2:
		if row.owned:
			cs.skin = row.i; Audio.play("ui"); flash(row.label + " angezogen")
		elif pay.call(row.cost):
			cs.skins.append(row.i); cs.skin = row.i; flash(row.label + " gekauft!")
	else:
		if row.get("story", "") != "":
			flash(LD("Belohnung: alle Ziele in Kapitel %d", "Reward: all goals in chapter %d") % Story.CH[row.story].n); Audio.play("deny"); return
		if row.get("sponsor", false):
			flash("Nur über Sponsoren-Aufträge (Profil)"); Audio.play("deny"); return
		if row.owned:
			Save.d.board = row.i; Audio.play("ui"); flash(row.label + " ausgewählt")
		elif pay.call(row.cost):
			Save.d.boards.append(row.i); Save.d.board = row.i; flash(row.label + " gekauft!")
	Save.persist()


func t_slots() -> Array:
	return ["flip", "grab", "grind", "lip"] if Data.TCATS[tcat][0] == "special" else Data.DIRS


func t_owned() -> Array:
	var cat: String = Data.TCATS[tcat][0]
	var out := []
	for id in Data.TRICKS:
		var tr: Dictionary = Data.TRICKS[id]
		if not Data.owns_trick(id):
			continue
		if cat == "special":
			if tr.t == "special" and tr.get("sub", "") == t_slots()[tslot]:
				out.append(tr)
		elif tr.t == cat:
			out.append(tr)
	return out


func t_assign() -> void:
	var cat: String = Data.TCATS[tcat][0]
	var key: String = t_slots()[tslot]
	var own := t_owned()
	if tlist >= own.size():
		return
	var tr: Dictionary = own[tlist]
	var sl: Dictionary = Save.char_save(Data.ch().id).slots
	if cat != "special":
		for k in Data.DIRS:
			if sl[cat].get(k, "") == tr.id and k != key:
				sl[cat][k] = sl[cat].get(key, "")
	sl[cat][key] = tr.id
	Save.persist()
	Audio.play("buy")
	flash(tr.n + " zugewiesen")
	tfocus = 0


func pause_act(i: int) -> void:
	if game.mode == "adv" and i > 0:
		match i:
			1:
				game.paused = false
				Adv.go_area(Adv.area, str(AirportLayout.SPAWNS.get(Adv.area, "start")))
			2: advui.cycle_track()
			3:
				Adv.S().pos = [int(game.p.x), int(game.p.y)]
				Save.persist()
				game.paused = false
				game.stop()
				Adv.leave()
				main.go("menu")
		return
	if i == 0:
		game.paused = false
	elif i == 1 and game.challenge:
		game.paused = false
		game.end_run()           # Aufgeben: aktueller Stand zählt
	elif i == 1:
		main.restart()
	elif i >= 2 and game.online:
		game.paused = false
		game.stop()
		if i == 2 and MP.is_custom():
			if game.challenge and not MP.results.get(MP.uid, {}).get("done", false):
				game.end_run()
				return
			main.go("room")
			return
		MP.leave()
		if i == 2: onl.open_browser()
		else: main.go("menu")
	elif i == 2 and main.level.level_id == "custom":
		game.paused = false
		game.stop()
		if main.last_opts.get("park", {}).has("code"): comm.open()
		else: main.editor.begin()
	else:
		game.paused = false
		game.stop()
		main.go("levels" if i == 2 else "menu")


func result_act(i: int) -> void:
	match i:
		0: main.restart()
		1:
			if main.level.level_id == "custom" and main.last_opts.get("park", {}).has("code"): comm.open()
			elif main.level.level_id == "custom": main.editor.begin()
			else: main.go("daily" if game.mode == "daily" else "levels")
		2: tab = 0; ssel = 0; scroll = 0; main.go("shop")
		3: tcat = 0; tslot = 0; tfocus = 0; main.go("tricks")
		_: main.go("menu")


func _main_pick(i: int) -> void:
	sel = i
	var m: Dictionary = MAIN[i]
	if m.has("sub"):
		if msub == i:
			msub = -1
		else:
			msub = i
			ssub = 0
		Audio.play("ui")
	else:
		msub = -1
		menu_go(m.id)


func menu_go(name: String) -> void:
	var i := MENU.find(name)
	if i >= 0:
		menu_act(i)


func menu_act(i: int) -> void:
	match MENU[i]:
		"Karriere": pmode = "career"; main.go("levels")
		"Tutorial": main.start_level(0, "tutorial")
		"Adventure": Adv.start()
		"Tages-Challenge": Net.load_top(Modes.daily().id); main.go("daily")
		"Spielmodi": main.go("modes")
		"Free Skate": pmode = "free"; main.go("levels")
		"Online": onl.open_browser()
		"Park-Editor": Audio.play("ui"); main.editor.begin()
		"Community-Parks": comm.open()
		"Skater wählen": csel = int(Save.d.char); main.go("chars")
		"Trickset": tcat = 0; tslot = 0; tfocus = 0; main.go("tricks")
		"Shop": tab = 0; ssel = 0; scroll = 0; main.go("shop")
		"Profil & Erfolge": ptab = 0; pscroll = 0; main.go("profile")
		"Jukebox": jsel = Audio.idx; main.go("music")
		"Optionen": osel = 0; main.go("options")


func opt_list() -> Array:
	var o: Array = OPTS.duplicate()
	if OS.has_feature("web") or OS.has_feature("mobile"):
		o.erase("window")
	if not (is_touch or OS.has_feature("mobile")):
		o.erase("touch")
	return o


func opt_act(id: String) -> void:
	match id:
		"lang":
			Save.d.lang = "en" if Loc.lang == "de" else "de"
			Loc.set_lang(Save.d.lang)
			_credit_lines = []
		"diff": Save.d.diff = (int(Save.d.diff) + 1) % 3
		"vmus", "vsfx": opt_adj(id, 1, true); return
		"ghost": Save.d.ghost = not Save.d.get("ghost", true)
		"land": Save.d.land_hint = not Save.d.get("land_hint", true)
		"look": Save.d.px_look = not Save.d.get("px_look", true)
		"vib": Save.d.vib = not Save.d.get("vib", true)
		"fx": Save.d.fx = posmod(int(Save.d.get("fx", 2)) - 1, 3)
		"name": Net.ask_name()
		"keys":
			ksel = 0; kcap = ""
			main.go("keys")
			return
		"touch":
			tsel = 0
			main.go("touchopts")
			return
		"access":
			asel = 0
			main.go("access")
			return
		"cloud":
			csel2 = 0
			Net.cloud_state = ""
			main.go("cloud")
			return
		"window": main.cycle_window()
		"stats": Stats.set_consent(not Stats.enabled())
		"credits":
			cscroll = 0
			main.go("credits")
			return
	Save.persist()
	Audio.play("ui")


## Werte mit ←/→ ändern (Lautstärke 0–10, Schalter umlegen)
func opt_adj(id: String, dirv: int, wrap := false) -> void:
	match id:
		"vmus", "vsfx":
			var k := "vol_music" if id == "vmus" else "vol_sfx"
			var v := int(Save.d.get(k, 8)) + dirv
			v = posmod(v, 11) if wrap else clampi(v, 0, 10)
			Save.d[k] = v
			Audio.apply_volumes()
			Save.persist()
			Audio.play("ui")
		"diff":
			Save.d.diff = posmod(int(Save.d.diff) + dirv, 3); Save.persist(); Audio.play("ui")
		"fx":
			Save.d.fx = clampi(int(Save.d.get("fx", 2)) + dirv, 0, 2); Save.persist(); Audio.play("ui")
		"lang", "ghost", "land", "look", "vib", "window":
			opt_act(id)


func start_daily() -> void:
	var dd := Modes.daily()
	main.start_level(dd.level, "daily", {"daily": dd})


func _gui_input(e: InputEvent) -> void:
	if main.state == "editor":
		if e is InputEventMouseMotion:
			main.editor.on_mouse_move(e.position)
		elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
			var v2: Vector2 = e.position / s - Vector2(ox, 0)
			Ctl.events.append({"a": "tap2", "d": true, "x": v2.x, "y": v2.y})
			accept_event()
			return
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		Audio.kick()
		if main.state == "play" and not game.paused:
			return
		var v: Vector2 = e.position / s - Vector2(ox, 0)
		Ctl.events.append({"a": "tap", "d": true, "x": v.x, "y": v.y})
		accept_event()


func tap_hit(e: Dictionary):
	for i in range(rects.size() - 1, -1, -1):
		var r: Dictionary = rects[i]
		if e.x >= r.x and e.x < r.x + r.w and e.y >= r.y and e.y < r.y + r.h:
			return r.id
	return null


func ui_event(e: Dictionary) -> void:
	if not e.d:
		return
	var nav: String = e.a
	var ok := nav == "ok" or nav == "ollie"
	var back := nav == "pause" or nav == "back" or nav == "grab"
	var tap = tap_hit(e) if nav == "tap" else null
	var st: String = main.state
	if st == "title":
		if tap is String and tap == "fs":
			main.toggle_fullscreen()
			return
		if ok or nav == "tap":
			if is_touch and not main.is_fs and main.fs_supported():
				main.toggle_fullscreen()
			# Allererster Start: direkt aufs Brett statt ins Menü – das Tutorial ist das erste Level
			if not Save.d.get("tut_done", false) and not Save.d.get("onboarded", false) and int(Save.d.get("stats_runs", 0)) == 0:
				Save.d.onboarded = true
				Save.persist()
				main.start_level(0, "tutorial")
				return
			main.go("menu")
		return
	if tap is String and tap == "fs":
		main.toggle_fullscreen()
		return
	if st == "menu":
		sel = clampi(sel, 0, MAIN.size() - 1)
		if msub >= 0:
			var items: Array = MAIN[msub].sub
			if nav == "up": ssub = posmod(ssub - 1, items.size()); Audio.play("ui")
			elif nav == "down": ssub = (ssub + 1) % items.size(); Audio.play("ui")
			elif back or nav == "left": msub = -1; Audio.play("ui")
			elif ok or nav == "right": menu_go(items[ssub])
			elif tap is String and tap.begins_with("ms:"):
				var k := int(tap.substr(3))
				if k == ssub: menu_go(items[k])
				else: ssub = k; Audio.play("ui")
			elif tap is int:
				_main_pick(tap)
			return
		if nav == "up": sel = posmod(sel - 1, MAIN.size()); Audio.play("ui")
		elif nav == "down": sel = (sel + 1) % MAIN.size(); Audio.play("ui")
		elif ok or nav == "right": _main_pick(sel)
		elif tap is int: _main_pick(tap)
		return
	if st in ["online", "room", "cresult"]:
		onl.event(st, nav, ok, back, tap)
		return
	if st == "play" and game.paused and game.online and tap is String and tap.begins_with("mute:"):
		MP.toggle_mute(tap.substr(5))
		Audio.play("ui")
		return
	if st == "profile":
		if nav == "left": ptab = (ptab + 2) % 3; pscroll = 0; Audio.play("ui")
		elif nav == "right": ptab = (ptab + 1) % 3; pscroll = 0; Audio.play("ui")
		elif nav == "down": pscroll = mini(pscroll + 1, maxi(0, Prog.ACH.size() / 2 - 8)); Audio.play("ui")
		elif nav == "up": pscroll = maxi(0, pscroll - 1); Audio.play("ui")
		elif back or (tap is String and tap == "back"): main.go("menu")
		elif tap is String and tap.begins_with("pt"): ptab = int(tap.substr(2)); pscroll = 0; Audio.play("ui")
		elif tap is String and tap == "dn": pscroll = mini(pscroll + 4, maxi(0, Prog.ACH.size() / 2 - 8))
		elif tap is String and tap == "up": pscroll = maxi(0, pscroll - 4)
		return
	if st == "options":
		var ol := opt_list()
		if nav == "up": osel = posmod(osel - 1, ol.size()); Audio.play("ui")
		elif nav == "down": osel = (osel + 1) % ol.size(); Audio.play("ui")
		elif nav == "left": opt_adj(ol[osel], -1)
		elif nav == "right": opt_adj(ol[osel], 1)
		elif back or (tap is String and tap == "back"): main.go("menu")
		elif ok: opt_act(ol[osel])
		elif tap is int: osel = tap; opt_act(ol[tap])
		return
	if st == "keys":
		keys_event(nav, ok, back, tap)
		return
	if st == "access":
		if nav == "up": asel = posmod(asel - 1, AOPTS.size()); Audio.play("ui")
		elif nav == "down": asel = (asel + 1) % AOPTS.size(); Audio.play("ui")
		elif nav == "left": access_adj(AOPTS[asel], -1)
		elif nav == "right" or ok: access_adj(AOPTS[asel], 1)
		elif back or (tap is String and tap == "back"): main.go("options")
		elif tap is int:
			asel = tap; access_adj(AOPTS[tap], 1)
		return
	if st == "touchopts":
		if nav == "up": tsel = posmod(tsel - 1, TOPTS.size()); Audio.play("ui")
		elif nav == "down": tsel = (tsel + 1) % TOPTS.size(); Audio.play("ui")
		elif nav == "left": touch_adj(TOPTS[tsel], -1)
		elif nav == "right": touch_adj(TOPTS[tsel], 1)
		elif back or (tap is String and tap == "back"): main.go("options")
		elif ok: touch_adj(TOPTS[tsel], 1)
		elif tap is int:
			tsel = tap; touch_adj(TOPTS[tap], 1)
		return
	if st == "cloud":
		if nav == "up": csel2 = posmod(csel2 - 1, 4); Audio.play("ui")
		elif nav == "down": csel2 = (csel2 + 1) % 4; Audio.play("ui")
		elif back or (tap is String and tap == "back"): main.go("options")
		elif ok or tap is int:
			if tap is int: csel2 = tap
			cloud_act(csel2)
		return
	if st == "story":
		var full := story_t * 60.0 >= Loc.T(story_lines()[mini(story_i, story_lines().size() - 1)][1]).length()
		if back or (tap is String and tap == "s_skip"):
			story_next(true)
		elif ok or (tap is String and tap == "s_next") or (tap != null and not (tap is String)):
			if not full:
				story_t = 999.0
			else:
				story_next()
		return
	if st == "consent":
		if nav in ["left", "right", "up", "down"]: csel2 = 1 - csel2; Audio.play("ui")
		elif tap is String and tap in ["c_yes", "c_no"]:
			Stats.set_consent(tap == "c_yes"); main.go("menu")
		elif ok:
			Stats.set_consent(csel2 == 0); main.go("menu")
		return
	if st == "credits":
		var page := 20
		if nav == "up": cscroll = maxi(0, cscroll - 3)
		elif nav == "down": cscroll = mini(cscroll + 3, maxi(0, _credit_lines.size() - page))
		elif tap is String and tap == "cup": cscroll = maxi(0, cscroll - page)
		elif tap is String and tap == "cdn": cscroll = mini(cscroll + page, maxi(0, _credit_lines.size() - page))
		elif back or ok or (tap is String and tap == "back"): main.go("options")
		return
	if st == "daily":
		if back or (tap is String and tap == "back"): main.go("menu")
		elif ok or (tap is String and tap == "go"): start_daily()
		return
	if st == "modes":
		if nav == "left" or nav == "up": msel = posmod(msel - 1, 3); Audio.play("ui")
		elif nav == "right" or nav == "down": msel = (msel + 1) % 3; Audio.play("ui")
		elif back or (tap is String and tap == "back"): main.go("menu")
		elif ok or tap is int:
			if tap is int and tap != msel:
				msel = tap; Audio.play("ui"); return
			pmode = MODELIST[msel]; main.go("levels")
		return
	if st == "levels":
		if nav == "left": lsel = (lsel + 9) % 10; Audio.play("ui")
		elif nav == "noop": pass
		elif nav == "right": lsel = (lsel + 1) % 10; Audio.play("ui")
		elif nav == "up" or nav == "down": lsel = (lsel + 5) % 10; Audio.play("ui")
		elif back or (tap is String and tap == "back"): main.go("modes" if pmode in MODELIST else "menu")
		elif ok or tap != null:
			if tap != null and not (tap is String and tap == "go") and tap != lsel:
				lsel = tap; Audio.play("ui"); return
			if level_locked(lsel):
				flash("Gesperrt: %d Ziele nötig" % Data.UNLOCK[lsel]); Audio.play("deny"); return
			var lid: String = Data.level_info[lsel].id
			if pmode == "career" and Story.CH.has(lid) and not Story.seen(lid, "intro"):
				story_open(lid, "intro", lsel)
				return
			main.start_level(lsel, pmode)
		return
	if st == "chars":
		if nav == "left": csel = (csel + 4) % 5; Audio.play("ui")
		elif nav == "right": csel = (csel + 1) % 5; Audio.play("ui")
		elif back or (tap is String and tap == "back"): main.go("menu")
		elif ok or tap != null:
			if tap != null and not (tap is String and tap == "go") and tap != csel:
				csel = tap; Audio.play("ui"); return
			if not Story.char_unlocked(csel):
				flash(LD("Kommt ab %d Zielen in die Crew", "Joins the crew at %d goals") % Story.CHAR_NEED[csel]); Audio.play("deny"); return
			Save.d.char = csel; Save.persist(); Audio.play("buy"); flash(Data.CHARS[csel].name + " gewählt"); main.go("menu")
		return
	if st == "shop":
		var n := shop_rows().size()
		if nav == "left": tab = (tab + 3) % 4; ssel = 0; scroll = 0; Audio.play("ui")
		elif nav == "right": tab = (tab + 1) % 4; ssel = 0; scroll = 0; Audio.play("ui")
		elif nav == "up": ssel = posmod(ssel - 1, n); Audio.play("ui")
		elif nav == "down": ssel = (ssel + 1) % n; Audio.play("ui")
		elif back or (tap is String and tap == "back"): main.go("menu")
		elif tap is String and tap == "up": ssel = maxi(0, ssel - 7)
		elif tap is String and tap == "dn": ssel = mini(n - 1, ssel + 7)
		elif tap is String and tap.begins_with("tab"): tab = int(tap.substr(3)); ssel = 0; scroll = 0; Audio.play("ui")
		elif tap is String and tap == "char": csel = int(Save.d.char); main.go("chars")
		elif ok or tap != null:
			if tap != null and tap != ssel:
				ssel = tap; Audio.play("ui")
			else:
				shop_buy()
		if ssel < scroll: scroll = ssel
		if ssel > scroll + 7: scroll = ssel - 7
		return
	if st == "tricks":
		var own := t_owned()
		var sp: bool = Data.TCATS[tcat][0] == "special"
		if (tap is String and tap == "back") or (back and tfocus == 0): main.go("menu"); return
		if back: tfocus = 0; return
		if tap is String and tap.begins_with("cat"): tcat = int(tap.substr(3)); tslot = 0; tfocus = 0; Audio.play("ui"); return
		if tap is String and tap.begins_with("s"): tslot = int(tap.substr(1)); tfocus = 1; tlist = 0; Audio.play("ui"); return
		if tap is String and tap.begins_with("t"):
			var i := int(tap.substr(1))
			if tfocus == 1 and tlist == i: t_assign()
			else: tfocus = 1; tlist = i; Audio.play("ui")
			return
		if tfocus == 0:
			if sp:
				if nav == "up" or nav == "left": tslot = (tslot + 3) % 4; Audio.play("ui")
				elif nav == "down" or nav == "right": tslot = (tslot + 1) % 4; Audio.play("ui")
			elif nav in ["up", "down", "left", "right"]:
				var pos := GRID.find(Data.DIRS[tslot])
				var r := pos / 3
				var c := pos % 3
				if nav == "up": r = (r + 2) % 3
				elif nav == "down": r = (r + 1) % 3
				elif nav == "left": c = (c + 2) % 3
				else: c = (c + 1) % 3
				tslot = Data.DIRS.find(GRID[r * 3 + c]); Audio.play("ui")
			if nav == "flip": tcat = (tcat + 1) % 5; tslot = 0; Audio.play("ui")
			if ok: tfocus = 1; tlist = 0; Audio.play("ui")
		elif not own.is_empty():
			if nav == "up": tlist = posmod(tlist - 1, own.size()); Audio.play("ui")
			elif nav == "down": tlist = (tlist + 1) % own.size(); Audio.play("ui")
			elif ok: t_assign()
		return
	if st == "community":
		comm.event(nav, ok, back, tap)
		return
	if st == "music":
		var nt := Data.TRACKS.size()
		if nav == "up": jsel = posmod(jsel - 1, nt); Audio.play("ui")
		elif nav == "down": jsel = (jsel + 1) % nt; Audio.play("ui")
		elif nav == "left": jsel = posmod(jsel - 8, nt); Audio.play("ui")
		elif nav == "right": jsel = mini(nt - 1, jsel + 8); Audio.play("ui")
		elif back or (tap is String and tap == "back"): main.go("menu")
		elif (tap is String and tap == "mus") or nav == "flip": Save.d.music = not Save.d.music; Save.persist(); Audio.set_volumes()
		elif tap is String and tap == "next": Audio.next(); jsel = Audio.idx; Save.persist()
		elif ok or tap != null:
			if tap != null and tap != jsel:
				jsel = tap; Audio.play("ui"); return
			Save.d.music = true
			Audio.select(jsel)
			Save.persist()
		return
	if st == "result":
		if Time.get_ticks_msec() - rt < 700: return
		if nav == "up": rsel = (rsel + 4) % 5; Audio.play("ui")
		elif nav == "down": rsel = (rsel + 1) % 5; Audio.play("ui")
		elif ok: result_act(rsel)
		elif tap != null and tap is int: result_act(tap)
		return
	if st == "play" and game.paused and not Adv.dialog.is_empty():
		advui.dialog_event(nav, ok, back, tap)
		return
	if st == "play" and not game.paused and tap is String and tap == "talk":
		Adv.talk()
		return
	if st == "play" and game.paused:
		if nav == "up": psel = (psel + 3) % 4; Audio.play("ui")
		elif nav == "down": psel = (psel + 1) % 4; Audio.play("ui")
		elif nav == "pause": game.paused = false
		elif ok: pause_act(psel)
		elif tap != null and tap is int: pause_act(tap)


# ---------- Zeichnen ----------

func goals_panel(x: float, y: float, w: float, lid: String, goals: Array, show_cash: bool) -> void:
	var done: Dictionary = Save.d.goals.get(lid, {})
	ut("Ziele  %d/%d" % [done.size(), goals.size()], x, y, 9, Color("#7cc4ff"))
	var rh := 10.0 if goals.size() > 10 else 11.0
	# viele Ziele: seitenweise anzeigen (blättert alle 5 s weiter)
	var fit := maxi(4, int((VH - 6.0 - (y + 14.0)) / rh))
	var list: Array = goals.filter(func(q): return q != null)
	if list.size() > fit:
		var pages := int(ceil(list.size() / float(fit)))
		var pg := int(Time.get_ticks_msec() / 5000) % pages
		for k in pages:
			R(x + w - 4 - (pages - 1 - k) * 7, y + 3, 5, 5, Color("#7cc4ff") if k == pg else Color(1, 1, 1, 0.2))
		list = list.slice(pg * fit, mini(list.size(), (pg + 1) * fit))
	y += 14
	for g in list:
		var dn := done.has(g.id)
		R(x, y + 2, 6, 6, Color("#3ddc97") if dn else Color(1, 1, 1, 0.22))
		if dn:
			R(x + 1, y + 4, 2, 2, INK); R(x + 3, y + 5, 2, 2, INK)
		ut(g.text, x + 10, y, 7, Color("#bdf5d8") if dn else Color.WHITE, "left", 600)
		if show_cash:
			ut(CC.money(g.cash), x + w, y, 7, Color(1, 209 / 255.0, 102 / 255.0, 0.5) if dn else Color("#ffd166"), "right", 600)
		y += rh


func now_playing_badge(x: float, y: float, align := "left", maxw := 0.0) -> void:
	var tr := Audio.now_playing()
	var age := Time.get_ticks_msec() / 1000.0 - Audio.changed_at
	var playing: bool = main.state == "play" and not game.paused
	if playing and age > 5:
		return
	var a := minf(1, (5 - age) * 2) if playing else 1.0
	var np: String = Loc.RAW + "♪ " + tr.title + " – " + tr.artist
	if maxw > 0 and tw(np, 8, 600) > maxw:
		np = Loc.RAW + "♪ " + tr.title
		while np.length() > 4 and tw(np + "…", 8, 600) > maxw:
			np = np.substr(0, np.length() - 1)
		if tw(np, 8, 600) > maxw or np != Loc.RAW + "♪ " + tr.title:
			np += "…"
	var npw: float = tw(np, 8, 600) + 10
	var bx: float = x - 5 if align == "left" else (x - npw / 2 if align == "center" else x - npw + 5)
	RR(bx, y - 1, npw, 12, Color(0.04, 0.03, 0.1, 0.7 * a), 3)
	ut(np, x, y, 8, Color(1, 209 / 255.0, 102 / 255.0, a), align, 600)


func _draw() -> void:
	var sz := size
	s = sz.y / 270.0
	VW = sz.x / s
	VH = 270.0
	rects = []
	ox = 0.0
	var st: String = main.state
	if st == "play":
		hud()
		if game.paused and not Adv.dialog.is_empty():
			advui.draw_dialog()
		elif game.paused:
			R(0, 0, VW, VH, Color(10 / 255.0, 8 / 255.0, 26 / 255.0, 0.74))
			ox = (VW - 480) / 2
			ut("PAUSE", 24, 24, 24, Color("#ffd166"))
			for i in PAUSE.size():
				var plabel: String = PAUSE[i]
				if i == 2 and main.level.level_id == "custom": plabel = "Community-Parks" if main.last_opts.get("park", {}).has("code") else "Park-Editor"
				if i == 1 and game.challenge: plabel = "Aufgeben"
				if game.mode == "adv": plabel = ["Weiter", "Zum Startpunkt", "Auftrag wechseln", "Hauptmenü"][i]
				if i == 2 and game.online: plabel = "Zum Raum" if MP.is_custom() else "Raum verlassen"
				btn(i, plabel, 24, 64 + i * 24, 150, 20, psel == i)
			panel(196, 24, 268, 150, 0.88)
			if game.mode == "adv":
				advui.quest_panel(206, 32)
			elif game.online:
				online_panel(206, 32)
			else:
				goals_panel(206, 32, 248, main.level.level_id, main.level.goals, true)
			now_playing_badge(24, 170)
			btn("fs", "Vollbild beenden" if main.is_fs else "Vollbild", 24, 186, 150, 18, false)
	elif st == "editor":
		main.editor.draw_ui()
	elif st == "loading":
		R(0, 0, VW, VH, Color("#0b0a1a"))
		var lname: String = str(main.load_req.opts.park.name) if main.load_req.opts.has("park") else (AirportData.AREAS[main.load_req.opts.adv].name if main.load_req.opts.has("adv") else Data.level_info[main.load_req.i].name)
		ut("Lade " + lname + " …", VW / 2, VH / 2 - 8, 14, Color("#7cc4ff"), "center")
	else:
		var dim := {"story": 0.82, "consent": 0.8, "title": 0.5, "menu": 0.55, "profile": 0.8, "online": 0.8, "room": 0.82, "cresult": 0.84, "options": 0.7, "keys": 0.8, "credits": 0.8, "cloud": 0.8, "touchopts": 0.72, "access": 0.72, "daily": 0.74, "modes": 0.7, "levels": 0.66, "chars": 0.7, "shop": 0.74, "tricks": 0.76, "music": 0.78, "community": 0.8, "result": 0.8}
		bg_dim(dim.get(st, 0.6))
		ox = (VW - 480) / 2
		match st:
			"title": draw_title()
			"menu": draw_menu()
			"levels": draw_levels()
			"chars": draw_chars()
			"shop": draw_shop()
			"tricks": draw_tricks()
			"music": draw_music()
			"community": comm.draw()
			"result": draw_result()
			"options": draw_options()
			"credits": draw_credits()
			"consent": draw_consent()
			"story": draw_story()
			"keys": draw_keys()
			"cloud": draw_cloud()
			"touchopts": draw_touchopts()
			"access": draw_access()
			"profile": draw_profile()
			"online": onl.draw_browser()
			"room": onl.draw_room()
			"cresult": onl.draw_cresult()
			"daily": draw_daily()
			"modes": draw_modes()
	# kurzer Übergang beim Bildschirmwechsel (Abdunkeln → Aufhellen)
	if st != _last_st:
		if _last_st != "" and not (st == "play" and _last_st == "loading"):
			_trans_t = 0.16
			if st != "play" and st != "loading" and _last_st != "play":
				Audio.play("whoosh", 0.12, 1.4)
		_last_st = st
	if _trans_t > 0:
		_trans_t -= get_process_delta_time()
		var ox0 := ox
		ox = 0
		R(0, 0, VW, VH, Color(0.03, 0.02, 0.08, clampf(_trans_t / 0.16, 0, 1) * 0.85))
		ox = ox0
		queue_redraw()
	if msg_t > 0:
		ox = 0
		var a := minf(1, msg_t * 2)
		var w := tw(msg, 10) + 20
		panel(VW / 2 - w / 2, VH - 34, w, 18, 0.96 * a, Color(1, 209 / 255.0, 102 / 255.0, 0.7 * a))
		ut(msg, VW / 2, VH - 30, 10, Color(1, 209 / 255.0, 102 / 255.0, a), "center")


func hud() -> void:
	var run: Dictionary = game.run
	var lv: SkateLevel = main.level
	var right_pad := 44.0 if is_touch else 10.0
	# Punkte-Feld oben links
	var mlabel: String = "" if game.mode == "career" else "   " + str(Modes.INFO[game.mode].name)
	var cash_txt := CC.money(Save.d.cash) + mlabel
	var sw := maxf(maxf(100, tw(CC.fmt(run.score), 17) + 16), tw(cash_txt, 7, 600) + tw("Special", 7, 600) + 24)
	RR(6, 4, sw, 40, Color(0.04, 0.03, 0.1, 0.62), 3)
	R(9, 5, sw - 6, 1, Color(1, 1, 1, 0.08))
	ut(CC.fmt(run.score), 11, 6, 17, Color.WHITE)
	ut(cash_txt, 11, 25, 7, Color("#ffd166"), "left", 600)
	# Special-Balken mit Verlauf und Glanz
	var bw := sw - 12
	RR(10, 35, bw, 7, Color(1, 1, 1, 0.12), 2)
	var fw: float = (bw - 2) * game.spec
	if fw > 1:
		var c1 := Color("#ff6b81") if game.special_on else Color("#ffb347")
		var c2 := Color("#ffd166") if game.special_on else Color("#ffe08a")
		if game.special_on and int(t * 8) % 2 == 0:
			c1 = Color("#ffd166"); c2 = Color("#fff3c4")
		R(11, 36, fw, 5, c1)
		R(11, 36, fw, 2, c2)
		R(11 + fmod(t * 60.0, maxf(fw, 1)), 36, 2, 5, Color(1, 1, 1, 0.5))
	if game.special_on:
		ut("SPECIAL – Taste 2×", sw + 10, 34, 7, Color("#ffd166"), "left", 600)
	else:
		ut("Special", sw + 2, 25, 7, Color(1, 1, 1, 0.6), "right", 600)
	var r: String = game.rule
	if r in ["career", "score", "graffiti", "combo"]:
		var tl := int(ceil(game.time_left))
		ut("%d:%02d" % [tl / 60, tl % 60], VW - right_pad, 6, 17, Color("#ff6b81") if game.time_left < 10 else Color.WHITE, "right")
		if game.time_left <= 0:
			ut("letzte Combo!", VW - right_pad, 25, 7, Color("#ff6b81"), "right", 600)
	if r == "race":
		ut(Modes.fmt_time(game.race_ms), VW - right_pad, 6, 17, Color.WHITE, "right")
		ut("Checkpoint %d/%d" % [game.cp_idx, game.race_cp.size()], VW - right_pad, 25, 7, Color("#3ddc97"), "right", 600)
	elif r == "graffiti":
		ut("%d Tags" % game.tags.size(), VW - right_pad, 25, 8, Color("#ff4fd8"), "right")
	elif r == "combo":
		ut("Nur EINE Combo!", VW - right_pad, 25, 7, Color("#ffd166"), "right", 600)
	if game.gim:
		var gl: Array = game.gim.hud_lines()
		for i in gl.size():
			ut(gl[i][0], VW - right_pad, 38 + i * 10, 8 if i == 0 else 7, gl[i][1], "right", 700)
	if game.mode == "tutorial":
		var tt: String = game.tut_text()
		var tz := 11.0 if int(Save.d.get("tsize", 0)) == 1 else 9.0
		var lines := _wrap(tt, 300, tz)
		var ph := 14 + lines.size() * (tz + 3)
		panel(VW / 2 - 160, VH - 40 - ph, 320, ph, 0.9, Color("#3ddc97"))
		ut("TUTORIAL  %d/%d" % [mini(game.tut.i + 1, game.TUT.size()), game.TUT.size()], VW / 2 - 152, VH - 40 - ph + 3, 7, Color("#3ddc97"), "left", 600)
		if game.tut.i < game.TUT.size():
			ut(Loc.T("Überspringen: Pause"), VW / 2 + 152, VH - 40 - ph + 3, 6, Color(1, 1, 1, 0.45), "right", 500)
		# Fortschrittsbalken
		var fr: float = float(game.tut.i) / game.TUT.size()
		R(VW / 2 - 160, VH - 40 - ph - 3, 320, 2, Color(1, 1, 1, 0.12))
		R(VW / 2 - 160, VH - 40 - ph - 3, 320 * fr, 2, Color("#3ddc97"))
		for li in lines.size():
			ut(lines[li], VW / 2 - 152, VH - 40 - ph + 13 + li * (tz + 3), tz, Color.WHITE, "left", 600)
	var my := 56.0
	for m in game.mods:
		var nm: String = Modes.MODS[m].name
		var w0 := tw(nm, 7, 600) + 8
		R(10, my, w0, 10, Color(1, 0.42, 0.5, 0.75))
		ut(nm, 14, my + 1, 7, Color.WHITE, "left", 600, true)
		my += 12
	if game.mode == "adv":
		now_playing_badge(10, 46)
		advui.hud()
		return
	var x := VW / 2 - 70
	for ch in "GRIND":
		var got: bool = run.letters.has(ch)
		R(x, 8, 11, 11, Color("#7cc4ff") if got else Color(16 / 255.0, 14 / 255.0, 36 / 255.0, 0.7))
		ut(ch, x + 5.5, 9.5, 9, INK if got else Color(1, 1, 1, 0.35), "center", 700, true)
		x += 13
	if lv.level_id != "custom":
		img(Art.item_icon(lv.collect_icon), x + 3, 7, 12, 12)
		ut("%d/5" % run.items, x + 17, 8, 9, Color("#ffd166"))
		img(Art.item_icon("tape"), x + 40, 7, 12, 12, Rect2(), Color(1, 1, 1, 1.0 if run.tape else 0.3))
	if game.mode == "career":
		ut("Ziele %d/%d" % [Save.goals_done(lv.level_id), lv.goals.size()], x + 56, 8, 9, Color("#bdf5d8"))
	if game.ghost != null and Save.d.get("ghost", true) and game.board != "":
		ut("Ghost: " + game.ghost_label, x + 56, 19, 6, Color(0.6, 0.9, 1, 0.8), "left", 600)
	now_playing_badge(11, 48, "left", (VW / 2 - 136.0) if game.now < 5 else 0.0)
	if game.online:
		chat_hud()
		if game.challenge:
			challenge_hud()
	if not game.ev.is_empty():
		var ek: String = game.ev.kind
		var etxt: String = {"gold": "GOLD-KANTE", "double": "PUNKTE ×2", "rain": "GELDREGEN"}[ek]
		var ecol: Color = {"gold": Color("#ffd166"), "double": Color("#7cf3ff"), "rain": Color("#3ddc97")}[ek]
		var ew := tw(etxt, 8) + 46
		R(VW / 2 - ew / 2, 26, ew, 13, Color(0.07, 0.05, 0.16, 0.8))
		R(VW / 2 - ew / 2, 38, ew * clampf(game.ev.t / game.ev.max, 0, 1), 1, ecol)
		ut("%s  %ds" % [etxt, int(ceil(game.ev.t))], VW / 2, 27, 8, ecol, "center")
	var cy0 := 196.0 if is_touch else 222.0
	var combo: Dictionary = game.combo
	if combo.tricks.size() > _ncombo:
		_pop = 1.0
	_ncombo = combo.tricks.size()
	_pop = maxf(0, _pop - get_process_delta_time() * 5)
	if not combo.tricks.is_empty():
		var names: Array = combo.tricks.map(func(q): return q.name)
		var last: String = names.pop_back()
		var sstr := " + ".join(names)
		while names.size() > 1 and tw(sstr + " + " + last, 8, 600) > VW - 60:
			names.pop_front()
			sstr = "… + " + " + ".join(names)
		var lsz := 9.0 + 4.0 * _pop
		var wl := tw(last, lsz)
		var wa := tw(sstr + " + ", 8, 600) if sstr != "" else 0.0
		var x0 := VW / 2 - (wa + wl) / 2
		if sstr != "":
			ut(sstr + " + ", x0, cy0, 8, Color.WHITE, "left", 600)
		ut(last, x0 + wa, cy0 - 2 * _pop, lsz, Color("#ffd166").lerp(Color.WHITE, 1.0 - _pop), "left")
		var mult: int = combo.tricks.size()
		ut(CC.fmt(combo.base) + " × " + str(mult), VW / 2, cy0 + 12, 15 + 3 * _pop, Color("#ffd166") if game.special_on else (Color("#7cc4ff") if mult < 5 else Color("#ff6b81")), "center")
	elif game.last_combo != null and game.last_combo.t > 0:
		var lc: Dictionary = game.last_combo
		var a := minf(1, lc.t * 2)
		ut(lc.text, VW / 2, cy0 + 2, 17, Color(Color("#ff6b81") if lc.bad else Color("#ffd166"), a), "center")
		var rt: String = lc.get("rating", "")
		if rt != "" and not lc.bad:
			var pulse := 1.0 + 0.25 * maxf(0.0, lc.t - 2.0) / 0.4
			var rc := Color("#ff6b81") if rt == "LEGENDÄR!" else (Color("#b28dff") if rt == "KRANK!" else Color("#7cf3ff"))
			ut(rt, VW / 2, cy0 - 13, 10 * pulse, Color(rc, a), "center")
		var sub: String = lc.get("sub", "")
		if not lc.bad:
			var names2: Array = lc.tricks.map(func(q): return q.name)
			sub = " + ".join(names2)
			while names2.size() > 1 and tw(sub, 7, 600) > VW - 80:
				names2.pop_front()
				sub = "… + " + " + ".join(names2)
		if sub != "":
			ut(sub, VW / 2, cy0 + 24, 7, Color(1, 1, 1, 0.9 * a), "center", 600)
	var ty := 58.0
	for q in game.toasts:
		var a2 := minf(1, q.t * 2)
		var w := tw(q.text, 9) + 16
		panel(VW / 2 - w / 2, ty, w, 15, 0.92 * a2, Color(1, 209 / 255.0, 102 / 255.0, 0.6 * a2))
		ut(q.text, VW / 2, ty + 3, 9, Color(q.col, a2), "center")
		ty += 18
	if game.now < 5:
		var a3 := minf(1, (5 - game.now) / 1.2)
		panel(VW / 2 - 120, 26, 240, 34, 0.88 * a3)
		ut(lv.display_name, VW / 2, 29, 12, Color(Color("#7cc4ff"), a3), "center")
		var sub := {"career": "2 Minuten · Ziele mit P", "free": "Free Skate · keine Zeit", "score": ("Challenge · " if game.challenge else "") + "Highscore · 2 Minuten", "combo": "Combo-Jagd · nur EINE Combo zählt", "graffiti": "Graffiti · grinde alles an", "race": "Rennen · alle Checkpoints abfahren"}
		ut(sub.get(game.rule, "") + " · " + Data.DF().name, VW / 2, 45, 7, Color(1, 1, 1, a3), "center", 600)


func leaderboard(x: float, y: float, w: float, board: String, rule: String, n := 5) -> void:
	Net.load_top(board, 10)
	ut("Online-Bestenliste", x, y, 9, Color("#7cc4ff"))
	var rows := Net.rows(board)
	var stt: String = Net.status.get(board, "")
	if rows.is_empty():
		ut("Lade …" if stt == "laden" else ("Offline" if stt == "fehler" else "Noch keine Einträge – sei der Erste!"), x, y + 14, 7, Color(1, 1, 1, 0.7), "left", 600)
		return
	var me: String = Save.d.get("name", "")
	for i in mini(n, rows.size()):
		var r: Dictionary = rows[i]
		var col := Color("#ffd166") if str(r.name) == me else Color.WHITE
		ut("%d." % (i + 1), x, y + 14 + i * 11, 7, Color("#7cc4ff"), "left", 600)
		ut(str(r.name), x + 14, y + 14 + i * 11, 7, col, "left", 600)
		ut(score_txt(int(r.score), rule), x + w, y + 14 + i * 11, 7, col, "right", 600)


func score_txt(v: int, rule: String) -> String:
	if rule == "race":
		return Modes.fmt_time(1000000 - v) if v > 0 else "–"
	return CC.fmt(v)


func xp_bar(x: float, y: float, w: float) -> void:
	var lv := Prog.level()
	var a := Prog.xp_for(lv)
	var b := Prog.xp_for(lv + 1)
	var k := clampf(float(Prog.xp() - a) / maxf(1, b - a), 0, 1) if lv < Prog.MAX_LEVEL else 1.0
	R(x, y, w, 5, INK)
	R(x + 1, y + 1, (w - 2) * k, 3, Color("#7cf3ff"))


func draw_profile() -> void:
	header("Profil & Erfolge")
	btn("back", "‹ Zurück", 380, 8, 84, 18, false)
	for i in 3:
		btn("pt%d" % i, PTABS[i], 16 + i * 96, 32, 92, 18, ptab == i)
	panel(16, 54, 448, 208, 0.92)
	if ptab == 0:
		var lv := Prog.level()
		ut("Skater-Level %d" % lv, 26, 62, 16, Color("#7cf3ff"))
		ut("%s / %s XP" % [CC.fmt(Prog.xp()), CC.fmt(Prog.xp_for(lv + 1))], 26, 82, 8, Color.WHITE, "left", 600)
		xp_bar(26, 94, 200)
		ut("Nächste Belohnung: " + ("Board" if (lv + 1) % 5 == 0 else ("Trick" if (lv + 1) % 2 == 0 else "Geld")) + " + " + CC.money(150 + (lv + 1) * 25), 26, 104, 7, Color("#ffd166"), "left", 600)
		var rows := [["Erfolge", "%d / %d" % [Save.d.get("ach", {}).size(), Prog.ACH.size()]], ["Ziele", "%d / %d" % [Save.total_goals(), Data.goal_count()]],
			["Verschiedene Tricks", str(int(Prog.stat("trick_kinds")))], ["Beste Combo", CC.fmt(Prog.stat("best_combo"))],
			["Höchster Spin", "%d°" % int(Prog.stat("max_spin"))], ["Längster Grind", "%.1f s" % Prog.stat("max_grind")],
			["Perfekte Landungen", str(int(Prog.stat("perfects")))], ["Gaps gefunden", str(int(Prog.stat("gaps")))],
			["Tages-Challenges", str(int(Prog.stat("dailies")))], ["Stürze", str(int(Prog.stat("bails")))]]
		for i in rows.size():
			var cx := 26 + (i % 2) * 220
			var cy := 122 + (i / 2) * 22
			ut(rows[i][0], cx, cy, 7, Color("#7cc4ff"), "left", 600)
			ut(rows[i][1], cx, cy + 9, 9, Color.WHITE)
		portrait_draw(int(Save.d.char), int(Save.char_save(Data.ch().id).skin), 380, 58, 64)
	elif ptab == 1:
		var n := Prog.ACH.size()
		for k in range(pscroll * 2, mini(n, pscroll * 2 + 16)):
			var a: Array = Prog.ACH[k]
			var cx := 22 + (k % 2) * 220
			var cy := 60 + (k / 2 - pscroll) * 25
			var got := Prog.has_ach(a[0])
			R(cx, cy, 214, 22, Color(0.24, 0.86, 0.6, 0.18) if got else Color(1, 1, 1, 0.04))
			R(cx + 4, cy + 6, 9, 9, Color("#3ddc97") if got else Color(1, 1, 1, 0.18))
			if got:
				R(cx + 6, cy + 10, 2, 2, INK); R(cx + 8, cy + 11, 3, 2, INK)
			ut(a[1], cx + 18, cy + 2, 8, Color.WHITE if got else Color(1, 1, 1, 0.75))
			ut(a[2], cx + 18, cy + 12, 6, Color("#bdf5d8") if got else Color(1, 1, 1, 0.55), "left", 600)
			ut("+%d XP" % a[5], cx + 208, cy + 3, 6, Color("#ffd166"), "right", 600)
		btn("up", "▲", 410, 32, 26, 18, false)
		btn("dn", "▼", 438, 32, 26, 18, false)
	else:
		for i in Prog.SPONSORS.size():
			var sp: Dictionary = Prog.SPONSORS[i]
			var cy := 60 + i * 50
			var qi := int(Save.d.get("spons", {}).get(sp.id, 0))
			R(22, cy, 436, 46, Color(1, 1, 1, 0.04))
			R(22, cy, 3, 46, Color(sp.col))
			ut(sp.name, 32, cy + 4, 10, Color(sp.col))
			for q in 3:
				R(300 + q * 14, cy + 6, 10, 10, Color(sp.col) if q < qi else Color(1, 1, 1, 0.15))
			if qi >= sp.quests.size():
				ut("Alle Aufträge erfüllt – Sponsor-Board freigeschaltet!", 32, 20 + cy, 8, Color("#3ddc97"), "left", 600)
			else:
				var q2: Array = sp.quests[qi]
				var cur := Prog.stat(q2[1])
				ut("Auftrag %d/3: %s" % [qi + 1, q2[0]], 32, cy + 19, 8, Color.WHITE, "left", 600)
				var k2 := clampf(cur / float(q2[2]), 0, 1)
				R(32, cy + 33, 200, 4, INK); R(32, cy + 33, 200 * k2, 4, Color(sp.col))
				ut("Belohnung: %s + %d XP%s" % [CC.money(q2[3]), q2[4], " + Board" if qi == 2 else ""], 240, cy + 31, 7, Color("#ffd166"), "left", 600)


func online_panel(x: float, y: float) -> void:
	ut("ONLINE · " + MP.room, x, y, 10, Color("#3ddc97"))
	var st := {"online": "verbunden", "verbinde": "verbinde …", "fehler": "Verbindung weg – versuche erneut …", "aus": "offline"}
	ut(st.get(MP.status, MP.status), x, y + 14, 7, Color(1, 1, 1, 0.7), "left", 600)
	ut("Du: " + MP.my_name(), x, y + 28, 8, Color.WHITE)
	var yy := y + 42
	if MP.peers.is_empty():
		ut("Noch niemand hier – lade Freunde ein!", x, yy, 7, Color(1, 1, 1, 0.6), "left", 600)
	for k in MP.peers:
		var pe: Dictionary = MP.peers[k]
		ut(str(pe.n), x, yy + 2, 8, Color("#7cf3ff"))
		btn("mute:" + str(k), "Stumm an" if MP.muted.has(k) else "Stumm", x + 170, yy, 72, 14, MP.muted.has(k))
		yy += 16


## Mitspieler außerhalb des Bildes: Pfeil + Name am Rand
func peer_markers() -> void:
	if game.remotes == null:
		return
	var xf: Transform2D = get_viewport().get_canvas_transform()
	for k in game.remotes.views:
		var v: Node2D = game.remotes.views[k]
		if not v.visible:
			continue
		var sp: Vector2 = (xf * (v.global_position - Vector2(0, 20))) / s - Vector2(ox, 0)
		if sp.x > 0 and sp.x < VW and sp.y > 0 and sp.y < VH:
			continue
		var c := Vector2(VW / 2, VH / 2)
		var dv := (sp - c)
		var k2 := minf((VW / 2 - 14) / maxf(0.01, absf(dv.x)), (VH / 2 - 14) / maxf(0.01, absf(dv.y)))
		var ep := c + dv * k2
		var dn := dv.normalized()
		var pts := PackedVector2Array([(ep + dn * 6 + Vector2(ox, 0)) * s, (ep - dn * 3 + dn.orthogonal() * 5 + Vector2(ox, 0)) * s, (ep - dn * 3 - dn.orthogonal() * 5 + Vector2(ox, 0)) * s])
		draw_colored_polygon(pts, Color("#7cf3ff"))
		var nm: String = str(MP.peers.get(k, {}).get("n", ""))
		var lp := ep - dn * 14
		ut(nm, lp.x, lp.y - 4, 6.5, Color("#7cf3ff"), "center", 600)


func challenge_hud() -> void:
	var rk := MP.ranking()
	var x := VW - (44.0 if is_touch else 10.0)
	var y := 40.0
	for i in mini(rk.size(), 8):
		var r: Dictionary = rk[i]
		var v := ("CP %d" % int(r.s)) if game.rule == "race" and not r.done else (score_txt(int(r.s), game.rule) if r.done else CC.fmt(int(r.s)))
		var col := Color("#ffd166") if r.me else Color.WHITE
		ut("%d. %s  %s%s" % [i + 1, r.n, v, " ✓" if r.done else ""], x, y, 7, col, "right", 600)
		y += 10
	if game.countdown > 0:
		var n := int(ceil(game.countdown))
		ut(str(n) if n <= 3 else "Bereit machen …", VW / 2, VH / 2 - 92, 40 if n <= 3 else 16, Color("#ffd166"), "center")


func chat_hud() -> void:
	peer_markers()
	var col := {"online": Color("#3ddc97"), "verbinde": Color("#ffd166"), "fehler": Color("#ff6b81"), "aus": Color(1, 1, 1, 0.5)}
	R(10, 58, 5, 5, col.get(MP.status, Color.WHITE))
	ut("%s · %d Skater" % [MP.room, MP.peers.size() + 1], 18, 56, 7, Color(1, 1, 1, 0.85), "left", 600)
	if not is_touch:
		ut("T / Enter: Chat", 18, 65, 6, Color(1, 1, 1, 0.45), "left", 600)
	var open: bool = Ctl.typing
	var lines: Array = []
	for i in range(MP.chat_log.size() - 1, -1, -1):
		var e: Dictionary = MP.chat_log[i]
		if not open and MP.now - float(e.t) > 12.0:
			break
		lines.push_front(e)
		if lines.size() >= (8 if open else 5):
			break
	var y := 76.0
	if open:
		R(8, 72, 230, 10 + lines.size() * 10, Color(0.04, 0.03, 0.1, 0.6))
	for e in lines:
		var a := 1.0 if open else clampf(12.0 - (MP.now - float(e.t)), 0, 1)
		if e.get("sys", false):
			ut(e.m, 12, y, 6.5, Color(e.get("col", Color(0.62, 0.65, 0.78)), a), "left", 600)
		else:
			var nm: String = e.n + ": "
			var ncol := Color("#ffd166") if e.get("me", false) else Color("#7cf3ff")
			ut(nm, 12, y, 7, Color(ncol, a))
			ut(e.m, 12 + tw(nm, 7), y, 7, Color(1, 1, 1, a), "left", 600)
		y += 10
	if open:
		chat_edit.position = Vector2((12 + ox) * s, (y + 2) * s)
		chat_edit.size = Vector2(226 * s, 14 * s)
		chat_edit.add_theme_font_size_override("font_size", int(7 * s))


func draw_options() -> void:
	header("Optionen")
	btn("back", "‹ Zurück", 380, 8, 84, 18, false)
	var ol := opt_list()
	osel = clampi(osel, 0, ol.size() - 1)
	for i in ol.size():
		var id: String = ol[i]
		var sub := ""
		match id:
			"lang": sub = "Deutsch" if Loc.lang == "de" else "English"
			"diff": sub = Data.DF().name
			"vmus": sub = "%d %%" % (int(Save.d.get("vol_music", 8)) * 10)
			"vsfx": sub = "%d %%" % (int(Save.d.get("vol_sfx", 8)) * 10)
			"ghost": sub = "An" if Save.d.get("ghost", true) else "Aus"
			"land": sub = "An" if Save.d.get("land_hint", true) else "Aus"
			"look": sub = "An" if Save.d.get("px_look", true) else "Aus"
			"vib": sub = "An" if Save.d.get("vib", true) else "Aus"
			"fx": sub = ["Aus", "Mittel", "Hoch"][int(Save.d.get("fx", 2))]
			"name": sub = Save.d.get("name", "—")
			"window": sub = main.window_label()
			"stats": sub = "An" if Stats.enabled() else "Aus"
		var rs := 19 if ol.size() <= 12 else (17 if ol.size() <= 13 else 232 / ol.size())
		btn(i, OPT_LABEL[id], 16, 36 + i * rs, 262, rs - 2, osel == i, sub)
		if id in ["vmus", "vsfx"]:
			var v := int(Save.d.get("vol_music" if id == "vmus" else "vol_sfx", 8))
			for k in 10:
				R(176 + k * 5, 36 + i * rs + (rs - 2) / 2 - 2, 4, 4, Color("#ffd166") if k < v else Color(1, 1, 1, 0.18))
	panel(290, 36, 174, 116, 0.88)
	var id2: String = ol[osel]
	var lines: Array = []
	if id2 == "diff":
		lines = [Data.DF().name + ": " + ["sehr verzeihend", "ausgewogen", "für Profis"][int(Save.d.diff)], "Einsteiger: höhere Sprünge, verzeihende Landungen"]
	else:
		lines = [OPT_HINT.get(id2, "")]
	var yy := 44.0
	for l in lines:
		if l == "": continue
		for part in _wrap(l, 160, 8):
			ut(part, 298, yy, 8, Color.WHITE, "left", 600)
			yy += 11
		yy += 4
	ut("↑↓ wählen · ←→ ändern · Enter", 298, 140, 7, Color(1, 1, 1, 0.5), "left", 500)


const KEY_LABEL := {"left": "Links", "right": "Rechts", "up": "Hoch", "down": "Runter", "ollie": "Ollie", "flip": "Flip", "grab": "Grab", "grind": "Grind / Lip", "spinl": "Drehen links", "spinr": "Drehen rechts", "pause": "Pause"}


func keys_event(nav: String, ok: bool, back: bool, tap) -> void:
	if kcap != "":
		return
	var n := Ctl.REMAP.size() + 1
	if nav == "up": ksel = posmod(ksel - 1, n); Audio.play("ui")
	elif nav == "down": ksel = (ksel + 1) % n; Audio.play("ui")
	elif back or (tap is String and tap == "back"): main.go("options")
	elif ok or tap is int:
		if tap is int: ksel = tap
		if ksel >= Ctl.REMAP.size():
			Ctl.reset_keys(); flash("Standard-Belegung wiederhergestellt"); Audio.play("buy")
		else:
			kcap = Ctl.REMAP[ksel]
			Ctl.typing = true
			Ctl.release_all()
			Audio.play("ui")


## Nächste Taste / nächsten Gamepad-Knopf übernehmen (Esc bricht ab)
func _input(e: InputEvent) -> void:
	if kcap == "" or main.state != "keys":
		return
	var ok := false
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_ESCAPE:
			kcap = ""
			Ctl.typing = false
			get_viewport().set_input_as_handled()
			return
		ok = true
	elif e is InputEventJoypadButton and e.pressed:
		ok = true
	if ok:
		Ctl.bind(kcap, e)
		flash(Loc.T(KEY_LABEL[kcap]) + ": " + (Ctl.key_name(kcap, e is InputEventJoypadButton)))
		kcap = ""
		get_viewport().set_input_as_handled()
		Ctl.typing = false
		Audio.play("buy")


func draw_keys() -> void:
	header("Tastenbelegung")
	btn("back", "‹ Zurück", 380, 8, 84, 18, false)
	ut("Tastatur", 190, 26, 8, Color("#7cc4ff"), "left", 600)
	ut("Gamepad", 262, 26, 8, Color("#7cc4ff"), "left", 600)
	for i in Ctl.REMAP.size():
		var a: String = Ctl.REMAP[i]
		var y := 34 + i * 18
		var on := ksel == i
		btn(i, KEY_LABEL[a], 16, y, 310, 16, on)
		var waiting := kcap == a
		ut("Taste drücken …" if waiting else Ctl.key_name(a, false), 190, y + 3, 9, INK if on else Color.WHITE, "left", 700, on)
		if not waiting:
			ut(Ctl.key_name(a, true), 262, y + 3, 9, INK if on else Color("#ffd166"), "left", 700, on)
	var ry := 34 + Ctl.REMAP.size() * 18
	btn(Ctl.REMAP.size(), "Standard wiederherstellen", 16, ry, 310, 16, ksel == Ctl.REMAP.size())
	panel(340, 36, 124, 110, 0.88)
	var yy := 44.0
	for part in _wrap("Eintrag wählen, Enter drücken, dann die neue Taste oder den Gamepad-Knopf drücken. Esc bricht ab.", 110, 8):
		ut(part, 348, yy, 8, Color.WHITE, "left", 600)
		yy += 11


func cloud_act(i: int) -> void:
	var c := Net.ident()
	match i:
		0:
			Save.d.cloud["auto"] = not c.get("auto", false)
			Save.persist()
			if Save.d.cloud.auto:
				Net.cloud_save()
		1: Net.cloud_save()
		2:
			DisplayServer.clipboard_set(str(c.code))
			if OS.has_feature("web"):
				JavaScriptBridge.eval("navigator.clipboard && navigator.clipboard.writeText(%s)" % JSON.stringify(str(c.code)))
			flash(Loc.T("Code kopiert"))
		3:
			var code := ""
			if OS.has_feature("web"):
				var ok2 = JavaScriptBridge.eval("confirm(%s)" % JSON.stringify(Loc.T("Der Spielstand auf diesem Gerät wird ersetzt. Fortfahren?")), true)
				if not ok2:
					return
				code = str(JavaScriptBridge.eval("prompt(%s, '') || ''" % JSON.stringify(Loc.T("Übertragungscode eingeben:")), true))
			else:
				code = DisplayServer.clipboard_get()
			if code.strip_edges() != "":
				Net.cloud_load(code)
	Audio.play("ui")


## Touch-Steuerung einstellen (mit Live-Vorschau der Knöpfe)
const AOPTS := ["cb", "shake", "flash", "tsize", "ttag", "vib"]
const AOPT_LABEL := {"cb": "Farbsehschwäche", "shake": "Bildschirmwackeln", "flash": "Blitze & Lichteffekte", "tsize": "Textgröße (Hinweise, Story)", "ttag": "Trickname über dem Skater", "vib": "Vibration"}
const AOPT_HINT := {"ttag": "Zeigt bei jedem Trick kurz seinen Namen über dem Kopf des Skaters.",
	"cb": "Passt die Farben an Rot-Grün- (Protanopie/Deuteranopie) oder Blau-Gelb-Schwäche (Tritanopie) an.",
	"shake": "Kamera wackelt bei harten Landungen und Stürzen.", "flash": "Reduziert helle Bildschirmblitze bei großen Momenten.",
	"tsize": "Größere Schrift für Tutorial-Hinweise und Story-Texte.", "vib": "Gamepad rüttelt bei Landungen und Stürzen, Handy vibriert bei Stürzen"}
var asel := 0
var _last_st := ""
var _trans_t := 0.0


func access_adj(id: String, dirv: int) -> void:
	match id:
		"cb": Save.d.cb = posmod(int(Save.d.get("cb", 0)) + dirv, 3)
		"shake": Save.d.shake = not Save.d.get("shake", true)
		"flash": Save.d.flash = not Save.d.get("flash", true)
		"tsize": Save.d.tsize = posmod(int(Save.d.get("tsize", 0)) + dirv, 2)
		"ttag": Save.d.trick_tag = not Save.d.get("trick_tag", true)
		"look": Save.d.px_look = not Save.d.get("px_look", true)
		"vib": Save.d.vib = not Save.d.get("vib", true)
	Save.persist()
	Audio.play("ui")


func draw_access() -> void:
	header("Barrierefreiheit")
	btn("back", "‹ Zurück", 380, 8, 84, 18, false)
	for i in AOPTS.size():
		var id: String = AOPTS[i]
		var sub := ""
		match id:
			"cb": sub = ["Aus", "Rot-Grün", "Blau-Gelb"][int(Save.d.get("cb", 0))]
			"shake": sub = "An" if Save.d.get("shake", true) else "Aus"
			"flash": sub = "Normal" if Save.d.get("flash", true) else "Reduziert"
			"tsize": sub = ["Normal", "Groß"][int(Save.d.get("tsize", 0))]
			"ttag": sub = "An" if Save.d.get("trick_tag", true) else "Aus"
			"look": sub = "An" if Save.d.get("px_look", true) else "Aus"
			"vib": sub = "An" if Save.d.get("vib", true) else "Aus"
		btn(i, AOPT_LABEL[id], 16, 40 + i * 22, 262, 18, asel == i, sub)
	panel(290, 40, 174, 100, 0.88)
	var yy := 48.0
	for part in _wrap(AOPT_HINT[AOPTS[asel]], 160, 8):
		ut(part, 298, yy, 8, Color.WHITE, "left", 600)
		yy += 11
	# Farbmuster zum Prüfen des Modus
	if AOPTS[asel] == "cb":
		var cols := [Color("#ff6b81"), Color("#3ddc97"), Color("#ffd166"), Color("#7cc4ff"), Color("#ff4fd8"), Color("#ffae4a")]
		for k in cols.size():
			R(298 + k * 26, 112, 22, 14, cols[k])


const TOPTS := ["size", "alpha", "lh", "joy", "swipe", "haptic"]
const TOPT_LABEL := {"size": "Knopf-Größe", "alpha": "Deckkraft", "lh": "Seite der Knöpfe", "joy": "Joystick", "swipe": "Wisch-Tricks", "haptic": "Vibration beim Tippen"}
var tsel := 0


func touch_adj(id: String, dirv: int) -> void:
	var c: Dictionary = Save.d.get("touch", {})
	var d: Dictionary = main.touch.cfg()
	match id:
		"size", "alpha": c[id] = posmod(int(d[id]) + dirv, 3)
		"joy": c[id] = 1 - int(d[id])
		_: c[id] = not bool(d[id])
	Save.d.touch = c
	Save.persist()
	Audio.play("ui")
	if id == "haptic" and c[id]:
		Input.vibrate_handheld(30)


func draw_touchopts() -> void:
	header("Touch-Steuerung")
	btn("back", "‹ Zurück", 380, 8, 84, 18, false)
	var d: Dictionary = main.touch.cfg()
	for i in TOPTS.size():
		var id: String = TOPTS[i]
		var sub := ""
		match id:
			"size": sub = ["Klein", "Mittel", "Groß"][int(d.size)]
			"alpha": sub = ["Niedrig", "Mittel", "Hoch"][int(d.alpha)]
			"lh": sub = "Links" if d.lh else "Rechts"
			"joy": sub = "Fest" if int(d.joy) == 1 else "Schwebend"
			"swipe": sub = "An" if d.swipe else "Aus"
			"haptic": sub = "An" if d.haptic else "Aus"
		btn(i, TOPT_LABEL[id], 120, 34 + i * 18, 240, 16, tsel == i, sub)


func draw_cloud() -> void:
	header("Cloud-Spielstand")
	btn("back", "‹ Zurück", 380, 8, 84, 18, false)
	var c := Net.ident()
	var labels := ["Automatisch sichern", "Jetzt sichern", "Übertragungscode kopieren", "Mit Code laden"]
	for i in 4:
		btn(i, labels[i], 16, 40 + i * 22, 230, 18, csel2 == i, ("An" if c.get("auto", false) else "Aus") if i == 0 else "")
	panel(258, 40, 206, 130, 0.9)
	ut("Dein Übertragungscode", 266, 48, 8, Color("#7cc4ff"), "left", 600)
	ut(str(c.code), 266, 60, 12, Color("#ffd166"))
	var yy := 80.0
	for part in _wrap("Mit diesem Code holst du deinen Spielstand auf ein anderes Gerät. Gib ihn niemandem – wer ihn hat, kann deinen Spielstand laden.", 190, 7):
		ut(part, 266, yy, 7, Color.WHITE, "left", 500)
		yy += 10
	if c.has("at"):
		ut(Loc.T("Zuletzt gesichert: ") + str(c.at), 266, 150, 7, Color(1, 1, 1, 0.6), "left", 500)
	if Net.cloud_state != "":
		ut(Net.cloud_state, 16, 136, 9, Color("#3ddc97"), "left", 600)


## Kurzer Text je nach Sprache (für Texte mit Zahlen)
func LD(de: String, en: String) -> String:
	return Loc.RAW + (en if Loc.lang == "en" else de)


func story_open(lid: String, part: String, lvl := -1, after := "levels") -> void:
	story_lid = lid; story_part = part; story_i = 0; story_lvl = lvl; story_after = after; story_t = 0.0
	main.state = "story"
	Audio.play("ui")


func story_lines() -> Array:
	return Story.CH.get(story_lid, {}).get(story_part, [])


func story_next(skip := false) -> void:
	story_i += 1
	story_t = 0.0
	if skip or story_i >= story_lines().size():
		Story.mark(story_lid, story_part)
		if story_lvl >= 0:
			main.start_level(story_lvl, "career")
		else:
			main.go(story_after)
	else:
		Audio.play("ui")


func draw_story() -> void:
	story_t += get_process_delta_time()
	var ch: Dictionary = Story.CH[story_lid]
	var lines := story_lines()
	var ln: Array = lines[mini(story_i, lines.size() - 1)]
	var sp: String = ln[0]
	var txt: String = Loc.T(ln[1])
	R(0, 0, VW, VH, Color(0.03, 0.02, 0.08, 0.55))
	var lvname := ""
	for li in Data.level_info:
		if li.id == story_lid: lvname = li.name
	ut(LD("Kapitel %d · ", "Chapter %d · ") % ch.n + Loc.T(ch.title), 240, 22, 15, Color("#ffd166"), "center", 800)
	ut(Loc.RAW + Loc.T(lvname) + ("  ·  Ende" if story_part == "outro" else ""), 240, 42, 9, Color("#7cc4ff"), "center", 600)
	var ci := Story.char_index(sp)
	var px := 28.0
	panel(16, 168, 448, 92, 0.94)
	var tx := 30.0
	if ci >= 0:
		var cc := Color(CHAR_COL.get(sp, "#ffd166"))
		grad(22, 92, 92, 166, cc.darkened(0.55), Color(16 / 255.0, 14 / 255.0, 36 / 255.0, 0.95))
		portrait_draw(ci, int(Save.char_save(sp).skin), px, 96, 160, "story_" + sp)
		tx = 124
	elif sp == "kranz":
		grad(22, 92, 92, 166, Color("#3a3f52"), Color(16 / 255.0, 14 / 255.0, 36 / 255.0, 0.95))
		ut("§", 68, 120, 40, Color("#c9d0de"), "center", 800)
		tx = 124
	if Story.NAMES.get(sp, "") != "":
		ut(Story.NAMES[sp], tx, 176, 10, Color(CHAR_COL.get(sp, "#c9d0de")), "left", 800)
	# Text erscheint Zeichen für Zeichen
	var shown := mini(txt.length(), int(story_t * 60.0))
	var yy := 192.0
	var sz := 10.5 if int(Save.d.get("tsize", 0)) == 1 else 9.0
	for part in _wrap(txt.substr(0, shown), 448 - (tx - 16) - 18, sz):
		ut(Loc.RAW + part, tx, yy, sz, Color.WHITE if sp != "erz" else Color("#d8d4ec"), "left", 600)
		yy += sz + 3
	ut("%d / %d" % [story_i + 1, lines.size()], 452, 248, 7, Color(1, 1, 1, 0.45), "right", 500)
	btn("s_skip", "Überspringen", 380, 8, 84, 18, false)
	btn("s_next", "Weiter ›" if story_i < lines.size() - 1 else ("Los geht's!" if story_lvl >= 0 else "Weiter ›"), 360, 236, 84, 18, true)


func draw_consent() -> void:
	header("Kurze Frage")
	panel(60, 44, 360, 200, 0.94)
	ut("Darf das Spiel anonym mitzählen, wie gespielt wird?", 240, 56, 10, Color("#ffd166"), "center", 700)
	var lines := ["Gezählt wird nur: welche Level und Modi du spielst, wie lange, deine Punkte und welche Ziele du schaffst.",
		"Kein Name, kein Konto, keine Verbindung zu deinem Cloud-Spielstand – nur eine zufällige Kennung dieses Geräts.",
		"Damit sehen wir, welche Level Spaß machen und wo Leute aufgeben. Du kannst es jederzeit in den Optionen abschalten."]
	var yy := 76.0
	for l in lines:
		for part in _wrap(l, 330, 8):
			ut(part, 76, yy, 8, Color.WHITE, "left", 600)
			yy += 11
		yy += 5
	btn("c_yes", "Ja, anonym mitzählen", 84, 204, 150, 22, csel2 == 0)
	btn("c_no", "Nein danke", 246, 204, 150, 22, csel2 == 1)


func draw_credits() -> void:
	header("Credits & Lizenzen")
	btn("back", "‹ Zurück", 380, 8, 84, 18, false)
	if _credit_lines.is_empty():
		var txt := Licenses.CREDITS + "\n\n— SCHRIFTEN —\n\n" + Licenses.OFL + "\n\n" + Licenses.VERA
		txt += "\n\n— GODOT ENGINE —\n\n" + Engine.get_license_text()
		var info := Engine.get_copyright_info()
		for comp in info:
			txt += "\n\n" + str(comp.get("name", ""))
			for part in comp.get("parts", []):
				for c in part.get("copyright", []):
					txt += "\n© " + str(c)
				txt += "\nLizenz: " + str(part.get("license", ""))
		var lic := Engine.get_license_info()
		for k in lic:
			txt += "\n\n— " + str(k) + " —\n\n" + str(lic[k])
		for para in txt.split("\n"):
			if para.strip_edges() == "":
				_credit_lines.append("")
			else:
				_credit_lines.append_array(_wrap(para, 430, 7))
	panel(16, 36, 448, 226, 0.92)
	var page := 20
	for i in page:
		var k := cscroll + i
		if k >= _credit_lines.size():
			break
		ut(str(_credit_lines[k]), 24, 42 + i * 10.6, 7, Color(1, 1, 1, 0.9) if k > 8 else Color("#ffd166"), "left", 500)
	btn("cup", "‹ hoch", 216, 10, 74, 16, false)
	btn("cdn", "runter ›", 296, 10, 76, 16, false)
	ut("%d / %d" % [mini(cscroll + page, _credit_lines.size()), _credit_lines.size()], 180, 13, 7, Color(1, 1, 1, 0.5), "right", 500)


func _wrap(txt: String, w: float, sz: float) -> Array:
	txt = Loc.T(txt)
	var out := []
	var line := ""
	for word in txt.split(" "):
		var cand := (line + " " + word) if line != "" else word
		if tw(cand, sz, 600) > w and line != "":
			out.append(line)
			line = word
		else:
			line = cand
	if line != "": out.append(line)
	return out


func draw_daily() -> void:
	var dd := Modes.daily()
	var li: Dictionary = Data.level_info[dd.level]
	header("Tages-Challenge")
	ut(dd.date, 190, 14, 10, Color("#7cc4ff"))
	btn("back", "‹ Zurück", 380, 8, 84, 18, false)
	panel(16, 36, 220, 226, 0.92)
	ut(li.name, 26, 44, 13, Color.WHITE)
	var mname := {"score": "Score-Attacke (2 Min)", "combo": "Combo-Jagd (eine Combo)", "graffiti": "Graffiti (2 Min)"}
	var mdesc := {"score": "So viele Punkte wie möglich", "combo": Modes.INFO.combo.desc, "graffiti": Modes.INFO.graffiti.desc}
	ut(mname[dd.mode], 26, 62, 9, Color("#7cc4ff"))
	var yy := 76.0
	for l in _wrap(mdesc[dd.mode], 200, 7):
		ut(l, 26, yy, 7, Color.WHITE, "left", 600); yy += 10
	yy += 6
	ut("Heute aktiv:", 26, yy, 8, Color("#ffd166")); yy += 12
	for m in dd.mods:
		var md: Dictionary = Modes.MODS[m]
		R(26, yy + 1, 5, 5, Color("#ff6b81"))
		ut(md.name, 36, yy, 8, Color.WHITE); yy += 10
		ut(md.desc, 36, yy, 7, Color(1, 1, 1, 0.7), "left", 600); yy += 12
	var best := int(Save.d.best.get(dd.id, 0))
	ut("Dein Bestes heute: " + (CC.fmt(best) if best > 0 else "–"), 26, 206, 8, Color("#bdf5d8"), "left", 600)
	btn("go", "Los geht's!", 26, 230, 200, 24, true)
	panel(244, 36, 220, 226, 0.92)
	leaderboard(254, 44, 200, dd.id, dd.mode, 10)
	ut("Der Ghost des Tagesbesten fährt mit.", 254, 200, 7, Color(0.6, 0.9, 1, 0.85), "left", 600)
	ut("Morgen gibt es eine neue Challenge.", 254, 212, 7, Color(1, 1, 1, 0.6), "left", 600)


func draw_modes() -> void:
	header("Spielmodi")
	btn("back", "‹ Zurück", 380, 8, 84, 18, false)
	for i in 3:
		var m: String = MODELIST[i]
		var x := 16 + i * 152
		var on := msel == i
		R(x, 40, 144, 150, Color("#ffd166") if on else Color(16 / 255.0, 14 / 255.0, 36 / 255.0, 0.92))
		rects.append({"id": i, "x": x, "y": 40, "w": 144, "h": 150})
		ut(Modes.INFO[m].name, x + 8, 48, 11, INK if on else Color.WHITE, "left", 700, on)
		var yy := 66.0
		for l in _wrap(Modes.INFO[m].desc, 128, 8):
			ut(l, x + 8, yy, 8, INK if on else Color.WHITE, "left", 600, on); yy += 11
		var tip := {"combo": "Tipp: Manuals verbinden Tricks", "graffiti": "Jedes neue Objekt +500", "race": "11 Checkpoints, Zeit zählt"}
		ut(tip[m], x + 8, 172, 7, INK if on else Color("#7cc4ff"), "left", 600, on)
	ut("Wählen, dann Level aussuchen", 16, 200, 8, Color(1, 1, 1, 0.7), "left", 600)


func draw_title() -> void:
	ut("CONCRETE", 240, 24 + sin(t * 2) * 2, 40, Color("#ffd166"), "center")
	ut("COMBO", 240, 66 + sin(t * 2 + 0.5) * 2, 40, Color("#7cc4ff"), "center")
	for i in 5:
		rig_preview("title%d" % i, i, int(Save.char_save(Data.CHARS[i].id).skin), 80 + i * 80, 214, 1.6, i * 0.45)
	if int(t * 2) % 2 == 0:
		ut("Tippen zum Starten" if is_touch else "Enter oder Leertaste", 240, 240, 12, Color.WHITE, "center")
	fs_btn()


func fs_btn() -> void:
	btn("fs", "Vollbild beenden" if main.is_fs else "Vollbild", 480 - 92, 250, 86, 16, false)


func _menu_sub(name: String) -> String:
	match name:
		"Tages-Challenge": return "NEU" if not Save.d.best.has(Modes.daily().id) else "✓"
		"Tutorial": return "✓" if Save.d.get("tut_done", false) else "Start hier"
		"Optionen": return Data.DF().name
		"Profil & Erfolge": return "Lv %d" % Prog.level()
		"Park-Editor": return "NEU" if not Save.d.has("park") else str(Save.d.park.get("p", []).size()) + " Teile"
		"Online": return "bis 8 Spieler"
		"Community-Parks": return "NEU" if not Save.d.get("comm_seen", false) else ""
		"Adventure": return "NEU" if not Save.d.has("adv") else "%d Aufträge" % Adv.done_count()
		"Karriere": return "%d/%d" % [Save.total_goals(), Data.goal_count()]
		"Skater wählen": return Data.CHARS[int(Save.d.char)].name
	return ""


func draw_menu() -> void:
	# Logo
	var by := sin(t * 1.6) * 1.5
	ut("CONCRETE", 18, 10 + by, 22, Color("#ffd166"))
	ut("COMBO", 18 + tw("CONCRETE ", 22), 10 + by, 22, Color("#7cc4ff"))
	R(18, 36, tw("CONCRETE COMBO", 22), 2, Color("#ff6b81"))
	sel = clampi(sel, 0, MAIN.size() - 1)
	var y0 := 46.0
	for i in MAIN.size():
		var m: Dictionary = MAIN[i]
		var on := sel == i and msub < 0
		var open := msub == i
		var sb := "›" if m.has("sub") else _menu_sub(m.id)
		btn(i, str(m.icon) + "  " + m.id, 18, y0 + i * 27, 168, 23, on or open, sb)
	# Untermenü
	var info_x := 200.0
	if msub >= 0:
		var items: Array = MAIN[msub].sub
		var sy := y0 + msub * 27 - 4
		sy = minf(sy, 250 - items.size() * 24)
		panel(194, sy - 4, 164, items.size() * 24 + 6, 0.94, Color("#ffd166"))
		for k in items.size():
			var msb := _menu_sub(items[k])
			if tw(Loc.T(items[k]), 12.4) + tw(Loc.T(msb), 9.6) > 132: msb = ""
			btn("ms:%d" % k, items[k], 198, sy + k * 24, 156, 20, ssub == k, msb)
		info_x = 364.0
	# Info-Bereich rechts
	var focus: String = MAIN[msub].sub[ssub] if msub >= 0 else str(MAIN[sel].id)
	if info_x < 300:
		_menu_info(focus, MAIN[sel])
	else:
		var parts := _wrap(_menu_desc(focus), 88, 7)
		var ph := 30.0 + parts.size() * 10
		var py := clampf(y0 + msub * 27 + ssub * 24 - 6, 46, 240 - ph)
		panel(364, py, 104, ph, 0.92)
		var yy := py + 7
		ut(focus, 371, yy, 8, Color("#ffd166"))
		yy += 15
		for part in parts:
			ut(part, 371, yy, 7, Color.WHITE, "left", 500)
			yy += 10
	if msub < 0 or msub * 27 + 46 + MAIN[msub].sub.size() * 24 < 226:
		now_playing_badge(200, 236)
	ut("Tippen zum Wählen" if is_touch else "↑↓ wählen · Enter bestätigen · F Vollbild", 18, 252, 7, Color(1, 1, 1, 0.55), "left", 600)
	fs_btn()


const SUB_DESC := {"Free Skate": "Ohne Zeitlimit üben", "Spielmodi": "Combo-Jagd, Graffiti oder Checkpoint-Rennen",
	"Tages-Challenge": "Jeden Tag neu – gleiche Aufgabe für alle", "Tutorial": "Die Grundlagen in 3 Minuten",
	"Skater wählen": "5 Skater mit eigenen Stärken", "Trickset": "Welche Taste welchen Trick auslöst", "Shop": "Upgrades, Tricks, Outfits und Boards",
	"Park-Editor": "Eigene Parks bauen, veröffentlichen und als Link teilen", "Community-Parks": "Parks anderer Spieler fahren, liken und Bestzeiten jagen", "Profil & Erfolge": "Skater-Level, Erfolge und Sponsoren", "Jukebox": "Alle Songs anhören und auswählen"}


func _menu_desc(name: String) -> String:
	if SUB_DESC.has(name):
		return SUB_DESC[name]
	for m in MAIN:
		if m.id == name:
			return m.desc
	return ""


func _menu_info(focus: String, m: Dictionary) -> void:
	var ci := int(Save.d.char)
	var ch: Dictionary = Data.CHARS[ci]
	var cs := Save.char_save(ch.id)
	panel(200, 46, 264, 182, 0.88)
	portrait_draw(ci, int(cs.skin), 206, 52, 132)
	var x := 272.0
	ut(focus, x, 54, 12, Color("#ffd166"))
	var yy := 72.0
	for part in _wrap(_menu_desc(focus), 184, 7.5):
		ut(part, x, yy, 7.5, Color.WHITE, "left", 500)
		yy += 10
	yy += 4
	R(x, yy, 184, 1, Color(1, 1, 1, 0.12))
	yy += 6
	ut(ch.name, x, yy, 9, Color.WHITE)
	ut(ch.tag, x + 184, yy + 1, 7, Color("#7cc4ff"), "right", 600)
	yy += 13
	for i in Data.STATS.size():
		var k: String = Data.STATS[i][0]
		ut(Data.STATS[i][1], x, yy + i * 9, 6.5, Color(1, 1, 1, 0.85), "left", 600)
		bars(x + 92, yy + 2 + i * 9, int(ch.stats[k]), mini(10, int(ch.stats[k]) + int(cs.up.get(k, 0))) - int(ch.stats[k]), 92)
	ut(CC.money(Save.d.cash), 208, 194, 12, Color("#ffd166"))
	ut("Ziele gesamt: %d/%d" % [Save.total_goals(), Data.goal_count()], 208, 210, 7, Color("#bdf5d8"), "left", 600)


func draw_levels() -> void:
	header(Modes.INFO[pmode].name + " · Level wählen")
	btn("back", "‹ Zurück", 380, 8, 84, 18, false)
	for i in Data.level_info.size():
		var lv: Dictionary = Data.level_info[i]
		var cx := 16 + (i % 5) * 90
		var cy := 30 + (i / 5) * 52
		var lk := level_locked(i)
		var on := lsel == i
		var key := "lv%d" % i
		var a: float = lerpf(_anim.get(key, 0.0), 1.0 if on else 0.0, 0.3)
		_anim[key] = a
		var dy: float = -round(a * 2)
		RR(cx + 2, cy + 3, 84, 48, Color(0, 0, 0, 0.4), 3)
		RR(cx - 1, cy - 1 + dy, 86, 50, Color("#ffd166") if on else Color(124 / 255.0, 180 / 255.0, 1, 0.3), 3)
		var th: Dictionary = Data.THEMES.get(lv.get("theme", "hangar"), Data.THEMES.hangar)
		var thumb = Art.level_thumb(lv.id)
		if thumb:
			img(thumb, cx, cy + dy, 84, 48, Rect2(), Color(0.45, 0.45, 0.5) if lk else Color.WHITE)
		else:
			var n := 0.62 if th.night else 1.0
			img(Art.mat_tex(th.floor), cx, cy + dy, 84, 48, Rect2(0, 0, 84, 48), Color(th.tint[0] * n, th.tint[1] * n, th.tint[2] * n) * (0.5 if lk else 1.0))
		for k in 6:
			R(cx, cy + dy + 22 + k * 4, 84, 4, Color(0.04, 0.03, 0.1, 0.12 + k * 0.1))
		ut(lv.name, cx + 4, cy + dy + 29, 7.5, Color.WHITE, "left", 700)
		if lk:
			RR(cx + 22, cy + dy + 8, 40, 14, Color(0.05, 0.04, 0.12, 0.85), 2)
			ut("%d Ziele" % Data.UNLOCK[i], cx + 42, cy + dy + 10, 7, Color("#ffd166"), "center", 600)
		else:
			var gd := Save.goals_done(lv.id)
			var gn: int = maxi(1, lv.goals.size())
			R(cx + 4, cy + dy + 42, 76, 3, Color(1, 1, 1, 0.18))
			R(cx + 4, cy + dy + 42, 76.0 * gd / gn, 3, Color("#3ddc97") if gd == gn else Color("#ffd166"))
			ut("%d/%d" % [gd, gn], cx + 80, cy + dy + 31, 6.5, Color("#bdf5d8"), "right", 600)
		rects.append({"id": i, "x": cx, "y": cy, "w": 84, "h": 48})
	panel(16, 136, 448, 128, 0.92)
	var lvs: Dictionary = Data.level_info[lsel]
	if pmode == "career" or pmode == "free":
		goals_panel(24, 142, 200, lvs.id, lvs.goals, true)
	else:
		ut(Modes.INFO[pmode].name, 24, 144, 11, Color("#ffd166"))
		var yy2 := 160.0
		for l in _wrap(Modes.INFO[pmode].desc, 200, 8):
			ut(l, 24, yy2, 8, Color.WHITE, "left", 600); yy2 += 11
	var bid := Modes.board_id(pmode, lvs.id)
	ut(lvs.name, 250, 144, 13, Color("#7cc4ff"))
	if pmode == "career" and Story.CH.has(lvs.id):
		ut(LD("Kapitel %d · ", "Chapter %d · ") % Story.CH[lvs.id].n + Loc.T(Story.CH[lvs.id].title), 456, 146, 7, Color("#ffd166"), "right", 700)
	if bid != "":
		ut("Dein Rekord: " + score_txt(int(Save.d.best.get(bid, 0)), pmode), 250, 160, 8, Color.WHITE, "left", 600)
		var gfd := Data.gaps_found(lvs.id)
		if gfd.y > 0:
			ut(LD("Gaps %d/%d", "Gaps %d/%d") % [gfd.x, gfd.y], 456, 160, 8, Color("#ffd166") if gfd.x == gfd.y else Color("#7cf3ff"), "right", 600)
		leaderboard(250, 172, 206, bid, pmode, 4)
	else:
		ut("Schwierigkeit: " + Data.DF().name, 250, 162, 8, Color("#bdf5d8"), "left", 600)
	if level_locked(lsel):
		ut("Noch %d Ziele bis zur Freischaltung" % (Data.UNLOCK[lsel] - Save.total_goals()), 250, 234, 8, Color("#ff6b81"), "left", 600)
	else:
		btn("go", "Start (2:00)" if pmode == "career" else "Start", 250, 238, 206, 20, true)


func draw_chars() -> void:
	header("Skater wählen")
	btn("back", "‹ Zurück", 380, 8, 84, 18, false)
	for i in Data.CHARS.size():
		var ch: Dictionary = Data.CHARS[i]
		var cx := 16 + i * 90
		var on := csel == i
		var cc := Color(CHAR_COL.get(ch.id, "#ffd166"))
		# Karte: dunkler Grund mit Charakterfarbe, ausgewählt hell umrandet
		RR(cx + 1, 36, 84, 100, Color(0, 0, 0, 0.35), 3)
		grad(cx, 34, 84, 100, cc.darkened(0.55), Color(16 / 255.0, 14 / 255.0, 36 / 255.0, 0.95))
		R(cx, 34, 84, 3, cc)
		for k2 in 3:
			R(cx + 6 + k2 * 26, 44 + k2 * 9, 2, 60, Color(cc.r, cc.g, cc.b, 0.08))
		if on:
			R(cx - 1, 33, 86, 1, Color("#ffd166")); R(cx - 1, 134, 86, 1, Color("#ffd166"))
			R(cx - 1, 33, 1, 102, Color("#ffd166")); R(cx + 84, 33, 1, 102, Color("#ffd166"))
			rig_preview("chars", i, int(Save.char_save(ch.id).skin), cx + 42, 108, 1.0, 0.0)
		else:
			rig_idle("card%d" % i, i, int(Save.char_save(ch.id).skin), cx + 42, 42, 78)
		R(cx, 114, 84, 20, Color(0, 0, 0, 0.45))
		ut(ch.name.split(" ")[0], cx + 42, 116, 9, Color("#ffd166") if on else Color.WHITE, "center", 700)
		ut(ch.tag, cx + 42, 126, 6, cc.lightened(0.3), "center", 600)
		if not Story.char_unlocked(i):
			R(cx, 34, 84, 80, Color(0.04, 0.03, 0.1, 0.62))
			RR(cx + 14, 62, 56, 22, Color(0.05, 0.04, 0.12, 0.9), 2)
			ut(LD("GESPERRT", "LOCKED"), cx + 42, 64, 6.5, Color.WHITE, "center", 700)
			ut(LD("ab %d Zielen", "at %d goals") % Story.CHAR_NEED[i], cx + 42, 72, 6.5, Color("#ffd166"), "center", 700)
		rects.append({"id": i, "x": cx, "y": 34, "w": 84, "h": 100})
	var ch2: Dictionary = Data.CHARS[csel]
	var cs := Save.char_save(ch2.id)
	panel(16, 140, 448, 122, 0.92)
	ut(ch2.name, 26, 146, 14, Color.WHITE)
	ut(ch2.tag, 26, 164, 9, Color("#7cc4ff"), "left", 600)
	ut(ch2.bio, 26, 178, 8, Color.WHITE, "left", 600)
	for i in Data.STATS.size():
		var k: String = Data.STATS[i][0]
		var col := 0 if i < 4 else 1
		var yy := 196 + (i % 4) * 14
		var xx := 26 + col * 220
		ut(Data.STATS[i][1], xx, yy, 8, Color.WHITE, "left", 600)
		bars(xx + 92, yy + 2, int(ch2.stats[k]), mini(10, int(ch2.stats[k]) + int(cs.up.get(k, 0))) - int(ch2.stats[k]), 90)
	if not Story.char_unlocked(csel):
		btn("go", LD("Ab %d Zielen in der Crew", "Joins at %d goals") % Story.CHAR_NEED[csel], 262, 236, 196, 20, true)
	else:
		btn("go", "Ausgewählt" if int(Save.d.char) == csel else "Diesen Skater nehmen", 262, 236, 196, 20, true)


func draw_shop() -> void:
	header("Shop")
	ut(CC.money(Save.d.cash), 80, 12, 13, Color("#ffd166"))
	btn("back", "‹ Zurück", 380, 8, 84, 18, false)
	for i in SHOPTABS.size():
		btn("tab%d" % i, SHOPTABS[i], 16 + i * 62, 32, 58, 18, tab == i)
	var ci := int(Save.d.char)
	var ch: Dictionary = Data.CHARS[ci]
	var cs := Save.char_save(ch.id)
	var rows := shop_rows()
	panel(16, 54, 300, 208, 0.92)
	var cash := int(Save.d.cash)
	for k in range(scroll, mini(rows.size(), scroll + 8)):
		var r: Dictionary = rows[k]
		var y := 58 + (k - scroll) * 25
		var on := ssel == k
		R(20, y, 292, 22, Color(1, 209 / 255.0, 102 / 255.0, 0.22) if on else Color(1, 1, 1, 0.04))
		rects.append({"id": k, "x": 20, "y": y, "w": 292, "h": 22})
		if tab == 0:
			ut(r.label, 26, y + 2, 9, Color.WHITE)
			bars(26, y + 14, r.base, r.up, 120)
			ut("MAX" if r.cost < 0 else CC.money(r.cost), 306, y + 6, 9, Color("#3ddc97") if r.cost < 0 else (Color("#ffd166") if cash >= r.cost else Color("#ff6b81")), "right")
		elif tab == 1:
			ut(r.label, 26, y + 2, 9, Color.WHITE)
			var catn := ""
			for c in Data.TCATS:
				if c[0] == r.tr.t: catn = c[1]
			ut(catn + ((" (" + r.tr.sub + " 2×)") if r.tr.has("sub") else "") + " · %d Pkt" % r.tr.p, 26, y + 13, 6, Color("#7cc4ff"), "left", 600)
			ut("Besitzt du" if r.owned else CC.money(r.cost), 306, y + 6, 9, Color("#3ddc97") if r.owned else (Color("#ffd166") if cash >= r.cost else Color("#ff6b81")), "right")
		else:
			ut(r.label, 26, y + 6, 9, Color.WHITE)
			ut((LD("Kapitel %d", "Chapter %d") % Story.CH[r.story].n) if r.get("story", "") != "" else "Sponsor" if r.get("sponsor", false) else ("Aktiv" if r.eq else ("Besitzt du" if r.owned else CC.money(r.cost))), 306, y + 6, 9, Color("#3ddc97") if r.eq else (Color("#7cc4ff") if r.owned else (Color("#ffd166") if cash >= r.cost else Color("#ff6b81"))), "right")
			if tab == 3:
				var b: Dictionary = r.b
				R(150, y + 9, 70, 4, CC.rgb(CC.hsv2rgb(b.h, b.s, minf(1, 0.75 * b.vm))))
				R(150, y + 8, 70, 1, Color("#2a2236"))
				R(158, y + 14, 3, 2, Color("#e8dcd0")); R(209, y + 14, 3, 2, Color("#e8dcd0"))
	if rows.size() > 8:
		btn("dn", "▼", 290, 32, 26, 18, false)
		btn("up", "▲", 262, 32, 26, 18, false)
	panel(324, 54, 140, 208, 0.92)
	var skin_prev: int = rows[ssel].i if (tab == 2 and ssel < rows.size()) else int(cs.skin)
	portrait_draw(ci, skin_prev, 354, 60, 130)
	ut(ch.name, 394, 194, 9, Color.WHITE, "center")
	btn("char", "Skater wechseln", 330, 236, 128, 20, false)
	ut(["Upgrades für diesen Skater", "Danach im Trickset zuweisen", "Outfits für diesen Skater", "Boards für alle Skater"][tab], 394, 208, 6, Color(1, 1, 1, 0.75), "center", 600)
	ut("Tippen: wählen · nochmal: kaufen" if is_touch else "←→ Tab · ↑↓ wählen · Enter kaufen", 394, 220, 6, Color(1, 1, 1, 0.6), "center", 600)


func draw_tricks() -> void:
	var ci := int(Save.d.char)
	header("Trickset · " + Data.CHARS[ci].name)
	btn("back", "‹ Zurück", 380, 8, 84, 18, false)
	for i in Data.TCATS.size():
		btn("cat%d" % i, Data.TCATS[i][1], 16 + i * 90, 32, 86, 18, tcat == i)
	var cat: String = Data.TCATS[tcat][0]
	var sl: Dictionary = Save.char_save(Data.CHARS[ci].id).slots[cat]
	var slots := t_slots()
	panel(16, 56, 250, 206, 0.92)
	if cat == "special":
		var lab := {"flip": "Flip-Taste 2×", "grab": "Grab-Taste 2×", "grind": "Grind-Taste 2×", "lip": "Lip: Grind 2×"}
		for i in slots.size():
			var k: String = slots[i]
			var y := 66 + i * 44
			var on := tslot == i
			var inv := on and tfocus == 0
			R(24, y, 234, 38, (Color("#ffd166") if tfocus == 0 else Color(1, 209 / 255.0, 102 / 255.0, 0.4)) if on else Color(1, 1, 1, 0.05))
			rects.append({"id": "s%d" % i, "x": 24, "y": y, "w": 234, "h": 38})
			ut(lab[k], 30, y + 4, 8, INK if inv else Color("#7cc4ff"), "left", 600, inv)
			var tr = Data.TRICKS.get(sl.get(k, ""), null)
			ut(tr.n if tr else "—", 30, y + 18, 11, INK if inv else Color.WHITE, "left", 700, inv)
		var sg := Data.sig_trick(Data.CHARS[ci].id)
		if not sg.is_empty():
			var have := Save.total_goals()
			var free: bool = have >= int(sg.need)
			var cond := ("  (from %d goals, now %d)" if Loc.lang == "en" else "  (ab %d Zielen, jetzt %d)") % [int(sg.need), have]
			ut(Loc.RAW + "Signature: " + Loc.T(sg.n) + (" ✓" if free else cond), 30, 234, 7, Color("#ff9ff3"), "left", 700)
		ut("Special nur bei vollem Special-Balken", 30, 246, 7, Color(1, 1, 1, 0.65), "left", 600)
	else:
		var key := {"flip": "J", "grab": "K", "grind": "L", "lip": "L"}
		for pos in 9:
			var k: String = GRID[pos]
			var i := Data.DIRS.find(k)
			var r := pos / 3
			var c := pos % 3
			var x := 24 + c * 79
			var y := 64 + r * 64
			var on := tslot == i
			var inv := on and tfocus == 0
			R(x, y, 75, 60, (Color("#ffd166") if tfocus == 0 else Color(1, 209 / 255.0, 102 / 255.0, 0.4)) if on else Color(1, 1, 1, 0.05))
			rects.append({"id": "s%d" % i, "x": x, "y": y, "w": 75, "h": 60})
			ut(Data.DIRLABEL[k] + " + " + key[cat], x + 4, y + 4, 8, INK if inv else Color("#7cc4ff"), "left", 700, inv)
			var tr = Data.TRICKS.get(sl.get(k, ""), null)
			var nm: String = tr.n if tr else "—"
			var l1 := ""
			var l2 := ""
			for w in nm.split(" "):
				if l2 == "" and tw((l1 + " " if l1 != "" else "") + w, 8) < 68:
					l1 = (l1 + " " if l1 != "" else "") + w
				else:
					l2 = (l2 + " " if l2 != "" else "") + w
			ut(l1, x + 4, y + 20, 8, INK if inv else Color.WHITE, "left", 700, inv)
			if l2 != "":
				ut(l2, x + 4, y + 31, 8, INK if inv else Color.WHITE, "left", 700, inv)
			if tr:
				ut("%d Pkt" % tr.p, x + 4, y + 46, 6, INK if inv else Color("#ffd166"), "left", 600, inv)
	panel(274, 56, 190, 206, 0.92)
	ut("Trick wählen · Enter = zuweisen" if tfocus else "Freigeschaltete Tricks", 282, 62, 7, Color("#7cc4ff"), "left", 600)
	var own := t_owned()
	var off := maxi(0, mini(tlist - 8, own.size() - 10))
	for k in range(off, mini(own.size(), off + 10)):
		var tr: Dictionary = own[k]
		var y := 76 + (k - off) * 16
		var on := tfocus == 1 and tlist == k
		R(280, y, 178, 14, Color("#ffd166") if on else Color(1, 1, 1, 0.04))
		rects.append({"id": "t%d" % k, "x": 280, "y": y, "w": 178, "h": 14})
		ut(tr.n, 284, y + 2, 8, INK if on else Color.WHITE, "left", 600, on)
		ut(str(tr.p), 454, y + 2, 8, INK if on else Color("#ffd166"), "right", 600, on)
	if own.is_empty():
		ut("Keine Tricks – im Shop kaufen", 282, 80, 8, Color("#ff6b81"), "left", 600)
	ut("Slot tippen, dann Trick 2× tippen" if is_touch else "Pfeile Slot · Enter Liste · J Kategorie · K zurück", 282, 244, 6, Color(1, 1, 1, 0.6), "left", 600)


func draw_music() -> void:
	header("Jukebox")
	btn("back", "‹ Zurück", 380, 8, 84, 18, false)
	btn("mus", "Musik: " + ("An" if Save.d.music else "Aus"), 186, 8, 100, 18, false)
	btn("next", "Nächster ▶", 290, 8, 86, 18, false)
	panel(16, 32, 448, 232, 0.92)
	# zweispaltig, damit alle Songs auf einen Bildschirm passen
	var per := 10
	for i in Data.TRACKS.size():
		var tr: Dictionary = Data.TRACKS[i]
		var colx := 0.0 if i < per else 224.0
		var y := 38 + (i % per) * 21
		var on := jsel == i
		var pl := Audio.idx == i and Audio.music.playing
		R(22 + colx, y, 212, 19, Color(1, 209 / 255.0, 102 / 255.0, 0.25) if on else Color(1, 1, 1, 0.04))
		rects.append({"id": i, "x": 22 + colx, "y": y, "w": 212, "h": 19})
		ut(Loc.RAW + ("▶ " if pl else "") + "%d. %s" % [i + 1, tr.title], 27 + colx, y + 2, 8, Color("#ffd166") if pl else Color.WHITE, "left", 700)
		ut(Loc.RAW + tr.artist + " · " + Loc.T(tr.genre), 27 + colx, y + 11, 6, Color("#7cc4ff"), "left", 600)
	ut("16 eigene Instrumentals · ca. 3 Min pro Track, 3 Sek Pause", 22, 250, 7, Color(1, 1, 1, 0.6), "left", 600)


func draw_result() -> void:
	var run: Dictionary = game.run
	var lv: SkateLevel = main.level
	var r: String = game.rule
	var title := {"combo": "COMBO-JAGD VORBEI", "race": "ZIEL!" if game.cp_idx >= game.race_cp.size() else "RENNEN ABGEBROCHEN", "graffiti": "GRAFFITI VORBEI"}
	ut(title.get(r, "SESSION VORBEI"), 24, 16, 20, Color("#ffd166"))
	var main_txt := CC.fmt(run.score) + " Punkte"
	if r == "combo": main_txt = "Beste Combo: " + CC.fmt(game.final_score)
	elif r == "race": main_txt = ("Zeit: " + Modes.fmt_time(game.race_ms)) if game.final_score > 0 else "%d/%d Checkpoints" % [game.cp_idx, game.race_cp.size()]
	elif r == "graffiti": main_txt = CC.fmt(run.score) + " Punkte · %d Tags" % game.tags.size()
	ut(main_txt, 24, 44, 14, Color.WHITE)
	var best := int(Save.d.best.get(game.board, 0)) if game.board != "" else 0
	ut("Neuer Rekord!" if run.new_best else ("Rekord: " + score_txt(best, r) if game.board != "" else "Free Skate"), 24, 64, 9, Color("#7cc4ff") if run.new_best else Color(1, 1, 1, 0.8), "left", 600)
	ut("Beste Combo: " + CC.fmt(run.best_combo), 24, 78, 9, Color("#ffd166"), "left", 600)
	ut("Verdient: " + CC.money(run.cash) + "  ·  Konto: " + CC.money(Save.d.cash), 24, 90, 9, Color("#ffd166"), "left", 600)
	var pr: Dictionary = run.get("prog", {})
	if not pr.is_empty():
		ut("+%d XP · Level %d" % [pr.xp, Prog.level()], 24, 103, 8, Color("#7cf3ff"), "left", 600)
		xp_bar(110, 106, 64)
	if game.post_state != "":
		ut(game.post_state, 196, 160 if game.mode != "career" else 252, 7, Color("#bdf5d8"), "left", 600)
	for i in RESULT.size():
		var rl: String = RESULT[i]
		if i == 1 and main.level and main.level.level_id == "custom":
			rl = "Community-Parks" if main.last_opts.get("park", {}).has("code") else "Park-Editor"
		btn(i, rl, 24, 118 + i * 23, 150, 20, rsel == i)
	if game.mode == "career":
		panel(196, 18, 268, 150, 0.88)
		goals_panel(206, 26, 248, lv.level_id, lv.goals, true)
		if not run.goals_new.is_empty():
			panel(196, 174, 268, 76, 0.88, Color(61 / 255.0, 220 / 255.0, 151 / 255.0, 0.6))
			ut("Neu erfüllt:", 206, 180, 9, Color("#3ddc97"))
			for i in mini(4, run.goals_new.size()):
				var g: SkateGoal = run.goals_new[i]
				ut("✓ " + g.text + "  +" + CC.money(g.cash), 206, 194 + i * 12, 7, Color.WHITE, "left", 600)
	elif game.board != "":
		panel(196, 18, 268, 140, 0.88)
		leaderboard(206, 26, 248, game.board, r, 10)
