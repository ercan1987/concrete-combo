class_name RigCanvas
extends SubViewport
## Kleine Pixel-Leinwand (128×128), auf die der Skater in echter Pixelauflösung gezeichnet wird.

const SIZE := 128
const ORIGIN := Vector2(64, 92)

var rig := SkaterRig.new()
var world_origin := Vector3.ZERO
var aura := Color(0, 0, 0, 0)
var loose_board = null   ## {"x","y","z","roll","yaw"} relativ zum Ursprung
var _cv: Node2D


func _init() -> void:
	size = Vector2i(SIZE, SIZE)
	transparent_bg = true
	disable_3d = true
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	snap_2d_transforms_to_pixel = true
	snap_2d_vertices_to_pixel = true
	_cv = Node2D.new()
	add_child(_cv)
	_cv.draw.connect(_draw_rig)


func redraw() -> void:
	_cv.queue_redraw()


func _draw_rig() -> void:
	if loose_board != null:
		var lb: Dictionary = loose_board
		rig.draw_loose_board(_cv, ORIGIN + Vector2(lb.x, lb.y - lb.z).round(), lb.roll, lb.yaw)
	rig.draw(_cv, ORIGIN, world_origin, 1.0, aura)
