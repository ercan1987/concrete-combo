shader_type canvas_item;
// Boden: großflächige Helligkeits- und Farbschwankungen (abgenutzte, ausgeblichene, verschmutzte Stellen),
// damit die Kachel-Textur nicht mehr nach Wiederholung aussieht.
uniform float strength = 0.08;
uniform float grime = 0.06;
uniform vec3 warm = vec3(1.03, 1.0, 0.95);
uniform vec3 cool = vec3(0.95, 0.98, 1.04);
varying vec2 wp;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) {
	float v = 0.0, a = 0.5;
	for (int i = 0; i < 4; i++) { v += a * noise(p); p *= 2.07; a *= 0.5; }
	return v;
}

void vertex() { wp = VERTEX; }

void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	float big = fbm(wp * 0.0035);
	float mid = fbm(wp * 0.012 + 7.3);
	c.rgb *= 1.0 + (big - 0.5) * strength * 2.0;
	c.rgb *= mix(cool, warm, smoothstep(0.35, 0.65, big));
	// Schmutzflecken
	float g = smoothstep(0.58, 0.78, mid) * grime;
	c.rgb *= 1.0 - g;
	COLOR = c;
}
