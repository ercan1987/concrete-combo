extends Node
## --courses: berechnet die Rennstrecken aller Level vor und schreibt scripts/game/courses_data.gd

func _ready() -> void:
	_run.call_deferred()


func _f(n: int) -> void:
	for k in n:
		await get_tree().process_frame


func _run() -> void:
	var main = get_parent()
	var out := "class_name CoursesData\n## Vorberechnete Fahrzeug-Rennstrecken je Level (erzeugt mit: Godot --headless --path . -- --courses)\nconst C := {\n"
	for li in Data.level_info.size():
		var lid: String = Data.level_info[li].id
		main.start_level(li, "free")
		await _f(5)
		var g = main.game
		for gm in g.gim.list:
			if gm.kind != "car":
				continue
			var c: Dictionary = g.gim._build_course(gm)
			var home: Vector2 = gm.get_meta("home") - g.level.global_position
			var gs: Array = []
			for q in c.get("gates", []):
				gs.append("[%d, %d]" % [int(q.x), int(q.y)])
			var ps: Array = []
			for q in c.get("path", []):
				ps.append("[%d, %d]" % [int(q.x), int(q.y)])
			out += "\t\"%s\": {\"home\": [%d, %d], \"limit\": %d, \"len\": %d, \"gates\": [%s], \"path\": [%s]},\n" % [lid, int(home.x), int(home.y), int(c.get("limit", 0)), int(c.get("len", 0)), ", ".join(gs), ", ".join(ps)]
			print("COURSE ", lid, " Tore=", gs.size(), " Limit=", c.get("limit", 0), " Länge=", int(c.get("len", 0)))
			break
	out += "}\n"
	var f := FileAccess.open("res://scripts/game/courses_data.gd", FileAccess.WRITE)
	f.store_string(out)
	f.close()
	print("COURSES DONE")
	get_tree().quit()
