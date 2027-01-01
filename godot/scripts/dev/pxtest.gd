extends Node
## --pxtest <Ordner>: nimmt die Sprite-Figur (neuer Look) im echten Level auf: je Richtung anschieben, aufladen, Ollie, Kickflip, landen.
## Aufruf: xvfb-run Godot --rendering-driver opengl3 --path . --fixed-fps 60 -- --pxtest /tmp/px [level] [x] [y]
var dir := "/tmp/px"
var level := 0
var at := Vector2(-1, -1)


func _ready() -> void:
	var ua := OS.get_cmdline_user_args()
	var i := ua.find("--pxtest")
	if i + 1 < ua.size(): dir = ua[i + 1]
	if i + 2 < ua.size(): level = int(ua[i + 2])
	if i + 4 < ua.size(): at = Vector2(float(ua[i + 3]), float(ua[i + 4]))
	_run.call_deferred()


func _f(n: int) -> void:
	for k in n:
		await get_tree().process_frame


func _free(g, q: Vector2, r: float) -> bool:
	var z0: float = g.geo.ground_at(q.x, q.y).h
	for a in 16:
		for d in range(8, int(r), 12):
			var s := q + Vector2.from_angle(a * TAU / 16) * d
			var gq: LevelGeo.Ground = g.geo.ground_at(s.x, s.y)
			if gq.h >= CC.WALL or absf(gq.h - z0) > 0.5 or gq.ramp != null:
				return false
	return true


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var main = get_parent()
	Save.d.diff = 1
	Save.d.char = 0
	if "menu" in OS.get_cmdline_user_args():
		for m in ["chars", "options", "shop", "title"]:
			main.go(m)
			await _f(40)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/menu_%s.png" % [dir, m])
		get_tree().quit()
		return
	main.start_level(level, "free")
	await _f(260)      # Level-Einblendung abwarten
	var g = main.game
	if at.x < 0:
		for r in [150.0, 120.0, 90.0]:
			for k in 400:
				var q := Vector2(g.p.x, g.p.y) + Vector2.from_angle(k * 2.4) * (k * 2.5)
				if _free(g, q, r):
					at = q
					break
			if at.x >= 0: break
	print("PX Platz ", at)
	var n := 0
	var keys := [["right"], ["right", "down"], ["down"], ["down", "left"], ["left"], ["left", "up"], ["up"], ["up", "right"]]
	for d in 8:
		Ctl.release_all()
		var a := d * PI / 4
		var s := at - Vector2.from_angle(a) * 70.0
		var p = g.p
		p.st = "ground"; p.x = s.x; p.y = s.y; p.z = g.geo.ground_at(s.x, s.y).h if g.geo.ground_at(s.x, s.y).h < CC.WALL else 0.0
		p.m = a; p.hd = a; p.s = 60.0; p.vx = 0; p.vy = 0; p.vz = 0; p.flip = null; p.grab = null; p.bail_t = 0
		for k in keys[d]: Ctl.press(k)
		for f in 112:
			if f == 40: Ctl.press("ollie")
			if f == 56: Ctl.release("ollie")
			if f == 62:
				Ctl.release_all()
				var sl: Dictionary = Save.char_save("kai").slots.flip
				for sk in sl:
					if sl[sk] == "kickflip" and p.st == "air": g._start_flip(sk)
			await get_tree().process_frame
			if f % 2 == 0:
				await RenderingServer.frame_post_draw
				var img := get_viewport().get_texture().get_image()
				img.save_png("%s/%d_%03d.png" % [dir, d, f / 2])
				n += 1
			if f == 72: print("PX ", d, " st=", p.st, " flip=", p.flip.id if p.flip else "-", " z=", p.z)
	print("PX DONE ", n)
	get_tree().quit()
