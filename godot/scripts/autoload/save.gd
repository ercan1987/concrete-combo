@tool
extends Node
## Speicherstand (Geld, Ziele, Käufe, Tricksets). Wird als JSON in user:// abgelegt –
## im Browser landet das automatisch im lokalen Speicher (IndexedDB).

const PATH := "user://concrete_combo_save.json"

var d: Dictionary = {}


func _init() -> void:
	d = defaults()
	if FileAccess.file_exists(PATH):
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f:
			var j = JSON.parse_string(f.get_as_text())
			if j is Dictionary and int(j.get("v", 0)) == 2:
				for k in j:
					d[k] = j[k]


func defaults() -> Dictionary:
	return {"v": 2, "cash": 0, "char": 0, "board": 0, "boards": [0], "chars": {}, "goals": {}, "best": {},
		"music": true, "sfx": true, "diff": 0, "tricks": [], "track": 0, "name": "", "ghost": true, "lang": "",
		"vol_music": 8, "vol_sfx": 8, "land_hint": true, "px_look": true, "trick_tag": true, "vib": true, "keys": {}, "window": 0, "tut_done": false,
		"touch": {"size": 1, "alpha": 1, "lh": false, "joy": 0, "swipe": true, "haptic": true}}


func persist() -> void:
	persist_local()
	if not Engine.is_editor_hint() and has_node("/root/Net"):
		get_node("/root/Net").cloud_dirty = true


func persist_local() -> void:
	if Engine.is_editor_hint():
		return
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))


## Pro-Skater-Daten (Upgrades, Outfits, Trickset)
func char_save(id: String) -> Dictionary:
	if not d.chars.has(id):
		d.chars[id] = {"up": {}, "skin": 0, "skins": [0]}
	var c: Dictionary = d.chars[id]
	if not c.has("slots"):
		c["slots"] = Data.DEFAULT_SLOTS.duplicate(true)
	return c


func goals_done(lid: String) -> int:
	return d.goals[lid].size() if d.goals.has(lid) else 0


func total_goals() -> int:
	var n := 0
	for k in d.goals:
		n += d.goals[k].size()
	return n


func has_int(arr_key: String, v: int) -> bool:
	for x in d[arr_key]:
		if int(x) == v:
			return true
	return false
