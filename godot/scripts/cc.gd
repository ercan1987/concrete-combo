class_name CC
## Gemeinsame Konstanten und kleine Hilfsfunktionen (statisch, überall als CC.xyz nutzbar).

const WALL := 999.0          ## Höhe, die als undurchdringliche Wand gilt
const G := 420.0             ## Schwerkraft in der Luft
const GR := 180.0            ## Hangabtrieb auf Rampen
const TOP := 80              ## Höhe des Wandbands über dem Level (Pixel)

const HAZ := {"water": true, "lava": true, "void": true}
const FRIC := {"grass": 3.2, "snow": 1.4, "ice": 0.12, "gravel": 1.3}


## Winkel auf [-PI, PI) normieren
static func norm(a: float) -> float:
	return fposmod(a + PI, TAU) - PI


## Deterministisches Pixel-Rauschen (identisch zur HTML5-Version)
static func hash2(x: int, y: int) -> float:
	var a := ((x & 0xFFFFFFFF) * 374761393) & 0xFFFFFFFF
	var b := ((y & 0xFFFFFFFF) * 668265263) & 0xFFFFFFFF
	var h := (a + b) & 0xFFFFFFFF
	h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
	return float(h ^ (h >> 16)) / 4294967296.0


## Zahl mit deutschen Tausenderpunkten
static func fmt(n: float) -> String:
	var v := int(round(n))
	var neg := v < 0
	var s := str(absi(v))
	var out := ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if neg else "") + s + out


static func money(n: float) -> String:
	return "$" + fmt(n)


static func rgb(c: Array, a: float = 1.0) -> Color:
	return Color(clampf(c[0], 0, 255) / 255.0, clampf(c[1], 0, 255) / 255.0, clampf(c[2], 0, 255) / 255.0, a)


static func mixc(a: Array, b: Array, k: float) -> Array:
	return [a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k]


static func addc(c: Array, v: float) -> Array:
	return [c[0] + v, c[1] + v, c[2] + v]


static func hex(h: String) -> Array:
	var c := Color(h)
	return [c.r8, c.g8, c.b8]


## HSV <-> RGB (0..360, 0..1, 0..1) wie in der HTML5-Version
static func rgb2hsv(r: float, g: float, b: float) -> Vector3:
	r /= 255.0; g /= 255.0; b /= 255.0
	var mx := maxf(r, maxf(g, b))
	var mn := minf(r, minf(g, b))
	var d := mx - mn
	var h := 0.0
	if d > 0.0:
		if mx == r:
			h = fmod((g - b) / d, 6.0)
		elif mx == g:
			h = (b - r) / d + 2.0
		else:
			h = (r - g) / d + 4.0
		h *= 60.0
		if h < 0.0:
			h += 360.0
	return Vector3(h, d / mx if mx > 0.0 else 0.0, mx)


static func hsv2rgb(h: float, s: float, v: float) -> Array:
	var c := v * s
	var x := c * (1.0 - absf(fmod(h / 60.0, 2.0) - 1.0))
	var m := v - c
	var r := 0.0; var g := 0.0; var b := 0.0
	if h < 60: r = c; g = x
	elif h < 120: r = x; g = c
	elif h < 180: g = c; b = x
	elif h < 240: g = x; b = c
	elif h < 300: r = x; b = c
	else: r = c; b = x
	return [(r + m) * 255.0, (g + m) * 255.0, (b + m) * 255.0]


static func in_arr(a: Array, x: float, y: float) -> bool:
	return x >= a[0] and x < a[0] + a[2] and y >= a[1] and y < a[1] + a[3]


## Xorshift-Zufall mit Seed (für Musik/Deko reproduzierbar)
class SRand:
	var s: int
	func _init(seed: int) -> void:
		s = seed & 0xFFFFFFFF
		if s == 0:
			s = 1
	func next() -> float:
		s ^= (s << 13) & 0xFFFFFFFF
		s ^= s >> 17
		s ^= (s << 5) & 0xFFFFFFFF
		s &= 0xFFFFFFFF
		return float(s) / 4294967296.0
