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
