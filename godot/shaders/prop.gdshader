shader_type canvas_item;
// Einheitlicher Pixel-Look für gemalte Objekte (Kisten, Rampen, Deko):
// dunkle Innenkontur, Lichtkante oben, leichte Körnung, Schatten kühler / Lichter wärmer.
// sway > 0: Pflanzen wiegen sich im Wind (oben stärker als unten).

uniform float outline = 0.45;
uniform float rim = 0.22;
uniform float grain = 0.05;
uniform float sway = 0.0;
uniform float seed = 0.0;

float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void vertex() {
	if (sway > 0.0) {
		// nur der obere Teil der Pflanze bewegt sich
		float top = 1.0 - UV.y;
		float t = TIME * 1.6 + seed;
		VERTEX.x += (sin(t) * 0.7 + sin(t * 2.3 + 1.0) * 0.3) * sway * top * top;
	}
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	if (c.a > 0.0) {
		vec2 px = TEXTURE_PIXEL_SIZE;
		float up = texture(TEXTURE, UV + vec2(0.0, -px.y)).a;
		float dn = texture(TEXTURE, UV + vec2(0.0, px.y)).a;
		float lf = texture(TEXTURE, UV + vec2(-px.x, 0.0)).a;
		float rt = texture(TEXTURE, UV + vec2(px.x, 0.0)).a;
		vec3 col = c.rgb;
		float l = dot(col, vec3(0.299, 0.587, 0.114));
		// Farbverschiebung
		col = mix(col * vec3(0.92, 0.95, 1.1), col * vec3(1.06, 1.02, 0.94), smoothstep(0.25, 0.75, l));
		// Körnung im Pixelraster
		vec2 cell = floor(UV / px);
		col *= 1.0 + (h(cell + seed) - 0.5) * grain;
		// Konturen
		if (up < 0.5) col = mix(col, vec3(1.0, 0.97, 0.9), rim);
		if (dn < 0.5 || lf < 0.5 || rt < 0.5) col = mix(col, vec3(0.06, 0.04, 0.12), outline);
		c.rgb = col;
	}
	COLOR = c * COLOR;
}
