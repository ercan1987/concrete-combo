extends Node
## Test: Raum erstellen, Raumliste, beitreten, Bereit, Host-Start mit Challenge, Ergebnisse.

var role := "A"
const CODEFILE := "/tmp/cc_room_code.txt"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--mptest2="):
			role = a.substr(10)
	_run.call_deferred()


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _run() -> void:
	var main = get_parent()
	Save.d.name = "Spieler" + role
	Save.d.uid = "uid" + role
	MP.uid = "uid" + role
	await _w(0.5)
	match role:
		"A":
			MP.create_room()
			main.state = "room"
			await _w(1.5)
			MP.set_cfg("m", "score")
			MP.set_cfg("l", 2)
			FileAccess.open(CODEFILE, FileAccess.WRITE).store_string(MP.room_code)
			print("A code=", MP.room_code, " host=", MP.is_host())
			await _w(5.0)
			print("A peers=", MP.peers.keys(), " block='", MP.start_block(), "'")
			await _w(3.0)
			print("A block2='", MP.start_block(), "'")
			print("A start=", MP.host_start())
			await _w(1.0)
			print("A state=", main.state, " level=", main.level.level_id, " rule=", main.game.rule, " countdown=", snappedf(main.game.countdown, 0.1))
			await _w(4.5)
			Ctl.press("up"); await _w(2.0); Ctl.release("up")
			main.game.run.score = 5000
			main.game.end_run()
			await _w(3.0)
			print("A state=", main.state, " ranking=", MP.ranking(), " all=", MP.all_finished())
			MP.host_back()
			main.state = "room"
			await _w(1.0)
			print("A after back cfg.s=", MP.cfg.s)
			await _w(2.0)
		"B", "C":
			await _w(2.5 if role == "B" else 3.0)
			var code := FileAccess.get_file_as_string(CODEFILE)
			MP.join_room(code)
			main.state = "room"
			await _w(2.0)
			print(role, " joined cfg=", MP.cfg, " host=", MP.host_id(), " peers=", MP.peers.keys())
			await _w(1.5 if role == "B" else 3.0)
			MP.set_ready(true)
			print(role, " ready")
			await _w(5.0)
			print(role, " state=", main.state, " level=", main.level.level_id, " rule=", main.game.rule, " challenge=", main.game.challenge)
			await _w(4.0)
			main.game.run.score = 3000 if role == "B" else 8000
			main.game.end_run()
			await _w(3.0)
			print(role, " state=", main.state, " ranking=", MP.ranking().map(func(r): return [r.n, r.s, r.done]))
			await _w(2.0)
			print(role, " after back state=", main.state)
		"D":
			await _w(2.5)
			MP.lobby_open()
			await _w(2.5)
			print("D rooms=", MP.rooms.values())
			await _w(10.0)
			print("D rooms later=", MP.rooms.values().map(func(r): return [r.nm, r.n, r.s, r.m]))
	await _w(1.0)
	get_tree().quit()
