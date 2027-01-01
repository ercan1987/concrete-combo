extends Node
## Online über Supabase Realtime (WebSocket, Phoenix-Protokoll) – kein eigener Server.
## Kanäle: „cc-lobby“ (Raumliste: jeder Host meldet dort seinen Raum per Presence)
## und ein Raum-Kanal (Presence = Spieler + Bereit-Status, Broadcast = Positionen, Chat, Start, Ergebnisse).

signal peers_changed
signal chat(entry: Dictionary)
signal status_changed(s: String)
signal go(cfg: Dictionary)            ## Host hat gestartet
signal back_to_room                   ## Host holt alle zurück in den Raum
signal room_closed(reason: String)

const WS := "wss://grloxlkdvvpqnyuwbrwp.supabase.co/realtime/v1/websocket?apikey=%s&vsn=1.0.0"
const LOBBY := "realtime:cc-lobby"
const MAX_PLAYERS := 8                ## eigene Räume (inkl. dir)
const QUICK_MAX := 6                  ## Schnell-Sessions (inkl. dir)
const SAMPLE_HZ := 8.0
const VERSION := 2
const MODES := ["free", "score", "combo", "graffiti", "race"]

var ws := WebSocketPeer.new()
var status := "aus"                   ## aus, verbinde, online, fehler
var uid := ""
var now := 0.0
var _ref := 1
var _hb := 0.0
var _retry := 0.0
var chans := {}                       ## topic -> {"ref": join_ref, "ok": bool, "track": meta|null}

# ---- Raumliste ----
var lobby_on := false
var rooms := {}                       ## host-uid -> Raum-Meta {id,nm,h,l,m,n,s}

# ---- aktueller Raum ----
var topic := ""
var room_code := ""                   ## eigener Raum: Code · Schnell-Session: ""
var quick_level := ""                 ## Schnell-Session: Level-ID
var room := ""                        ## Anzeigename
var cfg := {"nm": "", "l": 0, "m": "free", "s": "lobby", "p": false}   ## vom Host bestimmt
var me := {"r": false, "j": 0}
var peers := {}                       ## uid -> {"n","c","k","b","r","j","buf","last","sc","fin",...}
var chat_log: Array = []
var muted := {}
var results := {}                     ## uid -> {"n","s","done"} (letzte Challenge)
var cur_score := 0
var round_no := 0
var _pending: Array = []
var _sample_t := 0.0
var _send_t := 0.0
var _last_chat := -9.0
var _cfg_t := 0.0
var _was_host := false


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


func active() -> bool:
	return status == "online" and topic != ""


func in_room() -> bool:
	return topic != ""


func is_custom() -> bool:
	return room_code != ""


func my_name() -> String:
	var n := str(Save.d.get("name", ""))
	return n if n.length() >= 2 else "Skater" + uid.left(4).to_upper()


## Nachrichten pro Sekunde je Spieler – sinkt mit der Raumgröße, damit das
## Supabase-Kontingent reicht (Gratis-Tarif: 100 Nachrichten/s fürs ganze Projekt)
func send_hz() -> float:
	return clampf(8.0 / (peers.size() + 1), 1.25, 4.0)


func delay() -> float:
	return 1.4 / send_hz()


# ---------- Verbindung ----------

func _url() -> String:
	var url := WS % Net.KEY
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--mp="):
			url = a.substr(5)     # nur für Tests mit lokalem Server
	if OS.has_feature("web"):
		var dev = JavaScriptBridge.eval("location.hostname === 'localhost' ? (new URLSearchParams(location.search).get('mp') || '') : ''", true)
		if dev != null and str(dev) != "":
			url = str(dev)
	return url


func _ensure_socket() -> void:
	var st := ws.get_ready_state()
	if st == WebSocketPeer.STATE_OPEN or st == WebSocketPeer.STATE_CONNECTING:
		return
	ws = WebSocketPeer.new()
	for t in chans:
		chans[t].ref = ""
		chans[t].ok = false
	if ws.connect_to_url(_url()) == OK:
		_set_status("verbinde")
	else:
		_set_status("fehler")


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


func _join(t: String, track = null) -> void:
	chans[t] = {"ref": "", "ok": false, "track": track}
	_ensure_socket()


func _leave(t: String) -> void:
	if chans.has(t):
		var c: Dictionary = chans[t]
		if c.ok:
			_send({"topic": t, "event": "phx_leave", "payload": {}, "ref": _next(), "join_ref": c.ref})
		chans.erase(t)


func _track(t: String, meta: Dictionary) -> void:
	if not chans.has(t):
		return
	chans[t].track = meta
	if chans[t].ok:
		_send({"topic": t, "event": "presence", "ref": _next(), "join_ref": chans[t].ref, "payload": {"type": "presence", "event": "track", "payload": meta}})


func _untrack(t: String) -> void:
	if chans.has(t):
		chans[t].track = null
		if chans[t].ok:
			_send({"topic": t, "event": "presence", "ref": _next(), "join_ref": chans[t].ref, "payload": {"type": "presence", "event": "untrack", "payload": {}}})


func _broadcast(ev: String, payload: Dictionary) -> void:
	if topic == "" or not chans.has(topic) or not chans[topic].ok:
		return
	payload["i"] = uid
	_send({"topic": topic, "event": "broadcast", "payload": {"type": "broadcast", "event": ev, "payload": payload}, "ref": _next(), "join_ref": chans[topic].ref})


func _process(dt: float) -> void:
	now += dt
	if chans.is_empty():
		if ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
			ws.close()
		ws.poll()
		return
	ws.poll()
	var st := ws.get_ready_state()
	if st == WebSocketPeer.STATE_OPEN:
		for t in chans:
			var c: Dictionary = chans[t]
			if c.ref == "":
				c.ref = _next()
				_send({"topic": t, "event": "phx_join", "ref": c.ref, "join_ref": c.ref,
					"payload": {"config": {"broadcast": {"ack": false, "self": false}, "presence": {"key": uid, "enabled": true}, "postgres_changes": [], "private": false}}})
		while ws.get_available_packet_count() > 0:
			var m = JSON.parse_string(ws.get_packet().get_string_from_utf8())
			if m is Dictionary:
				_on_msg(m)
		_hb += dt
		if _hb > 25:
			_hb = 0
			_send({"topic": "phoenix", "event": "heartbeat", "payload": {}, "ref": _next()})
	elif st == WebSocketPeer.STATE_CLOSED:
		if status != "fehler":
			_set_status("fehler")
			_retry = 2.5
		_retry -= dt
		if _retry <= 0:
			_retry = 4.0
			_ensure_socket()
	if topic != "":
		var gone := []
		for k in peers:
			if now - float(peers[k].get("last", now)) > 25:
				gone.append(k)
		for k in gone:
			_sys("%s ist weg" % peers[k].get("n", "?"))
			peers.erase(k)
		if not gone.is_empty():
			_host_check()
			peers_changed.emit()
		if is_custom() and is_host() and chans.has(topic) and chans[topic].ok:
			_cfg_t -= dt
			if _cfg_t <= 0:
				_cfg_t = 4.0
				_broadcast("cfg", {"c": cfg})
				_publish_lobby()


func _on_msg(m: Dictionary) -> void:
	var ev: String = str(m.get("event", ""))
	var t: String = str(m.get("topic", ""))
	var pl = m.get("payload", {})
	if not (pl is Dictionary):
		return
	if ev == "phx_reply" and chans.has(t) and str(m.get("ref", "")) == chans[t].ref:
		if str(pl.get("status", "")) == "ok":
			chans[t].ok = true
			_set_status("online")
			if chans[t].track != null:
				_track(t, chans[t].track)
			if t == topic:
				_on_room_joined()
		else:
			_set_status("fehler")
		return
	if t == LOBBY:
		_on_lobby(ev, pl)
	elif t == topic:
		_on_room(ev, pl)


# ---------- Raumliste ----------

func lobby_open() -> void:
	if lobby_on:
		return
	lobby_on = true
	rooms = {}
	if not chans.has(LOBBY):
		_join(LOBBY, null)


func lobby_close() -> void:
	lobby_on = false
	if chans.has(LOBBY) and chans[LOBBY].track == null:
		_leave(LOBBY)


func _on_lobby(ev: String, pl: Dictionary) -> void:
	match ev:
		"presence_state":
			rooms = {}
			for k in pl:
				_lobby_add(str(k), pl[k])
		"presence_diff":
			for k in pl.get("leaves", {}):
				if not pl.get("joins", {}).has(k):
					rooms.erase(str(k))
			for k in pl.get("joins", {}):
				_lobby_add(str(k), pl.joins[k])


func _lobby_add(k: String, v) -> void:
	if not (v is Dictionary) or v.get("metas", []).is_empty():
		return
	var mt: Dictionary = v.metas[-1]
	if int(mt.get("v", 0)) != VERSION or str(mt.get("id", "")) == "":
		return
	var nm := Chat.filter(str(mt.get("nm", "Raum"))).left(24)
	rooms[k] = {"id": str(mt.id).left(8), "nm": nm if nm != "" else "Raum", "h": Chat.clean_name(str(mt.get("h", "?"))),
		"l": clampi(int(mt.get("l", 0)), 0, Data.level_info.size() - 1),
		"m": str(mt.get("m", "free")) if MODES.has(str(mt.get("m", ""))) else "free",
		"n": clampi(int(mt.get("n", 1)), 1, MAX_PLAYERS), "s": str(mt.get("s", "lobby"))}


## Host meldet seinen Raum in der Liste (private Räume nicht)
func _publish_lobby() -> void:
	if not is_custom() or not is_host():
		return
	if cfg.get("p", false):
		if chans.has(LOBBY) and chans[LOBBY].track != null:
			_untrack(LOBBY)
			if not lobby_on:
				_leave(LOBBY)
		return
	var meta := {"v": VERSION, "id": room_code, "nm": cfg.nm, "h": my_name(), "l": cfg.l, "m": cfg.m, "n": peers.size() + 1, "s": cfg.s}
	if not chans.has(LOBBY):
		_join(LOBBY, meta)
	else:
		var old = chans[LOBBY].track
		if old == null or JSON.stringify(old) != JSON.stringify(meta):
			_track(LOBBY, meta)


# ---------- Räume betreten / verlassen ----------

static func new_code() -> String:
	var c := "ABCDEFGHJKMNPQRSTUVWXYZ23456789"
	var s := ""
	for i in 5:
		s += c[randi() % c.length()]
	return s


## Eigenen Raum erstellen (du bist Host)
func create_room() -> void:
	var code := new_code()
	_enter("realtime:cc-r-" + code.to_lower(), code, int(Time.get_unix_time_from_system() * 1000) - 600000)
	cfg = {"nm": (my_name() + "s Raum").left(24), "l": 0, "m": "free", "s": "lobby", "p": false}
	room = cfg.nm


## Raum per Code oder aus der Liste betreten
func join_room(code: String) -> void:
	code = code.strip_edges().to_upper()
	_enter("realtime:cc-r-" + code.to_lower(), code)
	cfg = {"nm": "Raum " + code, "l": 0, "m": "free", "s": "lobby", "p": false}
	room = cfg.nm


## Schnell-Session: öffentlicher Raum eines Levels (Free Skate)
func join_quick(lvl: String, shard := 1) -> void:
	_enter("realtime:cc-%s-pub%d" % [lvl, shard], "")
	quick_level = lvl
	room = "Schnell-Session #%d" % shard
	cfg = {"nm": room, "l": 0, "m": "free", "s": "play", "p": false, "shard": shard}


func _enter(t: String, code: String, j := 0) -> void:
	leave()
	topic = t
	room_code = code
	peers = {}
	results = {}
	chat_log = []
	me = {"r": false, "j": j if j != 0 else int(Time.get_unix_time_from_system() * 1000)}
	_was_host = false
	_cfg_t = 0.5
	_join(t, _meta())


func leave() -> void:
	if topic != "":
		_leave(topic)
	if chans.has(LOBBY) and chans[LOBBY].track != null:
		_untrack(LOBBY)
		if not lobby_on:
			_leave(LOBBY)
	topic = ""
	room_code = ""
	quick_level = ""
	peers = {}
	if chans.is_empty():
		_set_status("aus")
	peers_changed.emit()


func _meta() -> Dictionary:
	var ci := Data.ME
	return {"n": my_name(), "c": ci, "k": Data.stil(), "lk": Look.code(Look.mein()), "b": int(Save.d.board), "v": VERSION, "r": me.get("r", false), "j": me.get("j", 0)}


func set_ready(r: bool) -> void:
	me.r = r
	_track(topic, _meta())
	peers_changed.emit()


## Outfit/Board geändert → neu melden
func refresh_meta() -> void:
	if topic != "":
		_track(topic, _meta())


func _on_room_joined() -> void:
	if is_custom():
		_sys("Raum-Code: %s – gib ihn Freunden zum Beitreten" % room_code, Color("#3ddc97"))
		if is_host():
			_cfg_t = 0.0
	else:
		_sys("Online in %s – Enter oder T zum Chatten" % room, Color("#3ddc97"))


# ---------- Host ----------

## Host = wer am längsten im Raum ist (bei Gleichstand die kleinere ID). Wechselt automatisch.
func host_id() -> String:
	var best := uid
	var bj := int(me.get("j", 0))
	for k in peers:
		var j := int(peers[k].get("j", 0))
		if j < bj or (j == bj and str(k) < best):
			best = str(k)
			bj = j
	return best


func is_host() -> bool:
	return host_id() == uid


func _host_check() -> void:
	var h := is_host()
	if h and not _was_host and is_custom() and not peers.is_empty():
		_sys("Du bist jetzt Host", Color("#ffd166"))
	if h and not _was_host:
		_cfg_t = 0.0
	_was_host = h


func set_cfg(key: String, val) -> void:
	if not is_host():
		return
	cfg[key] = val
	if key == "nm":
		room = str(val)
	_cfg_t = 0.0


## Was fehlt noch zum Start? "" = startklar
func start_block() -> String:
	if not is_host():
		return "Nur der Host kann starten"
	if cfg.m == "free":
		return ""
	if peers.is_empty():
		return "Challenge braucht mindestens 2 Spieler"
	var wait := []
	for k in peers:
		if not peers[k].get("r", false):
			wait.append(peers[k].get("n", "?"))
	if not wait.is_empty():
		return "Warte auf: " + ", ".join(wait)
	return ""


func host_start() -> String:
	var b := start_block()
	if b != "":
		return b
	cfg.s = "play"
	var g := {"l": cfg.l, "m": cfg.m}
	_broadcast("cfg", {"c": cfg})
	_broadcast("go", g.duplicate())
	_publish_lobby()
	_begin(g)
	return ""


## Host beendet die Runde → alle zurück in den Raum
func host_back() -> void:
	if not is_host():
		return
	cfg.s = "lobby"
	_broadcast("cfg", {"c": cfg})
	_broadcast("back", {})
	_publish_lobby()


func _begin(g: Dictionary) -> void:
	round_no += 1
	me.r = false
	results = {uid: {"n": my_name(), "s": 0, "done": false}}
	cur_score = 0
	for k in peers:
		peers[k].r = false
		peers[k].erase("fin")
		peers[k].sc = 0
		results[k] = {"n": peers[k].get("n", "?"), "s": 0, "done": false}
	_track(topic, _meta())
	go.emit(g)


# ---------- Raum-Nachrichten ----------

func _on_room(ev: String, pl: Dictionary) -> void:
	match ev:
		"presence_state":
			for k in pl:
				_presence_join(str(k), pl[k])
			_after_presence(true)
		"presence_diff":
			for k in pl.get("leaves", {}):
				var key := str(k)
				if peers.has(key) and not pl.get("joins", {}).has(k):
					_sys("%s ist gegangen" % peers[key].get("n", "?"))
					peers.erase(key)
					if results.has(key) and not results[key].done:
						results.erase(key)
			for k in pl.get("joins", {}):
				var key2 := str(k)
				if key2 != uid:
					var neu := not peers.has(key2)
					_presence_join(key2, pl.joins[k])
					if neu:
						_sys("%s ist da" % peers[key2].get("n", "Jemand"))
						if is_host() and is_custom():
							_cfg_t = 0.0
			_after_presence(false)
		"broadcast":
			_on_broadcast(str(pl.get("event", "")), pl.get("payload", {}))
		"system":
			if str(pl.get("status", "")) == "error":
				_sys("Server: " + str(pl.get("message", "Fehler")).left(60))


func _after_presence(first: bool) -> void:
	var cap := MAX_PLAYERS if is_custom() else QUICK_MAX
	if first and peers.size() >= cap:
		if is_custom():
			leave()
			room_closed.emit("Der Raum ist voll (%d Spieler)" % cap)
			return
		var sh := int(cfg.get("shard", 1)) + 1
		var lvl := quick_level
		var keep := chat_log.duplicate()
		join_quick(lvl, sh)
		chat_log = keep
		_sys("Raum voll – Schnell-Session #%d" % sh)
		return
	_host_check()
	if is_host() and is_custom():
		_publish_lobby()
	peers_changed.emit()


func _presence_join(k: String, v) -> void:
	if k == uid or not (v is Dictionary):
		return
	var metas: Array = v.get("metas", [])
	if metas.is_empty():
		return
	var mt: Dictionary = metas[-1]
	var p: Dictionary = peers.get(k, {"buf": [], "last": now, "sc": 0})
	p.n = Chat.clean_name(str(mt.get("n", "Skater")))
	p.c = clampi(int(mt.get("c", 0)), 0, Data.ME)
	p.lk = str(mt.get("lk", "")).left(80)
	p.k = clampi(int(mt.get("k", 0)), 0, 5)
	p.b = clampi(int(mt.get("b", 0)), 0, Data.BOARDS.size() - 1)
	p.r = bool(mt.get("r", false))
	p.j = int(mt.get("j", 0))
	p.last = now
	peers[k] = p


func _on_broadcast(ev: String, p) -> void:
	if not (p is Dictionary):
		return
	var from := str(p.get("i", ""))
	if from == "" or from == uid:
		return
	if ev in ["cfg", "go", "back"] and from != host_id():
		return     # Steuerbefehle nur vom aktuellen Host
	match ev:
		"cfg":
			var c = p.get("c", {})
			if not (c is Dictionary) or c.is_empty():
				return
			var nm := Chat.filter(str(c.get("nm", cfg.nm))).left(24)
			cfg.nm = nm if nm != "" else cfg.nm
			cfg.l = clampi(int(c.get("l", 0)), 0, Data.level_info.size() - 1)
			cfg.m = str(c.get("m", "free")) if MODES.has(str(c.get("m", ""))) else "free"
			cfg.s = str(c.get("s", "lobby"))
			cfg.p = bool(c.get("p", false))
			room = cfg.nm
			peers_changed.emit()
			return
		"go":
			cfg.l = clampi(int(p.get("l", cfg.l)), 0, Data.level_info.size() - 1)
			cfg.m = str(p.get("m", cfg.m)) if MODES.has(str(p.get("m", ""))) else cfg.m
			cfg.s = "play"
			_begin({"l": cfg.l, "m": cfg.m})
			return
		"back":
			cfg.s = "lobby"
			back_to_room.emit()
			return
	if not peers.has(from) and ev != "c":
		peers[from] = {"n": "Skater", "c": 0, "k": 0, "b": 0, "buf": [], "last": now, "sc": 0, "r": false, "j": 9999999999999}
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
			while pe.buf.size() > 48:
				pe.buf.pop_front()
			if p.has("sc"):
				pe.sc = int(p.sc)
				if results.has(from) and not results[from].done:
					results[from].s = int(p.sc)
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
		"fin":
			pe.fin = true
			results[from] = {"n": pe.get("n", "?"), "s": int(p.get("s", 0)), "done": true}
			_sys("%s ist im Ziel" % pe.get("n", "?"), Color("#bdf5d8"))


func _add_log(e: Dictionary) -> void:
	e.t = now
	chat_log.append(e)
	while chat_log.size() > 40:
		chat_log.pop_front()
	chat.emit(e)


func _sys(m: String, col := Color("#9fa6c8")) -> void:
	_add_log({"n": "", "m": m, "sys": true, "col": col})


# ---------- Senden aus dem Spiel ----------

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
		if not peers.is_empty() and not _pending.is_empty():
			_broadcast("s", {"q": _pending, "sc": cur_score})
		_pending = []
	if results.has(uid) and not results[uid].done:
		results[uid].s = cur_score


func send_fin(score: int) -> void:
	results[uid] = {"n": my_name(), "s": score, "done": true}
	_broadcast("fin", {"s": score})


func send_chat(txt: String) -> String:
	var m := Chat.filter(txt.strip_edges().left(Chat.MAX_LEN))
	if m == "":
		return ""
	if now - _last_chat < 1.2:
		return "Nicht so schnell"
	_last_chat = now
	_broadcast("c", {"n": my_name(), "m": m})
	_add_log({"n": my_name(), "m": m, "me": true})
	return ""


func send_combo(pts: int, txt: String) -> void:
	if active() and not peers.is_empty() and pts >= 1500:
		_broadcast("t", {"p": pts, "x": txt.left(40)})


func toggle_mute(id: String) -> void:
	if muted.has(id):
		muted.erase(id)
	else:
		muted[id] = true


## Rangliste der laufenden/letzten Challenge (höher = besser)
func ranking() -> Array:
	var arr := []
	for k in results:
		var r: Dictionary = results[k]
		arr.append({"id": k, "n": r.n, "s": int(r.s), "done": r.done, "me": k == uid})
	arr.sort_custom(func(a, b): return a.s > b.s)
	return arr


func all_finished() -> bool:
	for k in results:
		if not results[k].done and (k == uid or peers.has(k)):
			return false
	return true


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
