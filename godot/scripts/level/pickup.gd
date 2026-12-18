@tool
class_name SkatePickup
extends SkatePiece
## Sammelobjekt: Buchstabe (G-R-I-N-D), Level-Sammelobjekt (5 Stück) oder das goldene Kugellager (Geheimobjekt, intern "tape").
## Position = Bodenpunkt, z = Schwebehöhe über dem Boden-Nullniveau.

@export_enum("letter", "collectible", "tape") var kind := "letter":
	set(v): kind = v; _changed()
@export_enum("G", "R", "I", "N", "D") var letter := "G":
	set(v): letter = v; _changed()
@export_range(0, 200) var z := 20:
	set(v): z = v; _changed()

var got := false
var ground_z := 0.0


func _rebuild() -> void:
	set_process(not Engine.is_editor_hint())


func _process(_d: float) -> void:
	if SkatePiece.on_screen(Rect2(global_position + Vector2(-24, -80), Vector2(48, 104))):
		queue_redraw()


func _draw() -> void:
	if got:
		return
	var t := Time.get_ticks_msec() / 1000.0 if not Engine.is_editor_hint() else 0.0
	var r := maxi(4, int(round(12 - (z - ground_z) / 12.0)))
	Pix.pell(self, 0, round(-ground_z), r, maxi(1, int(round(r * 0.45))), Color(18 / 255.0, 10 / 255.0, 42 / 255.0, 0.4))
	var x := 0.0
	var y: float = round(-z + sin(t * 3 + position.x) * 2)
	if kind == "letter":
		Pix.pell(self, x, y, 7, 7, Color("#1d1430")); Pix.pell(self, x, y, 6, 6, Color("#7cf3ff")); Pix.pell(self, x - 1, y - 1, 3, 3, Color("#c8fbff"))
		Pix.ptext_ci(self, letter, x - 1, y - 2, Color("#1d1430"), 1)
	else:
		var icon := "tape"
		if kind == "collectible":
			var l := level()
			icon = l.collect_icon if l else "wrench"
		draw_texture(Art.item_icon(icon), Vector2(x - 7, y - 7))
		if int(t * 4 + position.x) % 3 == 0:
			draw_rect(Rect2(x + 6, y - 8, 1, 1), Color.WHITE)
