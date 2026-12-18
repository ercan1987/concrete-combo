extends Node2D
## Fahrendes Fahrzeug (Adventure): Sprite wird aus dem Kisten-Maler erzeugt (je Richtung eins).

var v: Dictionary
var _tex_h: ImageTexture
var _tex_v: ImageTexture


func _ready() -> void:
	_tex_h = _make(true)
	_tex_v = _make(false)


func _make(horiz: bool) -> ImageTexture:
	var b := SkateBox.new()
	b.kind = v.kind
	b.color = int(v.col)
	b.height = int(v.H)
	b.size = Vector2i(int(v.L), int(v.D)) if horiz else Vector2i(int(v.D), int(v.L))
	b.tag = "taxi" if v.kind == "car" and int(v.col) == 1 else ""
	b.label = ""
	var lv = get_tree().get_first_node_in_group("game")
	var th: Dictionary = Data.THEMES.get(lv.level.theme if lv and lv.level else "hangar", Data.THEMES.hangar)
	var img: Image = b.paint(th)
	b.free()
	return ImageTexture.create_from_image(img)


func _process(_d: float) -> void:
	position = Vector2(v.x, v.y + (v.D / 2.0 if v.horiz else v.L / 2.0)).round()
	var g = get_tree().get_first_node_in_group("game")
	if g:
		visible = absf(v.x - g.p.x) < 900 + v.L and absf(v.y - g.p.y) < 620 + v.L
	if visible:
		queue_redraw()


func _draw() -> void:
	var tex := _tex_h if v.horiz else _tex_v
	var w := tex.get_width()
	var h := tex.get_height()
	var depth: float = v.D if v.horiz else v.L
	draw_rect(Rect2(-w / 2.0 + 4, -depth + 4, w, depth), Color(0, 0, 0, 0.25))
	var flip: bool = v.horiz and v.get("dx", 1.0) < 0
	if flip:
		draw_set_transform(Vector2.ZERO, 0, Vector2(-1, 1))
	draw_texture(tex, Vector2(-w / 2.0, -h))
	if flip:
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
