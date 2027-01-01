extends Node
## Langzeit-Motivation: XP & Skater-Level, Erfolge, Sponsoren-Aufträge, Statistiken.

signal unlocked(kind: String, title: String, detail: String)

const MAX_LEVEL := 50

## Erfolge: id -> [Name, Beschreibung, Statistik, Schwelle, XP]
const ACH := [
	["first_flip", "Erster Flip", "Lande deinen ersten Flip-Trick", "flips", 1, 100],
	["combo_5k", "Kombinierer", "Lande eine 5.000er Combo", "best_combo", 5000, 150],
	["combo_25k", "Combo-König", "Lande eine 25.000er Combo", "best_combo", 25000, 300],
	["combo_100k", "Unaufhaltsam", "Lande eine 100.000er Combo", "best_combo", 100000, 600],
	["spin_540", "Kreisel", "Lande einen 540er Spin", "max_spin", 540, 200],
	["spin_900", "Die 900", "Lande einen 900er Spin", "max_spin", 900, 500],
	["air_100", "Höhenflug", "Fliege 100 px über die Kante", "max_air", 100, 200],
	["grind_5s", "Langer Atem", "Grinde 5 Sekunden am Stück", "max_grind", 5, 200],
	["grind_10s", "Grind-Marathon", "Grinde 10 Sekunden am Stück", "max_grind", 10, 400],
	["manual_10s", "Balancekünstler", "Manual 10 Sekunden halten", "max_manual", 10, 300],
	["perfect_10", "Saubere Landung", "10 perfekte Landungen", "perfects", 10, 200],
	["perfect_100", "Perfektionist", "100 perfekte Landungen", "perfects", 100, 500],
	["special_10", "Showtime", "10 Special-Tricks", "specials", 10, 250],
	["gaps_20", "Gap-Jäger", "Finde 20 verschiedene Gaps", "gaps", 20, 300],
	["tricks_30", "Trick-Sammler", "Lande 30 verschiedene Tricks", "trick_kinds", 30, 300],
	["tricks_70", "Trick-Lexikon", "Lande 70 verschiedene Tricks", "trick_kinds", 70, 600],
	["goals_25", "Karriere läuft", "Erfülle 25 Ziele", "goals", 25, 300],
	["goals_100", "Legende", "Erfülle alle 100 Ziele", "goals", 100, 1000],
	["daily_1", "Täglich grüßt", "Spiele eine Tages-Challenge", "dailies", 1, 150],
	["daily_7", "Stammgast", "Spiele 7 Tages-Challenges", "dailies", 7, 500],
	["race_1", "Zielflagge", "Beende ein Checkpoint-Rennen", "races", 1, 200],
	["tags_15", "Sprayer", "Tagge 15 Objekte in einem Graffiti-Lauf", "max_tags", 15, 300],
	["cash_10k", "Gut verdient", "Verdiene insgesamt $10.000", "cash_total", 10000, 300],
	["level_10", "Aufsteiger", "Erreiche Skater-Level 10", "level", 10, 300],
	["level_25", "Profi", "Erreiche Skater-Level 25", "level", 25, 600],
	["chars_5", "Verwandlungskünstler", "Fahre mit 5 verschiedenen Looks", "chars", 5, 250],
	["bails_100", "Asphaltküsser", "Stürze 100 Mal", "bails", 100, 150],
	["tapes_5", "Lager-Sammler", "Finde 5 goldene Kugellager", "tapes", 5, 400],
	["gold_10", "Goldgräber", "Grinde 10 Gold-Kanten", "golds", 10, 300],
	["hurdle_10", "Hürdenläufer", "Springe 10 Mal über Passanten", "hurdles", 10, 250],
	["secret_1", "Entdecker", "Öffne ein Geheimtor", "secrets", 1, 300],
]

## Sponsoren mit je 3 Aufträgen: [Text, Statistik, Schwelle, Geld, XP]
const SPONSORS := [
	{"id": "kugellager", "name": "Kugellager Co.", "col": "#7cf3ff", "board": 6, "quests": [
		["Grinde insgesamt 60 Sekunden", "grind_total", 60, 400, 200],
		["Lande eine 10.000er Combo", "best_combo", 10000, 700, 300],
		["Grinde 10 Sekunden am Stück", "max_grind", 10, 1200, 500]]},
	{"id": "asphalt", "name": "Asphalt Wear", "col": "#ff6b81", "board": 7, "quests": [
		["Erfülle 10 Ziele", "goals", 10, 400, 200],
		["Erreiche Skater-Level 8", "level", 8, 800, 300],
		["Spiele 3 Tages-Challenges", "dailies", 3, 1200, 500]]},
	{"id": "griptape", "name": "Grip Tape Riot Decks", "col": "#ffd166", "board": 8, "quests": [
		["Lande 25 verschiedene Tricks", "trick_kinds", 25, 500, 250],
		["Lande einen 720er Spin", "max_spin", 720, 900, 350],
		["30 perfekte Landungen", "perfects", 30, 1400, 500]]},
	{"id": "neonsoda", "name": "Neon Soda", "col": "#3ddc97", "board": 9, "quests": [
		["Finde 10 verschiedene Gaps", "gaps", 10, 500, 250],
		["Tagge 15 Objekte in einem Graffiti-Lauf", "max_tags", 15, 900, 350],
		["Lande eine 50.000er Combo", "best_combo", 50000, 1600, 600]]},
]

var _queue: Array = []


func st() -> Dictionary:
	if not Save.d.has("stats"):
		Save.d.stats = {}
	return Save.d.stats


func stat(k: String) -> float:
	match k:
		"goals": return Save.total_goals()
		"level": return level()
		"chars": return maxi(st().get("chars_played", []).size(), st().get("looks_played", []).size())
		"gaps": return st().get("gap_names", []).size()
		"trick_kinds": return st().get("trick_names", []).size()
		"tapes": return st().get("tapes_found", []).size()
	return float(st().get(k, 0))


func add(k: String, v: float = 1.0) -> void:
	st()[k] = float(st().get(k, 0)) + v


func maxv(k: String, v: float) -> void:
	st()[k] = maxf(float(st().get(k, 0)), v)


func add_unique(k: String, v: String) -> bool:
	var a: Array = st().get(k, [])
	if a.has(v):
		return false
	a.append(v)
	st()[k] = a
	return true


# ---------- XP & Level ----------

func xp() -> int:
	return int(Save.d.get("xp", 0))


static func xp_for(lv: int) -> int:
	## XP, die man insgesamt für Level lv braucht
	var s := 0
	for i in range(1, lv):
		s += 400 + 150 * i
	return s


func level() -> int:
	var lv := 1
	while lv < MAX_LEVEL and xp() >= xp_for(lv + 1):
		lv += 1
	return lv


## XP gutschreiben, Level-Ups mit Belohnungen auslösen
func give_xp(n: int) -> Array:
	var before := level()
	Save.d.xp = xp() + n
	var ups := []
	for lv in range(before + 1, level() + 1):
		ups.append(_reward(lv))
	return ups


func _reward(lv: int) -> Dictionary:
	var cash := 150 + lv * 25
	Save.d.cash = int(Save.d.cash) + cash
	add("cash_total", cash)
	var item := ""
	if lv % 5 == 0:
		for i in Data.BOARDS.size():
			if int(Data.BOARDS[i].cost) > 0 and not Save.has_int("boards", i):
				Save.d.boards.append(i)
				item = "Board „%s“" % Data.BOARDS[i].name
				break
	elif lv % 2 == 0:
		var cands := []
		for id in Data.TRICKS:
			if int(Data.TRICKS[id].c) > 0 and not Save.d.tricks.has(id):
				cands.append(id)
		if not cands.is_empty():
			cands.sort_custom(func(a, b): return Data.TRICKS[a].c < Data.TRICKS[b].c)
			var id: String = cands[0]
			Save.d.tricks.append(id)
			item = "Trick „%s“" % Data.TRICKS[id].n
	var d := {"level": lv, "cash": cash, "item": item}
	_notify("level", "LEVEL %d!" % lv, "+" + CC.money(cash) + ((" · " + item) if item != "" else ""))
	return d


# ---------- Erfolge & Sponsoren ----------

func has_ach(id: String) -> bool:
	return Save.d.get("ach", {}).has(id)


func check() -> void:
	if not Save.d.has("ach"):
		Save.d.ach = {}
	for a in ACH:
		if not Save.d.ach.has(a[0]) and stat(a[3]) >= a[4]:
			Save.d.ach[a[0]] = true
			give_xp(a[5])
			_notify("ach", "ERFOLG: " + a[1], a[2] + "  +%d XP" % a[5])
	if not Save.d.has("spons"):
		Save.d.spons = {}
	for sp in SPONSORS:
		var i := int(Save.d.spons.get(sp.id, 0))
		if i >= sp.quests.size():
			continue
		var q: Array = sp.quests[i]
		if stat(q[1]) >= q[2]:
			Save.d.spons[sp.id] = i + 1
			Save.d.cash = int(Save.d.cash) + q[3]
			add("cash_total", q[3])
			give_xp(q[4])
			var extra := ""
			if i + 1 >= sp.quests.size() and sp.board < Data.BOARDS.size() and not Save.has_int("boards", sp.board):
				Save.d.boards.append(sp.board)
				extra = " · Sponsor-Board „%s“" % Data.BOARDS[sp.board].name
			_notify("sponsor", sp.name + ": Auftrag erfüllt!", "+" + CC.money(q[3]) + extra)


func _notify(kind: String, title: String, detail: String) -> void:
	_queue.append({"kind": kind, "title": title, "detail": detail})
	unlocked.emit(kind, title, detail)


func pop_notes() -> Array:
	var q := _queue
	_queue = []
	return q


## Am Ende eines Laufs: XP berechnen und gutschreiben
func finish_run(g) -> Dictionary:
	var run: Dictionary = g.run
	var x: int = int(run.score / 60.0) + run.goals_new.size() * 120 + int(run.get("new_tricks", 0)) * 40
	if g.mode == "daily":
		x += 300
		add("dailies")
	if g.rule == "race" and g.final_score > 0:
		x += 250
		add("races")
	if g.rule == "graffiti":
		maxv("max_tags", g.tags.size())
	x = maxi(x, 25)
	maxv("best_combo", run.best_combo)
	add("cash_total", run.cash)
	if st().get("looks_played", []).size() < 12:
		add_unique("looks_played", str(hash(Look.code(Look.mein()))))
	var ups := give_xp(x)
	check()
	Save.persist()
	return {"xp": x, "ups": ups}
