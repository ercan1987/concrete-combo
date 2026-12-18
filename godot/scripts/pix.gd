class_name Pix
## Pixel-Malwerkzeuge für Images (Rechtecke, Kreise, Linien, Umriss, 3x5-Pixelschrift).
## Damit werden Kisten, Rampen, Deko und Wände prozedural gezeichnet.

const F3 := {"A": "010101111101101", "B": "110101110101110", "C": "011100100100011", "D": "110101101101110", "E": "111100110100111", "F": "111100110100100",
	"G": "011100101101011", "H": "101101111101101", "I": "111010010010111", "J": "001001001101010", "K": "101101110101101", "L": "100100100100111",
	"M": "101111111101101", "N": "110101101101101", "O": "010101101101010", "P": "110101110100100", "Q": "010101101110011", "R": "110101110101101",
	"S": "011100010001110", "T": "111010010010010", "U": "101101101101111", "V": "101101101101010", "W": "101101111111101", "X": "101101010101101",
	"Y": "101101010010010", "Z": "111001010100111", "0": "111101101101111", "1": "010110010010111", "2": "110001010100111", "3": "110001010001110",
	"4": "101101111001001", "5": "111100110001110", "6": "011100111101111", "7": "111001010010010", "8": "111101111101111", "9": "111101111001110",
	"-": "000000111000000", "!": "010010010000010", "/": "001001010100100", ".": "000000000000010", " ": "000000000000000"}


static func make(w: int, h: int) -> Image:
	return Image.create_empty(maxi(1, w), maxi(1, h), false, Image.FORMAT_RGBA8)


## Rechteck füllen (mit Alpha-Mischung, falls die Farbe transparent ist)
static func F(img: Image, col: Color, x: int, y: int, w: int, h: int) -> void:
	var iw := img.get_width()
	var ih := img.get_height()
	var x0 := maxi(0, x)
	var y0 := maxi(0, y)
	var x1 := mini(iw, x + w)
	var y1 := mini(ih, y + h)
	if x1 <= x0 or y1 <= y0:
		return
	if col.a >= 0.999:
		img.fill_rect(Rect2i(x0, y0, x1 - x0, y1 - y0), col)
		return
	for yy in range(y0, y1):
		for xx in range(x0, x1):
			var d := img.get_pixel(xx, yy)
			if d.a <= 0.0:
				img.set_pixel(xx, yy, col)
			else:
				img.set_pixel(xx, yy, Color(d.r + (col.r - d.r) * col.a, d.g + (col.g - d.g) * col.a, d.b + (col.b - d.b) * col.a, maxf(d.a, col.a)))


static func clear(img: Image, x: int, y: int, w: int, h: int) -> void:
	var iw := img.get_width()
	var ih := img.get_height()
	var x0 := maxi(0, x)
	var y0 := maxi(0, y)
	var x1 := mini(iw, x + w)
	var y1 := mini(ih, y + h)
	if x1 > x0 and y1 > y0:
		img.fill_rect(Rect2i(x0, y0, x1 - x0, y1 - y0), Color(0, 0, 0, 0))


static func disc(img: Image, cx: int, cy: int, r: int, col: Color) -> void:
	for dy in range(-r, r + 1):
		var w := int(round(sqrt(maxf(0.0, r * r - dy * dy + 0.4))))
		F(img, col, cx - w, cy + dy, w * 2 + 1, 1)


static func bres(img: Image, x0: int, y0: int, x1: int, y1: int, col: Color) -> void:
	var dx := absi(x1 - x0)
	var dy := -absi(y1 - y0)
	var sx := 1 if x0 < x1 else -1
	var sy := 1 if y0 < y1 else -1
	var e := dx + dy
	while true:
		F(img, col, x0, y0, 1, 1)
		if x0 == x1 and y0 == y1:
			break
		var e2 := 2 * e
		if e2 >= dy:
			e += dy; x0 += sx
		if e2 <= dx:
			e += dx; y0 += sy


## Einen 1-Pixel-Umriss um alle deckenden Pixel legen
static func outline(img: Image, col: Color) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var src := img.duplicate() as Image
	for y in h:
		for x in w:
			if src.get_pixel(x, y).a > 0.0:
				continue
			if (x > 0 and src.get_pixel(x - 1, y).a > 0.0) or (x < w - 1 and src.get_pixel(x + 1, y).a > 0.0) \
				or (y > 0 and src.get_pixel(x, y - 1).a > 0.0) or (y < h - 1 and src.get_pixel(x, y + 1).a > 0.0):
				img.set_pixel(x, y, col)


## 3x5-Pixelschrift
static func ptext(img: Image, s: String, x: int, y: int, col: Color, sc: int = 1) -> void:
	var cx := x
	for ch in s.to_upper():
		var q: String = F3.get(ch, F3[" "])
		for i in 15:
			if q[i] == "1":
				F(img, col, cx + (i % 3) * sc, y + (i / 3) * sc, sc, sc)
		cx += 4 * sc


static func ptext_w(s: String, sc: int = 1) -> int:
	return s.length() * 4 * sc - sc


## Gleiches für CanvasItem-Zeichnen zur Laufzeit
static func ptext_ci(ci: CanvasItem, s: String, x: float, y: float, col: Color, sc: float = 1.0) -> void:
	var cx := x
	for ch in s.to_upper():
		var q: String = F3.get(ch, F3[" "])
		for i in 15:
			if q[i] == "1":
				ci.draw_rect(Rect2(cx + (i % 3) * sc, y + (i / 3) * sc, sc, sc), col)
		cx += 4 * sc


## Pixel-Ellipse auf CanvasItem
static func pell(ci: CanvasItem, cx: float, cy: float, rx: int, ry: int, col: Color) -> void:
	for dy in range(-ry, ry + 1):
		var hw := int(round(rx * sqrt(maxf(0.0, 1.0 - float(dy * dy) / (ry * ry + 0.01)))))
		ci.draw_rect(Rect2(cx - hw, cy + dy, hw * 2 + 1, 1), col)
