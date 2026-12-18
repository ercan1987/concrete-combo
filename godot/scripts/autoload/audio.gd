extends Node
## Musik (Jukebox mit 10 Tracks, 3 s Pause zwischen den Songs) und Soundeffekte.

const SFX_NAMES := ["pop", "land", "flick", "trick", "bail", "bump", "collect", "goal", "cash", "special", "splash", "ui", "buy", "deny", "bank1", "bank2", "bank3", "bank4", "bank5", "chime", "jet"]

var music: AudioStreamPlayer
var roll: AudioStreamPlayer
var grind: AudioStreamPlayer
var _pool: Array[AudioStreamPlayer] = []
var _sfx := {}
var idx := 0
var changed_at := 0.0
var _gap := -1.0
var _roll_target := 0.0
var _grind_target := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	music = AudioStreamPlayer.new()
	music.volume_db = 2.0
	add_child(music)
	music.finished.connect(_on_finished)
	for n in SFX_NAMES:
		var p := "res://assets/sfx/%s.wav" % n
		if ResourceLoader.exists(p):
			_sfx[n] = load(p)
	for i in 10:
		var a := AudioStreamPlayer.new()
		add_child(a)
		_pool.append(a)
	roll = _loop("res://assets/sfx/roll_loop.wav")
	grind = _loop("res://assets/sfx/grind_loop.wav")
	idx = int(Save.d.track)


func _loop(path: String) -> AudioStreamPlayer:
	var a := AudioStreamPlayer.new()
	add_child(a)
	if ResourceLoader.exists(path):
		var s: AudioStreamWAV = load(path)
		s = s.duplicate()
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = int(s.get_length() * s.mix_rate)
		a.stream = s
	a.volume_db = -80
	return a


## Musik starten (nach der ersten Eingabe – Browser erlauben Ton erst dann)
func kick() -> void:
	if not music.playing and _gap < 0 and Save.d.music:
		select(idx)


func select(i: int) -> void:
	idx = posmod(i, Data.TRACKS.size())
	Save.d.track = idx
	_gap = -1.0
	changed_at = Time.get_ticks_msec() / 1000.0
	var p: String = Data.TRACKS[idx].file
	if ResourceLoader.exists(p) and Save.d.music:
		music.stream = load(p)
		music.play()
	else:
		music.stop()


func next() -> void:
	select(idx + 1)


func now_playing() -> Dictionary:
	return Data.TRACKS[idx]


func _on_finished() -> void:
	_gap = 3.0


func set_volumes() -> void:
	if not Save.d.music:
		music.stop()
		_gap = -1.0
	elif not music.playing:
		select(idx)
	if not Save.d.sfx:
		_roll_target = 0.0
		_grind_target = 0.0


func _process(d: float) -> void:
	if _gap >= 0.0:
		_gap -= d
		if _gap < 0.0:
			next()
	# Roll-/Grind-Geräusch weich ein- und ausblenden
	_fade(roll, _roll_target, d, 0.08)
	_fade(grind, _grind_target, d, 0.04)


func _fade(a: AudioStreamPlayer, target: float, d: float, tc: float) -> void:
	if a.stream == null:
		return
	var cur := db_to_linear(a.volume_db) if a.volume_db > -79 else 0.0
	cur += (target - cur) * minf(1.0, d / tc)
	if cur < 0.003:
		a.volume_db = -80
		if a.playing:
			a.stop()
	else:
		a.volume_db = linear_to_db(cur)
		if not a.playing:
			a.play()


func set_roll(v: float) -> void:
	_roll_target = v * 1.6 if Save.d.sfx else 0.0
	roll.pitch_scale = 0.7 + v * 0.7


func set_grind(on: bool) -> void:
	_grind_target = 1.4 if (on and Save.d.sfx) else 0.0


func play(n: String, vol: float = 1.0) -> void:
	if not Save.d.sfx or not _sfx.has(n):
		return
	for a in _pool:
		if not a.playing:
			a.stream = _sfx[n]
			a.volume_db = linear_to_db(maxf(0.001, vol))
			a.play()
			return
	_pool[0].stream = _sfx[n]
	_pool[0].play()


func bank(mult: int) -> void:
	play("bank%d" % mini(5, 1 + mult / 2))
