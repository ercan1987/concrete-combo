class_name Ghost
extends RefCounted
## Ghost-Aufzeichnung: 15 Bilder pro Sekunde (Position, Richtung, Zustand, Trick) – kompakt als Base64-Text.

const RATE := 15.0
const STATES := ["ground", "air", "grind", "manual", "lip", "bail"]

var samples: Array = []   ## [x, y, z, hd, st, trick, ph]


static func trick_ids() -> Array:
	var a := []
	for t in Data.TRICK_LIST:
		a.append(t[0])
	return a


func add(p) -> void:
	var tid := -1
	var ph := 0.0
	var ids := trick_ids()
	if p.flip != null:
		tid = ids.find(p.flip.get("id", "")); ph = p.flip.t / p.flip.dur
	elif p.grab != null:
		tid = ids.find(p.grab.get("id", "")); ph = minf(1.0, p.grab.t / 2.5)
	elif p.st == "grind" and p.gr != null:
		tid = ids.find(p.gr.get("id", ""))
	elif p.st == "lip" and p.lip != null:
		tid = ids.find(p.lip.get("id", ""))
	elif p.st == "manual" and p.man != null:
		ph = 1.0 if p.man.nose else 0.0
	samples.append([p.x, p.y, p.z, p.hd, maxi(0, STATES.find(p.st)), tid, ph])


func encode() -> String:
	var b := StreamPeerBuffer.new()
	b.put_u16(samples.size())
	for s in samples:
		b.put_16(int(s[0])); b.put_16(int(s[1])); b.put_16(int(s[2]))
		b.put_16(int(round(fposmod(s[3], TAU) * 1000)))
		b.put_u8(s[4]); b.put_u8(255 if s[5] < 0 else s[5]); b.put_u8(int(clampf(s[6], 0, 1) * 255))
	return Marshalls.raw_to_base64(b.data_array)


static func decode(txt: String) -> Ghost:
	var g := Ghost.new()
	if txt == "":
		return g
	var raw := Marshalls.base64_to_raw(txt)
	if raw.size() < 2:
		return g
	var b := StreamPeerBuffer.new()
	b.data_array = raw
	var n := b.get_u16()
	for i in n:
		if b.get_position() + 11 > raw.size():
			break
		var x := b.get_16(); var y := b.get_16(); var z := b.get_16(); var hd := b.get_16() / 1000.0
		var st := b.get_u8(); var tr := b.get_u8(); var ph := b.get_u8() / 255.0
		g.samples.append([x, y, z, hd, st, -1 if tr == 255 else tr, ph])
	return g


## Interpolierter Zustand zur Zeit t (Sekunden seit Start)
func at(t: float) -> Dictionary:
	if samples.is_empty():
		return {}
	var f := t * RATE
	var i := clampi(int(f), 0, samples.size() - 1)
	var j := mini(i + 1, samples.size() - 1)
	var k := clampf(f - i, 0, 1)
	var a: Array = samples[i]
	var b: Array = samples[j]
	var hd: float = a[3] + CC.norm(b[3] - a[3]) * k
	var st: String = STATES[a[4]]
	var d: Dictionary = {"x": lerpf(a[0], b[0], k), "y": lerpf(a[1], b[1], k), "z": lerpf(a[2], b[2], k), "hd": hd, "st": st, "speed": 120.0, "done": f >= samples.size() - 1}
	if a[5] >= 0:
		var id: String = Data.TRICK_LIST[a[5]][0]
		var tt: String = Data.TRICKS[id].t
		if st == "air" and (tt == "flip" or (tt == "special" and Data.TRICKS[id].get("sub", "") == "flip")):
			d.flip = {"id": id, "ph": lerpf(a[6], b[6] if b[5] == a[5] else 1.0, k)}
		elif st == "air":
			d.grab = {"id": id, "t": a[6] * 2.5}
		elif st == "grind":
			d.gid = id
		elif st == "lip":
			d.lid = id
	if st == "manual":
		d.nose = a[6] > 0.5
	return d


# ---------- Lokale Speicherung ----------

static func path(board: String) -> String:
	return "user://ghosts/%s_w2.txt" % board   # _w2: Geister der großen Welten (alte Geister passen nicht mehr)


static func save_local(board: String, txt: String) -> void:
	DirAccess.make_dir_recursive_absolute("user://ghosts")
	var f := FileAccess.open(path(board), FileAccess.WRITE)
	if f:
		f.store_string(txt)


static func load_local(board: String) -> String:
	if not FileAccess.file_exists(path(board)):
		return ""
	var f := FileAccess.open(path(board), FileAccess.READ)
	return f.get_as_text() if f else ""
