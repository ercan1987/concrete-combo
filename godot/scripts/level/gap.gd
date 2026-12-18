@tool
class_name SkateGap
extends Node2D
## Gap: Absprung in Bereich A, Landung in Bereich B → Bonuspunkte. Nur im Editor sichtbar.
## Die Rechtecke sind Level-Koordinaten (unabhängig von der Position dieses Nodes).

@export var gap_name := "Neuer Gap":
	set(v): gap_name = v; queue_redraw()
@export var points := 300
@export var takeoff := Rect2i(0, 0, 100, 100):
	set(v): takeoff = v; queue_redraw()
@export var landing := Rect2i(150, 0, 100, 100):
	set(v): landing = v; queue_redraw()
## Zählt auch in Gegenrichtung (B → A)
@export var both_ways := false:
	set(v): both_ways = v; queue_redraw()


func _ready() -> void:
	z_as_relative = false
	z_index = 60
	visible = Engine.is_editor_hint()


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var o := -global_position
	draw_rect(Rect2(Vector2(takeoff.position) + o, takeoff.size), Color(0.2, 1, 0.5, 0.15))
	draw_rect(Rect2(Vector2(takeoff.position) + o, takeoff.size), Color(0.2, 1, 0.5, 0.8), false, 1.0)
	draw_rect(Rect2(Vector2(landing.position) + o, landing.size), Color(0.3, 0.6, 1, 0.15))
	draw_rect(Rect2(Vector2(landing.position) + o, landing.size), Color(0.3, 0.6, 1, 0.8), false, 1.0)
	var a := Vector2(takeoff.get_center()) + o
	var b := Vector2(landing.get_center()) + o
	draw_line(a, b, Color(1, 0.85, 0.3, 0.9), 1.0)
	draw_string(ThemeDB.fallback_font, (a + b) / 2 + Vector2(-30, -4), gap_name + (" ⇄" if both_ways else " →"), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1, 0.9, 0.4))
