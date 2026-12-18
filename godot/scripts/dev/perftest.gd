extends Node
## Leistungsmessung: Adventure-Erdgeschoss, Fahrt über den Marktplatz. Gibt Skriptzeit pro Bild aus.

var frames: Array = []
var phys: Array = []
var g
var n := 0
var on := false
var cur: Array = []
var _ft := 0.0
var _lastu := 0
const PH := ["voll", "ohne Passanten", "ohne Animationen", "ohne Lazy-Pump", "ohne NPCs", "ohne Flugzeuge/Fahrzeuge", "ohne Spieler-View"]


func _all(root: Node, f: Callable) -> void:
	for c in root.get_children():
		f.call(c)
		_all(c, f)


func _phase(k: int) -> void:
	var s := 0.0
	for f in cur: s += f
	print("PHASE %s: %.2fms" % [PH[k - 1], s / maxf(1, cur.size())])
	var ks: Array = Prof.acc.keys()
	ks.sort_custom(func(a, b): return Prof.acc[a] > Prof.acc[b])
	var line := ""
	for kk in ks:
		line += "%s=%.2f " % [kk, Prof.acc[kk] / 1000.0 / 120.0]
	print("   ", line)
	Prof.acc = {}
	cur = []
	match k:
		1: _all(g.level, func(c): if c.get_script() and str(c.get_script().resource_path).ends_with("walker_view.gd"): c.set_process(false); c.visible = false)
		2: _all(g.level, func(c): if c is SkatePiece and c.is_processing(): c.set_process(false))
		3: Adv.set_process(false)
		4: for npc in Adv.npcs: npc.set_process(false); npc.visible = false
		5: _all(g.level, func(c): if c.get_script() and (str(c.get_script().resource_path).ends_with("plane_view.gd") or str(c.get_script().resource_path).ends_with("vehicle_view.gd") or str(c.get_script().resource_path).ends_with("air_traffic.gd")): c.set_process(false))
		6: g.view.set_process(false)


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var main = get_parent()
	Save.d.erase("adv")
	await get_tree().create_timer(0.3).timeout
	Adv.start()
	await get_tree().create_timer(2.0).timeout
	g = main.game
	g.p.x = 2400; g.p.y = 4300; g.p.s = 200; g.p.m = 0; g.p.hd = 0
	Ctl.press("right")
	on = true
	Prof.on = true


func _process(_d: float) -> void:
	if not on:
		return
	var nowu := Time.get_ticks_usec()
	_ft = (nowu - _lastu) / 1000.0
	_lastu = nowu
	n += 1
	if n % 120 > 20:
		cur.append(_ft)
	if n > 30 and n < 120:
		frames.append(_ft)
		phys.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
	if n % 120 == 0:
		_phase(n / 120)
	if n >= 120 * 7:
		frames.sort(); phys.sort()
		var s := 0.0
		for f in frames: s += f
		var sp := 0.0
		for f in phys: sp += f
		print("PERF process avg=%.2fms p95=%.2fms max=%.2fms | physics avg=%.2fms max=%.2fms | walkers=%d pos=%s" % [s / frames.size(), frames[int(frames.size() * 0.95)], frames[-1], sp / phys.size(), phys[-1], g.walkers.size(), Vector2(g.p.x, g.p.y)])
		get_tree().quit()
