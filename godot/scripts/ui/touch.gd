extends Control
## Touch-Steuerung: schwebender Analog-Joystick links, gleitende Trick-Buttons rechts, Pause-Knopf.
## Erscheint automatisch auf Touch-Geräten (oder sobald der Bildschirm berührt wird).

var main
var enabled := false
var joy = null          ## {"id", "bx", "by", "x", "y"}
var ptr := {}           ## Finger-ID -> {"type", "a"}
var btns: Array = []
var pause_btn := {}
var chat_btn := {}
var R := 60.0


func _ready() -> void:
	main = get_tree().get_first_node_in_group("main")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	enabled = DisplayServer.is_touchscreen_available()


func _layout() -> void:
	var w := size.x
	var h := size.y
	var r := clampf(minf(w, h) * 0.078, 26, 50)
	R = r * 1.5
	var cx := w - r * 3.1
	var cy := h - r * 3.1
	var o := r * 1.6
	btns = [
		{"a": "ollie", "x": cx, "y": cy + o, "r": r * 1.1, "label": "OLLIE", "col": Color8(124, 243, 255)},
		{"a": "flip", "x": cx - o, "y": cy, "r": r, "label": "FLIP", "col": Color8(255, 107, 129)},
		{"a": "grab", "x": cx, "y": cy - o, "r": r, "label": "GRAB", "col": Color8(255, 209, 102)},
		{"a": "grind", "x": cx + o, "y": cy, "r": r, "label": "GRIND", "col": Color8(61, 220, 151)},
	]
	pause_btn = {"x": w - 26, "y": 26, "r": 18.0}
	chat_btn = {"x": w - 70, "y": 26, "r": 18.0}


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


func _input(e: InputEvent) -> void:
	if not (e is InputEventScreenTouch or e is InputEventScreenDrag):
		return
	if not enabled:
		enabled = true
		get_tree().get_first_node_in_group("main").ui.is_touch = true
	Audio.kick()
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
			elif Adv.game != null and p.x > size.x - 200 and p.y < 140 and Adv.near_npc == null:
				var u = get_tree().get_first_node_in_group("main").ui
				u.advui.big_map = not u.advui.big_map
			elif Adv.near_npc != null and Adv.dialog.is_empty() and Vector2(p.x - chat_btn.x, p.y - (chat_btn.y + 44)).length() < chat_btn.r * 1.4:
				Ctl.events.append({"a": "talk", "d": true})
			elif MP.active() and Vector2(p.x - chat_btn.x, p.y - chat_btn.y).length() < chat_btn.r * 1.3:
				Ctl.events.append({"a": "chat", "d": true})
			else:
				var b = _hit(p.x, p.y, 1.25)
				if b:
					ptr[e.index] = {"type": "btn", "a": b.a}
					Ctl.press(b.a)
				elif p.x < size.x * 0.55 and joy == null:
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
			var b = _hit(p.x, p.y, 1.4)
			if b and b.a != q.a:
				Ctl.release(q.a)
				q.a = b.a
				Ctl.press(b.a)
		get_viewport().set_input_as_handled()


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
		Ctl.release(q.a)
	ptr.erase(idx)


func release_all() -> void:
	for k in ptr.keys():
		if ptr[k].type == "btn":
			Ctl.release(ptr[k].a)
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
		joy.bx = joy.x - dx / l * R
		joy.by = joy.y - dy / l * R
		dx = joy.x - joy.bx
		dy = joy.y - joy.by
	Ctl.ana = Vector2(dx / R, dy / R)
	Ctl.ana_on = true
	Ctl.ana_src = "touch"
	Ctl.last_dev = "touch"
	Ctl.set_digital()


func _process(_d: float) -> void:
	queue_redraw()


func _draw() -> void:
	if not enabled or not game_active():
		return
	_layout()
	var f := Art.font_bold
	# Pause
	draw_circle(Vector2(pause_btn.x, pause_btn.y), pause_btn.r, Color(16 / 255.0, 14 / 255.0, 36 / 255.0, 0.55))
	draw_rect(Rect2(pause_btn.x - 5, pause_btn.y - 6, 3, 12), Color(1, 1, 1, 0.85))
	draw_rect(Rect2(pause_btn.x + 2, pause_btn.y - 6, 3, 12), Color(1, 1, 1, 0.85))
	# Reden (Adventure)
	if Adv.near_npc != null and Adv.dialog.is_empty():
		var tb := Vector2(chat_btn.x, chat_btn.y + 44)
		draw_circle(tb, chat_btn.r, Color(0.49, 0.95, 1, 0.75))
		var f2 := Art.font_bold
		draw_string(f2, tb + Vector2(-13, 4), Loc.T("REDEN"), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#1d1430"))
	# Chat
	if MP.active():
		var cb := Vector2(chat_btn.x, chat_btn.y)
		draw_circle(cb, chat_btn.r, Color(16 / 255.0, 14 / 255.0, 36 / 255.0, 0.55))
		draw_rect(Rect2(cb.x - 8, cb.y - 6, 16, 10), Color(1, 1, 1, 0.85))
		draw_colored_polygon(PackedVector2Array([cb + Vector2(-5, 4), cb + Vector2(-1, 4), cb + Vector2(-6, 9)]), Color(1, 1, 1, 0.85))
	# Joystick
	if joy != null:
		draw_circle(Vector2(joy.bx, joy.by), R, Color(1, 1, 1, 0.08))
		draw_arc(Vector2(joy.bx, joy.by), R, 0, TAU, 40, Color(1, 1, 1, 0.3), 2.0)
		draw_circle(Vector2(joy.x, joy.y), R * 0.42, Color(1, 1, 1, 0.35))
	else:
		var hx := R * 1.6
		var hy := size.y - R * 1.6
		draw_arc(Vector2(hx, hy), R, 0, TAU, 40, Color(1, 1, 1, 0.14), 2.0)
		draw_circle(Vector2(hx, hy), R * 0.42, Color(1, 1, 1, 0.12))
	# Buttons
	for b in btns:
		var down: bool = Ctl.held.get(b.a, false)
		var c: Color = b.col
		draw_circle(Vector2(b.x, b.y), b.r, Color(c, 0.45 if down else 0.18))
		draw_arc(Vector2(b.x, b.y), b.r, 0, TAU, 40, Color(c, 0.9 if down else 0.6), 2.0)
		var fs := int(b.r * 0.42)
		var w := f.get_string_size(b.label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(f, Vector2(b.x - w / 2, b.y + fs * 0.35), b.label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, 0.95 if down else 0.8))
