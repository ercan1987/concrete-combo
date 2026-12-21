extends Node
## Online-Bestenliste (Supabase-Projekt „concrete-combo“). Öffentlicher Schlüssel: darf nur lesen und neue Ergebnisse eintragen.

const URL := "https://grloxlkdvvpqnyuwbrwp.supabase.co/rest/v1/scores"
const RPC := "https://grloxlkdvvpqnyuwbrwp.supabase.co/rest/v1/rpc/"
const CODE_ABC := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const KEY := "sb_publishable_moQJ0oxnzETXytKA-U4bag_YhyQHWgf"

var cache := {}      ## board -> {"t": Zeit, "rows": Array}
var status := {}     ## board -> "laden" / "ok" / "fehler"


func _headers(extra: Array = []) -> PackedStringArray:
	var h := PackedStringArray(["apikey: " + KEY, "Content-Type: application/json"])
	for e in extra:
		h.append(e)
	return h


func _req(url: String, method: int, body := "", extra: Array = []) -> Array:
	var r := HTTPRequest.new()
	r.timeout = 12
	add_child(r)
	var err := r.request(url, _headers(extra), method, body)
	if err != OK:
		r.queue_free()
		return [0, ""]
	var res: Array = await r.request_completed
	r.queue_free()
	return [res[1], (res[3] as PackedByteArray).get_string_from_utf8()]


## Top-Liste laden (gecacht für 60 s); Ergebnis landet in cache[board].rows
func load_top(board: String, limit := 10) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if cache.has(board) and now - cache[board].t < 60:
		return
	if status.get(board, "") == "laden":
		return
	status[board] = "laden"
	var res := await _req(URL + "?board=eq.%s&select=name,score,skater,mode&order=score.desc&limit=%d" % [board.uri_encode(), limit], HTTPClient.METHOD_GET)
	if res[0] == 200:
		var j = JSON.parse_string(res[1])
		cache[board] = {"t": now, "rows": j if j is Array else []}
		status[board] = "ok"
	else:
		status[board] = "fehler"


func rows(board: String) -> Array:
	return cache[board].rows if cache.has(board) else []


## Anonyme Spieler-Kennung + geheimer Code (Übertragungscode für andere Geräte)
func ident() -> Dictionary:
	var c: Dictionary = Save.d.get("cloud", {})
	if not c.has("id") or not c.has("code"):
		var cr := Crypto.new()
		var b := cr.generate_random_bytes(16)
		b[6] = (b[6] & 0x0f) | 0x40
		b[8] = (b[8] & 0x3f) | 0x80
		var hx := b.hex_encode()
		var uid := "%s-%s-%s-%s-%s" % [hx.substr(0, 8), hx.substr(8, 4), hx.substr(12, 4), hx.substr(16, 4), hx.substr(20, 12)]
		var rb := cr.generate_random_bytes(16)
		var code := ""
		for i in 16:
			if i > 0 and i % 4 == 0:
				code += "-"
			code += CODE_ABC[rb[i] % CODE_ABC.length()]
		c = {"id": uid, "code": code, "auto": c.get("auto", false)}
		Save.d.cloud = c
		Save.persist()
	return c


## Ergebnis eintragen – über die geprüfte Server-Funktion (Plausibilität, Begrenzung). Rückgabe: "ok" oder Fehlergrund
var last_post := ""


func post(board: String, mode: String, score: int, skater: String, ghost := "", dur := 0.0) -> bool:
	var name: String = Save.d.get("name", "")
	if name.length() < 2:
		return false
	var c := ident()
	var body := {"p_board": board, "p_mode": mode, "p_name": name.substr(0, 14), "p_score": score, "p_skater": skater,
		"p_ghost": ghost if (ghost != "" and ghost.length() <= 120000) else null, "p_player": c.id, "p_secret": c.code, "p_dur": dur}
	var res := await _req(RPC + "submit_score", HTTPClient.METHOD_POST, JSON.stringify(body))
	cache.erase(board)
	last_post = str(JSON.parse_string(res[1])) if res[0] == 200 else "fehler"
	return res[0] == 200 and last_post == "ok"


# ---------- Cloud-Spielstand ----------
var cloud_state := ""        ## Anzeige im Cloud-Bildschirm
var _cloud_t := 0.0
var cloud_dirty := false


func _process(d: float) -> void:
	_cloud_t -= d
	if cloud_dirty and _cloud_t <= 0 and Save.d.get("cloud", {}).get("auto", false):
		_cloud_t = 90.0
		cloud_dirty = false
		cloud_save()


func cloud_save() -> bool:
	var c := ident()
	cloud_state = "Wird gesichert …"
	var res := await _req(RPC + "save_put", HTTPClient.METHOD_POST, JSON.stringify({"p_player": c.id, "p_secret": c.code, "p_data": Save.d}))
	var r := str(JSON.parse_string(res[1])) if res[0] == 200 else "fehler"
	cloud_state = "Gesichert ✓" if r == "ok" else ("Bitte kurz warten" if r == "too_fast" else "Sichern gerade nicht möglich")
	if r == "ok":
		Save.d.cloud["at"] = Time.get_datetime_string_from_system(false, true)
		Save.persist_local()
	return r == "ok"


## Spielstand mit Übertragungscode laden (ersetzt den Spielstand auf diesem Gerät)
func cloud_load(code: String) -> bool:
	code = code.strip_edges().to_upper().replace(" ", "")
	if code.length() == 16:
		code = "%s-%s-%s-%s" % [code.substr(0, 4), code.substr(4, 4), code.substr(8, 4), code.substr(12, 4)]
	cloud_state = "Wird geladen …"
	var res := await _req(RPC + "save_get", HTTPClient.METHOD_POST, JSON.stringify({"p_code": code}))
	var j = JSON.parse_string(res[1]) if res[0] == 200 else null
	if not (j is Dictionary) or not (j.get("data") is Dictionary):
		cloud_state = "Code nicht gefunden"
		return false
	var data: Dictionary = j.data
	Save.d = Save.defaults()
	for k in data:
		Save.d[k] = data[k]
	Save.d.cloud = {"id": str(j.player), "code": code, "auto": true}
	Save.persist_local()
	Ctl.apply_keys()
	Audio.apply_volumes()
	cloud_state = "Spielstand geladen ✓"
	return true


## Ghost des Tagesbesten laden
func top_ghost(board: String) -> String:
	var res := await _req(URL + "?board=eq.%s&ghost=not.is.null&select=ghost,name,score&order=score.desc&limit=1" % board.uri_encode(), HTTPClient.METHOD_GET)
	if res[0] == 200:
		var j = JSON.parse_string(res[1])
		if j is Array and j.size() > 0:
			return str(j[0].ghost)
	return ""


## Name für die Bestenliste abfragen (im Browser per Eingabefenster)
func ask_name() -> void:
	var cur: String = Save.d.get("name", "")
	var n := ""
	if OS.has_feature("web"):
		var v = JavaScriptBridge.eval("prompt(%s, %s) || ''" % [JSON.stringify(Loc.T("Dein Name für die Bestenliste (2–14 Zeichen):")), JSON.stringify(cur if cur != "" else "Skater")])
		n = str(v).strip_edges()
	else:
		n = cur if cur != "" else "Skater%d" % (randi() % 9000 + 1000)
	n = n.substr(0, 14)
	if n.length() >= 2:
		Save.d.name = n
		Save.persist()


# ---------- Community-Parks ----------
var parks := {}          ## sort -> {"t": Zeit, "rows": Array}
var parks_state := {}    ## sort -> "laden" / "ok" / "fehler"
var liked := {}          ## code -> true (in dieser Sitzung)


func _rpc(fn: String, body: Dictionary) -> Variant:
	var res := await _req(RPC + fn, HTTPClient.METHOD_POST, JSON.stringify(body))
	if res[0] != 200:
		return null
	return JSON.parse_string(res[1])


## Park online stellen. Rückgabe: 6-stelliger Code oder "" (Fehlergrund in last_publish)
var last_publish := ""


func publish_park(d: Dictionary) -> String:
	var data := Park.encode(d)
	var r = await _rpc("publish_park", {"p_aid": ident().id, "p_name": str(d.get("name", "Park")).substr(0, 24),
		"p_author": str(Save.d.get("name", "Skater")).substr(0, 14), "p_theme": str(d.get("theme", "park")), "p_data": data})
	var s := str(r) if r != null else "fehler"
	if s.length() == 6 and not s.begins_with("too") and not s.begins_with("bad"):
		last_publish = "ok"
		parks.clear()
		return s
	last_publish = s
	return ""


func load_parks(sort: String, force := false) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if not force and parks.has(sort) and now - parks[sort].t < 60:
		return
	if parks_state.get(sort, "") == "laden":
		return
	parks_state[sort] = "laden"
	var r = await _rpc("list_parks", {"p_sort": sort, "p_limit": 30})
	if r is Array:
		parks[sort] = {"t": now, "rows": r}
		parks_state[sort] = "ok"
	else:
		parks_state[sort] = "fehler"


func park_rows(sort: String) -> Array:
	return parks[sort].rows if parks.has(sort) else []


## Park per Code holen (zählt als Aufruf). Rückgabe: {code,name,author,data,likes,plays} oder {}
func get_park(code: String) -> Dictionary:
	code = code.strip_edges().to_lower()
	if code.length() != 6:
		return {}
	var r = await _rpc("get_park", {"p_code": code})
	if r is Array and r.size() > 0 and r[0] is Dictionary:
		return r[0]
	return {}


func like_park(code: String) -> int:
	if liked.has(code):
		return -2
	var r = await _rpc("like_park", {"p_code": code, "p_aid": ident().id})
	if r == null:
		return -1
	liked[code] = true
	for k in parks:
		for row in parks[k].rows:
			if str(row.code) == code:
				row.likes = int(r)
	return int(r)
