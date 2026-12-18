@tool
class_name SkateNPC
extends SkatePiece
## Figur, die man ansprechen kann (Enter / „Reden“). Daten (Name, Aussehen, Texte, Quests) stehen in AirportData.
## Position = Fußpunkt. patrol ≠ 0: läuft zwischen Position und Position + patrol hin und her.

@export var npc_id := "lena":
	set(v): npc_id = v; _changed()
@export var patrol := Vector2i(0, 0)
@export_range(-180, 180) var facing := 90

var canvas: RigCanvas
var home := Vector2.ZERO
var t := 0.0
var dir := 1.0
var hd := 0.0
var walk_ph := 0.0
var talking := false
var gz := 0.0


func _rebuild() -> void:
	set_process(true)
	queue_redraw()


func info() -> Dictionary:
	return AirportData.NPCS.get(npc_id, {"name": npc_id, "look": {}})


func _ready() -> void:
	super._ready()
	home = position
	hd = deg_to_rad(facing)
	if not Engine.is_editor_hint():
		canvas = RigCanvas.new()
		add_child(canvas)
		var lk: Dictionary = info().get("look", {})
		var ci: int = lk.get("ci", 0)
		var sk: int = lk.get("outfit", 0)
		canvas.rig.setup(ci, sk, 0)
		canvas.rig.set_look(lk)
		canvas.rig.show_board = bool(lk.get("board", false))


func _process(dt: float) -> void:
	if Engine.is_editor_hint():
		return
	t += dt
	var moving := false
	if patrol != Vector2i.ZERO and not talking:
		var a := home
		var b := home + Vector2(patrol)
		var L := a.distance_to(b)
		var tgt := b if dir > 0 else a
		var step := 34.0 * dt
		if position.distance_to(tgt) <= step:
			position = tgt
			dir = -dir
		else:
			var v := (tgt - position).normalized()
			position += v * step
			hd = v.angle()
			moving = true
			walk_ph = fmod(walk_ph + dt * 34.0 / 22.0, 1.0)
	var gg := get_tree().get_first_node_in_group("game")
	if gg and gg.active:
		var lvp0: Vector2 = level().global_position if level() else Vector2.ZERO
		var lp := global_position - lvp0
		var far: bool = absf(lp.x - gg.p.x) > 760 or absf(lp.y - gg.p.y) > 520
		if far:
			if visible:
				visible = false
				canvas.render_target_update_mode = SubViewport.UPDATE_DISABLED
			return
		if not visible:
			visible = true
			canvas.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	if talking:
		var g := get_tree().get_first_node_in_group("game")
		if g:
			var lvp: Vector2 = level().global_position if level() else Vector2.ZERO
			hd = lerp_angle(hd, (Vector2(g.p.x, g.p.y) - (global_position - lvp)).angle(), minf(1, dt * 8))
	var st := {"st": "walk" if canvas.rig.show_board == false else "ground", "hd": hd, "walk_ph": walk_ph if moving else 0.0, "speed": 0.0}
	if not moving:
		# leichtes Atmen / Umschauen
		st.walk_ph = 0.0
	canvas.rig.update(dt, st)
	canvas.world_origin = Vector3(global_position.x, global_position.y, gz)
	canvas.rig.update_hair(dt, canvas.world_origin)
	canvas.redraw()
	queue_redraw()


func _draw() -> void:
	if Engine.is_editor_hint():
		draw_circle(Vector2.ZERO, 6, Color(1, 0.8, 0.3, 0.8))
		draw_string(ThemeDB.fallback_font, Vector2(8, -8), info().get("name", npc_id), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1, 0.9, 0.5))
		return
	var sy: float = round(-gz)
	Pix.pell(self, 0, sy, 7, 3, Color(18 / 255.0, 10 / 255.0, 42 / 255.0, 0.35))
	draw_texture(canvas.get_texture(), Vector2(0, sy) - RigCanvas.ORIGIN)
	# Quest-Marker
	var mk := Adv.marker(npc_id)
	if mk != "":
		var bob := sin(t * 4) * 2
		var col := Color("#ffd166") if mk != "…" else Color(0.75, 0.78, 0.9)
		var my := sy - 62 + bob
		draw_rect(Rect2(-5, my - 9, 10, 13), Color(0.07, 0.05, 0.16, 0.85))
		draw_string(Art.font_bold, Vector2(-3 if mk != "…" else -4, my + 1), mk, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, col)
	if Adv.near_npc == self:
		var nm: String = info().get("name", "")
		var f := Art.font_semi
		var w := f.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x
		draw_rect(Rect2(-w / 2 - 3, sy - 50, w + 6, 10), Color(0.07, 0.05, 0.16, 0.75))
		draw_string(f, Vector2(-w / 2, sy - 42), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#7cf3ff"))
