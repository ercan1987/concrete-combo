@tool
class_name SkatePiece
extends Node2D
## Basis aller Level-Bausteine: findet das Level (für Theme-Farben) und zeichnet sich bei Änderungen neu.

## Zeichen-Ebenen (z_index)
const Z_FLOOR := -10
const Z_ZONE := -9
const Z_SHADE := -8
const Z_PAINT := -7
const Z_RAMP := -6
const Z_GLOW := 40

var _dirty := true

## Großkarten: Texturen erst malen, wenn das Teil in die Nähe der Kamera kommt
static var lazy_mode := false
static var lazy_queue: Array = []
var _lazy_done := false
var _queued := false


## true = Malen aufschieben (Teil wurde in die Warteschlange gestellt)
func _defer() -> bool:
	if lazy_mode and not Engine.is_editor_hint() and not _lazy_done:
		if not _queued:
			_queued = true
			lazy_queue.append(self)
		return true
	return false


func lazy_rect() -> Rect2:
	return Rect2(global_position - Vector2(80, 200), Vector2(400, 400))


func lazy_paint() -> void:
	_lazy_done = true
	_rebuild()
	queue_redraw()


## Malt wartende Teile im Bereich view (budget_us = Zeitbudget, 0 = alles im Bereich)
static func lazy_pump(view: Rect2, budget_us: int) -> void:
	if lazy_queue.is_empty():
		return
	var t0 := Time.get_ticks_usec()
	var keep: Array = []
	var stop := false
	for pc in lazy_queue:
		if not is_instance_valid(pc):
			continue
		if stop or pc._lazy_done or not view.intersects(pc.lazy_rect()):
			if not pc._lazy_done:
				keep.append(pc)
			continue
		pc.lazy_paint()
		if budget_us > 0 and Time.get_ticks_usec() - t0 > budget_us:
			stop = true
	lazy_queue = keep


func _ready() -> void:
	_changed()


func level() -> SkateLevel:
	var n := get_parent()
	while n:
		if n is SkateLevel:
			return n
		n = n.get_parent()
	return null


func th() -> Dictionary:
	var l := level()
	if l and Data.THEMES.has(l.theme):
		return Data.THEMES[l.theme]
	return Data.THEMES.hangar


## Wird bei jeder Eigenschaftsänderung aufgerufen
func _changed() -> void:
	_dirty = true
	if is_inside_tree():
		_rebuild()
		queue_redraw()


func _rebuild() -> void:
	pass


## Kleines internes Kind-Node zum Zeichnen auf einer anderen Ebene (wird nicht in der Szene gespeichert)
func _layer(nm: String, z: int, rel_pos := Vector2.ZERO) -> Node2D:
	var n := get_node_or_null(nm) as Node2D
	if n == null:
		n = Node2D.new()
		n.name = nm
		add_child(n, false, Node.INTERNAL_MODE_FRONT)
	n.z_as_relative = false
	n.z_index = z
	n.position = rel_pos
	return n
