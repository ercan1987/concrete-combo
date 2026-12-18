extends Node
## Ruft die Kamera-Berechnung auf, nachdem das Spiel (Priorität -100) gerechnet hat und bevor gezeichnet wird.

var main


func _ready() -> void:
	process_priority = -50
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(d: float) -> void:
	if main:
		main.update_cam(d)
