extends Node
## Musik (Jukebox mit 16 Tracks, 3 s Pause zwischen den Songs) und Soundeffekte.

const SFX_NAMES := ["pop", "land", "flick", "trick", "bail", "bump", "collect", "goal", "cash", "special", "splash", "ui", "buy", "deny", "bank1", "bank2", "bank3", "bank4", "bank5", "chime", "jet", "cheer",
	"whoosh", "wallhit", "land_wood", "land_metal", "bail2", "bail3", "siren",
	"boing", "ding", "smash", "boom", "bell", "horn", "flap", "motor", "tube", "fuse", "gate"]
## Untergrund → Roll-Geräusch
const SURF := {"concrete": "smooth", "smooth": "smooth", "tiles": "smooth", "court": "smooth", "carpet": "smooth", "carpetb": "smooth", "ice": "smooth",
	"asphalt": "rough", "pavers": "rough", "gravel": "rough", "planks": "wood", "wood": "wood", "metal": "metal", "steel": "metal",
	"convE": "metal", "convW": "metal", "convN": "metal", "convS": "metal", "grass": "soft", "snow": "soft"}

var music: AudioStreamPlayer
var roll: AudioStreamPlayer
var grind: AudioStreamPlayer
var _pool: Array[AudioStreamPlayer] = []
var _sfx := {}
var _var := {}            ## Effekt → Varianten
var _last := {}           ## Effekt → zuletzt gespielte Variante
var idx := 0
var changed_at := 0.0
var _gap := -1.0
var _roll_target := 0.0
var rolls := {}            ## Untergrund → Loop-Player
var _roll_kind := "smooth"
var _grind_target := 0.0
## Umgebungs-Schleifen je Level-Theme (leise unter Musik und Effekten)
const AMB := {"pool": "amb_pool", "school": "amb_school", "docks": "amb_docks", "mall": "amb_mall", "park": "amb_park",
	"plaza": "amb_plaza", "canal": "amb_canal", "roof": "amb_roof", "winter": "amb_winter", "foundry": "amb_foundry"}
var ambs := {}
var _main: Node
var _mlp: AudioEffectLowPassFilter
var _m_cut := 20000.0
var _m_gain := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bn in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bn) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bn)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	# Musik-Bus: Tiefpass für „gedämpfte“ Musik (Pause, Sturz, Ergebnis)
	var bmi := AudioServer.get_bus_index("Music")
	if bmi >= 0 and AudioServer.get_bus_effect_count(bmi) == 0:
		_mlp = AudioEffectLowPassFilter.new()
		_mlp.cutoff_hz = 20000.0
		_mlp.resonance = 0.5
		AudioServer.add_bus_effect(bmi, _mlp)
	music = AudioStreamPlayer.new()
	music.volume_db = -7.0   ## Tracks sind auf -13 LUFS gemastert → im Spiel ca. -20 LUFS unter den Effekten
	music.bus = "Music"
	add_child(music)
	music.finished.connect(_on_finished)
	for n in SFX_NAMES:
		var p := "res://assets/sfx/%s.wav" % n
		if ResourceLoader.exists(p):
			_sfx[n] = load(p)
			# Varianten (name_2, name_3 …) – bei jedem Abspielen zufällig eine, damit nichts mechanisch klingt
			var vs: Array = [_sfx[n]]
			for k in range(2, 7):
				var pv := "res://assets/sfx/%s_%d.wav" % [n, k]
				if ResourceLoader.exists(pv):
					vs.append(load(pv))
			if vs.size() > 1:
				_var[n] = vs
	for i in 14:
		var a := AudioStreamPlayer.new()
		a.bus = "SFX"
		add_child(a)
		_pool.append(a)
	roll = _loop("res://assets/sfx/roll_loop.wav")
	for k in ["smooth", "rough", "wood", "metal", "soft"]:
		var pl := _loop("res://assets/sfx/roll_%s.wav" % k)
		pl.bus = "SFX"
		rolls[k] = pl
	grind = _loop("res://assets/sfx/grind_loop.wav")
	for th in AMB:
		var ap := _loop("res://assets/sfx/%s.wav" % AMB[th])
		ap.bus = "SFX"
		ambs[th] = ap
	roll.bus = "SFX"
	grind.bus = "SFX"
	idx = int(Save.d.track)
	apply_volumes()


## Lautstärke-Regler (0–10) auf die Busse anwenden
func apply_volumes() -> void:
	var vm := float(Save.d.get("vol_music", 8)) / 10.0
	var vs := float(Save.d.get("vol_sfx", 8)) / 10.0
	var bm := AudioServer.get_bus_index("Music")
	var bs := AudioServer.get_bus_index("SFX")
	if bm >= 0:
		AudioServer.set_bus_volume_db(bm, linear_to_db(maxf(0.0001, vm)))
		AudioServer.set_bus_mute(bm, vm <= 0.0)
	if bs >= 0:
		AudioServer.set_bus_volume_db(bs, linear_to_db(maxf(0.0001, vs)))
		AudioServer.set_bus_mute(bs, vs <= 0.0)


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
	if not Save.d.music:
		music.stop()
		return
	if ResourceLoader.exists(p):
		music.stream = load(p)
		music.play()
	elif OS.has_feature("web"):
		# Web: Musik liegt nicht im Spielpaket (schnellerer Start), sondern wird bei Bedarf nachgeladen
		var want := idx
		if _pending == want:
			return
		_pending = want
		var st = await _web_track(want)
		_pending = -1
		if st != null and idx == want and Save.d.music:
			music.stream = st
			music.play()
			_web_track(posmod(idx + 1, Data.TRACKS.size()))   # nächsten Track schon vorladen
	else:
		music.stop()


var _web_cache := {}
var _pending := -1
var _web_busy := {}


func _web_track(i: int):
	if _web_cache.has(i):
		return _web_cache[i]
	if _web_busy.has(i):
		while _web_busy.has(i):
			await get_tree().process_frame
		return _web_cache.get(i)
	_web_busy[i] = true
	var base := str(JavaScriptBridge.eval("location.href.split('?')[0].split('#')[0].replace(/[^/]*$/, '')", true))
	var url := base + "music/" + str(Data.TRACKS[i].file).get_file()
	var rq := HTTPRequest.new()
	add_child(rq)
	rq.request(url)
	var res: Array = await rq.request_completed
	rq.queue_free()
	var st = null
	if res[0] == HTTPRequest.RESULT_SUCCESS and res[1] == 200:
		st = AudioStreamOggVorbis.load_from_buffer(res[3])
		if st:
			_web_cache[i] = st
	_web_busy.erase(i)
	return st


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
	# Roll-/Grind-Geräusch weich ein- und ausblenden, zwischen Untergründen überblenden
	if rolls.is_empty() or rolls.smooth.stream == null:
		_fade(roll, _roll_target, d, 0.08)
	else:
		for k in rolls:
			_fade(rolls[k], _roll_target * (0.55 if k == "soft" else 1.0) if k == _roll_kind else 0.0, d, 0.06)
	_fade(grind, _grind_target, d, 0.04)
	# Umgebung: nur im laufenden Spiel im passenden Level
	if _main == null:
		_main = get_tree().get_first_node_in_group("main")
	var th := ""
	if _main and _main.state == "play" and _main.level and not _main.game.paused and Save.d.sfx:
		th = _main.level.theme
	for k in ambs:
		_fade(ambs[k], 0.42 if k == th else 0.0, d, 0.9)
	_adaptive_music(d)


## Musik reagiert aufs Spiel: in der Pause und nach Stürzen gedämpft, bei großen Combos und Special etwas voller
func _adaptive_music(d: float) -> void:
	var cut := 20000.0
	var gain := 0.0
	if _main and _main.state == "play" and _main.game:
		var g = _main.game
		if g.paused:
			cut = 900.0; gain = -4.0
		elif g.p != null and g.p.st == "bail":
			cut = 1600.0; gain = -2.5
		else:
			var n: int = g.combo.tricks.size() if g.combo else 0
			if g.special_on:
				gain = 1.5
			if n >= 4:
				gain = maxf(gain, minf(2.0, 0.5 + n * 0.15))
	elif _main and _main.state == "result":
		cut = 3500.0
	# weich nachführen (logarithmisch für die Frequenz)
	var k := minf(1.0, d * (10.0 if cut < _m_cut else 3.0))
	_m_cut = exp(lerpf(log(_m_cut), log(cut), k))
	_m_gain = lerpf(_m_gain, gain, minf(1.0, d * 4.0))
	if _mlp:
		_mlp.cutoff_hz = _m_cut
	music.volume_db = -7.0 + _m_gain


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


func set_roll(v: float, mat := "") -> void:
	_roll_target = v * 1.6 if Save.d.sfx else 0.0
	roll.pitch_scale = 0.7 + v * 0.7
	if mat != "":
		_roll_kind = SURF.get(mat, "smooth")
	for k in rolls:
		rolls[k].pitch_scale = 0.75 + v * 0.55


## Untergrund-Kategorie für Landegeräusche
func surf(mat: String) -> String:
	return SURF.get(mat, "smooth")


## Grind-Geräusch nach Material: Metall hell, Holz dumpf, Beton dazwischen
func grind_material(m: String) -> void:
	grind.pitch_scale = {"metal": 1.25, "wood": 0.78, "concrete": 0.95}.get(m, 1.0) * randf_range(0.97, 1.03)


func set_grind(on: bool) -> void:
	_grind_target = 1.4 if (on and Save.d.sfx) else 0.0


func play(n: String, vol: float = 1.0, pitch: float = 1.0) -> void:
	if not Save.d.sfx or not _sfx.has(n):
		return
	var st: AudioStream = _sfx[n]
	if _var.has(n):
		var vs: Array = _var[n]
		var k := randi() % vs.size()
		if k == _last.get(n, -1):
			k = (k + 1) % vs.size()
		_last[n] = k
		st = vs[k]
	for a in _pool:
		if not a.playing:
			a.stream = st
			a.volume_db = linear_to_db(maxf(0.001, vol))
			a.pitch_scale = pitch
			a.play()
			return
	_pool[0].stream = st
	_pool[0].volume_db = linear_to_db(maxf(0.001, vol))
	_pool[0].pitch_scale = pitch
	_pool[0].play()


func bank(mult: int) -> void:
	play("bank%d" % mini(5, 1 + mult / 2))
