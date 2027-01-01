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
var px: PixelSkater         ## Sprite-Figur (neuer Look), nur wenn es für den Skater Bilder gibt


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


## Wird die Figur gerade aus Sprites gezeichnet?
func sprites_on() -> bool:
	return PixelSkater.has(rig)


func redraw() -> void:
	var on := sprites_on()
	if on and px == null:
		px = PixelSkater.new()
		add_child(px)
	if px != null:
		px.visible = on
		if on:
			px.refresh(rig, ORIGIN, aura)
	_cv.queue_redraw()


func _draw_rig() -> void:
	if px != null and px.visible:
		if loose_board != null:
			px.draw_loose(_cv, ORIGIN + Vector2(loose_board.x, loose_board.y - loose_board.z).round(), rig, loose_board.roll, loose_board.yaw)
		if rig.show_board:
			px.draw_board(_cv, ORIGIN, rig, aura)
		return
	if loose_board != null:
		var lb: Dictionary = loose_board
		rig.draw_loose_board(_cv, ORIGIN + Vector2(lb.x, lb.y - lb.z).round(), lb.roll, lb.yaw)
	rig.draw(_cv, ORIGIN, world_origin, 1.0, aura)
