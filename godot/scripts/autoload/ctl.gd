extends Node
## Eingabe: Tastatur, Gamepad und Touch landen hier als gedrückte Aktionen + Ereignis-Warteschlange.

const ACTS := ["left", "right", "up", "down", "ollie", "flip", "grab", "grind", "spinl", "spinr"]
const UI_ACTS := ["ok", "pause", "back", "mute", "restart"]

var held := {}
var typing := false   ## Chat-Eingabe offen → Spieltasten ignorieren
var events: Array = []
## Analoger Stick (Touch-Joystick oder Gamepad)
var ana := Vector2.ZERO
var ana_on := false
var ana_src := ""


var last_dev := "key"   ## key / pad / touch – für passende Tasten-Symbole
const REMAP := ["left", "right", "up", "down", "ollie", "flip", "grab", "grind", "spinl", "spinr", "pause"]
const PAD_NAMES := {0: "A", 1: "B", 2: "X", 3: "Y", 4: "Back", 6: "Start", 7: "L3", 8: "R3", 9: "LB", 10: "RB", 11: "↑", 12: "↓", 13: "←", 14: "→"}
const PAD_PS := {0: "✕", 1: "○", 2: "□", 3: "△", 4: "Share", 6: "Options", 7: "L3", 8: "R3", 9: "L1", 10: "R1", 11: "↑", 12: "↓", 13: "←", 14: "→"}
const PAD_NIN := {0: "B", 1: "A", 2: "Y", 3: "X", 4: "−", 6: "+", 7: "L-Stick", 8: "R-Stick", 9: "L", 10: "R", 11: "↑", 12: "↓", 13: "←", 14: "→"}


## Knopf-Beschriftung passend zum angeschlossenen Controller (Xbox, PlayStation, Nintendo)
func pad_names() -> Dictionary:
	var pads := Input.get_connected_joypads()
	if pads.is_empty():
		return PAD_NAMES
	var n := Input.get_joy_name(pads[0]).to_lower()
	if n.contains("ps3") or n.contains("ps4") or n.contains("ps5") or n.contains("dualsense") or n.contains("dualshock") or n.contains("sony") or n.contains("playstation"):
		return PAD_PS
	if n.contains("nintendo") or n.contains("switch") or n.contains("pro controller") or n.contains("joy-con"):
		return PAD_NIN
	return PAD_NAMES


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in ACTS:
		held[a] = false
	apply_keys()


## Gespeicherte Belegung anwenden (ersetzt jeweils die erste Taste / den ersten Knopf einer Aktion)
func apply_keys() -> void:
	InputMap.load_from_project_settings()
	var ks: Dictionary = Save.d.get("keys", {})
	for a in ks:
		if not InputMap.has_action(a):
			continue
		var e: Dictionary = ks[a]
		if e.has("k"):
			_replace(a, true, int(e.k))
		if e.has("j"):
			_replace(a, false, int(e.j))


func _replace(a: String, key: bool, code: int) -> void:
	for ev in InputMap.action_get_events(a):
		if (key and ev is InputEventKey) or (not key and ev is InputEventJoypadButton):
			InputMap.action_erase_event(a, ev)
			break
	if key:
		var k := InputEventKey.new()
		k.physical_keycode = code
		InputMap.action_add_event(a, k)
	else:
		var j := InputEventJoypadButton.new()
		j.button_index = code
		InputMap.action_add_event(a, j)


func bind(a: String, ev: InputEvent) -> void:
	var ks: Dictionary = Save.d.get("keys", {})
	var e: Dictionary = ks.get(a, {})
	if ev is InputEventKey:
		e.k = int(ev.physical_keycode if ev.physical_keycode != 0 else ev.keycode)
	elif ev is InputEventJoypadButton:
		e.j = int(ev.button_index)
	ks[a] = e
	Save.d.keys = ks
	Save.persist()
	apply_keys()


func reset_keys() -> void:
	Save.d.keys = {}
	Save.persist()
	apply_keys()


## Name der Taste bzw. des Knopfs für eine Aktion (pad = Gamepad-Symbol)
func key_name(a: String, pad := false) -> String:
	if not InputMap.has_action(a):
		return "?"
	for ev in InputMap.action_get_events(a):
		if pad and ev is InputEventJoypadButton:
			return pad_names().get(ev.button_index, "B%d" % ev.button_index)
		if not pad and ev is InputEventKey:
			var kc: int = ev.physical_keycode if ev.physical_keycode != 0 else ev.keycode
			var use_phys: bool = ev.physical_keycode != 0 and not OS.has_feature("web") and DisplayServer.get_name() != "headless"
			var s := OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(kc) if use_phys else kc)
			return {"Space": "Leertaste", "Escape": "Esc", "Enter": "Enter", "Left": "←", "Right": "→", "Up": "↑", "Down": "↓"}.get(s, s) if Loc.lang == "de" else {"Left": "←", "Right": "→", "Up": "↑", "Down": "↓"}.get(s, s)
	return "—"


## Taste für die gerade benutzte Eingabe (Tastatur oder Gamepad)
func hint(a: String) -> String:
	if last_dev == "touch":
		return {"ollie": "OLLIE", "flip": "FLIP", "grab": "GRAB", "grind": "GRIND", "spinl": "⟲", "spinr": "⟳", "left": "←", "right": "→", "up": "↑", "down": "↓"}.get(a, a)
	return key_name(a, last_dev == "pad")


func rumble(weak: float, strong: float, dur: float) -> void:
	if not Save.d.get("vib", true):
		return
	if Input.get_connected_joypads().size() > 0:
		Input.start_joy_vibration(0, weak, strong, dur)
	elif last_dev == "touch" and strong >= 0.6:
		Input.vibrate_handheld(int(dur * 1000))


func press(a: String) -> void:
	if held.get(a, false):
		return
	held[a] = true
	events.append({"a": a, "d": true})


func release(a: String) -> void:
	if not held.get(a, false):
		return
	held[a] = false
	events.append({"a": a, "d": false})


func release_all() -> void:
	for a in ACTS:
		release(a)
	ana_on = false
	ana = Vector2.ZERO


func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch or e is InputEventScreenDrag or e is InputEventMouse:
		return
	if typing:
		return
	if e is InputEventKey or e is InputEventJoypadButton:
		last_dev = "pad" if e is InputEventJoypadButton else "key"
		Audio.kick()
		for a in ACTS:
			if e.is_action_pressed(a, false, true):
				press(a)
			elif e.is_action_released(a, true):
				release(a)
		for a in UI_ACTS:
			if e.is_action_pressed(a, false, true):
				events.append({"a": a, "d": true})


var _trig := {"spinl": false, "spinr": false}


func _process(_d: float) -> void:
	# Schultertasten-Trigger (L2/R2) drehen ebenfalls
	if Input.get_connected_joypads().size() > 0:
		for a in ["spinl", "spinr"]:
			var tv := Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT if a == "spinl" else JOY_AXIS_TRIGGER_RIGHT)
			var on: bool = tv > (0.35 if _trig[a] else 0.55)
			if on != _trig[a]:
				_trig[a] = on
				last_dev = "pad"
				if on: press(a)
				else: release(a)
	# Linker Stick am Gamepad
	var v := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)) if Input.get_connected_joypads().size() > 0 else Vector2.ZERO
	if v.length() > 0.25:
		ana = v.limit_length(1.0)
		ana_on = true
		ana_src = "pad"
		last_dev = "pad"
		set_digital()
	elif ana_src == "pad":
		ana_on = false
		ana = Vector2.ZERO
		ana_src = ""
		set_digital()


## Analoge Richtung in digitale Tasten umsetzen (mit Hysterese)
func set_digital() -> void:
	var dz := func(cur: bool, val: float) -> bool: return val > (0.3 if cur else 0.42)
	var r: bool = ana_on and dz.call(held.right, ana.x)
	var l: bool = ana_on and dz.call(held.left, -ana.x)
	var dn: bool = ana_on and dz.call(held.down, ana.y)
	var u: bool = ana_on and dz.call(held.up, -ana.y)
	if r: press("right")
	else: release("right")
	if l: press("left")
	else: release("left")
	if dn: press("down")
	else: release("down")
	if u: press("up")
	else: release("up")


func dir_vec() -> Vector2:
	if ana_on:
		var l := ana.length()
		return ana / l if l > 0.22 else Vector2.ZERO
	var h := (1.0 if held.right else 0.0) - (1.0 if held.left else 0.0)
	var v := (1.0 if held.down else 0.0) - (1.0 if held.up else 0.0)
	var vv := Vector2(h, v)
	return vv.normalized() if vv.length() > 0 else Vector2.ZERO


## Wisch-Geste auf einem Trick-Knopf (Touch): gilt kurz als Trick-Richtung
var swipe_dk := ""
var swipe_ms := -100000


func swipe(dk: String) -> void:
	swipe_dk = dk
	swipe_ms = Time.get_ticks_msec()


func swipe_fresh() -> bool:
	return swipe_dk != "" and Time.get_ticks_msec() - swipe_ms < 300


func dir_key() -> String:
	if swipe_fresh():
		return swipe_dk
	var h := (1 if held.right else 0) - (1 if held.left else 0)
	var v := (1 if held.down else 0) - (1 if held.up else 0)
	return ("u" if v < 0 else ("d" if v > 0 else "")) + ("l" if h < 0 else ("r" if h > 0 else ""))
