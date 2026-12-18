@tool
class_name SkatePortal
extends SkatePiece
## Übergang in einen anderen Bereich: Aufzug (Menü mit Stockwerken), Rolltreppe/Rampe/Tür (automatisch beim Reinfahren).
## Position = linke obere Ecke, size = Auslösefläche.

@export_enum("elevator", "escalator", "door", "ramp") var kind := "escalator":
	set(v): kind = v; _changed()
@export var size := Vector2i(64, 48):
	set(v): size = v; _changed()
## Ziel (bei Aufzügen: Gruppe aus AirportData.ELEVATORS)
@export var target_area := "og"
@export var target_spawn := "esc_up"
@export var group := ""
@export var label := "Rolltreppe":
	set(v): label = v; _changed()
## Richtung, in die man hineinfahren muss (Rolltreppe), 0 = egal
@export_enum("any", "N", "S", "E", "W") var enter_dir := "any"


func _rebuild() -> void:
	z_as_relative = false
	z_index = Z_PAINT
	set_process(not Engine.is_editor_hint())


func _process(_d: float) -> void:
	if SkatePiece.on_screen(Rect2(global_position - Vector2(16, 40), Vector2(size) + Vector2(32, 56))):
		queue_redraw()


func _draw() -> void:
	var w := float(size.x)
	var h := float(size.y)
	var t := Time.get_ticks_msec() / 1000.0 if not Engine.is_editor_hint() else 0.0
	match kind:
		"escalator":
			draw_rect(Rect2(0, 0, w, h), Color("#3a3d4e"))
			draw_rect(Rect2(0, 0, 4, h), Color("#c8ccd8")); draw_rect(Rect2(w - 4, 0, 4, h), Color("#c8ccd8"))
			var vert := enter_dir in ["N", "S"]
			var sgn := -1.0 if enter_dir in ["N", "W"] else 1.0
			var L := h if vert else w
			var off := fposmod(t * 30.0 * sgn, 8.0)
			var x := off
			while x < L:
				if vert: draw_rect(Rect2(5, x, w - 10, 2), Color(0.62, 0.64, 0.72))
				else: draw_rect(Rect2(x, 5, 2, h - 10), Color(0.62, 0.64, 0.72))
				x += 8.0
		"elevator":
			for i in range(0, int(w), 8):
				draw_rect(Rect2(i, 0, 4, h), Color(1, 0.82, 0.3, 0.35))
			draw_rect(Rect2(0, 0, w, h), Color(1, 0.82, 0.3, 0.8), false, 1.0)
		"door":
			draw_rect(Rect2(0, 0, w, h), Color(0.5, 0.8, 1, 0.18))
			draw_rect(Rect2(0, 0, w, 2), Color(0.6, 0.85, 1, 0.8))
		"ramp":
			draw_rect(Rect2(0, 0, w, h), Color(1, 1, 1, 0.06))
			for i in range(0, int(w), 16):
				draw_line(Vector2(i, h - 2), Vector2(i + 8, 2), Color(1, 1, 1, 0.25), 2.0)
	var f := Art.font_semi
	var lbl: String = Loc.T(label) if not Engine.is_editor_hint() else label
	var tw := f.get_string_size(lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x
	draw_rect(Rect2(w / 2 - tw / 2 - 3, -12, tw + 6, 10), Color(0.07, 0.05, 0.16, 0.8))
	draw_string(f, Vector2(w / 2 - tw / 2, -4), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#ffd166"))
