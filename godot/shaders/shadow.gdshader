shader_type canvas_item;
// Weiche Schlagschatten: Schattenmaske (weiß = Schatten) wird weichgezeichnet und als getönte Abdunklung ausgegeben.
uniform float alpha = 0.3;
uniform float soft = 2.0;     // Weichzeichner-Radius in Textur-Pixeln
uniform vec4 tint : source_color = vec4(0.06, 0.04, 0.16, 1.0);

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE * soft;
	float s = texture(TEXTURE, UV).a * 0.2;
	s += texture(TEXTURE, UV + vec2(px.x, 0.0)).a * 0.1;
	s += texture(TEXTURE, UV - vec2(px.x, 0.0)).a * 0.1;
	s += texture(TEXTURE, UV + vec2(0.0, px.y)).a * 0.1;
	s += texture(TEXTURE, UV - vec2(0.0, px.y)).a * 0.1;
	s += texture(TEXTURE, UV + px).a * 0.1;
	s += texture(TEXTURE, UV - px).a * 0.1;
	s += texture(TEXTURE, UV + vec2(px.x, -px.y)).a * 0.1;
	s += texture(TEXTURE, UV + vec2(-px.x, px.y)).a * 0.1;
	COLOR = vec4(tint.rgb, s * alpha);
}
