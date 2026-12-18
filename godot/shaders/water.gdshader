shader_type canvas_item;
// Animiertes Wasser (und Lava): Wellen-Verzerrung, Lichtnetz (Kaustik), Glitzern – im Pixelraster.
uniform bool lava = false;

float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec2 p = floor(UV / px);          // Welt-Pixel (Textur 1:1)
	float t = TIME * (lava ? 0.35 : 1.0);
	vec2 off = vec2(sin(p.y * 0.09 + t * 1.4), cos(p.x * 0.07 + t * 1.1)) * 1.5;
	vec4 c = texture(TEXTURE, (p + off) * px);
	float k1 = sin(p.x * 0.045 + sin(p.y * 0.06 + t * 0.8) * 2.2 + t * 0.6);
	float k2 = sin(p.y * 0.05 + sin(p.x * 0.04 - t * 0.7) * 2.0 - t * 0.5);
	float caust = pow(clamp(1.0 - abs(k1 + k2) * 0.9, 0.0, 1.0), 6.0);
	if (lava) {
		c.rgb += vec3(1.0, 0.6, 0.2) * caust * 0.45;
	} else {
		c.rgb += vec3(0.75, 0.92, 1.0) * caust * 0.32;
		float g = h(p + floor(t * 3.0));
		if (g > 0.9975) c.rgb = vec3(1.0);
	}
	COLOR = c * COLOR;
}
