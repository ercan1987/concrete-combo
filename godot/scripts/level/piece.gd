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
## weiche Schlagschatten aus ShadowMap aktiv → eigene versetzte Schatten der Teile weglassen
static var cast_shadows := false
static var lazy_queue: Array = []
static var _cells := {}
static var _indexed := 0
const LCELL := 512
## Sichtbarer Bereich (globale Koordinaten), jedes Bild von main.gd gesetzt. Animierte Teile zeichnen nur, wenn sichtbar.
static var view := Rect2(-1e9, -1e9, 2e9, 2e9)


static var _prop_mat: ShaderMaterial
static var _sway_mats := {}


## Gemeinsames Material für gemalte Objekte (Kontur, Licht, Körnung)
static func prop_mat() -> ShaderMaterial:
	if _prop_mat == null:
		_prop_mat = ShaderMaterial.new()
		_prop_mat.shader = load("res://shaders/prop.gdshader")
	return _prop_mat


## Material mit Wind (für Bäume/Büsche), leicht versetzte Phasen
static func sway_mat(strength: float, phase: int) -> ShaderMaterial:
	var key := "%d_%d" % [int(strength * 10), phase % 6]
	if not _sway_mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/prop.gdshader")
		m.set_shader_parameter("sway", strength)
		m.set_shader_parameter("seed", float(phase % 6) * 1.7)
		m.set_shader_parameter("outline", 0.35)
		_sway_mats[key] = m
	return _sway_mats[key]


static func on_screen(r: Rect2) -> bool:
	return view.intersects(r)


## Große Karten: Teile außerhalb des Sichtbereichs ganz ausblenden (spart dem Renderer Arbeit)
static var _vis_cells := {}
static var _vis_on: Array = []
static var _vis_key := Rect2i()
static var cull_on := false


static func cull_build(root: Node) -> void:
	_vis_cells = {}
	_vis_on = []
	_vis_key = Rect2i()
	cull_on = true
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			if c is SkatePiece:
				var r: Rect2 = c.lazy_rect()
				for cy in range(int(floor(r.position.y / LCELL)), int(floor(r.end.y / LCELL)) + 1):
					for cx in range(int(floor(r.position.x / LCELL)), int(floor(r.end.x / LCELL)) + 1):
						var k := cy * 65536 + cx
						if not _vis_cells.has(k):
							_vis_cells[k] = []
						_vis_cells[k].append(c)
				c.visible = false
			elif c is Node2D or c is Node:
				if c.get_child_count() > 0 and not (c is SubViewport):
					stack.append(c)


static func cull_off() -> void:
	cull_on = false
	_vis_cells = {}
	_vis_on = []


static func cull_update(area: Rect2) -> void:
	if not cull_on:
		return
	var key := Rect2i(int(floor(area.position.x / LCELL)), int(floor(area.position.y / LCELL)), int(floor(area.end.x / LCELL)), int(floor(area.end.y / LCELL)))
	if key == _vis_key:
		return
	_vis_key = key
	var now_on := {}
	for cy in range(key.position.y, key.size.y + 1):
		for cx in range(key.position.x, key.size.x + 1):
			for pc in _vis_cells.get(cy * 65536 + cx, []):
				now_on[pc] = true
	for pc in _vis_on:
		if is_instance_valid(pc) and not now_on.has(pc):
			pc.visible = false
	for pc in now_on:
		if is_instance_valid(pc):
			pc.visible = not pc.has_meta("cull_hide")
	_vis_on = now_on.keys()


static func lazy_reset() -> void:
	lazy_queue = []
	_cells = {}
	_indexed = 0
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
	var sz = get("size")
	if sz is Vector2i or sz is Vector2:
		return Rect2(global_position - Vector2(80, 200), Vector2(sz) + Vector2(160, 280))
	var en = get("end")
	if en is Vector2i:
		var r := Rect2(global_position, Vector2.ZERO).expand(global_position + Vector2(en))
		return r.grow_individual(60, 200, 60, 60)
	return Rect2(global_position - Vector2(80, 200), Vector2(400, 400))


func lazy_paint() -> void:
	_lazy_done = true
	_rebuild()
	queue_redraw()


## Malt wartende Teile im Bereich view (budget_us = Zeitbudget, 0 = alles im Bereich)
## Rückgabe: true = im Bereich ist noch etwas offen (Budget aufgebraucht)
static func lazy_pump(area: Rect2, budget_us: int) -> bool:
	if lazy_queue.is_empty():
		return false
	if lazy_queue.size() > _indexed:
		for i in range(_indexed, lazy_queue.size()):
			var pc = lazy_queue[i]
			if not is_instance_valid(pc):
				continue
			var r: Rect2 = pc.lazy_rect()
			for cy in range(int(floor(r.position.y / LCELL)), int(floor(r.end.y / LCELL)) + 1):
				for cx in range(int(floor(r.position.x / LCELL)), int(floor(r.end.x / LCELL)) + 1):
					var k := cy * 65536 + cx
					if not _cells.has(k):
						_cells[k] = []
					_cells[k].append(pc)
		_indexed = lazy_queue.size()
	var t0 := Time.get_ticks_usec()
	for cy in range(int(floor(area.position.y / LCELL)), int(floor(area.end.y / LCELL)) + 1):
		for cx in range(int(floor(area.position.x / LCELL)), int(floor(area.end.x / LCELL)) + 1):
			var k := cy * 65536 + cx
			var cell: Array = _cells.get(k, [])
			if cell.is_empty():
				continue
			while not cell.is_empty():
				var pc = cell.pop_back()
				if not is_instance_valid(pc) or pc._lazy_done:
					continue
				pc.lazy_paint()
				if budget_us > 0 and Time.get_ticks_usec() - t0 > budget_us:
					return true
			_cells.erase(k)
	return false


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
