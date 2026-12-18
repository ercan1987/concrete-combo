extends Node2D
## Passant: läuft auf festen Wegen hin und her. Überspringen = Bonus, Reinfahren = Sturz.

var game
var w: Dictionary
var canvas: RigCanvas
var _ready_rig := false


func _ready() -> void:
	canvas = RigCanvas.new()
	add_child(canvas)


func _process(dt: float) -> void:
	if game == null or w.is_empty():
		return
	if not _ready_rig:
		canvas.rig.setup(int(w.ci), int(w.skin), 0)
		canvas.rig.show_board = false
		_ready_rig = true
	position = Vector2(w.x, w.y).round()
	var d := dt if (game.active and not game.paused) else 0.0
	canvas.rig.update(d, {"st": "walk", "hd": w.hd, "walk_ph": w.ph, "stun": w.stun > 0})
	canvas.world_origin = Vector3(w.x, w.y, w.gz)
	canvas.rig.update_hair(d, canvas.world_origin)
	canvas.redraw()
	queue_redraw()


func _draw() -> void:
	if w.is_empty():
		return
	var sy: float = round(-w.gz)
	Pix.pell(self, 0, sy, 7, 3, Color(18 / 255.0, 10 / 255.0, 42 / 255.0, 0.35))
	draw_texture(canvas.get_texture(), Vector2(0, sy) - RigCanvas.ORIGIN)
	if w.stun > 0:
		var f := Art.font_semi
		draw_string_outline(f, Vector2(-8, sy - 44), "Hey!", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 3, Color("#1d1430"))
		draw_string(f, Vector2(-8, sy - 44), "Hey!", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ff6b81"))
