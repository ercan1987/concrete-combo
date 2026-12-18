class_name Modes
## Spielmodi, Tages-Challenge und Modifikatoren.

const INFO := {
	"career": {"name": "Karriere", "desc": "2 Minuten, 10 Ziele pro Level, Geld verdienen"},
	"free": {"name": "Free Skate", "desc": "Ohne Zeitlimit üben"},
	"tutorial": {"name": "Tutorial", "desc": "Die Grundlagen in 3 Minuten"},
	"score": {"name": "Highscore", "desc": "2 Minuten – die meisten Punkte gewinnen"},
	"combo": {"name": "Combo-Jagd", "desc": "Nur EINE Combo zählt – mach sie so lang wie möglich"},
	"graffiti": {"name": "Graffiti", "desc": "Grinde Kanten, Rails & Copings, um sie zu taggen"},
	"race": {"name": "Checkpoint-Rennen", "desc": "Fahre alle Checkpoints so schnell wie möglich ab"},
	"adv": {"name": "Adventure", "desc": "Open World: Flughafen erkunden, Leute ansprechen, Aufträge erledigen"},
	"daily": {"name": "Tages-Challenge", "desc": "Jeden Tag neu – gleiche Aufgabe für alle"},
}

const MODS := {
	"moon": {"name": "Mondgravitation", "desc": "Schwerkraft nur 60 %"},
	"turbo": {"name": "Turbo", "desc": "30 % schneller"},
	"ice": {"name": "Glatteis", "desc": "Überall rutschig"},
	"grind": {"name": "Grind-Fieber", "desc": "Grinds ×2, Rest ×0,5"},
	"flip": {"name": "Flip-Fieber", "desc": "Flips & Grabs ×2, Rest ×0,5"},
	"spin": {"name": "Kreisel", "desc": "Spins zählen dreifach"},
	"pop": {"name": "Sprungfeder", "desc": "Ollie 35 % höher"},
	"special": {"name": "Dauer-Special", "desc": "Special-Tricks immer möglich"},
}


static func daily(offset_days := 0) -> Dictionary:
	var unix := Time.get_unix_time_from_system() + offset_days * 86400
	var d := Time.get_date_dict_from_unix_time(int(unix))
	var seed: int = d.year * 10000 + d.month * 100 + d.day
	var r := CC.SRand.new((seed * 2654435761) & 0xFFFFFFFF)
	for i in 3: r.next()
	var li := int(r.next() * 10) % 10
	var modes := ["score", "combo", "graffiti"]
	var mode: String = modes[int(r.next() * 3) % 3]
	var keys := MODS.keys()
	var mods := []
	var n := 1 if r.next() < 0.55 else 2
	while mods.size() < n:
		var m: String = keys[int(r.next() * keys.size()) % keys.size()]
		if not mods.has(m) and not (m == "ice" and mods.has("turbo")) and not (m == "turbo" and mods.has("ice")):
			mods.append(m)
	return {"id": "daily-%d" % seed, "date": "%02d.%02d.%d" % [d.day, d.month, d.year], "level": li, "mode": mode, "mods": mods}


static func board_id(mode: String, level_id: String, daily_id := "") -> String:
	match mode:
		"career": return level_id
		"daily": return daily_id
		"combo", "graffiti", "race": return mode + "-" + level_id
	return ""


## Checkpoints fürs Rennen: alle Sammelobjekt-Positionen, als kürzeste Tour ab dem Start
static func race_points(geo: LevelGeo) -> Array:
	var pts := []
	var lp := geo.level.global_position
	for it in geo.pickups:
		pts.append(Vector2(it.global_position.x - lp.x, it.global_position.y - lp.y))
	var out := []
	var cur := Vector2(geo.start.x, geo.start.y)
	while not pts.is_empty():
		var bi := 0
		for i in pts.size():
			if cur.distance_to(pts[i]) < cur.distance_to(pts[bi]):
				bi = i
		cur = pts[bi]
		out.append(cur)
		pts.remove_at(bi)
	return out


static func fmt_time(ms: int) -> String:
	return "%d:%02d.%d" % [ms / 60000, (ms / 1000) % 60, (ms / 100) % 10]
