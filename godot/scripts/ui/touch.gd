extends Control
## Touch-Steuerung: Analog-Joystick (schwebend oder fest), Trick-Knöpfe mit Wisch-Gesten,
## Manual-Knopf, Pause. Größe, Deckkraft, Seite und Joystick-Art in den Optionen einstellbar.
## Erscheint automatisch auf Touch-Geräten (oder sobald der Bildschirm berührt wird).

var main
var enabled := false
var preview := false     ## Vorschau im Optionen-Bildschirm (ohne laufendes Spiel)
var joy = null           ## {"id", "bx", "by", "x", "y"}
var ptr := {}            ## Finger-ID -> {"type", "a", "sx", "sy", "sw"}
var btns: Array = []
var pause_btn := {}
var chat_btn := {}
var R := 60.0
var home := Vector2.ZERO  ## Ruheplatz des Joysticks
var _anim := {}           ## Knopf -> Druck-Animation 0..1
var _flash := {}          ## Knopf -> Wisch-Pfeil {"dk", "t"}
var _idle := 0.0          ## Sekunden ohne Berührung (Knöpfe blenden etwas aus)

const SIZE_K := [0.84, 1.0, 1.2]
const ALPHA_K := [0.55, 0.8, 1.0]
const DIRS := ["r", "dr", "d", "dl", "l", "ul", "u", "ur"]


func _ready() -> void:
	main = get_tree().get_first_node_in_group("main")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	enabled = DisplayServer.is_touchscreen_available()


static func cfg() -> Dictionary:
	var d: Dictionary = {"size": 1, "alpha": 1, "lh": false, "joy": 0, "swipe": true, "haptic": true}
	d.merge(Save.d.get("touch", {}), true)
	return d


func _layout() -> void:
	var c := cfg()
	var w := size.x
	var h := size.y
	var m := 12.0     # Abstand zum Rand (Notch, abgerundete Ecken)
	var r: float = clampf(minf(w, h) * 0.078, 26, 50) * SIZE_K[clampi(int(c.size), 0, 2)]
	R = r * 1.45
	var cx: float = w - m - r * 3.0
	var cy: float = h - m - r * 3.0
	var o: float = r * 1.62
	btns = [
		{"a": "ollie", "x": cx, "y": cy + o, "r": r * 1.15, "label": "OLLIE", "icon": "▲", "col": Color8(124, 243, 255)},
		{"a": "flip", "x": cx - o, "y": cy, "r": r, "label": "FLIP", "icon": "♦", "col": Color8(255, 107, 129)},
		{"a": "grab", "x": cx, "y": cy - o, "r": r, "label": "GRAB", "icon": "✦", "col": Color8(255, 209, 102)},
		{"a": "grind", "x": cx + o, "y": cy, "r": r, "label": "GRIND", "icon": "⚡", "col": Color8(61, 220, 151)},
		{"a": "manual", "x": cx - o * 1.95, "y": cy + o * 1.05, "r": r * 0.76, "label": "MANUAL", "icon": "", "col": Color8(201, 167, 255)},
		{"a": "spinl", "x": cx - o * 1.3, "y": cy - o * 1.2, "r": r * 0.72, "label": "", "icon": "⟲", "col": Color8(255, 160, 90)},
		{"a": "spinr", "x": cx + o * 1.3, "y": cy - o * 1.2, "r": r * 0.72, "label": "", "icon": "⟳", "col": Color8(255, 160, 90)},
	]
	home = Vector2(m + R * 1.25, h - m - R * 1.25)
	if c.lh:
		for b in btns:
			b.x = w - b.x
		home.x = w - home.x
	pause_btn = {"x": (w - 26) if not c.lh else 26.0, "y": 26, "r": 18.0}
	chat_btn = {"x": (w - 70) if not c.lh else 70.0, "y": 26, "r": 18.0}


func game_active() -> bool:
	return main.state == "play" and not main.game.paused


func _hit(x: float, y: float, lenient: float):
	var best = null
	var bd := 1e9
	for b in btns:
		var d := Vector2(x - b.x, y - b.y).length()
		if d < b.r * lenient and d < bd:
			bd = d
			best = b
	return best


func _in_joy_zone(p: Vector2) -> bool:
	return (p.x > size.x * 0.45) if cfg().lh else (p.x < size.x * 0.55)


func _haptic(ms: int) -> void:
	if cfg().haptic and Save.d.get("vib", true):
		Input.vibrate_handheld(ms)


func _input(e: InputEvent) -> void:
	if not (e is InputEventScreenTouch or e is InputEventScreenDrag):
		return
	if not enabled:
		enabled = true
		get_tree().get_first_node_in_group("main").ui.is_touch = true
	Audio.kick()
	_idle = 0.0
	if not game_active():
		if e is InputEventScreenTouch and not e.pressed:
			_end(e.index)
		return
	_layout()
	var p: Vector2 = e.position
	if e is InputEventScreenTouch:
		if e.pressed:
			if Vector2(p.x - pause_btn.x, p.y - pause_btn.y).length() < pause_btn.r * 1.4:
				Ctl.events.append({"a": "pause", "d": true})
			elif Adv.game != null and (p.x > size.x - 200 if not cfg().lh else p.x < 200) and p.y < 140 and Adv.near_npc == null:
				var u = get_tree().get_first_node_in_group("main").ui
				u.advui.big_map = not u.advui.big_map
			elif Adv.near_npc != null and Adv.dialog.is_empty() and Vector2(p.x - chat_btn.x, p.y - (chat_btn.y + 44)).length() < chat_btn.r * 1.4:
				Ctl.events.append({"a": "talk", "d": true})
			elif MP.active() and Vector2(p.x - chat_btn.x, p.y - chat_btn.y).length() < chat_btn.r * 1.3:
				Ctl.events.append({"a": "chat", "d": true})
			else:
				var b = _hit(p.x, p.y, 1.25)
				if b:
					ptr[e.index] = {"type": "btn", "a": b.a, "sx": p.x, "sy": p.y, "sw": false}
					_press(b.a)
				elif _in_joy_zone(p) and joy == null:
					if cfg().joy == 1:
						joy = {"id": e.index, "bx": home.x, "by": home.y, "x": p.x, "y": p.y}
					else:
						joy = {"id": e.index, "bx": p.x, "by": p.y, "x": p.x, "y": p.y}
					ptr[e.index] = {"type": "joy"}
					_upd_joy()
		else:
			_end(e.index)
		get_viewport().set_input_as_handled()
	elif e is InputEventScreenDrag:
		var q = ptr.get(e.index, null)
		if q == null:
			return
		if q.type == "joy" and joy != null:
			joy.x = p.x
			joy.y = p.y
			_upd_joy()
		elif q.type == "btn":
			var d := Vector2(p.x - q.sx, p.y - q.sy)
			if q.a in ["flip", "grab"] and cfg().swipe:
				# Wisch-Geste: Richtung des Wischens = Trick-Richtung
				if not q.sw and d.length() > R * 0.32:
					var dk: String = DIRS[posmod(int(round(d.angle() / (PI / 4))), 8)]
					Ctl.swipe(dk)
					q.sw = true
					_flash[q.a] = {"dk": dk, "t": 0.4}
					_haptic(8)
			else:
				# vom Ollie-Knopf auf einen Trick-Knopf rutschen
				var b = _hit(p.x, p.y, 1.4)
				if b and b.a != q.a and not (b.a in ["manual", "spinl", "spinr"]):
					_release(q.a)
					q.a = b.a
					q.sx = p.x; q.sy = p.y; q.sw = false
					_press(b.a)
		get_viewport().set_input_as_handled()


func _press(a: String) -> void:
	_anim[a] = 1.0
	_haptic(10)
	if a == "manual":
		# Manual = kurz hoch, dann runter (wie auf der Tastatur)
		if Ctl.held.get("down", false):
			Ctl.release("down")
		Ctl.press("up"); Ctl.release("up")
		Ctl.press("down"); Ctl.release("down")
		if Ctl.ana_on:
			Ctl.set_digital()
		return
	Ctl.press(a)


func _release(a: String) -> void:
	if a != "manual":
		Ctl.release(a)


func _end(idx: int) -> void:
	var q = ptr.get(idx, null)
	if q == null:
		return
	if q.type == "joy":
		joy = null
		Ctl.ana_on = false
		Ctl.ana = Vector2.ZERO
		Ctl.ana_src = ""
		Ctl.set_digital()
	else:
		_release(q.a)
	ptr.erase(idx)


func release_all() -> void:
	for k in ptr.keys():
		if ptr[k].type == "btn":
			_release(ptr[k].a)
	ptr.clear()
	joy = null
	if Ctl.ana_src == "touch" or Ctl.ana_src == "":
		Ctl.ana_on = false
		Ctl.ana = Vector2.ZERO


func _upd_joy() -> void:
	var dx: float = joy.x - joy.bx
	var dy: float = joy.y - joy.by
	var l := Vector2(dx, dy).length()
	if l > R:
		if cfg().joy == 0:
			# schwebend: Basis wandert mit dem Finger mit
			joy.bx = joy.x - dx / l * R
			joy.by = joy.y - dy / l * R
			dx = joy.x - joy.bx
			dy = joy.y - joy.by
		else:
			dx = dx / l * R
			dy = dy / l * R
	# kleine Totzone in der Mitte, danach linear
	var v := Vector2(dx / R, dy / R)
	var vl := v.length()
	v = Vector2.ZERO if vl < 0.12 else v / vl * minf(1.0, (vl - 0.12) / 0.88)
	Ctl.ana = v
	Ctl.ana_on = true
	Ctl.ana_src = "touch"
	Ctl.last_dev = "touch"
	Ctl.set_digital()


func _process(d: float) -> void:
	_idle += d
	for k in _anim.keys():
		_anim[k] = maxf(0, _anim[k] - d * 5)
	for k in _flash.keys():
		_flash[k].t -= d
		if _flash[k].t <= 0:
			_flash.erase(k)
	queue_redraw()


func _draw() -> void:
	if not preview and (not enabled or not game_active()):
		return
	_layout()
	var c := cfg()
	var ak: float = ALPHA_K[clampi(int(c.alpha), 0, 2)]
	if not preview and ptr.is_empty() and _idle > 4.0:
		ak *= 0.7
	var f := Art.font_bold
	var now := Time.get_ticks_msec()
	var g = main.game if main else null
	var playing: bool = not preview and g != null and g.active
	var ink := Color(16 / 255.0, 14 / 255.0, 36 / 255.0)
	# Pause
	draw_circle(Vector2(pause_btn.x, pause_btn.y), pause_btn.r, Color(ink, 0.55 * ak + 0.1))
	draw_rect(Rect2(pause_btn.x - 5, pause_btn.y - 6, 3, 12), Color(1, 1, 1, 0.85))
	draw_rect(Rect2(pause_btn.x + 2, pause_btn.y - 6, 3, 12), Color(1, 1, 1, 0.85))
	# Reden (Adventure)
	if not preview and Adv.near_npc != null and Adv.dialog.is_empty():
		var tb := Vector2(chat_btn.x, chat_btn.y + 44)
		draw_circle(tb, chat_btn.r, Color(0.49, 0.95, 1, 0.75))
		draw_string(f, tb + Vector2(-13, 4), Loc.T("REDEN"), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#1d1430"))
	# Chat
	if not preview and MP.active():
		var cb := Vector2(chat_btn.x, chat_btn.y)
		draw_circle(cb, chat_btn.r, Color(ink, 0.55))
		draw_rect(Rect2(cb.x - 8, cb.y - 6, 16, 10), Color(1, 1, 1, 0.85))
		draw_colored_polygon(PackedVector2Array([cb + Vector2(-5, 4), cb + Vector2(-1, 4), cb + Vector2(-6, 9)]), Color(1, 1, 1, 0.85))
	# Joystick
	var jb := Vector2(joy.bx, joy.by) if joy != null else home
	var jk := Vector2(joy.x, joy.y) if joy != null else home
	if joy != null and c.joy == 1:
		var dv := jk - jb
		if dv.length() > R:
			jk = jb + dv.normalized() * R
	draw_circle(jb, R, Color(ink, (0.32 if joy != null else 0.2) * ak))
	draw_arc(jb, R, 0, TAU, 48, Color(1, 1, 1, (0.4 if joy != null else 0.22) * ak), 2.0)
	# 8 Richtungs-Marken, aktive Richtung leuchtet
	var dk: String = Ctl.dir_key() if joy != null else ""
	for i in 8:
		var an := i * PI / 4
		var on: bool = dk != "" and DIRS[i] == dk
		var pnt := jb + Vector2(cos(an), sin(an)) * (R - 7)
		var tip := jb + Vector2(cos(an), sin(an)) * (R - 2)
		var sd := Vector2(cos(an + PI / 2), sin(an + PI / 2)) * (4 if i % 2 == 0 else 3)
		draw_colored_polygon(PackedVector2Array([tip, pnt + sd, pnt - sd]), Color(1, 0.82, 0.4, 0.95) if on else Color(1, 1, 1, 0.25 * ak))
	draw_circle(jk, R * 0.44, Color(1, 1, 1, (0.5 if joy != null else 0.18) * ak))
	draw_arc(jk, R * 0.44, 0, TAU, 32, Color(1, 1, 1, 0.6 * ak), 1.5)
	if preview:
		_label(f, "LENKEN", jb + Vector2(0, R + 12), 9, Color(1, 1, 1, 0.8))
	# Knöpfe
	var spec: bool = playing and g.special_on
	for b in btns:
		var down: bool = Ctl.held.get(b.a, false) or _anim.get(b.a, 0.0) > 0.6
		var an: float = _anim.get(b.a, 0.0)
		var col: Color = b.col
		var rr: float = b.r * (1.0 - 0.08 * an)
		var ctr := Vector2(b.x, b.y)
		# Schatten
		draw_circle(ctr + Vector2(0, 3), rr, Color(0, 0, 0, 0.22 * ak))
		draw_circle(ctr, rr, Color(ink, 0.45 * ak))
		draw_circle(ctr, rr, Color(col, (0.55 if down else 0.2) * ak))
		# Glanz oben
		draw_arc(ctr, rr - 3, PI * 1.15, PI * 1.85, 16, Color(1, 1, 1, 0.22 * ak), 2.0)
		draw_arc(ctr, rr, 0, TAU, 48, Color(col, (1.0 if down else 0.75) * ak), 2.5)
		# Hinweise: Rail in Reichweite → Grind pulsiert, Ollie lädt auf, Special leuchtet golden
		if b.a == "grind" and playing and now - int(g.rail_hint_ms) < 180:
			var pu := 0.5 + 0.5 * sin(now / 60.0)
			draw_arc(ctr, rr + 4 + pu * 3, 0, TAU, 48, Color(col, 0.9), 3.0)
		if b.a == "ollie" and playing and Ctl.held.get("ollie", false) and g.p.charge > 0:
			draw_arc(ctr, rr + 5, -PI / 2, -PI / 2 + TAU * float(g.p.charge), 40, Color(1, 1, 1, 0.95), 3.0)
		if spec and b.a in ["flip", "grab"]:
			var pu2 := 0.5 + 0.5 * sin(now / 90.0)
			draw_arc(ctr, rr + 3 + pu2 * 2, 0, TAU, 48, Color("#ffd166"), 2.5)
		# Symbol + Beschriftung
		var fs := int(b.r * (0.34 if b.a == "manual" else 0.36))
		if b.label == "":
			_label(f, b.icon, ctr + Vector2(0, -1), int(b.r * 0.7), Color(1, 1, 1, (1.0 if down else 0.85) * minf(1, ak + 0.2)))
		elif b.icon != "":
			_label(f, b.icon, ctr + Vector2(0, -fs * 0.25), int(b.r * 0.5), Color(1, 1, 1, (1.0 if down else 0.85) * minf(1, ak + 0.2)))
			_label(f, b.label, ctr + Vector2(0, b.r * 0.5), fs, Color(1, 1, 1, (0.95 if down else 0.75) * minf(1, ak + 0.2)))
		else:
			_label(f, b.label, ctr + Vector2(0, fs * 0.35), fs, Color(1, 1, 1, (0.95 if down else 0.8) * minf(1, ak + 0.2)))
		# Wisch-Pfeil nach einer Wisch-Geste
		if _flash.has(b.a):
			var fl: Dictionary = _flash[b.a]
			var i2 := DIRS.find(fl.dk)
			var a2 := i2 * PI / 4
			var dv2 := Vector2(cos(a2), sin(a2))
			var al := clampf(fl.t / 0.4, 0, 1)
			draw_line(ctr + dv2 * rr * 0.3, ctr + dv2 * (rr + 10), Color(col, al), 3.0)
			var tp := ctr + dv2 * (rr + 14)
			var sd2 := Vector2(-dv2.y, dv2.x) * 5
			draw_colored_polygon(PackedVector2Array([tp, tp - dv2 * 7 + sd2, tp - dv2 * 7 - sd2]), Color(col, al))
	if preview:
		_label(f, "Auf FLIP/GRAB wischen = Trick mit Richtung" if c.swipe else "Richtung mit dem Joystick halten", Vector2(size.x / 2, size.y - 10), 9, Color(1, 1, 1, 0.75))


func _label(f: Font, t: String, at: Vector2, fs: int, col: Color) -> void:
	var txt := Loc.T(t)
	var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(f, Vector2(at.x - w / 2, at.y + fs * 0.35), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
