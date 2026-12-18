extends Node2D
## Hält für jeden Online-Mitspieler eine Figur im Level (y-sortiert wie der eigene Skater).

var game
var views := {}


func _process(_d: float) -> void:
	if game == null or not game.online:
		for k in views:
			views[k].queue_free()
		views = {}
		return
	for k in MP.peers:
		if not views.has(k):
			var v := Node2D.new()
			v.set_script(load("res://scripts/game/remote_view.gd"))
			v.set("id", k)
			v.set("game", game)
			get_parent().add_child(v)
			views[k] = v
	for k in views.keys():
		if not MP.peers.has(k):
			views[k].queue_free()
			views.erase(k)
