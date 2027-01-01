extends RefCounted
## „Mein Skater“: der Character Builder. Oben Reiter je Körperteil, darunter Bilder zum Antippen und Farbreihen.
## Auswählen zieht sofort an. Besondere Teile (Look.PREIS) darf man anprobieren; was beim Verlassen nicht gekauft ist, wird wieder abgelegt.
## Ein neuer Reiter ist ein Eintrag in REITER, ein neues Teil ein Eintrag in Look (FELDER, NAMEN).

var ui
var main
var reiter := 1
var zone := 0              ## Tastatur: 0 Reiter, 1 Teile, 2+ Farbreihen
var wahl := 0              ## Teil mit Tastatur-Auswahl
var reihe := 0             ## Touch: welche Farbreihe gerade groß gezeigt wird
var blick := 1.1           ## Blickrichtung der Vorschau
var trick := false
var sicher := {}           ## letzter bezahlter Stand
var _bilder := {}          ## Vorschaubilder: Schlüssel → Texture2D
var _stand := 0
var _rng := RandomNumberGenerator.new()

const KOPF := Rect2i(-23, -69, 40, 34)
const GESICHT := Rect2i(-18, -62, 30, 28)
const KOPFHALS := Rect2i(-16, -58, 32, 30)
const RUMPF := Rect2i(-24, -50, 48, 37)
const BEINE := Rect2i(-25, -33, 50, 39)
const FUESSE := Rect2i(-3, -20, 26, 22)
const GANZ := Rect2i(-26, -66, 54, 69)
## Name, Teile-Gruppen [Feld, Ausschnitt], Farbreihen [Name, Feld], große Kacheln?
const REITER := [
	["Vorlagen", [["vorlage", GANZ]], [], true],
	["Körper", [["k", GANZ]], [["Hautton", "haut"]], true],
	["Gesicht", [["gesicht", GESICHT]], [["Augen", "iris"]], true],
	["Haare", [["haar", KOPF]], [["Haarfarbe", "haar1"], ["Strähnen", "haar2"]], false],
	["Bart", [["bart", GESICHT]], [["Bartfarbe", "bart1"]], true],
	["Mütze", [["hut", KOPF]], [["Farbe 1", "hut1"], ["Farbe 2", "hut2"]], false],
	["Brille", [["brille", KOPF]], [["Gestell", "brille1"], ["Glas", "brille2"]], false],
	["Hals", [["hals", KOPFHALS]], [["Farbe 1", "hals1"], ["Farbe 2", "hals2"]], true],
	["Oberteil", [["top", RUMPF]], [["Farbe 1", "top1"], ["Farbe 2", "top2"], ["Shirt darunter", "top3"]], false],
	["Muster", [["topm", RUMPF]], [["Farbe 1", "top1"], ["Farbe 2", "top2"]], false],
	["Hose", [["hose", BEINE], ["hosem", BEINE]], [["Farbe 1", "hose1"], ["Farbe 2", "hose2"]], false],
	["Schuhe", [["schuh", FUESSE], ["socke", FUESSE]], [["Schuhe", "schuh1"], ["Akzent", "schuh2"], ["Socken", "socke1"]], false],
	["Extras", [["extra", GANZ]], [["Schoner", "extra1"], ["Bänder", "extra2"]], true],
	["Rücken", [["ruecken", GANZ]], [["Farbe 1", "ruecken1"], ["Farbe 2", "ruecken2"]], true],
]
const EXTRAS := ["knie", "ellbogen", "handschuh", "band", "uhr", "tattoo", "gurt"]
## Extras werden aus der Nähe gezeigt: Ausschnitt je Teil
const NAH := {"knie": Rect2i(-16, -31, 32, 30), "ellbogen": Rect2i(-18, -53, 36, 34), "handschuh": Rect2i(-24, -48, 48, 30), "band": Rect2i(-24, -48, 48, 30),
	"uhr": Rect2i(-24, -48, 48, 30), "tattoo": Rect2i(-18, -53, 36, 34), "gurt": Rect2i(-16, -44, 32, 30)}
const X0 := 160.0


func _gross() -> bool:
	return REITER[reiter][3]


func _init(u) -> void:
	ui = u
	main = u.main
	_rng.randomize()


var danach := "menu"        ## wohin „Fertig“ führt: ins Menü oder beim allerersten Start ins Tutorial


func oeffnen(weiter := "menu") -> void:
	danach = weiter
	Save.d.bau_gesehen = true
	var l := Look.mein()
	Save.d.look = l
	sicher = l.duplicate()
	reiter = 1
	zone = 0
	wahl = 0
	_neu()
	main.go("chars")


func _l() -> Dictionary:
	if not (Save.d.get("look", null) is Dictionary):
		Save.d.look = Look.mein()
	return Save.d.look


func _neu() -> void:
	_stand += 1


## Teile des offenen Reiters: [{f, w, name, r, preis}] in Anzeigereihenfolge; jede Gruppe beginnt in einer neuen Zeile
func teile() -> Array:
	var o := []
	var zeile := 0
	var SPALTEN := 5 if _gross() else 7
	for g in REITER[reiter][1]:
		var feld: String = g[0]
		var werte := []
		if feld == "vorlage":
			werte = Look.VORLAGEN.keys()
		elif feld == "extra":
			werte = EXTRAS
		else:
			for f in Look.FELDER:
				if f[0] == feld:
					werte = f[2]
			if feld == "top" and _l().k == "w":
				werte = werte.filter(func(x): return x != "frei")
		for i in werte.size():
			var w = werte[i]
			var e := {"f": feld, "w": w, "r": NAH[w] if feld == "extra" else g[1], "sp": i % SPALTEN, "ze": zeile + i / SPALTEN}
			e.name = Story.NAMES.get(w, {"punk": "Punk", "retro": "Retro", "ritter": "König", "hase": "Häschen"}.get(w, w)) if feld == "vorlage" else (Look.name_von(w, 1) if feld == "extra" else Look.name_von(feld, w))
			e.preis = 0 if feld in ["vorlage", "extra"] else Look.preis(feld, w)
			e.an = _aktiv(feld, w)
			o.append(e)
		zeile += (werte.size() + SPALTEN - 1) / SPALTEN
	return o


func _aktiv(feld: String, w) -> bool:
	if feld == "vorlage":
		return false
	if feld == "extra":
		return int(_l()[w]) == 1
	return str(_l()[feld]) == str(w)


func farben(feld: String) -> Array:
	return Look.HAUT if feld == "haut" else Look.FARBEN


## Ein Teil anziehen
func nimm(feld: String, w) -> void:
	var l := _l()
	# Socken, Tattoos & Co. stecken oft unter langer Kleidung: sagen, warum sich nichts ändert
	var vorher: PackedByteArray = Look.kleid(l).get_data() if feld == "extra" or (feld in ["socke", "hosem"] and str(l[feld]) != str(w)) else PackedByteArray()
	if feld == "vorlage":
		Save.d.look = Look.vorlage(w)
		for f in Look.PREIS:      # Vorlagen dürfen keine ungekauften Teile verschenken
			var a: PackedStringArray = f.split(":")
			if str(Save.d.look[a[0]]) == a[1] and Look.preis(a[0], a[1]) == 0:
				sicher[a[0]] = a[1]
	elif feld == "extra":
		l[w] = 0 if int(l[w]) == 1 else 1
	else:
		l[feld] = w
		if feld == "k" and w == "w" and l.top == "frei":
			l.top = "sport"
	l = _l()
	if not vorher.is_empty() and Look.kleid(l).get_data() == vorher:
		ui.flash("Steckt unter der Kleidung")
	for f in Look.FELDER:
		if f[1] != "id" or Look.preis(f[0], l[f[0]]) == 0:
			sicher[f[0]] = l[f[0]]
	_neu()
	Audio.play("ui")


func farbe(feld: String, i: int) -> void:
	_l()[feld] = i
	sicher[feld] = i
	_neu()


## Was gerade anprobiert, aber noch nicht bezahlt ist
func offen() -> Array:
	var o := []
	for f in Look.FELDER:
		if f[1] == "id" and Look.preis(f[0], _l()[f[0]]) > 0:
			o.append([f[0], _l()[f[0]], Look.preis(f[0], _l()[f[0]])])
	return o


func kaufen() -> void:
	var sum := 0
	for x in offen():
		sum += int(x[2])
	if sum == 0:
		return
	if int(Save.d.cash) < sum:
		ui.flash("Nicht genug Geld"); Audio.play("deny"); return
	Save.d.cash = int(Save.d.cash) - sum
	var t: Array = Save.d.get("teile", [])
	for x in offen():
		t.append("%s:%s" % [x[0], x[1]])
		sicher[x[0]] = x[1]
	Save.d.teile = t
	Save.persist()
	Audio.play("buy")
	ui.flash("Gekauft!")
	_neu()


func zufall() -> void:
	var k: String = _l().k
	Save.d.look = Look.zufall(_rng)
	if reiter != 1:
		Save.d.look.k = k          # Geschlecht nur auf dem Reiter „Körper“ mitwürfeln
		if k == "w": Save.d.look.bart = ""
		if k == "w" and Save.d.look.top == "frei": Save.d.look.top = "sport"
	sicher = _l().duplicate()
	_neu()
	Audio.play("whoosh", 0.3, 1.2)


func schliessen() -> void:
	if not offen().is_empty():
		for x in offen():
			_l()[x[0]] = sicher.get(x[0], Look.START[x[0]])
			if Look.preis(x[0], _l()[x[0]]) > 0:
				_l()[x[0]] = Look.START[x[0]]
		ui.flash("Nicht gekaufte Teile wieder abgelegt")
	Save.persist()
	Audio.play("buy")
	_bilder.clear()
	if danach == "tutorial":
		main.start_level(0, "tutorial")
	else:
		main.go("menu")


func event(nav, ok: bool, back: bool, tap) -> void:
	var T := teile()
	var F: Array = REITER[reiter][2]
	if back or (tap is String and tap == "back"):
		schliessen(); return
	if tap is String:
		var s: String = tap
		if s.begins_with("rt"): _reiter(int(s.substr(2)))
		elif s.begins_with("tl"):
			wahl = int(s.substr(2)); zone = 1
			nimm(T[wahl].f, T[wahl].w)
		elif s.begins_with("fa"):
			var a := s.substr(2).split("_")
			zone = 2 + int(a[0])
			farbe(F[int(a[0])][1], int(a[1])); Audio.play("ui")
		elif s.begins_with("cr"):
			reihe = int(s.substr(2)); Audio.play("ui")
		elif s.begins_with("st"):
			Save.d.stil = int(s.substr(2)); Audio.play("ui")
		match s:
			"zuf": zufall()
			"buy": kaufen()
			"dl": blick -= TAU / 8.0
			"dr": blick += TAU / 8.0
			"trk": trick = not trick; Audio.play("ui")
		return
	match nav:
		"left", "right":
			var d := 1 if nav == "right" else -1
			if zone == 0: _reiter(posmod(reiter + d, REITER.size()))
			elif zone == 1:
				wahl = posmod(wahl + d, T.size())
				if T[wahl].f in ["vorlage", "extra"]: Audio.play("ui")
				else: nimm(T[wahl].f, T[wahl].w)
			else:
				var f: String = F[zone - 2][1]
				farbe(f, posmod(int(_l()[f]) + d, farben(f).size())); Audio.play("ui")
		"up", "down":
			var d := 1 if nav == "down" else -1
			if zone == 1:
				# innerhalb der Teile zeilenweise, am Rand in die nächste Zone
				var z := -1
				for i in T.size():
					if T[i].ze == T[wahl].ze + d and (z < 0 or absi(T[i].sp - T[wahl].sp) < absi(T[z].sp - T[wahl].sp)): z = i
				if z >= 0:
					wahl = z
					if T[wahl].f in ["vorlage", "extra"]: Audio.play("ui")
					else: nimm(T[wahl].f, T[wahl].w)
					return
			if zone >= 2 and farben(F[zone - 2][1]).size() > 20:
				var f: String = F[zone - 2][1]
				var n := int(_l()[f]) + d * 20
				if n >= 0 and n < farben(f).size():
					farbe(f, n); Audio.play("ui"); return
			zone = clampi(zone + d, 0, 1 + F.size())
			if zone == 1:
				wahl = 0
				for i in T.size():
					if T[i].an: wahl = i
			Audio.play("ui")
	if ok:
		if not offen().is_empty() and not (zone == 1 and T[wahl].f in ["vorlage", "extra"]): kaufen()
		elif zone == 1 and T[wahl].f in ["vorlage", "extra"]: nimm(T[wahl].f, T[wahl].w)
		elif zone == 0: zone = 1; wahl = 0


func _reiter(i: int) -> void:
	reiter = i
	wahl = 0
	reihe = 0
	_neu()
	Audio.play("ui")


func draw() -> void:
	var l := _l()
	ui.header("Mein Skater" if danach == "menu" else "Dein Skater")
	ui.ut(CC.money(Save.d.cash), 158, 12, 11, Color("#ffd166"))
	ui.btn("zuf", "Zufall", 316, 8, 60, 18, false)
	ui.btn("back", "Fertig ✓" if danach == "menu" else "Los geht's!", 380, 8, 84, 18, true)
	# Vorschau
	ui.panel(16, 36, 134, 226, 0.92)
	var key := "bau"
	if trick:
		ui.rig_preview("baut", Data.ME, 0, 83, 196, 1.55, 0.0)
	else:
		ui.rig_idle(key, Data.ME, 0, 83, 4, 214, blick)
	ui.btn("dl", "‹", 22, 218, 24, 18, false)
	ui.btn("trk", "Trick" if not trick else "Stehen", 49, 218, 68, 18, trick)
	ui.btn("dr", "›", 120, 218, 24, 18, false)
	ui.ut(Loc.RAW + Data.my_name(), 83, 240, 9, Color.WHITE, "center")
	ui.ut(Data.STILE[Data.stil()], 83, 251, 6.5, Color("#7cc4ff"), "center", 600)
	# Reiter
	ui.panel(155, 29, 312, 233, 0.86)
	for i in REITER.size():
		var sp := i % 7
		ui.btn("rt%d" % i, REITER[i][0], X0 + sp * 43.4, 33 + (i / 7) * 15, 42, 13, reiter == i)
		if zone == 0 and reiter == i and not ui.is_touch:
			ui.R(X0 + sp * 43.4 + 4, 45 + (i / 7) * 15, 34, 1, Color.WHITE)
	# Teile
	var T := teile()
	var y0 := 66.0
	var KW := 61.0 if _gross() else 43.5
	var KH := 57.0 if _gross() else 37.0
	for i in T.size():
		var e: Dictionary = T[i]
		var x: float = X0 - 1 + e.sp * (KW + 0.5)
		var y: float = y0 + e.ze * (KH + 1.5)
		var fok: bool = zone == 1 and wahl == i and not ui.is_touch
		ui.RR(x, y, KW - 1, KH, Color("#ffd166") if e.an else (Color.WHITE if fok else Color(124 / 255.0, 180 / 255.0, 1, 0.22)), 2)
		ui.grad(x + 1, y + 1, KW - 3, KH - 2, Color("#3a4a86") if e.an else Color("#262a4c"), Color("#1c2246") if e.an else Color("#15152e"))
		var tx = _bild(e)
		if tx != null:
			var g: Vector2 = tx.get_size()
			var k: float = minf((KW - 3) / g.x, (KH - 2) / g.y)
			ui.img(tx, x + (KW - 1 - g.x * k) / 2, y + KH - 1 - g.y * k, g.x * k, g.y * k)
		if e.preis > 0:
			ui.RR(x + 1, y + KH - 9, KW - 3, 8, Color(0.05, 0.04, 0.12, 0.85), 1)
			ui.ut(CC.money(e.preis), x + KW / 2, y + KH - 8.5, 6, Color("#ffd166") if int(Save.d.cash) >= e.preis else Color("#ff8f86"), "center", 700)
		elif e.f in ["extra", "vorlage"]:
			ui.RR(x + 1, y + KH - 9, KW - 3, 8, Color(0.05, 0.04, 0.12, 0.72), 1)
			ui.ut(e.name, x + KW / 2, y + KH - 8.5, 6, Color.WHITE, "center", 700)
		ui.rects.append({"id": "tl%d" % i, "x": x, "y": y, "w": KW, "h": KH})
	var nz: int = T[-1].ze + 1
	var y2: float = y0 + nz * (KH + 1.5)
	var titel := ""
	for i in T.size():
		if ui.is_touch or zone != 1:
			if T[i].an and titel == "": titel = T[i].name
		elif wahl == i: titel = T[i].name
	if titel != "":
		ui.ut(titel, X0 + 2, y2 + 1, 8, Color.WHITE)
	# Kaufen
	var sum := 0
	for x in offen():
		sum += int(x[2])
	if sum > 0:
		ui.btn("buy", Loc.RAW + Loc.T("Kaufen") + " · " + CC.money(sum), 360, y2, 104, 12, true)
	# Farben
	var F: Array = REITER[reiter][2]
	var y3: float = maxf(y2 + 15, 262.0 - F.size() * 22.0)
	if reiter == 1:
		y3 = y2 + 15
	if ui.is_touch:
		_farben_gross(F, y3 if reiter == 1 else 211.0)
		F = []
	for i in F.size():
		var far := farben(F[i][1])
		var yy: float = y3 + i * 22.0
		ui.ut(F[i][0], X0 + 2, yy + 4, 6.5, Color.WHITE if zone == 2 + i else Color("#7cc4ff"), "left", 600)
		var nr := int(l[F[i][1]])
		for k in far.size():
			var x := X0 + 52 + (k % 20) * 12.6
			var y := yy + (k / 20) * 9.5
			if far.size() <= 20: y += 2
			if k == nr:
				ui.R(x - 1.4, y - 1.4, 13.8, 10.8, Color.WHITE)
			ui.R(x, y, 11, 8, Color(far[k]))
			ui.rects.append({"id": "fa%d_%d" % [i, k], "x": x - 0.8, "y": y - 0.8, "w": 12.7, "h": 9.5})
	if reiter == 1:
		_stil(y3 + 26)


## Für Finger: eine Farbreihe in groß, darüber Knöpfe zum Umschalten, wenn es mehrere gibt
func _farben_gross(F: Array, y: float) -> void:
	if F.is_empty():
		return
	reihe = clampi(reihe, 0, F.size() - 1)
	if F.size() > 1:
		for i in F.size():
			ui.btn("cr%d" % i, F[i][0], X0 + i * 78, y - 15, 76, 13, reihe == i)
	elif reiter != 1:
		ui.ut(F[0][0], X0 + 2, y - 10, 7, Color("#7cc4ff"), "left", 600)
	var far := farben(F[reihe][1])
	var nr := int(_l()[F[reihe][1]])
	var n := 20 if far.size() > 20 else far.size()
	var w := 304.0 / n
	for k in far.size():
		var x := X0 + 1 + (k % n) * w
		var yy := y + (k / n) * 24.0
		if k == nr:
			ui.R(x - 1, yy - 1, w + 1, 24, Color.WHITE)
		ui.R(x + 0.5, yy + 0.5, w - 2, 21, Color(far[k]))
		ui.rects.append({"id": "fa%d_%d" % [reihe, k], "x": x, "y": yy, "w": w, "h": 24})


func _stil(y: float) -> void:
	ui.ut("Fahrstil", X0 + 2, y, 8, Color("#ffd166"))
	ui.ut("bestimmt die Grundwerte, jederzeit änderbar", X0 + 50, y + 1, 6.5, Color(1, 1, 1, 0.7), "left", 600)
	for i in Data.STILE.size():
		ui.btn("st%d" % i, Data.STILE[i], X0 + i * 61.5, y + 12, 59, 15, Data.stil() == i)
	var c := Data.ch()
	var up: Dictionary = Save.char_save("me").up
	for i in Data.STATS.size():
		var k: String = Data.STATS[i][0]
		var xx: float = X0 + 2 + (i / 4) * 155
		var yy: float = y + 34 + (i % 4) * 12
		ui.ut(Data.STATS[i][1], xx, yy, 7, Color.WHITE, "left", 600)
		ui.bars(xx + 66, yy + 2, int(c.stats[k]), mini(10, int(c.stats[k]) + int(up.get(k, 0))) - int(c.stats[k]), 76)


var _tick := 0


## Vorschaubild eines Teils am eigenen Skater; je Bild höchstens eins neu, damit nichts hakt. Bis dahin bleibt das alte stehen.
func _bild(e: Dictionary):
	var k := "%d|%s|%s" % [reiter, e.f, str(e.w)]
	var alt = _bilder.get(k, null)
	if alt != null and alt[1] == _stand:
		return alt[0]
	if _tick == Engine.get_process_frames():
		return alt[0] if alt != null else null
	_tick = Engine.get_process_frames()
	var l: Dictionary = _l().duplicate()
	if e.f == "vorlage":
		l = Look.vorlage(e.w)
	elif e.f == "extra":
		for x in EXTRAS: l[x] = 1 if x == e.w else 0
	else:
		l[e.f] = e.w
	var kopf: bool = e.r in [KOPF, KOPFHALS, GESICHT]
	if e.r == FUESSE: l.hose = "kurz"       # Schuhe und Socken frei zeigen
	if e.f == "extra" and e.w in ["tattoo", "ellbogen", "band", "uhr"]: l.top = "tshirt"
	# Frisuren ohne Mütze zeigen, sonst sähen alle gleich aus
	if e.f == "haar": l.hut = ""
	if e.f in ["gesicht", "bart"]: l.brille = ""
	var ansicht := 2 if e.f in ["haar", "vorlage"] else 3
	if e.f == "ruecken": ansicht = 10
	elif e.f == "extra": ansicht = 1
	elif e.r == FUESSE or e.r == BEINE: ansicht = 1
	var img := PixelSkater.bild(l, e.r, "ride", ansicht, not kopf or e.f == "hals", kopf or e.r == GANZ)
	_bilder[k] = [ImageTexture.create_from_image(img), _stand]
	return _bilder[k][0]
