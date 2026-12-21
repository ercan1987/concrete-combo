@tool
class_name SkateRail
extends SkatePiece
## Grind-Rail / Rohr / Baumstamm / Rutsche / Sprungbrett. Position = Startpunkt, end = Endpunkt relativ dazu.
## Rails dürfen schräg verlaufen (auch diagonal) und an- oder absteigen (height → height2).
## Rails, deren Enden aneinanderstoßen, werden beim Grinden nahtlos verbunden (Kurven, Rutschen).

@export var end := Vector2i(200, 0):
	set(v): end = v; _changed()
@export_range(2, 200) var height := 12:
	set(v): height = v; _changed()
## Höhe am Endpunkt (-1 = gleich wie height)
@export_range(-1, 200) var height2 := -1:
	set(v): height2 = v; _changed()
## Höhe, bis zu der die Stützen reichen (Rail steht auf einem Podest)
@export_range(0, 200) var post_base := 0:
	set(v): post_base = v; _changed()
@export_enum("rail", "pipe", "log", "slide", "board", "hubba", "rubber", "girder", "cable") var kind := "rail":
	set(v): kind = v; _changed()
@export var tag := ""
## Node liegt so viel weiter unten als der Startpunkt (Tiefensortierung, z. B. vor einem Turm)
@export_range(0, 400) var sort_add := 0:
	set(v): sort_add = v; _changed()


func _rebuild() -> void:
	var sh := _layer("Shade", Z_SHADE)
	if not sh.draw.is_connected(_draw_shade):
		sh.draw.connect(_draw_shade)
	sh.queue_redraw()


func h2() -> int:
	return height if height2 < 0 else height2


func _draw_shade() -> void:
	var sh := get_node("Shade") as Node2D
	sh.draw_set_transform(Vector2(0, -sort_add))
	if kind == "board" or kind == "cable" or cast_shadows:
		return
	var n := maxi(absi(end.x), absi(end.y))
	var wd := 5 if kind == "slide" else 2
	var a := Color(0, 0, 0, 0.18 if kind == "slide" else 0.26)
	# Schatten fällt auf den Boden unter der Rail (bei hoher Rail weiter versetzt)
	for i in range(0, n + 1, 2):
		var f := float(i) / maxf(1, n)
		var z := lerpf(height, h2(), f)
		var o := 3.0 + minf(10.0, z * 0.08)
		sh.draw_rect(Rect2(round(end.x * f + o), round(end.y * f + 2 - post_base), 2, wd), a)


func lazy_rect() -> Rect2:
	var p := global_position - Vector2(0, sort_add)
	return Rect2(p, Vector2.ZERO).expand(p + Vector2(end)).grow_individual(60, 220, 60, 60 + sort_add)


func _draw() -> void:
	draw_set_transform(Vector2(0, -sort_add))
	var slide := kind == "slide"
	var board := kind == "board"
	var bar := Color("#a8675a") if kind == "pipe" else (Color("#8a5a36") if kind == "log" else Color("#8f98b2"))
	var hi := Color("#d89a84") if kind == "pipe" else (Color("#b98256") if kind == "log" else Color("#eef2fa"))
	var lo := Color(0, 0, 0, 0)
	var post := Color("#6a4226") if kind == "log" else Color("#4d5470")
	var th := 3 if kind == "rail" else 4
	if slide:
		bar = Color("#ffcf3f"); hi = Color("#fff2b0"); lo = Color("#d9772a"); post = Color("#6a7790"); th = 7
	elif board:
		bar = Color("#e9f2f8"); hi = Color("#ffffff"); lo = Color("#3f7fb8"); post = Color("#3f7fb8"); th = 4
	elif kind == "cable":
		bar = Color("#2c2c36"); hi = Color("#6a6a7a"); lo = Color("#18181e"); post = Color(0, 0, 0, 0); th = 2
	elif kind == "hubba":
		bar = Color("#b9b6ae"); hi = Color("#e2dfd6"); lo = Color("#7d7a72"); post = Color(0, 0, 0, 0); th = 9
	elif kind == "rubber":
		bar = Color("#24242c"); hi = Color("#5a5a68"); lo = Color("#101014"); post = Color("#8a93a8"); th = 3
	elif kind == "girder":
		bar = Color("#f0b429"); hi = Color("#ffe08a"); lo = Color("#a8701a"); post = Color("#c8901e"); th = 6
	var n := maxi(absi(end.x), absi(end.y))
	if n <= 0:
		return
	var horiz := absi(end.x) >= absi(end.y)
	# Stützen: alle ~40 px (Rutsche: ~90 px, Brett: keine)
	if kind == "rubber":
		# Glasbrüstung unter dem Handlauf (Rolltreppe, Galerie)
		for i in range(0, n + 1):
			var f := float(i) / n
			var px: float = round(end.x * f)
			var py: float = round(end.y * f)
			var top: float = py - round(lerpf(height, h2(), f)) + 2
			var bot: float = py - post_base
			if bot > top:
				draw_rect(Rect2(px, top, 1, bot - top), Color(0.72, 0.86, 0.96, 0.22))
	if not board and kind != "hubba" and kind != "cable":
		var gap := 90.0 if slide or kind == "girder" else 40.0
		var cnt := maxi(2, int(round(n / gap)) + 1)
		for i in cnt:
			var f := (3.0 + (n - 6.0) * float(i) / (cnt - 1)) / n
			var px: float = round(end.x * f)
			var py: float = round(end.y * f)
			var z := lerpf(height, h2(), f)
			var top: float = py - z
			var bot: float = py - post_base
			if bot - top > 1:
				var pw := 3 if slide else 2
				draw_rect(Rect2(px, top, pw, bot - top), post)
				if slide:
					draw_rect(Rect2(px, top, 1, bot - top), Color("#97a4bc"))
				draw_rect(Rect2(px - 1, bot - 1, pw + 2, 1), Color("#2a2e40"))
	# Bar: Schritt für Schritt entlang der Hauptachse (pixelgenau, auch schräg/diagonal, ohne Lücken)
	var prev_sy := INF
	for i in n + 1:
		var f := float(i) / n
		var px: float = round(end.x * f)
		var py: float = round(end.y * f)
		var sy: float = py - round(lerpf(height, h2(), f))
		if horiz:
			var ps: float = sy if prev_sy == INF else prev_sy
			var ya: float = minf(sy, ps) - th + 1
			var hh: float = absf(sy - ps) + th
			draw_rect(Rect2(px, ya, 1, hh), bar)
			draw_rect(Rect2(px, sy - th + 1, 1, 1), hi)
			if slide:
				draw_rect(Rect2(px, ya + hh - 2, 1, 2), lo)
				draw_rect(Rect2(px, sy - th + 3, 1, 1), Color("#ffe58a"))
			elif kind == "hubba":
				draw_rect(Rect2(px, ya + 2, 1, 1), Color("#cfccc4"))
				draw_rect(Rect2(px, ya + hh - 3, 1, 3), lo)
			elif kind == "girder":
				draw_rect(Rect2(px, ya + hh - 1, 1, 1), lo)
				if (int(px) % 8) < 1 or (int(px + hh) % 8) < 1:
					draw_rect(Rect2(px, ya + 1, 1, hh - 2), lo)
			elif board:
				draw_rect(Rect2(px, ya + hh - 1, 1, 1), lo)
		else:
			var w := 7 if slide else (8 if kind == "hubba" else th)
			var x0: float = px - (4 if slide else (4 if kind == "hubba" else 1))
			var y1: float = sy - 1
			var y2: float = y1 if prev_sy == INF else prev_sy - 1
			var ya2: float = minf(y1, y2)
			var hh2: float = absf(y2 - y1) + 1
			draw_rect(Rect2(x0, ya2, w, hh2), bar)
			draw_rect(Rect2(x0, ya2, 1, hh2), hi)
			if slide:
				draw_rect(Rect2(x0 + w - 2, ya2, 2, hh2), lo)
				draw_rect(Rect2(x0 + 2, ya2, 1, hh2), Color("#ffe58a"))
		prev_sy = sy
	if kind == "log":
		for i in range(10, n, 26):
			var f := float(i) / n
			draw_rect(Rect2(round(end.x * f), round(end.y * f) - round(lerpf(height, h2(), f)) - 2, 2, 1), Color("#5a3a20"))
	if board:
		# Sprungbrett: dunkle Kante unten, Halterung am Anfang
		draw_rect(Rect2(-2, -height - 2, 6, height - post_base + 2), Color("#3f7fb8"))
		draw_rect(Rect2(-2, -height - 2, 2, height - post_base + 2), Color("#78b4e6"))


func _shadow_mode_changed() -> void:
	var sh := get_node_or_null("Shade")
	if sh:
		sh.queue_redraw()
