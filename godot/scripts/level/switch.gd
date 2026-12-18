@tool
class_name SkateSwitch
extends SkatePiece
## Schalter: Drüberfahren öffnet alle Tore (SkateBox mit gleicher gate_id) und schüttet eine Belohnung aus.
## Position = Bodenpunkt (auch auf Kisten möglich).

@export var gate_id := "tor1"
## Weltpunkt, an dem nach dem Öffnen Geld verstreut wird (0,0 = keins)
@export var stash := Vector2i(0, 0)
@export var stash_cash := 8

var on := false
var ground_z := 0.0


func _rebuild() -> void:
	z_index = 2
	set_process(not Engine.is_editor_hint())


func _process(_d: float) -> void:
	if SkatePiece.on_screen(Rect2(global_position + Vector2(-24, -60), Vector2(48, 84))):
		queue_redraw()


func _draw() -> void:
	var t := Time.get_ticks_msec() / 1000.0 if not Engine.is_editor_hint() else 0.0
	var gz: float = round(-ground_z)
	var ink := Color("#1d1430")
	Pix.pell(self, 0, gz + 1, 9, 4, Color(18 / 255.0, 10 / 255.0, 42 / 255.0, 0.4))
	draw_rect(Rect2(-6, gz - 6, 12, 7), ink)
	draw_rect(Rect2(-5, gz - 5, 10, 5), Color("#5a5f78"))
	draw_rect(Rect2(-5, gz - 5, 10, 1), Color("#8d93ad"))
	var col := Color("#3ddc97") if on else Color("#ff4d5e")
	var by := gz - 9 + (2 if on else 0)
	draw_rect(Rect2(-4, by, 8, 4), ink)
	draw_rect(Rect2(-3, by, 6, 3), col)
	draw_rect(Rect2(-2, by, 2, 1), Color(1, 1, 1, 0.7))
	if not on and int(t * 3) % 2 == 0:
		draw_rect(Rect2(-1, gz - 16, 2, 4), Color("#ffd166"))
		draw_rect(Rect2(-1, gz - 11, 2, 1), Color("#ffd166"))
