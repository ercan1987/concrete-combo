extends Node
## Adventure-Modus: Bereiche wechseln (Aufzug, Rolltreppe, Rampe), Figuren ansprechen, Quests verfolgen, Spielstand.

signal dialog_changed

var game                      ## laufendes Spiel (nur im Adventure)
var area := "eg"
var npcs: Array = []          ## SkateNPC-Nodes im aktuellen Bereich
var portals: Array = []
var near_npc = null
var dialog := {}              ## {"who","role","lines","i","choices","sel","on_choice","on_end"}
var banner := ""              ## Bereichsname beim Betreten
var banner_t := 0.0
var _portal_cool := 0.0
var _save_t := 0.0
var _manual_t := 0.0
var _air_max := 0.0
var _last_st := ""
var layer: Node2D
var announce := ""
var announce_t := 0.0
var _ann_next := 12.0
var flyover := {}            ## {"x","y","vx","t"} Schatten eines landenden Flugzeugs
var _fly_next := 20.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


# ---------- Spielstand ----------

func S() -> Dictionary:
	if not Save.d.has("adv"):
		Save.d["adv"] = {"area": "eg", "spawn": "start", "q": {}, "found": [], "track": ""}
	return Save.d.adv


func q(id: String) -> Dictionary:
	return S().q.get(id, {})


func quest_state(id: String) -> String:
	return str(q(id).get("st", ""))


func done_count() -> int:
	var n := 0
	for k in S().q:
		if S().q[k].get("st", "") == "done":
			n += 1
	return n


func available(id: String) -> bool:
	if quest_state(id) != "":
		return false
	var qd: Dictionary = AirportData.QUESTS[id]
	for r in qd.get("req", []):
		if quest_state(r) != "done":
			return false
	if done_count() < int(qd.get("req_count", 0)):
		return false
	return true


func active_ids() -> Array:
	var out := []
	for k in AirportData.QUESTS:
		if quest_state(k) == "active":
			out.append(k)
	return out


func tracked() -> String:
	var t: String = str(S().get("track", ""))
	if quest_state(t) == "active":
		return t
	var a := active_ids()
	return a[0] if not a.is_empty() else ""


func step(id: String) -> Dictionary:
	var qs := q(id)
	var steps: Array = AirportData.QUESTS[id].steps
	var i := int(qs.get("i", 0))
	return resolve(steps[i]) if i < steps.size() else {}


## Namen aus AirportLayout (Positionen, Routen, Bereiche) in echte Werte umwandeln
func resolve(st: Dictionary) -> Dictionary:
	var o := st.duplicate()
	if o.get("items") is String: o.items = AirportLayout.ITEMS[o.items]
	if o.get("pts") is String: o.pts = AirportLayout.ROUTES[o.pts]
	if o.get("rect") is String: o.rect = AirportLayout.RECTS[o.rect]
	if o.get("pos") is String: o.pos = AirportLayout.POINTS[o.pos]
	return o


func npc_where(nid: String) -> Array:
	return AirportLayout.NPCS.get(nid, ["eg", Vector2.ZERO])


# ---------- Start & Bereiche ----------

func start() -> void:
	var s := S()
	area = str(s.area)
	var opts := {"adv": str(s.area)}
	if s.has("pos"):
		opts.pos = s.pos
	else:
		opts.spawn = str(s.get("spawn", "start"))
	get_tree().get_first_node_in_group("main").start_level(-1, "adv", opts)


func go_area(a: String, spawn: String) -> void:
	area = a
	S().area = a
	S().spawn = spawn
	S().erase("pos")
	Save.persist()
	get_tree().get_first_node_in_group("main").start_level(-1, "adv", {"adv": a, "spawn": spawn})


## vom Spiel nach dem Laden eines Bereichs aufgerufen
func enter(g, lv: SkateLevel, a: String) -> void:
	game = g
	area = a
	S().area = a
	npcs = lv.find_children("*", "SkateNPC", true, false)
	portals = lv.find_children("*", "SkatePortal", true, false)
	near_npc = null
	dialog = {}
	flyover = {}
	_portal_cool = 1.2
	banner = AirportData.AREAS[a].name
	banner_t = 3.5
	# schon gefundene Bordkarten ausblenden
	for it in g.pickups:
		if S().found.has(str(it.name)):
			it.got = true
			it.queue_redraw()
	SkatePiece.lazy_pump(Rect2(Vector2(g.p.x, g.p.y) + g.level.global_position - Vector2(800, 560), Vector2(1600, 1120)), 0)
	_lazy_at = Vector2(-99999, -99999)
	if a == "eg":
		var at := Node2D.new()
		at.name = "AirTraffic"
		at.set_script(load("res://scripts/adventure/air_traffic.gd"))
		lv.add_child(at)
		at.setup(g)
	layer = Node2D.new()
	layer.name = "AdvLayer"
	layer.z_index = 29
	layer.set_script(load("res://scripts/adventure/adv_layer.gd"))
	lv.add_child(layer)


var _lazy_at := Vector2(-99999, -99999)
var _lazy_more := false


func _process(_d: float) -> void:
	if game != null and is_instance_valid(game.level) and not SkatePiece.lazy_queue.is_empty():
		var c: Vector2 = Vector2(game.p.x, game.p.y) + game.level.global_position
		if _lazy_more or c.distance_to(_lazy_at) > 96:
			_lazy_at = c
			_lazy_more = SkatePiece.lazy_pump(Rect2(c - Vector2(900, 640), Vector2(1800, 1200)), 2500)


func leave() -> void:
	game = null
	npcs = []
	portals = []
	near_npc = null
	dialog = {}


# ---------- Pro Bild ----------

func tick(dt: float) -> void:
	if game == null:
		return
	var p = game.p
	banner_t = maxf(0, banner_t - dt)
	_portal_cool = maxf(0, _portal_cool - dt)
	_save_t += dt
	if _save_t > 5.0:
		_save_t = 0
		if p.st == "ground":
			S().pos = [int(p.x), int(p.y)]
			Save.persist()
	# Figur in der Nähe?
	near_npc = null
	if p.st in ["ground", "manual"] and p.s < 110:
		var best := 40.0
		var lp: Vector2 = game.level.global_position
		for n in npcs:
			var d := Vector2(p.x, p.y).distance_to(n.global_position - lp)
			if d < best:
				best = d
				near_npc = n
	# Bereichsübergänge
	if _portal_cool <= 0 and p.st in ["ground", "manual"] and p.z < 8:
		var lp2: Vector2 = game.level.global_position
		for po in portals:
			var r := Rect2(po.global_position - lp2, Vector2(po.size))
			if r.has_point(Vector2(p.x, p.y)):
				_portal_cool = 1.5
				if po.kind == "elevator":
					if p.s < 90:
						elevator(str(po.group))
					else:
						_portal_cool = 0.3
				else:
					go_area(str(po.target_area), str(po.target_spawn))
				break
	# Luft-Höhe messen
	if p.st == "air":
		var gq = game.geo.ground_at(p.x, p.y)
		var gh: float = 0.0 if gq.h >= CC.WALL else gq.h
		_air_max = maxf(_air_max, p.z - gh)
	elif _last_st == "air":
		on_air(_air_max)
		_air_max = 0.0
	_last_st = p.st
	# Manual am Stück
	if p.st == "manual":
		_manual_t += dt
	else:
		_manual_t = 0.0
	_quest_tick(dt)
	# Durchsagen
	announce_t = maxf(0, announce_t - dt)
	_ann_next -= dt
	if _ann_next <= 0:
		_ann_next = randf_range(40, 70)
		var lst: Array = AirportData.ANNOUNCEMENTS
		announce = lst[randi() % lst.size()]
		announce_t = 7.0
		Audio.play("chime", 0.8)
	# Überflug
	if AirportData.FLYOVER.get(area, false):
		_fly_next -= dt
		if flyover.is_empty() and _fly_next <= 0:
			_fly_next = randf_range(35, 60)
			var lw: float = game.level.size.x
			var vy: float = game.p.y + randf_range(-120, 120)
			flyover = {"x": -400.0, "y": vy, "vx": 520.0, "end": lw + 400.0}
			Audio.play("jet", 0.9)
		if not flyover.is_empty():
			flyover.x += flyover.vx * dt
			if flyover.x > flyover.end:
				flyover = {}


func _quest_tick(dt: float) -> void:
	var p = game.p
	for id in active_ids():
		var st := step(id)
		if st.is_empty():
			continue
		var qs: Dictionary = S().q[id]
		match str(st.t):
			"goto":
				if area == st.area and Vector2(p.x, p.y).distance_to(st.pos) < float(st.get("r", 50)):
					advance(id)
			"collect":
				var items: Array = st.items
				var got: Array = qs.get("got", [])
				for i in items.size():
					if got.has(i) or str(items[i][0]) != area:
						continue
					var ip := Vector2(items[i][1], items[i][2])
					if Vector2(p.x, p.y).distance_to(ip) < 20 and p.z < 40:
						got.append(i)
						qs.got = got
						game.popup("%d/%d" % [got.size(), items.size()], Color("#ffd166"), 12.0)
						game.stars(ip.x, ip.y, 10, 8, Color("#ffd166"))
						Audio.play("collect")
						if got.size() >= items.size():
							advance(id)
			"manual":
				if area == st.area and Rect2(st.rect).has_point(Vector2(p.x, p.y)) and _manual_t > 0:
					qs.v = maxf(float(qs.get("v", 0)), _manual_t)
					if _manual_t >= float(st.secs):
						game.popup("GESCHAFFT!", Color("#3ddc97"), 12.0)
						advance(id)
			"deliver", "score", "race", "goto":
				if st.t == "goto" and float(st.get("secs", 0)) <= 0:
					continue
				if float(st.get("secs", 0)) > 0:
					qs.timer = float(qs.get("timer", st.secs)) - dt
					if qs.timer <= 0:
						fail(id, "Zeit abgelaufen!")
						continue
				if st.t == "score":
					if area == st.area:
						qs.v = float(qs.get("v", 0))
						if float(game.run.score) - float(qs.get("base", game.run.score)) >= float(st.min):
							advance(id)
				elif st.t == "race" and area == st.area:
					var k := int(qs.get("v", 0))
					var pts: Array = st.pts
					if k < pts.size() and Vector2(p.x, p.y).distance_to(pts[k]) < 30:
						qs.v = k + 1
						game.ring(pts[k].x, pts[k].y, 0, 30, Color("#3ddc97"), 0.5)
						game.popup("CHECKPOINT %d/%d" % [k + 1, pts.size()], Color("#3ddc97"), 11.0)
						Audio.play("collect")
						if k + 1 >= pts.size():
							advance(id)


# ---------- Hooks aus dem Spiel ----------

func on_grind(tag: String, dt: float) -> void:
	for id in active_ids():
		var st := step(id)
		if st.get("t", "") == "grind" and str(st.tag) == tag:
			var qs: Dictionary = S().q[id]
			qs.v = float(qs.get("v", 0)) + dt
			if qs.v >= float(st.secs):
				game.popup("GESCHAFFT!", Color("#3ddc97"), 12.0)
				advance(id)


func on_combo(total: int) -> void:
	if game == null:
		return
	for id in active_ids():
		var st := step(id)
		if st.get("t", "") == "combo" and area == st.get("area", area):
			if st.has("rect") and not Rect2(st.rect).has_point(Vector2(game.p.x, game.p.y)):
				continue
			S().q[id].v = maxf(float(S().q[id].get("v", 0)), total)
			if total >= int(st.min):
				game.popup("GESCHAFFT!", Color("#3ddc97"), 12.0)
				advance(id)


func on_trick(name: String) -> void:
	for id in active_ids():
		var st := step(id)
		if st.get("t", "") == "trick" and str(st.name) == name:
			advance(id)


func on_gap(name: String) -> void:
	for id in active_ids():
		var st := step(id)
		if st.get("t", "") == "gap" and str(st.name) == name:
			advance(id)


func on_air(h: float) -> void:
	for id in active_ids():
		var st := step(id)
		if st.get("t", "") == "air" and area == st.get("area", area) and h >= float(st.min):
			if st.has("rect") and not Rect2(st.rect).has_point(Vector2(game.p.x, game.p.y)):
				continue
			game.popup("%d PX!" % int(h), Color("#3ddc97"), 12.0)
			advance(id)


func found(name: String) -> void:
	if not S().found.has(name):
		S().found.append(name)
		Prog.add("boarding_passes")
		Save.persist()
		game.popup("BORDKARTE %d/%d" % [S().found.size(), AirportData.COLLECTIBLES.size()], Color("#ffd166"), 11.0)
		if S().found.size() >= AirportData.COLLECTIBLES.size():
			Save.d.cash += 1000
			game.toast("Alle Bordkarten gefunden! +" + CC.money(1000), Color("#ffd166"))


# ---------- Quests ----------

func accept(id: String) -> void:
	S().q[id] = {"st": "active", "i": 0, "v": 0}
	S().track = id
	_begin_step(id)
	Audio.play("goal")
	game.toast("Neuer Auftrag: " + AirportData.QUESTS[id].name, Color("#7cf3ff"))
	Save.persist()


func _begin_step(id: String) -> void:
	var st := step(id)
	var qs: Dictionary = S().q[id]
	qs.v = 0
	qs.got = []
	qs.erase("timer")
	if st.get("t", "") == "score":
		qs.base = game.run.score if game else 0
	if float(st.get("secs", 0)) > 0 and st.get("t", "") in ["deliver", "score", "race", "goto"]:
		qs.timer = float(st.secs)


func advance(id: String) -> void:
	var qs: Dictionary = S().q[id]
	qs.i = int(qs.i) + 1
	var steps: Array = AirportData.QUESTS[id].steps
	if qs.i >= steps.size():
		complete(id)
	else:
		_begin_step(id)
		Audio.play("collect")
		if game:
			game.toast(str(step(id).text), Color("#7cf3ff"))
	Save.persist()


func complete(id: String) -> void:
	var qd: Dictionary = AirportData.QUESTS[id]
	S().q[id] = {"st": "done"}
	var rw: Dictionary = qd.get("reward", {})
	Save.d.cash += int(rw.get("cash", 0))
	Prog.add("quests")
	var ups: Array = Prog.give_xp(int(rw.get("xp", 0)))
	if game:
		game.toast("AUFTRAG ERLEDIGT: %s  +%s  +%d XP" % [qd.name, CC.money(int(rw.get("cash", 0))), int(rw.get("xp", 0))], Color("#3ddc97"))
		game.confetti(game.p.x, game.p.y, game.p.z, 40)
		game.big_moment(0.08, 0.08, 0.4, Color(0.6, 1, 0.8))
		if not ups.is_empty():
			game.toast("LEVEL %d!" % ups[-1].level, Color("#ffd166"))
	Audio.play("goal")
	Prog.check()
	Save.persist()


func fail(id: String, why: String) -> void:
	S().q.erase(id)
	if game:
		game.toast(why + " Sprich nochmal mit " + AirportData.NPCS[AirportData.QUESTS[id].giver].name + ".", Color("#ff6b81"))
	Audio.play("bail")
	Save.persist()


## Marker über einer Figur: "!" neuer Auftrag · "?" hier abgeben · "…" Auftrag läuft
func marker(npc_id: String) -> String:
	for id in active_ids():
		var st := step(id)
		if st.get("t", "") in ["talk", "deliver"] and st.get("npc", "") == npc_id:
			return "?"
	for id in AirportData.QUESTS:
		if AirportData.QUESTS[id].giver == npc_id and available(id):
			return "!"
	for id in active_ids():
		if AirportData.QUESTS[id].giver == npc_id:
			return "…"
	return ""


# ---------- Gespräche ----------

func talk() -> void:
	if near_npc == null or not dialog.is_empty():
		return
	var nid: String = near_npc.npc_id
	var info: Dictionary = AirportData.NPCS.get(nid, {"name": nid})
	near_npc.talking = true
	# 1) Abgabe / Gespräch als Quest-Schritt
	for id in active_ids():
		var st := step(id)
		if st.get("t", "") in ["talk", "deliver"] and st.get("npc", "") == nid:
			_open(info, st.get("lines", ["Danke!"]), [], func(_c): advance(id))
			return
	# 2) neuer Auftrag
	for id in AirportData.QUESTS:
		var qd: Dictionary = AirportData.QUESTS[id]
		if qd.giver == nid and available(id):
			_open(info, qd.intro, ["Mach ich!", "Später"], _accept_choice.bind(id))
			return
	# 3) Auftrag läuft
	for id in active_ids():
		if AirportData.QUESTS[id].giver == nid:
			_open(info, ["Na, klappt's? " + str(step(id).get("text", ""))], [], Callable())
			return
	# 4) Smalltalk
	var chat: Array = info.get("chat", ["Hallo!"])
	_open(info, [chat[randi() % chat.size()]], [], Callable())


func elevator(group: String) -> void:
	var floors: Array = AirportData.ELEVATORS.get(group, [])
	var ch := []
	var tg := []
	for fl in floors:
		if fl[0] != area:
			ch.append(fl[2])
			tg.append(fl)
	ch.append("Abbrechen")
	_open({"name": "Aufzug", "role": "Ding!"}, ["Wohin soll's gehen?"], ch, _elev_choice.bind(tg))


func _elev_choice(c: int, tg: Array) -> void:
	if c >= 0 and c < tg.size():
		Audio.play("ui")
		go_area(tg[c][0], tg[c][1])


func _accept_choice(c: int, id: String) -> void:
	if c == 0:
		accept(id)


func _open(info: Dictionary, lines: Array, choices: Array, cb: Callable) -> void:
	dialog = {"who": info.get("name", ""), "role": info.get("role", ""), "lines": lines, "i": 0, "choices": choices, "sel": 0, "cb": cb}
	if game:
		game.paused = true
		Ctl.release_all()
	Audio.play("ui")
	dialog_changed.emit()


## Eingabe im Dialog: "next", "up", "down", "close", oder Wahl-Index
func dialog_input(a) -> void:
	if dialog.is_empty():
		return
	var last: bool = int(dialog.i) >= dialog.lines.size() - 1
	if a is int:
		if last and not dialog.choices.is_empty():
			_close(a)
		return
	match a:
		"up": dialog.sel = posmod(int(dialog.sel) - 1, maxi(1, dialog.choices.size())); Audio.play("ui")
		"down": dialog.sel = (int(dialog.sel) + 1) % maxi(1, dialog.choices.size()); Audio.play("ui")
		"next":
			if not last:
				dialog.i = int(dialog.i) + 1
				Audio.play("ui")
			else:
				_close(int(dialog.sel) if not dialog.choices.is_empty() else -1)
		"close":
			_close(dialog.choices.size() - 1 if not dialog.choices.is_empty() else -1)


func _close(choice: int) -> void:
	var cb: Callable = dialog.cb
	dialog = {}
	if game:
		game.paused = false
	for n in npcs:
		n.talking = false
	dialog_changed.emit()
	if cb.is_valid():
		cb.call(choice)


# ---------- Ziel für Pfeil & Karte ----------

## {"area","pos","text","extra"} des verfolgten Auftrags (oder leer)
func objective() -> Dictionary:
	var id := tracked()
	if id == "":
		return {}
	var st := step(id)
	var qs := q(id)
	var o := {"text": str(st.get("text", "")), "name": AirportData.QUESTS[id].name, "extra": ""}
	match str(st.get("t", "")):
		"talk", "deliver":
			var nw := npc_where(st.npc)
			o.area = nw[0]; o.pos = nw[1]
		"goto":
			o.area = st.area; o.pos = st.pos
		"collect":
			var items: Array = st.items
			var got: Array = qs.get("got", [])
			o.extra = "%d/%d" % [got.size(), items.size()]
			var best := 1e12
			for i in items.size():
				if got.has(i):
					continue
				var it: Array = items[i]
				var d := 0.0 if it[0] == area and game else 1e9
				if game and it[0] == area:
					d = Vector2(game.p.x, game.p.y).distance_to(Vector2(it[1], it[2]))
				if d < best:
					best = d
					o.area = it[0]; o.pos = Vector2(it[1], it[2])
		"race":
			var k := int(qs.get("v", 0))
			o.area = st.area; o.pos = st.pts[mini(k, st.pts.size() - 1)]
			o.extra = "CP %d/%d" % [k, st.pts.size()]
		"grind":
			o.area = st.get("area", area); o.pos = st.get("pos", Vector2.ZERO)
			o.extra = "%.1f/%.0f s" % [float(qs.get("v", 0)), float(st.secs)]
		"manual", "combo":
			o.area = st.area; o.pos = Rect2(st.rect).get_center() if st.has("rect") else Vector2.ZERO
			if st.t == "combo": o.extra = "Beste: " + CC.fmt(int(qs.get("v", 0)))
			else: o.extra = "%.1f/%.0f s" % [float(qs.get("v", 0)), float(st.secs)]
		"gap", "air", "trick":
			o.area = st.get("area", area); o.pos = st.get("pos", Vector2.ZERO)
		"score":
			o.area = st.area; o.pos = Vector2.ZERO
			if game: o.extra = "%s / %s" % [CC.fmt(int(game.run.score - float(qs.get("base", game.run.score)))), CC.fmt(int(st.min))]
	if qs.has("timer"):
		var tl := int(ceil(float(qs.timer)))
		o.extra = ("%d:%02d  " % [tl / 60, tl % 60]) + o.extra
	return o


## Punkt im aktuellen Bereich, zu dem der Pfeil zeigen soll
func waypoint() -> Variant:
	var o := objective()
	if o.is_empty() or not o.has("area"):
		return null
	if o.area == area:
		return o.pos if o.pos != Vector2.ZERO else null
	return AirportLayout.LINKS.get(area, {}).get(o.area, null)
