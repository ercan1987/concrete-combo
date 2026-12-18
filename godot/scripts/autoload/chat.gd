class_name Chat
extends RefCounted
## Chat-Regeln: Länge, Zeichen, einfacher Schimpfwort-Filter. Nichts wird gespeichert – der Chat ist nur live.

const MAX_LEN := 80
const BAD := ["arschloch", "wichser", "fotze", "hurensohn", "hure", "schlampe", "missgeburt", "spast", "behindert", "schwuchtel", "nigger", "neger",
	"kanake", "fuck", "fucker", "motherfucker", "bitch", "cunt", "whore", "slut", "retard", "faggot", "nazi", "hitler", "heil", "kys", "kill yourself",
	"bring dich um", "porn", "porno", "sex", "nude", "nudes", "penis", "vagina", "ficken", "fick"]
const LEET := {"0": "o", "1": "i", "3": "e", "4": "a", "5": "s", "7": "t", "@": "a", "$": "s", "!": "i"}


static func _norm(t: String) -> String:
	var o := ""
	for ch in t.to_lower():
		o += LEET.get(ch, ch)
	return o


## Gibt die bereinigte Nachricht zurück (Schimpfwörter → ***), leer = verwerfen
static func filter(t: String) -> String:
	var s := ""
	for ch in t.left(MAX_LEN):
		var c := ch.unicode_at(0)
		if c >= 32 and c != 127 and not (c >= 0x200B and c <= 0x200F):
			s += ch
	s = s.strip_edges()
	if s == "":
		return ""
	# Links/Werbung verhindern
	var low := s.to_lower()
	if "http" in low or "www." in low or ".com" in low or ".de/" in low or "discord.gg" in low:
		return "[Link entfernt]"
	var words := s.split(" ")
	for i in words.size():
		var w := _norm(words[i])
		var letters := ""
		for ch in w:
			if ch.unicode_at(0) >= 97 and ch.unicode_at(0) <= 122 or ch in "äöüß":
				letters += ch
		for b in BAD:
			if " " in b:
				continue
			if letters == b or (b.length() >= 5 and b in letters):
				words[i] = "*".repeat(maxi(3, words[i].length()))
				break
	s = " ".join(words)
	var n2 := _norm(s)
	for b in BAD:
		if " " in b and b in n2:
			return "***"
	return s


static func clean_name(n: String) -> String:
	var f := filter(n.left(14))
	if f == "" or "*" in f or f.begins_with("["):
		return "Skater"
	return f
