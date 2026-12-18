extends Node
## Test: zwei Spiel-Instanzen im selben Online-Raum (lokaler Test-Server).

var role := "A"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--mptest="):
			role = a.substr(9)
	_run.call_deferred()


func _run() -> void:
	var main = get_parent()
	Save.d.name = "Tester" + role
	Save.d.uid = "uid" + role
	MP.uid = "uid" + role
	await get_tree().create_timer(0.5).timeout
	MP.join_quick("freibad")
	main.start_level(0, "free", {"online": true})
	await get_tree().create_timer(2.0 if role == "A" else 3.0).timeout
	print(role, " status=", MP.status, " room=", MP.room, " peers=", MP.peers.keys())
	if role == "B":
		Ctl.press("up")
		await get_tree().create_timer(1.5).timeout
		Ctl.press("ollie"); await get_tree().create_timer(0.3).timeout; Ctl.release("ollie")
		MP.send_chat("Hallo du Arschloch, schau mal www.spam.com")
		await get_tree().create_timer(1.5).timeout
		MP.send_chat("Gutes Spiel!")
		await get_tree().create_timer(2.0).timeout
		print("B pos=", main.game.p.x, ",", main.game.p.y)
		await get_tree().create_timer(1.0).timeout
		get_tree().quit()
	else:
		for i in 8:
			await get_tree().create_timer(0.8).timeout
			var ks: Array = MP.peers.keys()
			if not ks.is_empty():
				var d: Dictionary = MP.peer_state(ks[0])
				print("A sees ", MP.peers[ks[0]].n, " st=", d.get("st", "-"), " pos=", int(d.get("x", 0)), ",", int(d.get("y", 0)), " buf=", MP.peers[ks[0]].buf.size(), " views=", main.game.remotes.views.size())
		await get_tree().create_timer(3.0).timeout
		for e in MP.chat_log:
			print("A log: ", e.get("n", ""), " | ", e.m)
		print("A peers after=", MP.peers.keys())
		get_tree().quit()
