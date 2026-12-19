@tool
class_name SkateDecor
extends SkatePiece
## Deko-Objekt (Baum, Laterne, Fass, Hydrant …). Position = Fußpunkt.
## Viele Deko-Objekte sind fest (man prallt ab), Laternen und Neonschilder leuchten.

@export_enum("tree", "bush", "pine", "palm", "lamp", "barrel", "cone", "bin", "bollard", "hoop", "neon", "snowman", "mannequin", "plant", "hydrant", "forklift", "furnace", "dish", "crane", "umbrella", "lounger", "lifeguard", "ladder", "shower", "buoy", "flag") var kind := "tree":
	set(v): kind = v; _changed()
## Farbvariante (Fass, Schaufensterpuppe)
@export_range(0, 2) var variant := 0:
	set(v): variant = v; _changed()
## Neonschild: Text und Farbe
@export var text := "OPEN":
	set(v): text = v; _changed()
@export var neon_color := Color("#ff4fd8"):
	set(v): neon_color = v; _changed()
## Steht auf einer Kiste/einem Deck dieser Höhe
@export_range(0, 200) var elev := 0:
	set(v): elev = v; _changed()
## Node liegt so viel weiter unten als der Fußpunkt (Tiefensortierung vor dem Deck, auf dem die Deko steht)
@export_range(0, 800, 0.1) var sort_add := 0.0:
	set(v): sort_add = v; _changed()

## Feste Grundfläche [Breite, Tiefe, Höhe]
const SOLID := {"barrel": [12, 8, 14], "bin": [10, 7, 14], "bollard": [6, 4, 10], "tree": [8, 6, 90], "pine": [8, 6, 90], "palm": [6, 5, 90], "lamp": [4, 3, 90],
	"hoop": [6, 4, 90], "snowman": [14, 8, 22], "mannequin": [8, 6, 90], "plant": [12, 8, 18], "hydrant": [6, 4, 10], "forklift": [26, 18, 22],
	"furnace": [34, 20, 90], "dish": [14, 10, 16], "bush": [18, 10, 12], "crane": [18, 18, 99],
	"umbrella": [4, 3, 60], "lifeguard": [20, 10, 90], "shower": [4, 3, 60], "buoy": [4, 3, 30], "flag": [4, 3, 99]}
## Lichtquelle [Radius, Farbe] (Farbe null = Neonfarbe)
const LIGHT := {"lamp": [150, [255, 214, 140]], "neon": [110, null], "furnace": [160, [255, 120, 40]]}

var _tex: ImageTexture
var _anchor := Vector2.ZERO


func _rebuild() -> void:
	if not Engine.is_editor_hint():
		var sw := {"tree": 1.6, "palm": 2.2, "pine": 1.2, "bush": 0.8, "plant": 0.7, "flag": 1.4, "umbrella": 0.3}
		material = sway_mat(sw[kind], int(position.x + position.y)) if sw.has(kind) else prop_mat()
	if not _defer():
		var r := sprite(th())
		_tex = ImageTexture.create_from_image(r[0])
		_anchor = r[1]
	# Leuchtende Deko bekommt automatisch einen Lichtkegel
	var old := get_node_or_null("DecorLight")
	if LIGHT.has(kind):
		var li: SkateLight = old if old is SkateLight else null
		if li == null:
			if old: old.queue_free()
			li = SkateLight.new()
			li.name = "DecorLight"
			add_child(li, false, Node.INTERNAL_MODE_FRONT)
		var L: Array = LIGHT[kind]
		li.position = Vector2(0, (-6 if kind == "lamp" else 0) - elev - sort_add)
		li.radius = L[0]
		li.color = neon_color if L[1] == null else Color8(L[1][0], L[1][1], L[1][2])
	elif old:
		old.queue_free()


func _draw() -> void:
	if _tex:
		draw_texture(_tex, -_anchor - Vector2(0, elev + sort_add))


func sprite(t: Dictionary) -> Array:
	var img: Image
	var ax := 0
	var ay := 0
	var C := func(a: Array) -> Color: return Art.C(t, a)
	var k := kind
	var white := [255, 255, 255]
	var black := [0, 0, 0]
	match k:
		"tree", "bush":
			var big := k == "tree"
			img = Pix.make(44 if big else 24, 60 if big else 18); ax = 22 if big else 12; ay = 58 if big else 16
			if big:
				Pix.F(img, C.call([110, 74, 48]), 19, 34, 6, 24); Pix.F(img, C.call([86, 56, 36]), 23, 34, 2, 24)
			var cy := 22 if big else 9
			var rr := 16 if big else 8
			var g0: Color = C.call([52, 112, 62])
			var g1: Color = C.call([72, 146, 74])
			var g2: Color = C.call([110, 184, 96])
			Pix.disc(img, ax - (8 if big else 4), cy + 3, rr - 4, g0); Pix.disc(img, ax + (8 if big else 4), cy + 3, rr - 4, g0)
			Pix.disc(img, ax, cy, rr, g0); Pix.disc(img, ax - 2, cy - 2, rr - 3, g1); Pix.disc(img, ax - 5, cy - 6, maxi(2, rr - 9), g2)
			for i in 10:
				Pix.F(img, g2, ax - rr + int(CC.hash2(i, int(position.x)) * rr * 2), cy - rr + int(CC.hash2(int(position.y), i) * rr * 1.4), 2, 1)
			if level() and level().theme == "winter":
				Pix.F(img, Color("#f4fbff"), ax - 10, cy - rr + 2, 20, 3); Pix.F(img, Color("#f4fbff"), ax - 14, cy - 4, 6, 2)
			Pix.outline(img, Color("#1d2a22"))
		"pine":
			img = Pix.make(36, 64); ax = 18; ay = 62
			Pix.F(img, C.call([100, 70, 46]), 16, 50, 5, 12)
			for tt in 3:
				var y0 := 6 + tt * 14
				var hh := 20
				for i in hh:
					var w := int(float(i) / hh * (10 + tt * 3))
					Pix.F(img, C.call([44, 104, 72] if i % 3 else [36, 88, 62]), 18 - w, y0 + i, w * 2 + 1, 1)
				Pix.F(img, Color("#f4fbff"), 18 - 6 - tt * 2, y0 + hh - 3, 12 + tt * 4, 2); Pix.F(img, Color("#f4fbff"), 17, y0, 3, 2)
			Pix.outline(img, Color("#16261e"))
		"palm":
			img = Pix.make(50, 64); ax = 25; ay = 62
			for i in 40:
				Pix.F(img, C.call([150, 110, 70] if i % 4 < 2 else [126, 90, 56]), 24 + int(round(sin(i / 12.0) * 3)), 22 + i, 4, 1)
			for d in [[-1, 0], [1, 0], [-0.7, 0.6], [0.7, 0.6], [0, -1], [-0.6, -0.7], [0.6, -0.7]]:
				for i in 18:
					Pix.F(img, C.call([96, 170, 80] if i > 12 else [60, 130, 64]), 25 + int(round(d[0] * i)), 22 + int(round(d[1] * i * 0.6 + i * i * 0.02)), 3, 2)
			Pix.outline(img, Color("#1d2a22"))
		"lamp":
			img = Pix.make(16, 66); ax = 8; ay = 64
			Pix.F(img, Color("#22263a"), 4, 4, 8, 60); Pix.F(img, Color("#343a54"), 4, 4, 2, 60); Pix.F(img, Color("#1a1d2c"), 10, 4, 2, 60)
			Pix.F(img, Color("#9fd8ff"), 6, 8, 4, 10); Pix.F(img, Color("#e6f6ff"), 7, 9, 2, 4); Pix.F(img, Color("#5aa0e0"), 6, 16, 4, 2); Pix.F(img, Color("#1a1d2c"), 2, 60, 12, 4)
			Pix.outline(img, Color("#0e0c1c"))
		"barrel":
			var col: Array = [[200, 64, 60], [52, 104, 170], [226, 170, 46]][variant % 3]
			img = Pix.make(14, 20); ax = 7; ay = 19
			Pix.F(img, C.call(col), 1, 4, 12, 15); Pix.F(img, C.call(CC.mixc(col, white, 0.25)), 2, 4, 3, 15); Pix.F(img, C.call(CC.mixc(col, black, 0.3)), 11, 4, 2, 15)
			Pix.F(img, C.call(CC.mixc(col, black, 0.35)), 1, 8, 12, 1); Pix.F(img, C.call(CC.mixc(col, black, 0.35)), 1, 14, 12, 1)
			Pix.F(img, C.call(CC.mixc(col, white, 0.15)), 1, 1, 12, 4); Pix.F(img, C.call(CC.mixc(col, black, 0.4)), 4, 2, 6, 2)
			Pix.outline(img, Color("#1a1222"))
		"cone":
			img = Pix.make(10, 14); ax = 5; ay = 13
			Pix.F(img, C.call([60, 60, 70]), 0, 11, 10, 2)
			for i in 10:
				var w := 1 + int(i / 2.5)
				Pix.F(img, C.call([250, 250, 250] if (i > 3 and i < 6) else [255, 120, 40]), 5 - w, 1 + i, w * 2, 1)
			Pix.outline(img, Color("#1a1222"))
		"bin":
			img = Pix.make(12, 18); ax = 6; ay = 17
			Pix.F(img, C.call([70, 120, 90]), 1, 4, 10, 13); Pix.F(img, C.call([96, 150, 112]), 2, 4, 2, 13); Pix.F(img, C.call([50, 90, 66]), 1, 2, 10, 3)
			for i in range(3, 11, 3):
				Pix.F(img, C.call([56, 100, 74]), i, 6, 1, 9)
			Pix.outline(img, Color("#141a16"))
		"bollard":
			img = Pix.make(8, 14); ax = 4; ay = 13
			Pix.F(img, C.call([60, 60, 70]), 1, 2, 6, 11); Pix.F(img, Color("#f0c440"), 1, 4, 6, 2); Pix.F(img, Color("#f0c440"), 1, 8, 6, 2); Pix.F(img, C.call([90, 90, 100]), 2, 1, 4, 2)
			Pix.outline(img, Color("#141020"))
		"hoop":
			img = Pix.make(20, 68); ax = 10; ay = 66
			Pix.F(img, C.call([80, 84, 100]), 9, 14, 3, 52); Pix.F(img, Color("#f4f4f8"), 2, 2, 16, 11); Pix.F(img, Color("#ff6b4a"), 6, 6, 8, 1)
			Pix.F(img, Color("#ff6b4a"), 6, 6, 1, 4); Pix.F(img, Color("#ff6b4a"), 13, 6, 1, 4); Pix.F(img, Color("#ff8c42"), 5, 13, 10, 2)
			Pix.outline(img, Color("#141020"))
		"neon":
			var w := Pix.ptext_w(text, 2) + 8
			img = Pix.make(w, 40); ax = w / 2; ay = 38
			Pix.F(img, C.call([50, 50, 64]), ax - 1, 16, 3, 22); Pix.F(img, Color("#140f24"), 0, 0, w, 16)
			Pix.F(img, neon_color, 0, 0, w, 1); Pix.F(img, neon_color, 0, 15, w, 1); Pix.ptext(img, text, 4, 3, neon_color, 2)
			Pix.outline(img, Color("#0a0614"))
		"snowman":
			img = Pix.make(20, 30); ax = 10; ay = 29
			Pix.disc(img, 10, 22, 7, Color("#f4fbff")); Pix.disc(img, 10, 11, 5, Color("#ffffff"))
			Pix.F(img, Color("#222222"), 8, 9, 1, 1); Pix.F(img, Color("#222222"), 11, 9, 1, 1); Pix.F(img, Color("#ff8c42"), 10, 11, 3, 1)
			Pix.F(img, Color("#d7263d"), 5, 15, 10, 2); Pix.F(img, Color("#222222"), 6, 3, 8, 3); Pix.F(img, Color("#222222"), 4, 5, 12, 1)
			Pix.outline(img, Color("#1a2030"))
		"mannequin":
			img = Pix.make(14, 34); ax = 7; ay = 33
			Pix.disc(img, 7, 5, 3, Color("#f4f4f8")); Pix.F(img, Color("#f4f4f8"), 4, 9, 6, 12)
			Pix.F(img, Color(["#ff6b81", "#7cf3ff", "#ffd166"][variant % 3]), 3, 10, 8, 8)
			Pix.F(img, Color("#f4f4f8"), 5, 21, 2, 10); Pix.F(img, Color("#f4f4f8"), 8, 21, 2, 10); Pix.F(img, C.call([80, 80, 90]), 2, 31, 10, 2)
			Pix.outline(img, Color("#1a1424"))
		"plant":
			img = Pix.make(18, 26); ax = 9; ay = 25
			Pix.F(img, C.call([196, 110, 70]), 4, 16, 10, 9); Pix.F(img, C.call([170, 90, 56]), 4, 16, 10, 2)
			for i in 9:
				var a := -PI / 2 + (i - 4) * 0.35
				for tt in 9:
					Pix.F(img, C.call([110, 190, 96] if tt > 5 else [60, 140, 70]), 9 + int(round(cos(a) * tt)), 16 + int(round(sin(a) * tt * 1.2)), 2, 1)
			Pix.outline(img, Color("#16201a"))
		"hydrant":
			img = Pix.make(10, 14); ax = 5; ay = 13
			Pix.F(img, Color("#d7263d"), 2, 3, 6, 10); Pix.F(img, Color("#ff5a6a"), 3, 3, 1, 10); Pix.F(img, Color("#d7263d"), 0, 6, 10, 2); Pix.F(img, Color("#b01c30"), 3, 1, 4, 2)
			Pix.outline(img, Color("#1a1018"))
		"forklift":
			img = Pix.make(34, 34); ax = 17; ay = 32
			Pix.F(img, C.call([240, 190, 40]), 4, 10, 20, 16); Pix.F(img, C.call([255, 214, 90]), 4, 10, 20, 3)
			Pix.F(img, C.call([60, 60, 70]), 8, 4, 2, 8); Pix.F(img, C.call([60, 60, 70]), 18, 4, 2, 8); Pix.F(img, C.call([60, 60, 70]), 8, 3, 12, 2)
			Pix.F(img, C.call([40, 40, 48]), 24, 4, 3, 26); Pix.F(img, C.call([120, 124, 136]), 26, 22, 6, 2)
			Pix.F(img, C.call([30, 30, 36]), 5, 24, 7, 7); Pix.F(img, C.call([30, 30, 36]), 17, 24, 7, 7)
			Pix.outline(img, Color("#141016"))
		"furnace":
			img = Pix.make(40, 48); ax = 20; ay = 46
			Pix.F(img, C.call([70, 50, 46]), 2, 6, 36, 40); Pix.F(img, C.call([90, 66, 60]), 2, 6, 36, 3)
			Pix.F(img, Color("#ff7a1a"), 10, 18, 20, 18); Pix.F(img, Color("#ffd27a"), 14, 22, 12, 12); Pix.F(img, Color("#fff2c0"), 17, 26, 6, 6)
			Pix.F(img, C.call([50, 34, 32]), 0, 2, 40, 5)
			Pix.outline(img, Color("#120808"))
		"dish":
			img = Pix.make(18, 20); ax = 9; ay = 19
			Pix.disc(img, 9, 8, 7, C.call([220, 224, 232])); Pix.disc(img, 8, 7, 4, C.call([190, 196, 208]))
			Pix.F(img, C.call([90, 94, 110]), 8, 14, 3, 5); Pix.F(img, C.call([60, 64, 80]), 5, 18, 9, 2)
			Pix.outline(img, Color("#141020"))
		"crane":
			img = Pix.make(70, 110); ax = 35; ay = 108
			Pix.F(img, C.call([240, 180, 40]), 30, 10, 8, 98)
			for i in range(12, 104, 6):
				Pix.bres(img, 30, i, 37, i + 6, C.call([180, 130, 20]))
			Pix.F(img, C.call([240, 180, 40]), 0, 8, 70, 6)
			for i in range(0, 70, 6):
				Pix.bres(img, i, 8, i + 6, 13, C.call([180, 130, 20]))
			Pix.F(img, C.call([60, 60, 70]), 58, 14, 1, 40); Pix.F(img, C.call([60, 60, 70]), 55, 54, 7, 4); Pix.F(img, C.call([90, 90, 100]), 26, 100, 16, 8)
			Pix.outline(img, Color("#141016"))
		"umbrella":
			var cols: Array = [[[226, 64, 60], [250, 246, 236]], [[52, 120, 200], [250, 246, 236]], [[250, 170, 40], [240, 96, 50]]][variant % 3]
			img = Pix.make(46, 58); ax = 23; ay = 57
			Pix.F(img, C.call([230, 230, 224]), 22, 14, 2, 43); Pix.F(img, C.call([170, 170, 166]), 23, 14, 1, 43)
			Pix.F(img, C.call([120, 120, 118]), 19, 55, 8, 2)
			for r in 13:
				var hw := mini(22, 3 + int(r * 1.7))
				for xx in range(-hw, hw + 1):
					var seg := int(floor((xx + 24) / 6.0)) % 2
					var c: Array = cols[seg]
					if xx > hw * 0.45: c = CC.mixc(c, black, 0.18)
					elif xx < -hw * 0.5 and r < 9: c = CC.mixc(c, white, 0.2)
					Pix.F(img, C.call(c), 23 + xx, 3 + r, 1, 1)
			for xx in range(-22, 23, 6):
				Pix.F(img, C.call(cols[0]), 23 + xx, 16, 3, 1)
			Pix.F(img, C.call([240, 240, 236]), 22, 1, 2, 2)
			Pix.outline(img, Color("#2a1e28"))
		"lounger":
			var tw: Array = [[236, 236, 228], [70, 140, 210], [226, 90, 80]][variant % 3]
			img = Pix.make(36, 16); ax = 18; ay = 14
			Pix.F(img, C.call([150, 150, 156]), 5, 11, 2, 4); Pix.F(img, C.call([150, 150, 156]), 29, 11, 2, 4)
			Pix.F(img, C.call([242, 242, 236]), 10, 8, 24, 4)
			for xx in range(11, 34, 3):
				Pix.F(img, C.call([206, 206, 200]), xx, 8, 1, 4)
			for i in 8:
				Pix.F(img, C.call([242, 242, 236]), 3 + i, 8 - int(i * 0.7), 2, 4)
			if variant > 0:
				Pix.F(img, C.call(tw), 14, 7, 16, 4); Pix.F(img, C.call(CC.mixc(tw, white, 0.3)), 14, 7, 16, 1)
			Pix.outline(img, Color("#3a3640"))
		"lifeguard":
			img = Pix.make(34, 76); ax = 17; ay = 75
			var wh: Array = [244, 244, 238]
			var sh: Array = [196, 196, 190]
			Pix.F(img, C.call(wh), 6, 34, 3, 41); Pix.F(img, C.call(sh), 25, 34, 3, 41)
			for yy in range(40, 74, 8):
				Pix.F(img, C.call(sh), 9, yy, 16, 1)
			Pix.bres(img, 8, 40, 25, 70, C.call(sh)); Pix.bres(img, 25, 40, 8, 70, C.call(sh))
			Pix.F(img, C.call([60, 130, 196]), 4, 30, 26, 5); Pix.F(img, C.call([90, 160, 220]), 4, 30, 26, 1)
			Pix.F(img, C.call(wh), 6, 12, 22, 18); Pix.F(img, C.call(sh), 24, 12, 4, 18)
			Pix.F(img, C.call([220, 48, 52]), 14, 15, 6, 12); Pix.F(img, C.call([220, 48, 52]), 11, 18, 12, 6)
			Pix.F(img, C.call([226, 64, 60]), 2, 2, 30, 5); Pix.F(img, C.call([250, 246, 236]), 8, 2, 6, 5); Pix.F(img, C.call([250, 246, 236]), 20, 2, 6, 5)
			Pix.F(img, C.call([200, 200, 196]), 16, 7, 2, 5)
			Pix.outline(img, Color("#2a2630"))
		"ladder":
			img = Pix.make(20, 30); ax = 10; ay = 29
			var ch: Color = C.call([214, 224, 238])
			var cd: Color = C.call([118, 128, 150])
			for side in [3, 15]:
				Pix.F(img, ch, side, 8, 2, 21); Pix.F(img, cd, side + 1, 8, 1, 21)
				Pix.F(img, ch, side, 4, 2, 4); Pix.F(img, ch, side + 1, 2, 2, 3)
			for yy in range(12, 28, 5):
				Pix.F(img, cd, 5, yy, 10, 1)
			Pix.outline(img, Color("#283040"))
		"shower":
			img = Pix.make(18, 64); ax = 8; ay = 63
			Pix.F(img, C.call([196, 204, 218]), 7, 6, 2, 56); Pix.F(img, C.call([126, 134, 152]), 8, 6, 1, 56)
			Pix.F(img, C.call([196, 204, 218]), 7, 5, 8, 2)
			Pix.disc(img, 14, 8, 2, C.call([170, 178, 194]))
			Pix.F(img, C.call([150, 156, 170]), 3, 60, 10, 3)
			for i in 3:
				Pix.F(img, C.call([170, 220, 250]), 12 + i, 12 + i * 5, 1, 2)
			Pix.outline(img, Color("#283040"))
		"buoy":
			img = Pix.make(20, 36); ax = 10; ay = 35
			Pix.F(img, C.call([132, 92, 58]), 9, 16, 3, 20); Pix.F(img, C.call([100, 68, 42]), 11, 16, 1, 20)
			for yy in range(-8, 9):
				for xx in range(-8, 9):
					var d := sqrt(xx * xx + yy * yy)
					if d <= 8 and d >= 3.6:
						var q := (1 if xx >= 0 else 0) + (2 if yy >= 0 else 0)
						var c: Array = [250, 120, 40] if q == 0 or q == 3 else [250, 246, 236]
						if xx + yy > 5: c = CC.mixc(c, black, 0.18)
						Pix.F(img, C.call(c), 10 + xx, 11 + yy, 1, 1)
			Pix.outline(img, Color("#2a1e18"))
		"flag":
			var fc: Array = [[52, 120, 200], [226, 64, 60], [60, 160, 110]][variant % 3]
			img = Pix.make(34, 104); ax = 4; ay = 103
			Pix.F(img, C.call([236, 236, 232]), 3, 4, 2, 100); Pix.F(img, C.call([170, 170, 168]), 4, 4, 1, 100)
			Pix.disc(img, 4, 3, 2, C.call([250, 210, 80]))
			for xx in range(6, 32):
				var wv := int(round(sin(xx * 0.35) * 1.5))
				Pix.F(img, C.call(fc), xx, 6 + wv, 1, 16)
				Pix.F(img, C.call([250, 246, 236]), xx, 11 + wv, 1, 5)
				if xx % 7 < 3: Pix.F(img, C.call(CC.mixc(fc, black, 0.15)), xx, 6 + wv, 1, 16)
			Pix.outline(img, Color("#202030"))
		_:
			img = Pix.make(8, 8); ax = 4; ay = 7
			Pix.F(img, Color("#ff00ff"), 0, 0, 8, 8)
	return [img, Vector2(ax, ay)]


func lazy_rect() -> Rect2:
	var up := 200.0 + elev + sort_add
	return Rect2(global_position - Vector2(80, up), Vector2(160, up + 100))
