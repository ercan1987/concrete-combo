extends Node
## --exittest: fährt vom Start in jede Richtung und schaut, ob man den alten Levelteil verlassen kann
const OLD := {"freibad": [1380, 0, 1840, 1280], "schule": [0, 1750, 1700, 1150], "docks": [2700, 0, 1800, 1200], "mall": [1200, 850, 1600, 1100],
	"park": [0, 0, 1800, 1200], "plaza": [2700, 1800, 1800, 1200], "kanal": [1400, 0, 1400, 1700], "dach": [0, 1950, 1800, 1300],
	"winter": [1250, 0, 1700, 1200], "giesserei": [1300, 1850, 1900, 1300]}
func _ready() -> void:
	_run.call_deferred()
func _f(n: int) -> void:
	for i in n:
		await get_tree().process_frame
func _run() -> void:
	var main = get_parent()
	Save.d.diff = 1
	for li in Data.LEVELS.size():
		main.start_level(li, "free")
		await _f(10)
		var g = main.game
		var o: Array = OLD[main.level.level_id]
		var r := Rect2(o[0], o[1], o[2], o[3])
		var out := []
		for key in ["left", "right", "up", "down"]:
			for lane in [-300, 0, 300]:
				Ctl.release_all(); await _f(2)
				g.p.st = "ground"; g.p.x = g.geo.start.x; g.p.y = g.geo.start.y; g.p.z = 0; g.p.s = 0; g.p.vx = 0; g.p.vy = 0
				# seitlich versetzt starten (Querbewegung erst, dann Richtung)
				var side := "up" if key in ["left", "right"] else "left"
				var side2 := "down" if key in ["left", "right"] else "right"
				if lane != 0:
					Ctl.press(side if lane < 0 else side2); await _f(50); Ctl.release_all()
				Ctl.press(key)
				var left_old := false
				for t in 900:
					await _f(1)
					if t % 60 == 0 and g.p.st == "ground" and g.p.s < 30: Ctl.press("ollie"); await _f(2); Ctl.release("ollie")
					if not r.grow(-4).has_point(Vector2(g.p.x, g.p.y)):
						left_old = true
						break
				out.append("%s%+d:%s(%d,%d)" % [key, lane, "RAUS" if left_old else "drin", g.p.x, g.p.y])
		Ctl.release_all()
		print("EXIT %s  %s" % [main.level.level_id, "  ".join(out)])
	print("EXIT DONE")
	get_tree().quit()
