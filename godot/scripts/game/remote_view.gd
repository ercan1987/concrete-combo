extends Node2D
## Ein Online-Mitspieler: echte Figur mit Outfit und Board, Namensschild, Chat-Blase und Combo-Anzeige.

var id := ""
var game
var canvas: RigCanvas
var _key := ""
var _d := {}


func _ready() -> void:
	canvas = RigCanvas.new()
	add_child(canvas)


func _process(dt: float) -> void:
	var pe: Dictionary = MP.peers.get(id, {})
	if pe.is_empty():
		visible = false
		return
	var key := "%d-%s-%d" % [pe.c, pe.get("lk", ""), pe.b]
	if key != _key:
		canvas.rig = SkaterRig.new()
		canvas.rig.setup(mini(int(pe.c), 4), 0, int(pe.b))
		var lk := Look.lesen(str(pe.get("lk", "")))
		if not lk.is_empty():
			canvas.rig.look = lk
		_key = key
	_d = MP.peer_state(id)
	if _d.is_empty():
		visible = false
		return
	visible = true
	position = Vector2(_d.x, _d.y)
	canvas.rig.show_board = _d.st != "bail"
	canvas.rig.update(dt, _d)
	canvas.world_origin = Vector3(_d.x, _d.y, _d.z)
	canvas.rig.update_hair(dt, canvas.world_origin)
	canvas.redraw()
	if pe.has("combo"):
		pe.combo.t -= dt
		if pe.combo.t <= 0:
			pe.erase("combo")
	queue_redraw()


func _draw() -> void:
	if _d.is_empty():
		return
	var pe: Dictionary = MP.peers.get(id, {})
	var sy: float = round(-_d.z)
	var gz := 0.0
	if game and game.geo:
		var g = game.geo.ground_at(_d.x, _d.y)
		gz = 0.0 if g.h >= CC.WALL else g.h
	Pix.pell(self, 0, round(-gz), maxi(4, int(9 - (_d.z - gz) / 14.0)), 3, Color(18 / 255.0, 10 / 255.0, 42 / 255.0, 0.35))
	draw_texture(canvas.get_texture(), Vector2(0, sy) - RigCanvas.ORIGIN, Color(1, 1, 1, 0.55 if _d.get("stale", false) else 1.0))
	var f := Art.font_semi
	var nm: String = pe.get("n", "")
	var w := f.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x
	var ty := sy - (74.0 if canvas.sprites_on() else 60.0)
	draw_rect(Rect2(-w / 2 - 3, ty - 7, w + 6, 10), Color(0.05, 0.04, 0.12, 0.6))
	draw_string(f, Vector2(-w / 2, ty + 1), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#7cf3ff"))
	# letzte Chat-Nachricht als Blase
	for i in range(MP.chat_log.size() - 1, maxi(-1, MP.chat_log.size() - 8), -1):
		var e: Dictionary = MP.chat_log[i]
		if e.get("id", "") == id and MP.now - float(e.t) < 6.0:
			var txt: String = e.m if e.m.length() <= 28 else e.m.left(26) + "…"
			var bw := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x
			var by := ty - 16
			draw_rect(Rect2(-bw / 2 - 4, by - 8, bw + 8, 12), Color(1, 1, 1, 0.92))
			draw_colored_polygon(PackedVector2Array([Vector2(-3, by + 4), Vector2(3, by + 4), Vector2(0, by + 8)]), Color(1, 1, 1, 0.92))
			draw_string(f, Vector2(-bw / 2, by + 1), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#1d1430"))
			break
	if pe.has("combo"):
		var c: Dictionary = pe.combo
		var a := clampf(c.t, 0, 1)
		var ct := "+" + CC.fmt(c.pts)
		var cw := Art.font_bold.get_string_size(ct, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
		var cy: float = ty - 30 - (2.5 - float(c.t)) * 8
		draw_string_outline(Art.font_bold, Vector2(-cw / 2, cy), ct, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, 3, Color(0.05, 0.04, 0.12, a))
		draw_string(Art.font_bold, Vector2(-cw / 2, cy), ct, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1, 0.82, 0.4, a))
