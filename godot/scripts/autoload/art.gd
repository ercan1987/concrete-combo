@tool
extends Node
## Grafik-Caches: umgefärbte Skater-Sprites, Porträts, Item-Icons, Bodentexturen, Schriften.

const ATLAS := preload("res://assets/art/skater_atlas.png")
const PORTRAIT := preload("res://assets/art/skater_portrait.png")
const FONT_FILE := preload("res://assets/fonts/PixelifySans.ttf")
## Ersatzschrift für Pfeile/Symbole, die die Pixelschrift nicht hat (DejaVu Sans, freie Lizenz)
const FONT_SYMBOLS := preload("res://assets/fonts/SymbolsFallback.ttf")

## Frames im Sprite-Atlas (aus deinem Sprite-Sheet): Position, Größe, Ankerpunkt (Füße)
const FRAMES := [
	{"x": 0, "y": 0, "w": 25, "h": 49, "ax": 13, "ay": 47}, {"x": 27, "y": 1, "w": 24, "h": 48, "ax": 12, "ay": 45}, {"x": 53, "y": 1, "w": 24, "h": 48, "ax": 11, "ay": 46},
]
## Rollen der Frames
const FR := {"idle": 0, "idle2": 1, "idle3": 2, "stumble": 4, "run": 6, "push": 7, "ride": 9, "low": 10, "ride2": 11, "bal": 12, "up": 13, "down": 14, "tuck": 15, "squat": 16}

var frames: Array = []
var font_bold: FontVariation
var font_semi: FontVariation
var _sets := {}
var _ports := {}
var _icons := {}
var _mats := {}


func _init() -> void:
	frames = _load_frames()
	font_bold = FontVariation.new()
	font_bold.base_font = FONT_FILE
	font_bold.variation_opentype = {"wght": 700}
	font_bold.opentype_features = {"liga": 0, "clig": 0}
	font_bold.fallbacks = [FONT_SYMBOLS]
	font_semi = FontVariation.new()
	font_semi.base_font = FONT_FILE
	font_semi.variation_opentype = {"wght": 600}
	font_semi.opentype_features = {"liga": 0, "clig": 0}
	font_semi.fallbacks = [FONT_SYMBOLS]


func _load_frames() -> Array:
	var f := FileAccess.open("res://assets/art/skater_frames.json", FileAccess.READ)
	if f:
		var j = JSON.parse_string(f.get_as_text())
		if j is Array:
			return j
	return FRAMES


## Theme-Tönung (wie TCOL der HTML5-Version)
static func tcol(th: Dictionary, c: Array) -> Array:
	var n := 0.62 if th.night else 1.0
	return [c[0] * th.tint[0] * n, c[1] * th.tint[1] * n, c[2] * th.tint[2] * n]


static func C(th: Dictionary, c: Array, a: float = 1.0) -> Color:
	return CC.rgb(tcol(th, c), a)


func mat_tex(mat: String) -> Texture2D:
	if not _mats.has(mat):
		var p := "res://assets/art/materials/%s.png" % mat
		_mats[mat] = load(p) if ResourceLoader.exists(p) else load("res://assets/art/materials/concrete.png")
	return _mats[mat]


# ---------- Skater-Umfärbung ----------

static func classify(h: float, s: float, v: float) -> String:
	if v < 0.2: return ""
	if h >= 212 and h <= 238 and s >= 0.55 and v >= 0.3: return "hair"
	if (h >= 328 or h <= 25) and s < 0.42 and v >= 0.55: return "skin"
	if s < 0.15 and v >= 0.6: return "shirt"
	if (h >= 312 or h <= 15) and s >= 0.5 and v >= 0.28: return "acc"
	if h >= 278 and h <= 352 and s >= 0.22 and v >= 0.2 and v < 0.55: return "pants"
	if h >= 236 and h <= 278 and s < 0.56 and v >= 0.2: return "jacket"
	return ""


static func _recolor(img: Image, rx: int, ry: int, w: int, h: int, c: Dictionary, board, board_from: int) -> void:
	for y in h:
		for x in w:
			var px := img.get_pixel(rx + x, ry + y)
			if px.a <= 0.0:
				continue
			var hsv := CC.rgb2hsv(px.r8, px.g8, px.b8)
			var k := classify(hsv.x, hsv.y, hsv.z)
			if board != null and board_from >= 0 and y >= board_from and (k == "acc" or k == "pants" or ((hsv.x >= 280 or hsv.x <= 25) and hsv.y > 0.25 and hsv.z >= 0.2)):
				var q := CC.hsv2rgb(board.h, minf(1.0, hsv.y * board.s / 0.6), minf(1.0, hsv.z * board.vm))
				img.set_pixel(rx + x, ry + y, Color(q[0] / 255.0, q[1] / 255.0, q[2] / 255.0, px.a))
				continue
			if k == "" or not c.has(k):
				continue
			var t: Array = c[k]
			var sat := 0.0 if float(t[1]) == 0.0 else minf(1.0, t[1] * (1.0 if k == "skin" else maxf(0.5, hsv.y / 0.6)))
			var q2 := CC.hsv2rgb(fmod(t[0], 360.0), sat, minf(1.0, hsv.z * t[2]))
			img.set_pixel(rx + x, ry + y, Color(q2[0] / 255.0, q2[1] / 255.0, q2[2] / 255.0, px.a))


## Umgefärbter Atlas für Skater/Outfit/Board (gecacht)
func skater_tex(ci: int, skin: int, board_idx: int) -> Texture2D:
	var key := "%d|%d|%d" % [ci, skin, board_idx]
	if _sets.has(key):
		return _sets[key]
	var ch: Dictionary = Data.CHARS[ci]
	var sk: Dictionary = ch.skins[skin] if skin < ch.skins.size() else ch.skins[0]
	var bd: Dictionary = Data.BOARDS[board_idx] if board_idx < Data.BOARDS.size() else Data.BOARDS[0]
	var img: Image = ATLAS.get_image().duplicate()
	img.convert(Image.FORMAT_RGBA8)
	for i in frames.size():
		var f: Dictionary = frames[i]
		var bf := -1
		if i >= 7 and i <= 15:
			bf = int(f.ay) - (12 if (i == 13 or i == 14) else 7)
		_recolor(img, int(f.x), int(f.y), int(f.w), int(f.h), sk.c, bd, bf)
	var tex := ImageTexture.create_from_image(img)
	_sets[key] = tex
	return tex


func portrait(ci: int, skin: int) -> Texture2D:
	var key := "%d|%d" % [ci, skin]
	if _ports.has(key):
		return _ports[key]
	var ch: Dictionary = Data.CHARS[ci]
	var sk: Dictionary = ch.skins[skin] if skin < ch.skins.size() else ch.skins[0]
	var img: Image = PORTRAIT.get_image().duplicate()
	img.convert(Image.FORMAT_RGBA8)
	_recolor(img, 0, 0, img.get_width(), img.get_height(), sk.c, null, -1)
	var tex := ImageTexture.create_from_image(img)
	_ports[key] = tex
	return tex


## Skater-Frame zeichnen, Füße an (sx, sy)
func draw_skater(ci: CanvasItem, tex: Texture2D, frame: int, left: bool, sx: float, sy: float, alpha: float = 1.0) -> void:
	var f: Dictionary = frames[frame]
	var src := Rect2(f.x, f.y, f.w, f.h)
	var ax: float = (f.w - 1 - f.ax) if left else f.ax
	var dst := Rect2(round(sx - ax), round(sy - f.ay), f.w, f.h)
	if left:
		ci.draw_set_transform(Vector2(dst.position.x * 2 + dst.size.x, 0), 0.0, Vector2(-1, 1))
	ci.draw_texture_rect_region(tex, dst, src, Color(1, 1, 1, alpha))
	if left:
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Seitenansicht-Board für Flip-Animationen
func draw_side_board(ci: CanvasItem, cx: float, cy: float, ws: float, ls: float, tilt: float, board_idx: int) -> void:
	var bd: Dictionary = Data.BOARDS[board_idx] if board_idx < Data.BOARDS.size() else Data.BOARDS[0]
	var rim := CC.rgb(CC.hsv2rgb(bd.h, bd.s, minf(1.0, 0.75 * bd.vm)))
	var rimd := CC.rgb(CC.hsv2rgb(bd.h, bd.s, minf(1.0, 0.45 * bd.vm)))
	var L := maxi(2, int(round(13 * absf(ls))))
	var th := maxi(1, int(round(3 * absf(ws))))
	var under := ws < 0
	for i in range(-L, L + 1):
		var yy: float = round(cy + i * tilt)
		ci.draw_rect(Rect2(cx + i, yy - th, 1, th + 2), Color("#120f22"))
		ci.draw_rect(Rect2(cx + i, yy - th + 1, 1, th), rim if under else Color("#2a2236"))
		if absi(i) < L - 1:
			ci.draw_rect(Rect2(cx + i, (yy - th + 1) if under else yy, 1, 1), rimd if under else rim)
	if absf(ws) > 0.4 and absf(ls) > 0.5:
		var wy := (cy - th - 2) if under else (cy + 2)
		for wx in [-9, 8]:
			ci.draw_rect(Rect2(cx + round(wx * ls), round(wy + wx * tilt), 2, 2), Color("#e8dcd0"))


# ---------- Item-Icons ----------

func item_icon(kind: String) -> Texture2D:
	if _icons.has(kind):
		return _icons[kind]
	var img := Pix.make(14, 14)
	var F := func(col: String, x: int, y: int, w: int, h: int): Pix.F(img, Color(col), x, y, w, h)
	match kind:
		"wrench":
			F.call("#ffcc4d", 3, 8, 2, 2); F.call("#ffcc4d", 5, 6, 2, 2); F.call("#ffcc4d", 7, 4, 2, 2); F.call("#ffcc4d", 7, 1, 5, 2); F.call("#ffcc4d", 7, 1, 2, 4); F.call("#ffcc4d", 10, 1, 2, 4); F.call("#fff1b0", 7, 4, 1, 1)
		"book":
			F.call("#3a7bd5", 2, 2, 10, 10); F.call("#5f9cf0", 2, 2, 10, 2); F.call("#ffffff", 3, 4, 8, 1); F.call("#ffffff", 3, 6, 6, 1); F.call("#ffd166", 9, 2, 2, 10)
		"ring":
			F.call("#ff5a4a", 3, 2, 8, 2); F.call("#ff5a4a", 3, 10, 8, 2); F.call("#ff5a4a", 2, 3, 2, 8); F.call("#ff5a4a", 10, 3, 2, 8)
			F.call("#ffffff", 2, 6, 2, 2); F.call("#ffffff", 10, 6, 2, 2); F.call("#ffffff", 6, 2, 2, 2); F.call("#ffffff", 6, 10, 2, 2)
		"bag":
			F.call("#ff6b81", 3, 5, 8, 8); F.call("#ff99aa", 3, 5, 8, 2); F.call("#2a1a30", 5, 2, 1, 3); F.call("#2a1a30", 8, 2, 1, 3); F.call("#2a1a30", 5, 2, 4, 1)
		"bearing":
			Pix.disc(img, 7, 7, 5, Color("#c9d0de")); Pix.disc(img, 7, 7, 3, Color("#4a5068")); Pix.disc(img, 7, 7, 1, Color("#f4f7fc")); F.call("#ffffff", 5, 3, 2, 1)
		"neon":
			F.call("#ff4fd8", 2, 5, 10, 4); F.call("#ffc0f0", 3, 6, 8, 2); F.call("#888888", 1, 5, 1, 4); F.call("#888888", 12, 5, 1, 4)
		"spray":
			F.call("#3ddc97", 4, 4, 6, 9); F.call("#7ff0c0", 4, 4, 2, 9); F.call("#dddddd", 5, 1, 4, 3); F.call("#222222", 6, 0, 2, 1)
		"feather":
			for i in 9:
				F.call("#dfe6f0" if i % 2 else "#ffffff", 3 + i, 10 - i, 3, 2)
			F.call("#8a94a8", 2, 11, 2, 2)
		"crystal":
			F.call("#bff9ff", 6, 1, 2, 12); F.call("#bff9ff", 1, 6, 12, 2); F.call("#ffffff", 3, 3, 2, 2); F.call("#ffffff", 9, 9, 2, 2); F.call("#ffffff", 9, 3, 2, 2); F.call("#ffffff", 3, 9, 2, 2)
		"gear":
			Pix.disc(img, 7, 7, 5, Color("#c0c4cc"))
			for ab in [[6, 0], [6, 12], [0, 6], [12, 6], [2, 2], [10, 10], [10, 2], [2, 10]]:
				F.call("#c0c4cc", ab[0], ab[1], 2, 2)
			Pix.disc(img, 7, 7, 2, Color("#4a5068"))
		"tape":
			# goldenes Kugellager (Geheimobjekt)
			Pix.disc(img, 7, 7, 6, Color("#ffd166"))
			Pix.disc(img, 7, 7, 4, Color("#b8862a"))
			for ab in [[6, 2], [6, 10], [2, 6], [10, 6], [3, 3], [9, 9], [9, 3], [3, 9]]:
				F.call("#fff2b8", ab[0], ab[1], 2, 2)
			Pix.disc(img, 7, 7, 2, Color("#3a2a10"))
	Pix.outline(img, Color("#141228"))
	var tex := ImageTexture.create_from_image(img)
	_icons[kind] = tex
	return tex


## Vorschaubild eines Levels (assets/art/thumbs/<id>.png, erzeugt mit tools/gen_thumbs.py)
var _thumbs := {}


func level_thumb(id: String) -> Texture2D:
	if not _thumbs.has(id):
		var p := "res://assets/art/thumbs/%s.png" % id
		_thumbs[id] = load(p) if ResourceLoader.exists(p) else null
	return _thumbs[id]
