class_name LevelGeo
extends RefCounted
## Laufzeit-Geometrie eines Levels: Höhenmodell (Boden, Rampen, Kisten), Grind-Linien, Materialzonen, Gaps.

class Ramp:
	var x: float; var y: float; var w: float; var h: float
	var dir: String; var H: float; var vert: bool; var curve: String; var tag: String; var mat := ""
	var B := 0.0  ## Grundhöhe (Rampe steht auf einem Podest)
	func depth() -> float: return h if (dir == "N" or dir == "S") else w
	func t_at(px: float, py: float) -> float:
		if dir == "W": return (x + w - px) / w
		if dir == "E": return (px - x) / w
		if dir == "S": return (py - y) / h
		return (y + h - py) / h
	func height_at(t: float) -> float: return B + (H - B) * (t * t if curve == "qp" else t)
	func slope(t: float) -> float: return (2.0 * (H - B) * t if curve == "qp" else H - B) / depth()
	func dirv() -> Vector2:
		if dir == "W": return Vector2(-1, 0)
		if dir == "E": return Vector2(1, 0)
		if dir == "S": return Vector2(0, 1)
		return Vector2(0, -1)
	func in_lat(px: float, py: float) -> bool:
		return (px >= x and px < x + w) if (dir == "N" or dir == "S") else (py >= y and py < y + h)

class Box:
	var gate := ""
	var node: Node2D
	var x: float; var y: float; var w: float; var h: float; var H: float
	var kind: String; var tag: String
	var S := 0.0  ## zusätzliche Tiefensortierung (Kiste auf Kiste)

class Grind:
	var x1: float; var y1: float; var x2: float; var y2: float; var h: float
	var tag: String; var kind: String; var len: float; var ux: float; var uy: float; var obj := ""
	var h2 := -1.0  ## Höhe am Ende (schräge Rail); < 0 = wie h
	var look := ""  ## Rail-Art (rail, pipe, log, slide, hubba …) für Klang
	## Höhe an Position t (0 … len) entlang der Rail
	func hat(t: float) -> float:
		return h if h2 < 0 else lerpf(h, h2, clampf(t / len, 0.0, 1.0))
	## Höhe am nächsten Punkt zu (px, py)
	func hxy(px: float, py: float) -> float:
		return hat((px - x1) * ux + (py - y1) * uy)

class Ground:
	var h := 0.0
	var ramp: Ramp = null
	var box: Box = null

var W := 1600
var H := 1100
var th: Dictionary
var level: SkateLevel
var start := Vector3.ZERO
var ramps: Array[Ramp] = []
var boxes: Array[Box] = []
var grinds: Array[Grind] = []
var zones: Array = []
var lights: Array = []
var pickups: Array = []
var gaps: Array = []

const CELL := 64
var _grid := {}
var _ggrid := {}
var _wall := Ground.new()


var switches: Array = []
var gimmicks: Array = []


func _lp(n: Node2D) -> Vector2:
	return (n.global_position - level.global_position).round()


func add_ramp(n: SkateRamp) -> void:
	var r := Ramp.new()
	var p := (n.global_position - level.global_position - Vector2(0, n.sort_add)).round()
	r.x = p.x; r.y = p.y; r.w = n.size.x; r.h = n.size.y
	r.dir = n.dir; r.H = n.height; r.B = minf(n.base_h, n.height - 2); r.vert = n.is_vert(); r.curve = n.curve(); r.tag = n.tag; r.mat = n.material(level.th() if level else {"ramp": "wood"})
	ramps.append(r)


func add_box(n: SkateBox) -> void:
	var b := Box.new()
	var p := _lp(n)
	b.x = p.x; b.y = p.y; b.w = n.size.x; b.h = n.size.y; b.H = n.height; b.kind = n.kind
	b.tag = n.tag if n.tag != "" else n.kind
	b.gate = n.gate_id
	b.S = n.sort_add
	b.node = n
	boxes.append(b)
	if b.gate == "" and n.ledge and n.kind != "building" and b.H < 80:
		var ob := "b%d" % (boxes.size() - 1)
		_grind(b.x, b.y, b.x + b.w, b.y, b.H, b.tag, "ledge", ob)
		_grind(b.x, b.y + b.h, b.x + b.w, b.y + b.h, b.H, b.tag, "ledge", ob)
		_grind(b.x, b.y, b.x, b.y + b.h, b.H, b.tag, "ledge", ob)
		_grind(b.x + b.w, b.y, b.x + b.w, b.y + b.h, b.H, b.tag, "ledge", ob)


## Außenbereich: wie Wand (unbefahrbar, keine Kanten zum Grinden)
func add_block(n: SkateBlock) -> void:
	var b := Box.new()
	var p := _lp(n)
	b.x = p.x; b.y = p.y; b.w = n.size.x; b.h = n.size.y; b.H = CC.WALL; b.kind = "outside"; b.tag = "Außenbereich"
	boxes.append(b)


func add_rail(n: SkateRail) -> void:
	var p := _lp(n) - Vector2(0, n.sort_add)
	var q := p + Vector2(n.end)
	var kd := "rail"
	var n0 := grinds.size()
	_grind(p.x, p.y, q.x, q.y, n.height, n.tag if n.tag != "" else "rail", kd, "r%d" % grinds.size())
	if grinds.size() > n0:
		grinds[-1].look = n.kind
	if n.height2 >= 0 and n.height2 != n.height and grinds.size() > n0:
		grinds[-1].h2 = n.height2


func add_zone(n: SkateZone) -> void:
	var p := _lp(n)
	zones.append({"x": p.x, "y": p.y, "w": n.size.x, "h": n.size.y, "mat": n.surface})


func add_decor(n: SkateDecor) -> void:
	var p := _lp(n)
	if SkateDecor.SOLID.has(n.kind):
		var s: Array = SkateDecor.SOLID[n.kind]
		var b := Box.new()
		b.x = p.x - s[0] / 2.0; b.y = p.y - n.sort_add - s[1]; b.w = s[0]; b.h = s[1]; b.H = s[2] + n.elev; b.kind = "none"; b.tag = "none" if n.elev == 0 else "auf Deck"
		boxes.append(b)


func _grind(x1: float, y1: float, x2: float, y2: float, h: float, tag: String, kind: String, obj := "") -> void:
	var dx := x2 - x1
	var dy := y2 - y1
	var l := sqrt(dx * dx + dy * dy)
	if l < 4:
		return
	var g := Grind.new()
	g.x1 = x1; g.y1 = y1; g.x2 = x2; g.y2 = y2; g.h = h; g.tag = tag; g.kind = kind; g.len = l; g.ux = dx / l; g.uy = dy / l
	g.obj = obj if obj != "" else "g%d" % grinds.size()
	grinds.append(g)


func finish() -> void:
	for r in ramps:
		if r.vert:
			var t := r.tag if r.tag != "" else "coping"
			if r.dir == "W": _grind(r.x, r.y, r.x, r.y + r.h, r.H, t, "coping")
			elif r.dir == "E": _grind(r.x + r.w, r.y, r.x + r.w, r.y + r.h, r.H, t, "coping")
			elif r.dir == "S": _grind(r.x, r.y + r.h, r.x + r.w, r.y + r.h, r.H, t, "coping")
			else: _grind(r.x, r.y, r.x + r.w, r.y, r.H, t, "coping")
	_wall.h = CC.WALL
	# Raster für schnelle Höhenabfragen
	for i in ramps.size():
		var r := ramps[i]
		_put(r.x, r.y, r.w, r.h, ["r", i])
	for i in boxes.size():
		var b := boxes[i]
		_put(b.x, b.y, b.w, b.h, ["b", i])
	_ggrid = {}
	for g in grinds:
		var x0 := minf(g.x1, g.x2)
		var y0 := minf(g.y1, g.y2)
		for cy in range(int(floor(y0 / CELL)), int(floor(maxf(g.y1, g.y2) / CELL)) + 1):
			for cx in range(int(floor(x0 / CELL)), int(floor(maxf(g.x1, g.x2) / CELL)) + 1):
				var k := cy * 4096 + cx
				if not _ggrid.has(k):
					_ggrid[k] = []
				_ggrid[k].append(g)


## Grind-Linien (Rails, Kanten, Coping), deren Verlauf das Rechteck berühren kann
func grinds_in(x0: float, y0: float, x1: float, y1: float) -> Array:
	var out: Array = []
	for cy in range(int(floor(y0 / CELL)), int(floor(y1 / CELL)) + 1):
		for cx in range(int(floor(x0 / CELL)), int(floor(x1 / CELL)) + 1):
			for g in _ggrid.get(cy * 4096 + cx, []):
				if not out.has(g):
					out.append(g)
	return out


func _put(x: float, y: float, w: float, h: float, e: Array) -> void:
	for cy in range(int(floor(y / CELL)), int(floor((y + h - 0.001) / CELL)) + 1):
		for cx in range(int(floor(x / CELL)), int(floor((x + w - 0.001) / CELL)) + 1):
			var k := cy * 4096 + cx
			if not _grid.has(k):
				_grid[k] = []
			_grid[k].append(e)


## Kisten, deren Fläche das Rechteck berührt (über das Raster, ohne alle Kisten zu durchlaufen)
func boxes_in(x0: float, y0: float, x1: float, y1: float) -> Array:
	var out: Array = []
	for cy in range(int(floor(y0 / CELL)), int(floor(y1 / CELL)) + 1):
		for cx in range(int(floor(x0 / CELL)), int(floor(x1 / CELL)) + 1):
			for e in _grid.get(cy * 4096 + cx, []):
				if e[0] == "b":
					var b := boxes[e[1]]
					if not out.has(b):
						out.append(b)
	return out


## Höhe/Rampe/Kiste an einer Bodenposition (Reihenfolge wie im Original: Rampen, dann Kisten)
func ground_at(x: float, y: float) -> Ground:
	if x < 16 or x >= W - 16 or y < 16 or y >= H - 16:
		return _wall
	var g := Ground.new()
	var k := int(floor(y / CELL)) * 4096 + int(floor(x / CELL))
	var cell: Array = _grid.get(k, [])
	if cell.is_empty():
		return g
	for e in cell:
		if e[0] == "r":
			var r := ramps[e[1]]
			if x >= r.x and x < r.x + r.w and y >= r.y and y < r.y + r.h:
				var rh := r.height_at(r.t_at(x, y))
				if rh > g.h:
					g.h = rh; g.ramp = r
	# Kisten in Einfügereihenfolge (spätere gewinnen bei gleicher Höhe)
	for e in cell:
		if e[0] != "b":
			continue
		var b := boxes[e[1]]
		if x >= b.x and x < b.x + b.w and y >= b.y and y < b.y + b.h and b.H >= g.h:
			g.h = b.H; g.box = b; g.ramp = null
	return g


func mat_at(x: float, y: float) -> String:
	for i in range(zones.size() - 1, -1, -1):
		var z: Dictionary = zones[i]
		if x >= z.x and x < z.x + z.w and y >= z.y and y < z.y + z.h:
			return z.mat
	return th.floor


func slope_along(r: Ramp, x: float, y: float, ang: float) -> float:
	var t := clampf(r.t_at(x, y), 0, 1)
	var u := r.dirv()
	return r.slope(t) * (u.x * cos(ang) + u.y * sin(ang))
