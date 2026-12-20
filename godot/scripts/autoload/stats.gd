extends Node
## Anonyme Spielstatistik – nur wenn der Spieler zugestimmt hat (Save.d.stats == true).
## Gesendet werden: Sitzungsstart, Level gestartet/beendet (Modus, Punkte, Sekunden), erreichte Ziele, Abbrüche.
## Keine Namen, keine Cloud-Kennung: eine eigene Zufalls-Kennung pro Installation, nur für „kommt wieder?“.

const RPC := "https://grloxlkdvvpqnyuwbrwp.supabase.co/rest/v1/rpc/track"
const VERSION := "0.9"

var queue: Array = []
var _t := 0.0
var _sending := false
var level_t0 := 0.0
var cur_lvl := ""
var cur_mode := ""


func enabled() -> bool:
	return Save.d.get("stats_ok", null) == true


func asked() -> bool:
	return Save.d.get("stats_ok", null) != null


func aid() -> String:
	if not Save.d.has("stats_aid"):
		var b := Crypto.new().generate_random_bytes(16)
		b[6] = (b[6] & 0x0f) | 0x40
		b[8] = (b[8] & 0x3f) | 0x80
		var hx := b.hex_encode()
		Save.d.stats_aid = "%s-%s-%s-%s-%s" % [hx.substr(0, 8), hx.substr(8, 4), hx.substr(12, 4), hx.substr(16, 4), hx.substr(20, 12)]
		Save.persist()
	return Save.d.stats_aid


## Zustimmung setzen (aus dem Abfrage-Dialog oder den Optionen)
func set_consent(on: bool) -> void:
	Save.d.stats_ok = on
	Save.persist()
	if on:
		ev("consent")
		session()
		flush()
	else:
		queue.clear()


func ev(name: String, lvl := "", mode := "", val := 0, meta := {}) -> void:
	if not enabled():
		return
	var e := {"ev": name}
	if lvl != "": e.lvl = lvl
	if mode != "": e.mode = mode
	if val != 0: e.val = val
	if not meta.is_empty(): e.meta = meta
	queue.append(e)
	if queue.size() >= 20:
		flush()


func session() -> void:
	var plat := "web" if OS.has_feature("web") else OS.get_name().to_lower()
	ev("session", "", "", 0, {"v": VERSION, "lang": Loc.lang, "plat": plat, "touch": DisplayServer.is_touchscreen_available(),
		"goals": Save.total_goals(), "diff": int(Save.d.diff)})


func level_start(lvl: String, mode: String) -> void:
	cur_lvl = lvl; cur_mode = mode
	level_t0 = Time.get_ticks_msec() / 1000.0
	ev("level_start", lvl, mode)


func level_end(score: int, goals_new: int, finished: bool) -> void:
	if cur_lvl == "":
		return
	var secs := int(Time.get_ticks_msec() / 1000.0 - level_t0)
	ev("level_end" if finished else "menu", cur_lvl, cur_mode, score, {"secs": secs, "goals": goals_new})
	cur_lvl = ""
	flush()


func flush() -> void:
	if not enabled() or queue.is_empty() or _sending:
		return
	_sending = true
	var batch := queue.duplicate()
	queue.clear()
	var r := HTTPRequest.new()
	r.timeout = 10
	add_child(r)
	var body := JSON.stringify({"p_aid": aid(), "p_events": batch})
	var err := r.request(RPC, PackedStringArray(["apikey: " + Net.KEY, "Content-Type: application/json"]), HTTPClient.METHOD_POST, body)
	if err == OK:
		await r.request_completed
	r.queue_free()
	_sending = false


func _ready() -> void:
	if enabled():
		session.call_deferred()


func _process(dt: float) -> void:
	_t += dt
	if _t > 45.0:
		_t = 0.0
		flush()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		flush()
