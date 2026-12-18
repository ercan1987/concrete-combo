extends Node
## Eingabe: Tastatur, Gamepad und Touch landen hier als gedrückte Aktionen + Ereignis-Warteschlange.

const ACTS := ["left", "right", "up", "down", "ollie", "flip", "grab", "grind"]
const UI_ACTS := ["ok", "pause", "back", "mute", "restart"]

var held := {}
var typing := false   ## Chat-Eingabe offen → Spieltasten ignorieren
var events: Array = []
## Analoger Stick (Touch-Joystick oder Gamepad)
var ana := Vector2.ZERO
var ana_on := false
var ana_src := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in ACTS:
		held[a] = false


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
		Audio.kick()
		for a in ACTS:
			if e.is_action_pressed(a, false, true):
				press(a)
			elif e.is_action_released(a, true):
				release(a)
		for a in UI_ACTS:
			if e.is_action_pressed(a, false, true):
				events.append({"a": a, "d": true})


func _process(_d: float) -> void:
	# Linker Stick am Gamepad
	var v := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)) if Input.get_connected_joypads().size() > 0 else Vector2.ZERO
	if v.length() > 0.25:
		ana = v.limit_length(1.0)
		ana_on = true
		ana_src = "pad"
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


func dir_key() -> String:
	var h := (1 if held.right else 0) - (1 if held.left else 0)
	var v := (1 if held.down else 0) - (1 if held.up else 0)
	return ("u" if v < 0 else ("d" if v > 0 else "")) + ("l" if h < 0 else ("r" if h > 0 else ""))
