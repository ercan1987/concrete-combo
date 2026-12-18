extends Node
## Übersetzung beim Anzeigen: Texte bleiben im Code deutsch, Loc.T() liefert die englische Fassung.
## Reihenfolge: exakter Treffer → Vorlage mit Platzhaltern (%d/%s) → Bruchstücke ersetzen. Zahlen werden angepasst (8.000 → 8,000).

var lang := "de"
var _cache := {}
var _pats: Array = []      ## [RegEx, englische Vorlage, Anzahl Platzhalter]
var _frags: Array = []     ## [deutsch, englisch] – längste zuerst
var _words: Array = []     ## ganze Begriffe (≥ 5 Zeichen), die auch innerhalb längerer Texte übersetzt werden
var _num := RegEx.new()
var _dec := RegEx.new()
var _letters := RegEx.new()
var _de := RegEx.new()
var log_miss := false
var misses := {}


func _ready() -> void:
	if not Save.d.has("fx"):
		var mob := OS.has_feature("mobile")
		if OS.has_feature("web"):
			mob = bool(JavaScriptBridge.eval("/Mobi|Android|iPhone|iPad/i.test(navigator.userAgent)", true))
		Save.d.fx = 1 if mob else 2
	var l: String = str(Save.d.get("lang", ""))
	lang = l if l in ["de", "en"] else auto_lang()
	_num.compile("(\\d{1,3})((?:\\.\\d{3})+)(?!\\d)")
	_dec.compile("(\\d),(\\d)")
	_letters.compile("[A-Za-zÄÖÜäöüß]{2,}")
	_de.compile("[äöüÄÖÜß]|\\b(der|die|das|und|mit|für|auf|im|ein|eine|einen|nicht|zu|von|ist|du|dein|deine|Ziele|Zurück|Lade|Spiel|Auftrag|Punkte|oder|wählen|Taste|Raum|Spieler|bis|noch|neu|Neue|alle|Sekunden|Minuten|hier|kein|keine)\\b")
	for k in LocEN.T:
		var key: String = k
		if key.contains("%"):
			var rx := "^" + _escape(key) + "$"
			rx = rx.replace("%%", "%")
			for ph in ["%02d", "%d", "%.1f", "%.0f", "%s"]:
				var grp := "(.+?)" if ph == "%s" else "(-?[0-9][0-9.,:]*)"
				rx = rx.replace(_escape(ph), grp)
			var re := RegEx.new()
			if re.compile(rx) == OK:
				_pats.append([re, LocEN.T[k]])
		elif key.begins_with(" ") or key.ends_with(" ") or key.ends_with(": ") or key.begins_with(": "):
			_frags.append([key, LocEN.T[k]])
		elif key.length() >= 5 and key != LocEN.T[k] and not key.contains("\n"):
			_words.append([key, LocEN.T[k]])
			if key.to_upper() != key:
				_words.append([key.to_upper(), str(LocEN.T[k]).to_upper()])
	_frags.sort_custom(func(a, b): return a[0].length() > b[0].length())
	_words.sort_custom(func(a, b): return a[0].length() > b[0].length())


func set_lang(l: String) -> void:
	lang = l
	_cache = {}


func auto_lang() -> String:
	var l := OS.get_locale_language()
	return "de" if l == "de" else "en"


func _escape(s: String) -> String:
	var out := ""
	for ch in s:
		if "\\^$.|?*+()[]{}".contains(ch):
			out += "\\" + ch
		else:
			out += ch
	return out


## Text für die Anzeige (Deutsch = unverändert)
## Text mit vorangestelltem RAW wird nie übersetzt (Namen, Songtitel)
const RAW := "\u200b"


func T(s: String) -> String:
	if s.begins_with(RAW):
		return s.substr(1)
	if lang == "de" or s == "":
		return s
	if _cache.has(s):
		return _cache[s]
	var r := _tr(s)
	if log_miss and r == s and _de.search(s) != null:
		misses[s] = true
	if _cache.size() > 4000:
		_cache = {}
	_cache[s] = r
	return r


func _tr(s: String) -> String:
	if s.contains("\n"):
		var parts := s.split("\n")
		var o: Array = []
		for p in parts:
			o.append(T(p))
		return "\n".join(o)
	if LocEN.T.has(s):
		return _nums(LocEN.T[s])
	if _letters.search(s) == null:
		return _nums(s)
	var st := s.strip_edges()
	if st != s and LocEN.T.has(st):
		return s.replace(st, LocEN.T[st])
	for pr in _pats:
		var m: RegExMatch = pr[0].search(s)
		if m:
			var tpl: String = pr[1]
			var args: Array = []
			for gi in range(1, m.get_group_count() + 1):
				var g := m.get_string(gi)
				args.append(LocEN.T.get(g, g))
			return _nums(_fill(tpl, args))
	# Bruchstück am Anfang/Ende abtrennen und den Rest für sich übersetzen
	for fr in _frags:
		var fk: String = fr[0]
		if s.length() > fk.length():
			if s.begins_with(fk):
				return fr[1] + T(s.substr(fk.length()))
			if s.ends_with(fk):
				return T(s.substr(0, s.length() - fk.length())) + fr[1]
	var out := s
	for fr in _frags:
		if out.contains(fr[0]):
			out = out.replace(fr[0], fr[1])
	for wd in _words:
		var at := out.find(wd[0])
		while at >= 0:
			var e: int = at + wd[0].length()
			var ok_l := at == 0 or not _is_letter(out[at - 1])
			var ok_r := e >= out.length() or not _is_letter(out[e])
			if ok_l and ok_r:
				out = out.substr(0, at) + wd[1] + out.substr(e)
				at = out.find(wd[0], at + wd[1].length())
			else:
				at = out.find(wd[0], e)
	return _nums(out)


func _is_letter(c: String) -> bool:
	return (c >= "a" and c <= "z") or (c >= "A" and c <= "Z") or "äöüÄÖÜß-".contains(c)


## Vorlage mit fertigen Texten füllen (alle Platzhalter als Text)
func _fill(tpl: String, args: Array) -> String:
	var out := ""
	var i := 0
	var ai := 0
	while i < tpl.length():
		var ch := tpl[i]
		if ch == "%" and i + 1 < tpl.length():
			if tpl[i + 1] == "%":
				out += "%"; i += 2; continue
			var j := i + 1
			while j < tpl.length() and not "dsf".contains(tpl[j]):
				j += 1
			out += str(args[ai]) if ai < args.size() else ""
			ai += 1
			i = j + 1
			continue
		out += ch
		i += 1
	return out


func _nums(s: String) -> String:
	s = _dec.sub(s, "$1.$2", true)          # 0,5 → 0.5
	var res := ""
	var last := 0
	for m in _num.search_all(s):            # 12.500 → 12,500
		res += s.substr(last, m.get_start() - last) + m.get_string().replace(".", ",")
		last = m.get_end()
	return res + s.substr(last)
