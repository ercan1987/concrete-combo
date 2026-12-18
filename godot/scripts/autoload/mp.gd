extends Node
## Online-Free-Skate über Supabase Realtime (WebSocket, Phoenix-Protokoll):
## Presence = wer ist im Raum · Broadcast = Positionen, Chat, Combos. Kein eigener Server nötig.

signal peers_changed
signal chat(entry: Dictionary)
signal status_changed(s: String)

const WS := "wss://grloxlkdvvpqnyuwbrwp.supabase.co/realtime/v1/websocket?apikey=%s&vsn=1.0.0"
const MAX_ROOM := 5            ## andere Spieler pro Raum (also 6 mit dir)
const SAMPLE_HZ := 8.0         ## Bewegungs-Samples pro Sekunde
const VERSION := 1

var ws := WebSocketPeer.new()
var status := "aus"            ## aus, verbinde, online, voll, fehler
var topic := ""
var room := ""                 ## Anzeigename des Raums
var level_id := ""
var uid := ""
var peers := {}                ## uid -> {"n","c","k","b","buf":[[t, sample]], "muted", "last"}
var chat_log: Array = []            ## Chat-Verlauf [{"n","m","t","sys","col"}]
var muted := {}
var _ref := 1
var _join_ref := ""
var _hb := 0.0
var _send_t := 0.0
var _pending: Array = []       ## lokale Samples seit der letzten Nachricht
var _sample_t := 0.0
var _last_chat := -9.0
var _want := {}                ## gewünschter Raum (für Wiederverbinden)
var _retry := 0.0
var _shard := 1
var now := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not Save.d.has("uid"):
		var c := "abcdefghijkmnpqrstuvwxyz23456789"
		var s := ""
		for i in 10:
			s += c[randi() % c.length()]
		Save.d["uid"] = s
		Save.persist()
	uid = str(Save.d.uid)


## Nachrichten pro Sekunde je Spieler – sinkt bei vollen Räumen, damit das
## Supabase-Kontingent reicht (Gratis-Tarif: 100 Nachrichten/s fürs ganze Projekt)
func send_hz() -> float:
	return clampf(8.0 / (peers.size() + 1), 2.0, 4.0)


func delay() -> float:
	return 1.4 / send_hz()


func active() -> bool:
	return status == "online"


## Raum betreten: code = "" → öffentlicher Raum des Levels, sonst privater Raum mit Code
func join(lvl: String, code := "") -> void:
	leave()
	level_id = lvl
	_shard = 1
	_want = {"lvl": lvl, "code": code.to_lower()}
	chat_log = []
	_connect()


func _topic_name() -> String:
	if _want.code != "":
		return "cc-%s-code-%s" % [_want.lvl, _want.code]
	return "cc-%s-pub%d" % [_want.lvl, _shard]


func _connect() -> void:
	topic = "realtime:" + _topic_name()
	room = ("Raum " + str(_want.code).to_upper()) if _want.code != "" else ("Öffentlich #%d" % _shard)
	peers = {}
	ws = WebSocketPeer.new()
	var url := WS % Net.KEY
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--mp="):
			url = a.substr(5)     # nur für Tests mit lokalem Server
	if OS.has_feature("web"):
		var dev = JavaScriptBridge.eval("location.hostname === 'localhost' ? (new URLSearchParams(location.search).get('mp') || '') : ''", true)
		if dev != null and str(dev) != "":
			url = str(dev)
	var err := ws.connect_to_url(url)
	_set_status("verbinde" if err == OK else "fehler")
	_join_ref = ""


func leave() -> void:
	if ws.get_ready_state() == WebSocketPeer.STATE_OPEN and _join_ref != "":
		_send({"topic": topic, "event": "phx_leave", "payload": {}, "ref": _next(), "join_ref": _join_ref})
		ws.close()
	elif ws.get_ready_state() != WebSocketPeer.STATE_CLOSED:
		ws.close()
	_want = {}
	peers = {}
	_set_status("aus")
	peers_changed.emit()


func _set_status(s: String) -> void:
	if s != status:
		status = s
		status_changed.emit(s)


func _next() -> String:
	_ref += 1
	return str(_ref)


func _send(msg: Dictionary) -> void:
	if ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		ws.send_text(JSON.stringify(msg))


func _broadcast(ev: String, payload: Dictionary) -> void:
	if _join_ref == "":
		return
	_send({"topic": topic, "event": "broadcast", "payload": {"type": "broadcast", "event": ev, "payload": payload}, "ref": _next(), "join_ref": _join_ref})


func _process(dt: float) -> void:
	now += dt
	if _want.is_empty():
		return
	ws.poll()
	var st := ws.get_ready_state()
	if st == WebSocketPeer.STATE_OPEN:
		if _join_ref == "":
			_join_ref = _next()
			_send({"topic": topic, "event": "phx_join", "ref": _join_ref, "join_ref": _join_ref,
				"payload": {"config": {"broadcast": {"ack": false, "self": false}, "presence": {"key": uid, "enabled": true}, "postgres_changes": [], "private": false}}})
		while ws.get_available_packet_count() > 0:
			var txt := ws.get_packet().get_string_from_utf8()
			var m = JSON.parse_string(txt)
			if m is Dictionary:
				_on_msg(m)
		_hb += dt
		if _hb > 25:
			_hb = 0
			_send({"topic": "phoenix", "event": "heartbeat", "payload": {}, "ref": _next()})
	elif st == WebSocketPeer.STATE_CLOSED:
		if status == "online" or status == "verbinde":
			_set_status("fehler")
			_retry = 3.0
		if status == "fehler":
			_retry -= dt
			if _retry <= 0:
				_connect()
	# verstummte Spieler entfernen (Tab zu, Verbindung weg)
	var gone := []
	for k in peers:
		if now - float(peers[k].get("last", now)) > 20:
			gone.append(k)
	for k in gone:
		_sys("%s ist weg" % peers[k].get("n", "?"))
		peers.erase(k)
	if not gone.is_empty():
		peers_changed.emit()


func _on_msg(m: Dictionary) -> void:
	var ev: String = str(m.get("event", ""))
	var pl = m.get("payload", {})
	if not (pl is Dictionary):
		return
	match ev:
		"phx_reply":
			if str(m.get("ref", "")) == _join_ref:
				if str(pl.get("status", "")) == "ok":
					_set_status("online")
					_send({"topic": topic, "event": "presence", "ref": _next(), "join_ref": _join_ref,
						"payload": {"type": "presence", "event": "track", "payload": _meta()}})
					_sys("Online in %s – Enter oder T zum Chatten" % room, Color("#3ddc97"))
				else:
					_set_status("fehler")
					_sys("Raum konnte nicht betreten werden")
		"presence_state":
			for k in pl:
				_presence_join(str(k), pl[k])
			_check_full()
			peers_changed.emit()
		"presence_diff":
			for k in pl.get("joins", {}):
				if not peers.has(str(k)) and str(k) != uid:
					_presence_join(str(k), pl.joins[k])
					_sys("%s ist da" % peers.get(str(k), {}).get("n", "Jemand"))
			for k in pl.get("leaves", {}):
				if peers.has(str(k)):
					_sys("%s ist gegangen" % peers[str(k)].get("n", "?"))
					peers.erase(str(k))
			peers_changed.emit()
		"broadcast":
			_on_broadcast(str(pl.get("event", "")), pl.get("payload", {}))
		"system":
			if str(pl.get("status", "")) == "error":
				_sys("Server: " + str(pl.get("message", "Fehler")).left(60))


func _meta() -> Dictionary:
	var ci := int(Save.d.char)
	return {"n": my_name(), "c": ci, "k": int(Save.char_save(Data.CHARS[ci].id).skin), "b": int(Save.d.board), "v": VERSION}


func my_name() -> String:
	var n := str(Save.d.get("name", ""))
	return n if n.length() >= 2 else "Skater" + uid.left(4).to_upper()


func _presence_join(k: String, v) -> void:
	if k == uid or not (v is Dictionary):
		return
	var metas: Array = v.get("metas", [])
	if metas.is_empty():
		return
	var mt: Dictionary = metas[-1]
	var p: Dictionary = peers.get(k, {"buf": [], "last": now})
	p.n = Chat.clean_name(str(mt.get("n", "Skater")))
	p.c = clampi(int(mt.get("c", 0)), 0, Data.CHARS.size() - 1)
	p.k = clampi(int(mt.get("k", 0)), 0, 5)
	p.b = clampi(int(mt.get("b", 0)), 0, Data.BOARDS.size() - 1)
	p.last = now
	peers[k] = p


## Öffentlicher Raum voll → nächsten Raum nehmen
func _check_full() -> void:
	if _want.code == "" and peers.size() >= MAX_ROOM and _shard < 20:
		_shard += 1
		_sys("Raum voll – wechsle in Öffentlich #%d" % _shard)
		var keep := chat_log.duplicate()
		ws.close()
		_connect()
		chat_log = keep


func _on_broadcast(ev: String, p) -> void:
	if not (p is Dictionary):
		return
	var from := str(p.get("i", ""))
	if from == "" or from == uid:
		return
	if not peers.has(from) and ev != "c":
		peers[from] = {"n": "Skater", "c": 0, "k": 0, "b": 0, "buf": [], "last": now}
		peers_changed.emit()
	var pe: Dictionary = peers.get(from, {})
	pe.last = now
	match ev:
		"s":
			var q: Array = p.get("q", [])
			var n := q.size()
			for j in n:
				var smp = q[j]
				if smp is Array and smp.size() >= 7:
					var clean := [float(smp[0]), float(smp[1]), float(smp[2]), float(smp[3]), clampi(int(smp[4]), 0, Ghost.STATES.size() - 1),
						clampi(int(smp[5]), -1, Data.TRICK_LIST.size() - 1), clampf(float(smp[6]), 0, 1)]
					pe.buf.append([now - (n - 1 - j) / SAMPLE_HZ, clean])
			while pe.buf.size() > 40:
				pe.buf.pop_front()
		"c":
			if muted.has(from):
				return
			var msg := Chat.filter(str(p.get("m", "")))
			if msg == "":
				return
			_add_log({"n": Chat.clean_name(str(p.get("n", pe.get("n", "?")))), "m": msg, "id": from})
		"t":
			pe.combo = {"txt": str(p.get("x", "")).left(40), "pts": int(p.get("p", 0)), "t": 2.5}
			if int(p.get("p", 0)) >= 20000:
				_sys("%s: %s Punkte-Combo!" % [pe.n, CC.fmt(int(p.get("p", 0)))], Color("#ffd166"))


func _add_log(e: Dictionary) -> void:
	e.t = now
	chat_log.append(e)
	while chat_log.size() > 40:
		chat_log.pop_front()
	chat.emit(e)


func _sys(m: String, col := Color("#9fa6c8")) -> void:
	_add_log({"n": "", "m": m, "sys": true, "col": col})


# ---------- Senden ----------

## Pro Physik-Schritt aus dem Spiel aufgerufen
func tick(dt: float, p) -> void:
	if not active():
		return
	_sample_t += dt
	if _sample_t >= 1.0 / SAMPLE_HZ:
		_sample_t = 0
		var g := Ghost.new()
		g.add(p)
		var s: Array = g.samples[0]
		_pending.append([int(s[0]), int(s[1]), int(s[2]), snappedf(s[3], 0.01), s[4], s[5], snappedf(s[6], 0.01)])
	_send_t += dt
	if _send_t >= 1.0 / send_hz():
		_send_t = 0
		# nur senden, wenn jemand zuschaut – spart Nachrichten-Kontingent
		if not peers.is_empty() and not _pending.is_empty():
			_broadcast("s", {"i": uid, "q": _pending})
		_pending = []


func send_chat(txt: String) -> String:
	var m := Chat.filter(txt.strip_edges().left(Chat.MAX_LEN))
	if m == "":
		return ""
	if now - _last_chat < 1.2:
		return "Nicht so schnell"
	_last_chat = now
	_broadcast("c", {"i": uid, "n": my_name(), "m": m})
	_add_log({"n": my_name(), "m": m, "me": true})
	return ""


func send_combo(pts: int, txt: String) -> void:
	if active() and not peers.is_empty() and pts >= 1500:
		_broadcast("t", {"i": uid, "p": pts, "x": txt.left(40)})


func toggle_mute(id: String) -> void:
	if muted.has(id):
		muted.erase(id)
	else:
		muted[id] = true


## Zustand eines fremden Skaters (etwas in der Vergangenheit, interpoliert)
func peer_state(id: String) -> Dictionary:
	var pe: Dictionary = peers.get(id, {})
	var buf: Array = pe.get("buf", [])
	if buf.is_empty():
		return {}
	var tt := now - delay()
	var i := 0
	while i < buf.size() - 1 and float(buf[i + 1][0]) <= tt:
		i += 1
	var a: Array = buf[i]
	var b: Array = buf[mini(i + 1, buf.size() - 1)]
	var span := float(b[0]) - float(a[0])
	var k := clampf((tt - float(a[0])) / span, 0, 1) if span > 0.001 else 1.0
	var g := Ghost.new()
	g.samples = [a[1], b[1]]
	var d := g.at(k / Ghost.RATE)
	d.stale = now - float(buf[-1][0]) > 3.0
	return d
