extends Node2D
## Passant: läuft auf festen Wegen hin und her. Überspringen = Bonus, Reinfahren = Sturz.

var game
var w: Dictionary
var canvas: RigCanvas
var _ready_rig := false
var _acc := 1.0


func _ready() -> void:
	canvas = RigCanvas.new()
	add_child(canvas)


func _process(dt: float) -> void:
	if game == null or w.is_empty():
		return
	if not _ready_rig:
		canvas.rig.setup(int(w.ci), int(w.skin), 0)
		canvas.rig.generic(int(w.get("seed", hash(str(w.get("id", randi()))))))
		canvas.rig.show_board = false
		_ready_rig = true
	position = Vector2(w.x, w.y).round()
	# Detailstufe: weit weg = nicht zeichnen und nicht rendern
	var far: bool = not SkatePiece.view.grow(40).has_point(global_position)
	if far:
		if visible:
			visible = false
			canvas.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	if not visible:
		visible = true
		_acc = 1.0
	# Passanten mit 30 Bildern/s animieren (Pixel-Leinwand nur dann neu rendern)
	_acc += dt
	if _acc < 1.0 / 30.0:
		return
	var d: float = minf(_acc, 0.1) if (game.active and not game.paused) else 0.0
	_acc = 0.0
	canvas.render_target_update_mode = SubViewport.UPDATE_ONCE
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
	var bag_behind := false
	var bp := Vector2.ZERO
	if w.get("bag", false):
		# Rollkoffer hinter der Hand (seitlich, etwas zurück)
		var hd: float = w.hd
		bp = Vector2(cos(hd), sin(hd)) * -9 + Vector2(-sin(hd), cos(hd)) * 6
		bag_behind = bp.y < 0
		if bag_behind: _bag(bp, sy)
	draw_texture(canvas.get_texture(), Vector2(0, sy) - RigCanvas.ORIGIN)
	if w.get("bag", false) and not bag_behind:
		_bag(bp, sy)
	if w.stun > 0:
		var f := Art.font_semi
		draw_string_outline(f, Vector2(-8, sy - 44), "Hey!", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 3, Color("#1d1430"))
		draw_string(f, Vector2(-8, sy - 44), "Hey!", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ff6b81"))


func _bag(bp: Vector2, sy: float) -> void:
	var cols := [Color("#d64550"), Color("#3c78d8"), Color("#f2b13c"), Color("#3fa66b"), Color("#9a5ec4")]
	var c: Color = cols[int(w.get("bagc", 0)) % 5]
	var o := (bp + Vector2(0, sy)).round()
	draw_rect(Rect2(o.x - 5, o.y - 14, 10, 13), Color("#1d1430"))
	draw_rect(Rect2(o.x - 4, o.y - 13, 8, 11), c)
	draw_rect(Rect2(o.x - 4, o.y - 13, 8, 2), c.lightened(0.3))
	draw_rect(Rect2(o.x - 1, o.y - 20, 2, 7), Color("#3a3550"))
	draw_rect(Rect2(o.x - 3, o.y - 21, 6, 2), Color("#3a3550"))
	draw_rect(Rect2(o.x - 4, o.y - 1, 2, 2), Color("#1d1430"))
	draw_rect(Rect2(o.x + 2, o.y - 1, 2, 2), Color("#1d1430"))
