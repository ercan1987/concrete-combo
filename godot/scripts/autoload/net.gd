extends Node
## Online-Bestenliste (Supabase-Projekt „concrete-combo“). Öffentlicher Schlüssel: darf nur lesen und neue Ergebnisse eintragen.

const URL := "https://grloxlkdvvpqnyuwbrwp.supabase.co/rest/v1/scores"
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


## Ergebnis eintragen (Ghost optional, z. B. für die Tages-Challenge)
func post(board: String, mode: String, score: int, skater: String, ghost := "") -> bool:
	var name: String = Save.d.get("name", "")
	if name.length() < 2:
		return false
	var body := {"board": board, "mode": mode, "name": name.substr(0, 14), "score": score, "skater": skater}
	if ghost != "" and ghost.length() <= 120000:
		body.ghost = ghost
	var res := await _req(URL, HTTPClient.METHOD_POST, JSON.stringify(body), ["Prefer: return=minimal"])
	cache.erase(board)
	return res[0] == 201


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
