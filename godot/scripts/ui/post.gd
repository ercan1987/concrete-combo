extends ColorRect
## Nachbearbeitung (shaders/post.gdshader): Werte je Level-Theme, Kamera für die Wolkenschatten.

var main

## Farbgebung je Theme: sat, contrast, bright, shadow_tint, high_tint, bloom, clouds
const GRADE := {
	"default": [1.15, 1.08, 0.0, Color(0.93, 0.96, 1.08), Color(1.06, 1.02, 0.94), 0.3, 0.0],
	"pool": [1.18, 1.08, 0.02, Color(0.88, 0.93, 1.12), Color(1.08, 1.03, 0.93), 0.32, 1.0],
	"park": [1.22, 1.1, 0.02, Color(0.9, 0.96, 1.1), Color(1.08, 1.04, 0.92), 0.25, 1.0],
	"school": [1.24, 1.1, 0.05, Color(0.92, 0.95, 1.1), Color(1.08, 1.03, 0.92), 0.25, 0.9],
	"docks": [1.15, 1.12, 0.0, Color(0.9, 0.97, 1.12), Color(1.1, 1.02, 0.9), 0.3, 0.8],
	"canal": [1.2, 1.1, 0.02, Color(0.9, 0.97, 1.1), Color(1.05, 1.03, 0.95), 0.25, 0.9],
	"roof": [1.18, 1.1, 0.06, Color(0.9, 0.9, 1.14), Color(1.16, 1.02, 0.86), 0.42, 0.7],
	"winter": [1.08, 1.12, -0.05, Color(0.9, 0.96, 1.12), Color(1.0, 1.0, 0.98), 0.08, 0.6],
	"plaza": [1.28, 1.06, 0.03, Color(0.88, 0.9, 1.18), Color(1.12, 1.0, 1.02), 0.6, 0.0],
	"foundry": [1.35, 1.08, 0.07, Color(0.95, 0.88, 1.05), Color(1.12, 1.0, 0.86), 0.65, 0.0],
	"mall": [1.15, 1.08, 0.02, Color(0.95, 0.97, 1.06), Color(1.05, 1.02, 0.97), 0.35, 0.0],
	"hangar": [1.12, 1.1, 0.0, Color(0.93, 0.96, 1.08), Color(1.07, 1.02, 0.94), 0.35, 0.0],
	"airport": [1.15, 1.06, 0.02, Color(0.95, 0.98, 1.06), Color(1.04, 1.02, 0.97), 0.3, 0.0],
	"garage": [1.15, 1.1, 0.0, Color(0.92, 0.95, 1.1), Color(1.08, 1.02, 0.92), 0.3, 0.8],
}


func _ready() -> void:
	main = get_tree().get_first_node_in_group("main")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/post.gdshader")
	material = m


func _process(_d: float) -> void:
	var cb := int(Save.d.get("cb", 0))
	var on: bool = main != null and main.level != null and (Save.d.get("fx", 2) > 0 or cb > 0)
	visible = on
	if not on:
		return
	var m0 := material as ShaderMaterial
	m0.set_shader_parameter("cb_mode", cb)
	var th: String = main.level.theme
	var g: Array = GRADE.get(th, GRADE.default)
	var m := material as ShaderMaterial
	m.set_shader_parameter("saturation", g[0])
	m.set_shader_parameter("contrast", g[1])
	m.set_shader_parameter("brightness", g[2])
	var st: Color = g[3]
	var hi: Color = g[4]
	m.set_shader_parameter("shadow_tint", Vector3(st.r, st.g, st.b))
	m.set_shader_parameter("high_tint", Vector3(hi.r, hi.g, hi.b))
	m.set_shader_parameter("bloom", g[5])
	m.set_shader_parameter("clouds", g[6] if main.level.level_id != "airport_eg" else 0.0)
	m.set_shader_parameter("hq", int(Save.d.get("fx", 2)) >= 2)
	var vs: Vector2 = get_viewport().get_visible_rect().size
	m.set_shader_parameter("cam_pos", main.cam.position - main.level.global_position)
	m.set_shader_parameter("view_size", vs / main.cam.zoom)
	m.set_shader_parameter("time_s", Time.get_ticks_msec() / 1000.0)
