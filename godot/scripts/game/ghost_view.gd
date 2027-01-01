extends Node2D
## Halbtransparenter Ghost (eigener Rekord oder Tagesbester), läuft zeitgleich mit.

var game
var canvas: RigCanvas
var _setup := false
var _d := {}


func _ready() -> void:
	canvas = RigCanvas.new()
	add_child(canvas)


func _process(dt: float) -> void:
	if game == null or game.ghost == null or not game.active or not Save.d.get("ghost", true):
		visible = false
		return
	_d = game.ghost.at(game.now)
	if _d.is_empty() or _d.get("done", false):
		visible = false
		return
	visible = true
	if not _setup:
		canvas.rig.setup(game.ci, 0, int(Save.d.board))
		_setup = true
	position = Vector2(_d.x, _d.y)
	canvas.rig.show_board = _d.st != "bail"
	canvas.rig.update(dt if not game.paused else 0.0, _d)
	canvas.world_origin = Vector3(_d.x, _d.y, _d.z)
	canvas.rig.update_hair(dt, canvas.world_origin)
	canvas.redraw()
	queue_redraw()


func _draw() -> void:
	if _d.is_empty():
		return
	var sy: float = round(-_d.z)
	draw_texture(canvas.get_texture(), Vector2(0, sy) - RigCanvas.ORIGIN, Color(0.55, 0.85, 1.0, 0.42))
	var f := Art.font_semi
	var txt: String = game.ghost_label
	var up := 76.0 if canvas.sprites_on() else 62.0
	var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x
	draw_string_outline(f, Vector2(-w / 2, sy - up), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, 3, Color(0.05, 0.04, 0.12, 0.6))
	draw_string(f, Vector2(-w / 2, sy - up), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(0.6, 0.9, 1, 0.85))
