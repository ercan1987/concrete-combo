extends Node


func _ready() -> void:
	Loc.set_lang("en")
	for s in ["Karriere", "Lade Freibad Süd …", "Gesperrt: 3 Ziele nötig", "Bronze-Score: 8.000", "Lande eine 5.000er Combo", "Finde 5 Rettungsringe",
		"Gap: Turmsprung", "GAP: Turmsprung", "Rekord: 12.500", "Ziele 3/10", "Auftrag 2/3: Lande einen 540er Spin", "Code ABCDE kopiert",
		"Flips & Grabs ×2, Rest ×0,5", "12.000 Punkte in 60 Sekunden", "Rolltreppe hoch: Abflug (OG)", "AUFTRAG ERLEDIGT: Last Call  +$300  +120 XP",
		"Skater-Level 7", "1:59", "Neuer Auftrag: Heißer Kaffee", "Mila Novak", "Kickflip", "Online in Freibad Süd – Enter oder T zum Chatten"]:
		print("LOC ", s, " => ", Loc.T(s))
	get_tree().quit()
