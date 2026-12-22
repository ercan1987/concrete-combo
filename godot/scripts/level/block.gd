@tool
class_name SkateBlock
extends SkatePiece
## Außenbereich: nicht befahrbare Fläche, die dem Level einen unregelmäßigen Umriss gibt (wirkt wie die Levelwand).
## Aussehen je nach Umgebung: Mauer, Hecke/Grün, Dächer (Häuserblock), Schnee oder unsichtbar (z. B. über Wasser).

@export var size := Vector2i(200, 200):
	set(v): size = v.max(Vector2i(8, 8)); _changed()
@export_enum("wall", "green", "roofs", "snow", "none") var look := "wall":
	set(v): look = v; _changed()
## Vorderseite (Südkante) mit sichtbarer Wand/Fassade zeichnen
@export var face := true:
	set(v): face = v; _changed()


func _rebuild() -> void:
	z_as_relative = false
	z_index = Z_SHADE
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED


func _draw() -> void:
	if look == "none":
		return
	var t := th()
	var w := float(size.x)
	var h := float(size.y)
	var night: bool = t.night
	var n := 0.62 if night else 1.0
	var side := Color(t.side)
	# weiche Umgebungsverdeckung auf dem Boden rund um den Block
	for i in 4:
		var a: float = [0.2, 0.12, 0.07, 0.03][i]
		var c := Color(0.04, 0.02, 0.1, a)
		var o := 3.0 * (i + 1)
		draw_rect(Rect2(-o, -o, w + 2 * o, 3), c)
		draw_rect(Rect2(-o, h + o - 3, w + 2 * o, 3), c)
		draw_rect(Rect2(-o, -o + 3, 3, h + 2 * o - 6), c)
		draw_rect(Rect2(w + o - 3, -o + 3, 3, h + 2 * o - 6), c)
	var fh := 0.0
	if face:
		fh = minf(h * 0.5, float({"wall": 22.0, "green": 14.0, "roofs": 34.0, "snow": 12.0}.get(look, 20.0)))
	var top_h := h - fh
	var src := Rect2(position.x, position.y, w, top_h)
	match look:
		"green":
			draw_texture_rect_region(Art.mat_tex("grass"), Rect2(0, 0, w, top_h), src, Color(0.62 * n, 0.72 * n, 0.6 * n))
			var nb := int(w * top_h / 2200.0)
			for i in nb:
				var bx := CC.hash2(i, int(position.x)) * w
				var by := CC.hash2(int(position.y), i) * top_h
				var r := 7.0 + CC.hash2(i, 7) * 12.0
				draw_circle(Vector2(bx + 2, by + 3), r, Color(0.05, 0.1, 0.06, 0.35))
				draw_circle(Vector2(bx, by), r, Color(0.16 * n, 0.32 * n, 0.18 * n))
				draw_circle(Vector2(bx - r * 0.3, by - r * 0.3), r * 0.6, Color(0.24 * n, 0.44 * n, 0.24 * n))
			draw_rect(Rect2(0, 0, w, 2), Color(1, 1, 1, 0.1))
		"roofs":
			draw_texture_rect_region(Art.mat_tex("gravel"), Rect2(0, 0, w, top_h), src, Color(0.55 * n, 0.52 * n, 0.56 * n))
			# Dachkanten (Brüstung) und ein paar Aufbauten
			var pc := side.lightened(0.35)
			draw_rect(Rect2(0, 0, w, 4), pc); draw_rect(Rect2(0, 0, 4, top_h), pc); draw_rect(Rect2(w - 4, 0, 4, top_h), pc)
			draw_rect(Rect2(0, top_h - 4, w, 4), pc.darkened(0.15))
			var na := int(w * top_h / 26000.0)
			for i in na:
				var ax := 14 + CC.hash2(i, int(position.x) + 3) * maxf(1, w - 60)
				var ay := 14 + CC.hash2(int(position.y) + 3, i) * maxf(1, top_h - 50)
				var aw := 18.0 + CC.hash2(i, 11) * 26.0
				draw_rect(Rect2(ax + 3, ay + 4, aw, 18), Color(0, 0, 0, 0.25))
				draw_rect(Rect2(ax, ay, aw, 18), Color(0.62 * n, 0.64 * n, 0.7 * n))
				draw_rect(Rect2(ax, ay, aw, 3), Color(0.8 * n, 0.82 * n, 0.88 * n))
		"snow":
			draw_texture_rect_region(Art.mat_tex("snow"), Rect2(0, 0, w, top_h), src, Color(0.86, 0.9, 0.98))
			var nt := int(w * top_h / 5200.0)
			for i in nt:
				var tx := CC.hash2(i, int(position.x)) * w
				var ty := CC.hash2(int(position.y), i) * top_h
				var s := 6.0 + CC.hash2(i, 5) * 8.0
				draw_circle(Vector2(tx + 3, ty + 4), s, Color(0.3, 0.36, 0.5, 0.22))
				draw_colored_polygon(PackedVector2Array([Vector2(tx, ty - s * 1.6), Vector2(tx - s, ty + s * 0.6), Vector2(tx + s, ty + s * 0.6)]), Color("#2f5a46"))
				draw_colored_polygon(PackedVector2Array([Vector2(tx, ty - s * 1.6), Vector2(tx - s * 0.5, ty - s * 0.4), Vector2(tx + s * 0.5, ty - s * 0.4)]), Color("#eef4ff"))
		_:
			draw_texture_rect_region(Art.mat_tex("concrete"), Rect2(0, 0, w, top_h), src, side.lightened(0.25) * Color(n, n, n))
			draw_rect(Rect2(0, 0, w, 3), side.lightened(0.5))
			draw_rect(Rect2(0, 0, 2, top_h), side.lightened(0.35))
			draw_rect(Rect2(w - 2, 0, 2, top_h), side.darkened(0.2))
	if fh <= 0:
		return
	# Vorderseite (sichtbare Wand nach Süden)
	var y0 := top_h
	match look:
		"green":
			draw_rect(Rect2(0, y0, w, fh), Color(0.12 * n, 0.24 * n, 0.13 * n))
			for i in int(w / 6.0):
				var lx := i * 6.0 + CC.hash2(i, int(position.y)) * 4.0
				draw_rect(Rect2(lx, y0 + 2 + CC.hash2(i, 3) * (fh - 6), 3, 3), Color(0.22 * n, 0.42 * n, 0.22 * n))
			draw_rect(Rect2(0, y0, w, 2), Color(0.3 * n, 0.52 * n, 0.3 * n))
		"roofs":
			var fc := side.lightened(0.12)
			draw_rect(Rect2(0, y0, w, fh), fc)
			draw_rect(Rect2(0, y0, w, 3), side.lightened(0.4))
			var lit := Color("#ffd98a") if night else Color("#9fd2ec")
			var wx := 10.0
			var k := 0
			while wx < w - 18:
				var on := not night or CC.hash2(k, int(position.y)) > 0.45
				draw_rect(Rect2(wx - 1, y0 + 8, 16, 14), side.darkened(0.45))
				draw_rect(Rect2(wx, y0 + 9, 14, 12), lit if on else side.darkened(0.3))
				if on and not night:
					draw_rect(Rect2(wx, y0 + 9, 14, 4), Color("#d8f0fb"))
				wx += 26.0
				k += 1
			draw_rect(Rect2(0, y0 + fh - 3, w, 3), side.darkened(0.4))
		"snow":
			draw_rect(Rect2(0, y0, w, fh), Color("#c8d6ec"))
			draw_rect(Rect2(0, y0, w, 3), Color("#f4f8ff"))
			draw_rect(Rect2(0, y0 + fh - 3, w, 3), Color("#9aaccc"))
		_:
			draw_rect(Rect2(0, y0, w, fh), side * Color(n, n, n))
			draw_rect(Rect2(0, y0, w, 2), side.lightened(0.45))
			var sx := 0.0
			while sx < w:
				draw_rect(Rect2(sx, y0 + 2, 1, fh - 4), side.darkened(0.3))
				sx += 32.0
			draw_rect(Rect2(0, y0 + fh - 2, w, 2), side.darkened(0.45))
	# Schlagschatten der Wand auf den Boden davor
	draw_rect(Rect2(0, h, w, 4), Color(0, 0, 0, 0.18))
	draw_rect(Rect2(0, h + 4, w, 3), Color(0, 0, 0, 0.08))
