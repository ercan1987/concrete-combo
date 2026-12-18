extends Node2D
class_name DetailLayer
## Boden-Details (Risse, Blätter, Unkraut, Blumen, Gullys, Wachsspuren …), zufällig aber fest pro Level verteilt.
## In 512-px-Blöcke aufgeteilt, damit nur sichtbare Blöcke gezeichnet werden.

const CHUNK := 512
static var _tex: Texture2D
var items: Array = []     ## [Rect2 Quelle, Vector2 Position, bool gespiegelt]
var tint := Color.WHITE


static func build(lv: SkateLevel, geo: LevelGeo, density := 1.0) -> void:
	var old := lv.get_node_or_null("Details")
	if old:
		old.free()
	if _tex == null:
		_tex = load("res://assets/art/details.png")
	var root := Node2D.new()
	root.name = "Details"
	root.z_as_relative = false
	root.z_index = SkatePiece.Z_ZONE
	lv.add_child(root)
	var th: Dictionary = lv.th()
	var tint := Color(th.tint[0], th.tint[1], th.tint[2])
	if th.night:
		tint = tint * Color(0.62, 0.62, 0.62)
	# Kandidaten je Material
	var by_mat := {}
	for it in DetailAtlas.ITEMS:
		for m in it.m:
			if not by_mat.has(m):
				by_mat[m] = []
			by_mat[m].append(it)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(lv.level_id + "details")
	var chunks := {}
	var n := int(geo.W * geo.H / 2600.0 * density)
	n = mini(n, 9000)
	for i in n:
		var x := rng.randf_range(20, geo.W - 20)
		var y := rng.randf_range(20, geo.H - 20)
		_try_put(geo, by_mat, rng, chunks, x, y, "")
	# Wachs-/Rollspuren an Kanten und Rails
	for g in geo.grinds:
		if g.kind == "coping" or g.len < 40:
			continue
		for k in int(g.len / 90.0) + 1:
			var tt := rng.randf_range(0.1, 0.9)
			var px: float = g.x1 + (g.x2 - g.x1) * tt
			var py: float = g.y1 + (g.y2 - g.y1) * tt
			var side := 1.0 if rng.randf() < 0.5 else -1.0
			_try_put(geo, by_mat, rng, chunks, px + g.uy * 10 * side, py - g.ux * 10 * side + 4, "marks")
	for key in chunks:
		var c := Node2D.new()
		c.set_script(load("res://scripts/level/details.gd"))
		c.set("items", chunks[key])
		c.set("tint", tint)
		root.add_child(c)


static func _try_put(geo: LevelGeo, by_mat: Dictionary, rng: RandomNumberGenerator, chunks: Dictionary, x: float, y: float, only: String) -> void:
	var g := geo.ground_at(x, y)
	if g.h != 0 or g.ramp != null or g.box != null:
		return
	# Abstand zu Kisten/Rampen (Details sollen nicht unter Kanten hervorschauen)
	for o in [Vector2(10, 0), Vector2(-10, 0), Vector2(0, 10), Vector2(0, -10)]:
		var g2 := geo.ground_at(x + o.x, y + o.y)
		if g2.h != 0 or g2.ramp != null:
			return
	var m := geo.mat_at(x, y)
	if not by_mat.has(m):
		return
	var cands: Array = by_mat[m]
	var tot := 0.0
	for it in cands:
		if only == "" or str(it.n).begins_with(only):
			tot += float(it.w)
	if tot <= 0:
		return
	var pick := rng.randf() * tot
	for it in cands:
		if only != "" and not str(it.n).begins_with(only):
			continue
		pick -= float(it.w)
		if pick <= 0:
			var key := int(floor(y / CHUNK)) * 4096 + int(floor(x / CHUNK))
			if not chunks.has(key):
				chunks[key] = []
			chunks[key].append([it.r, Vector2(round(x - 12), round(y - 12)), rng.randf() < 0.5])
			return


func _ready() -> void:
	if _tex == null:
		_tex = load("res://assets/art/details.png")
	z_as_relative = true


func _draw() -> void:
	for it in items:
		var src: Rect2 = it[0]
		var p: Vector2 = it[1]
		if it[2]:
			draw_texture_rect_region(_tex, Rect2(p.x + src.size.x, p.y, -src.size.x, src.size.y), src, tint)
		else:
			draw_texture_rect_region(_tex, Rect2(p, src.size), src, tint)
