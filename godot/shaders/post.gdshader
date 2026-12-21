shader_type canvas_item;
// Nachbearbeitung der Spielwelt: Farbgebung je Level, weiches Leuchten heller Stellen,
// Wolkenschatten (draußen), Sonnenverlauf und Vignette. Liegt unter der Benutzeroberfläche.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float saturation = 1.15;
uniform float contrast = 1.08;
uniform float brightness = 0.0;
uniform vec3 shadow_tint = vec3(0.92, 0.95, 1.08);
uniform vec3 high_tint = vec3(1.06, 1.02, 0.94);
uniform float bloom = 0.35;
uniform float bloom_threshold = 0.72;
uniform float clouds = 0.0;          // 0 = drinnen, 1 = volle Wolkenschatten
uniform vec2 cam_pos = vec2(0.0);   // Weltkoordinate oben links
uniform vec2 view_size = vec2(640.0, 360.0);
uniform float time_s = 0.0;
uniform float vignette = 0.35;
uniform float sun = 0.06;            // Helligkeitsverlauf von oben links
uniform bool hq = true;
uniform int cb_mode = 0;          // 0 aus · 1 Rot-Grün · 2 Blau-Gelb (Daltonisierung)
uniform bool grade_on = true;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) {
	float v = 0.0, a = 0.5;
	for (int i = 0; i < 4; i++) { v += a * noise(p); p *= 2.03; a *= 0.5; }
	return v;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 col = texture(screen_tex, uv).rgb;
	// weiches Leuchten (Bloom) aus 8 Nachbarproben
	if (hq && bloom > 0.0) {
		vec2 px = SCREEN_PIXEL_SIZE * 6.0;
		vec3 acc = vec3(0.0);
		for (int i = 0; i < 8; i++) {
			float a = float(i) * 0.785398;
			vec2 o = vec2(cos(a), sin(a)) * px * (1.0 + float(i % 2));
			vec3 s = texture(screen_tex, uv + o).rgb;
			acc += max(s - vec3(bloom_threshold), vec3(0.0));
		}
		col += acc / 8.0 * bloom * 2.2;
	}
	// Wolkenschatten in Weltkoordinaten
	if (clouds > 0.0) {
		vec2 w = cam_pos + uv * view_size;
		float n = fbm(w * 0.0016 + vec2(time_s * 0.012, time_s * 0.006));
		float sh = smoothstep(0.52, 0.72, n) * 0.24 * clouds;
		col *= 1.0 - sh;
		col = mix(col, col * vec3(0.9, 0.95, 1.08), sh * 1.5);
	}
	// Farbgebung: Kontrast, Sättigung, getönte Schatten/Lichter
	float l = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(l), col, saturation);
	col = (col - 0.5) * contrast + 0.5 + brightness;
	float t = smoothstep(0.0, 1.0, l);
	col *= mix(shadow_tint, high_tint, t);
	// Sonne von oben links
	col *= 1.0 + sun * (0.6 - (uv.x * 0.4 + uv.y * 0.6));
	// Farbsehschwäche: Fehler gegenüber simulierter Wahrnehmung auf unterscheidbare Kanäle umverteilen
	if (cb_mode > 0) {
		vec3 lms = mat3(vec3(17.8824, 3.45565, 0.0299566), vec3(43.5161, 27.1554, 0.184309), vec3(4.11935, 3.86714, 1.46709)) * col;
		vec3 sim;
		if (cb_mode == 1) {
			sim = vec3(2.02344 * lms.y - 2.52581 * lms.z, lms.y, lms.z);   // Protanopie-Simulation (deckt Rot-Grün ab)
		} else {
			sim = vec3(lms.x, lms.y, -0.395913 * lms.x + 0.801109 * lms.y);   // Tritanopie
		}
		vec3 rgb = mat3(vec3(0.0809444479, -0.0102485335, -0.000365296938), vec3(-0.130504409, 0.0540193266, -0.00412161469), vec3(0.116721066, -0.113614708, 0.693511405)) * sim;
		vec3 err = col - rgb;
		vec3 shift = vec3(0.0, err.r * 0.7 + err.g, err.r * 0.7 + err.b);
		col = clamp(col + shift, 0.0, 1.0);
	}
	// Vignette
	vec2 d = uv - 0.5;
	col *= 1.0 - vignette * smoothstep(0.35, 0.85, length(d * vec2(1.0, 0.8)) * 1.25);
	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
