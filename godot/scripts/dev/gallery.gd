extends Node2D
## Testgalerie: Skater-Rig aus allen Richtungen und in verschiedenen Trick-Posen.

var cells := []
var page := 0


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("#3a3f58"))
	_make()


func _make() -> void:
	for c in cells:
		c.canvas.queue_free()
	cells = []
	var rows := []
	if page == 0:
		var r0 := []
		for i in 8: r0.append({"ci": 0, "st": {"st": "ground", "hd": i * TAU / 8, "speed": 120.0, "crouch": 0.0}})
		rows.append(r0)
		var r1 := []
		for ci in 5:
			r1.append({"ci": ci, "st": {"st": "ground", "hd": 0.0, "speed": 0.0, "crouch": 0.0}})
		for ci in [1, 3, 4]:
			r1.append({"ci": ci, "st": {"st": "ground", "hd": PI, "speed": 100.0, "crouch": 0.0}})
		rows.append(r1)
		var r2 := []
		for id in ["kickflip", "treflip", "impossible", "hardflip", "shove", "varial", "ollienorth", "bigspin"]:
			r2.append({"ci": 0, "st": {"st": "air", "hd": 0.3, "flip": {"id": id, "ph": 0.35}}})
		rows.append(r2)
		var r3 := []
		for id in ["method", "indy", "japan", "madonna", "sp_christ", "rocket", "airwalkg", "benihana"]:
			r3.append({"ci": 0, "st": {"st": "air", "hd": 0.3, "grab": {"id": id, "t": 0.4}}})
		rows.append(r3)
	else:
		var r0 := []
		for id in ["fiftyfifty", "nosegrind", "boardslide", "crooked", "smith", "bluntslide", "sp_darkslide", "railstand"]:
			r0.append({"ci": 0, "st": {"st": "grind", "hd": 0.0, "gid": id, "bal": 0.2}})
		rows.append(r0)
		var r1 := []
		for id in ["rocktofakie", "axlestall", "nosepick", "handplant", "invert", "gymnast", "disaster", "sp_onefoot"]:
			r1.append({"ci": 0, "st": {"st": "lip", "hd": -PI / 2, "lid": id}})
		rows.append(r1)
		var r2 := []
		r2.append({"ci": 0, "st": {"st": "manual", "hd": 0.0, "nose": false}})
		r2.append({"ci": 0, "st": {"st": "manual", "hd": 0.0, "nose": true}})
		r2.append({"ci": 0, "st": {"st": "ground", "hd": 0.0, "speed": 100.0, "pushing": true}})
		r2.append({"ci": 0, "st": {"st": "ground", "hd": PI * 0.5, "speed": 100.0, "pushing": true}})
		r2.append({"ci": 0, "st": {"st": "ground", "hd": 0.0, "speed": 100.0, "crouch": 1.0}})
		r2.append({"ci": 0, "st": {"st": "bail", "hd": 0.0, "bail_t": 1.1}})
		r2.append({"ci": 0, "st": {"st": "bail", "hd": 0.0, "bail_t": 0.7}})
		r2.append({"ci": 2, "st": {"st": "air", "hd": 0.0, "flip": {"id": "sp_mctwist", "ph": 0.5}}})
		rows.append(r2)
		var r3 := []
		for i in 8:
			r3.append({"ci": 0, "n": 4 + i * 6, "st": {"st": "ground", "hd": PI * 0.15, "speed": 90.0, "pushing": true}})
		rows.append(r3)
	for r in rows.size():
		for c in rows[r].size():
			var e: Dictionary = rows[r][c]
			var cv := RigCanvas.new()
			add_child(cv)
			cv.rig.setup(e.ci, 0, 0)
			for i in int(e.get("n", 30)):
				var st: Dictionary = e.st.duplicate(true)
				if st.has("pushing") and i < 20:
					pass
				cv.rig.update(1.0 / 60.0, st)
				cv.rig.update_hair(1.0 / 60.0, Vector3.ZERO)
			cv.redraw()
			cells.append({"canvas": cv, "pos": Vector2(c * 80, r * 90)})
	queue_redraw()


func _process(_d: float) -> void:
	queue_redraw()


func _draw() -> void:
	for c in cells:
		var tex: Texture2D = c.canvas.get_texture()
		draw_texture_rect_region(tex, Rect2(c.pos, Vector2(80, 90)), Rect2(RigCanvas.ORIGIN - Vector2(40, 72), Vector2(80, 90)))
		draw_rect(Rect2(c.pos, Vector2(80, 90)), Color(1, 1, 1, 0.08), false)


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and e.keycode == KEY_N:
		page = (page + 1) % 2
		_make()
