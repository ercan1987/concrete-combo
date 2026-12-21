extends Node
## Karriere-Geschichte: Die Crew kämpft gegen das geplante Skateverbot der Stadt.
## Jedes Level ist ein Kapitel. Intro beim ersten Start, Outro ab 5 erreichten Zielen im Level, Finale bei 10/10 in der Gießerei.
## Sprecher: Figuren-IDs (kai, mila …), "kranz" (Ordnungsamt), "erz" (Erzähler).

const NAMES := {"kai": "Kai", "mila": "Mila", "theo": "Theo", "yuki": "Yuki", "bruno": "Bruno", "kranz": "Dr. Kranz, Ordnungsamt", "erz": ""}

## Ab so vielen Zielen ist die Figur in der Crew (Reihenfolge wie Data.CHARS)
const CHAR_NEED := [0, 3, 7, 12, 17]

const CH := {
	"freibad": {"n": 1, "title": "Badeschluss",
		"intro": [["erz", "Ende August. Die Stadt hat das Freibad Süd geschlossen – das Becken ist leer, der Zaun hat ein Loch."],
			["kranz", "Ab Herbst gilt in der ganzen Stadt: Skaten verboten. Kein Spot, keine Ausnahme."],
			["kai", "Dann zeigen wir allen, was hier geht. Jeder Spot kriegt einen Clip – und dann reden wir nochmal."]],
		"outro": [["kai", "Erster Clip im Kasten! Rutsche, Turmsprung, das tiefe Ende …"],
			["erz", "Über Nacht hat das Video 20.000 Aufrufe. Eine Nachricht kommt rein – von Mila."]]},
	"schule": {"n": 2, "title": "Hofpause",
		"intro": [["mila", "Hab dein Video gesehen. Am Schulhof Nordstadt gibt's die legendäre Große Hubba."],
			["mila", "Der Hausmeister jagt jeden weg. Aber samstags schläft er bis Mittag."],
			["kai", "Dann ist Samstag Drehtag."]],
		"outro": [["mila", "Die Hubba ist gefallen. Und der Hausmeister hat sogar geklatscht."],
			["erz", "Theo meldet sich: Am Hafen wird bald alles abgerissen."]]},
	"docks": {"n": 3, "title": "Letzte Schicht am Pier",
		"intro": [["theo", "Pier 4 kommt nächsten Monat weg. Der Kran, die Container, alles."],
			["theo", "Einmal noch über die Kranbrücke grinden. Für die Akte."],
			["kranz", "Das Hafengelände ist gesperrt. Ich will hier keine Bretter sehen."]],
		"outro": [["theo", "Container-Kette, Kranbrücke, Schuten-Sprung. Der Hafen hat seinen Abschied bekommen."],
			["erz", "Die Petition „Spots bleiben“ knackt 5.000 Unterschriften. Yuki schreibt: Die Mall hat nachts offen – für uns."]]},
	"mall": {"n": 4, "title": "Nach Ladenschluss",
		"intro": [["yuki", "Mein Cousin macht den Nachtdienst in der Galleria. Zwei Stunden, dann kommt die Putzkolonne."],
			["yuki", "Rolltreppen-Handläufe, Galerie-Drop – zwei Stunden reichen."],
			["kai", "Und keiner rutscht auf dem frisch gewischten Boden aus."]],
		"outro": [["yuki", "Die Putzkolonne hat gefilmt und es gepostet. Jetzt kennt uns die halbe Stadt."],
			["erz", "Bruno lädt euch ins alte Betonwerk ein. Er hat da etwas gebaut."]]},
	"park": {"n": 5, "title": "Selbstgebaut",
		"intro": [["bruno", "Willkommen im Betonwerk. Die Mega-Rampe haben wir in drei Sommern selbst gebaut."],
			["bruno", "Kranz will hier Bagger hinschicken. Vorher fliegen wir noch einmal richtig hoch."],
			["kranz", "Illegale Bauten werden entfernt. Das betrifft auch Ihre … Rampe."]],
		"outro": [["bruno", "Airs, Lip Tricks, Spine-Transfer. Wer das sieht, schickt keine Bagger."],
			["erz", "Die Petition hat 20.000 Unterschriften. Kranz will die Crew treffen – nachts auf der Neon Plaza."]]},
	"plaza": {"n": 6, "title": "Treffen auf der Plaza",
		"intro": [["kranz", "Sie wollen reden? Gut. Zeigen Sie mir, warum ein Platz voller Granit Ihnen gehören sollte."],
			["mila", "Ganz einfach: Weil wir die Einzigen sind, die ihn nachts benutzen."],
			["kai", "Eine Combo über den ganzen Platz. Dann versteht er's."]],
		"outro": [["kranz", "… Beeindruckend. Trotzdem: Ab morgen wird hier geräumt."],
			["erz", "Die Plaza ist gesperrt. Die Crew weicht aus – in den Flutkanal am Stadtrand."]]},
	"kanal": {"n": 7, "title": "Untergetaucht",
		"intro": [["theo", "Im Flutkanal sucht uns keiner. Oben die Rinne runter, dann Vollgas bis zum Wehr."],
			["yuki", "Endlich mal Platz für richtig Tempo."]],
		"outro": [["yuki", "Wehr-Drop, Becken-Sprung – bester Speed-Clip, den wir je hatten."],
			["erz", "Eine Zeitung ruft an: Sie wollen ein Titelbild. Über den Dächern der Stadt."]]},
	"dach": {"n": 8, "title": "Über der Stadt",
		"intro": [["mila", "Die Fotografin wartet auf dem Hochhaus. Wir kommen über die Dächer – Dach für Dach."],
			["bruno", "Und runter geht's mit der Seilrutsche. Ich zuerst."],
			["kranz", "Ich lese morgen hoffentlich nichts von Verletzten."]],
		"outro": [["erz", "Titelbild: „Die Crew, die nicht aufgibt.“ Das Telefon klingelt – es ist Kranz."],
			["kranz", "Ein Angebot. Gewinnen Sie den Winter-Contest im Winterpark, prüfe ich einen offiziellen Skatepark."]]},
	"winter": {"n": 9, "title": "Der Deal",
		"intro": [["kai", "Ein offizieller Park. Wenn wir den Contest gewinnen."],
			["bruno", "Big Air ist mein Ding. Ihr kümmert euch um die Rails."],
			["yuki", "Und um die Spins. 720 ist Pflicht."]],
		"outro": [["kranz", "Gewonnen. Ich halte mein Wort – der Stadtrat entscheidet nach dem Concrete Jam."],
			["erz", "Der Concrete Jam: das große Finale in der alten Gießerei. Die ganze Stadt schaut zu."]]},
	"giesserei": {"n": 10, "title": "Concrete Jam",
		"intro": [["erz", "Die alte Gießerei, voll mit Leuten. Lava-Rinne, Laufstege, Förderbänder."],
			["kai", "Alles, was wir in diesem Sommer gelernt haben – hier, auf einmal."],
			["kranz", "Der Stadtrat sitzt in der ersten Reihe. Enttäuschen Sie mich nicht."]],
		"outro": [["kranz", "Der Stadtrat hat abgestimmt: Das Skateverbot ist vom Tisch."],
			["erz", "Und mehr: Die Stadt baut den ersten offiziellen Skatepark – auf dem Gelände des Freibads Süd."],
			["kai", "Name: Concrete Combo Park. Wir sehen uns da."]]},
}


func seen(lid: String, part: String) -> bool:
	return Save.d.get("story", {}).get(lid + ":" + part, false)


func mark(lid: String, part: String) -> void:
	if not Save.d.has("story"):
		Save.d.story = {}
	Save.d.story[lid + ":" + part] = true
	Save.persist()


func char_unlocked(ci: int) -> bool:
	return Save.total_goals() >= CHAR_NEED[ci]


func char_index(id: String) -> int:
	for i in Data.CHARS.size():
		if Data.CHARS[i].id == id:
			return i
	return -1
