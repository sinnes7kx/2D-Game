shader_type canvas_item;
render_mode unshaded;
uniform bool flame = true;
uniform float phase_offset = 0.0;
varying vec4 sprite_tint;

void vertex() {
	sprite_tint = COLOR;
}

void fragment() {
	vec2 at = UV;
	float t = TIME + phase_offset;
	float flicker = 0.94 + 0.035 * sin(t * 3.2) + 0.025 * sin(t * 7.3);
	if (flame) {
		float tip = 1.0 - UV.y;
		at.x += sin(t * 4.1 + UV.y * 8.0) * tip * 0.026;
		at.y += sin(t * 3.7 + UV.x * 11.0) * tip * 0.025;
	}
	vec4 tex = texture(TEXTURE, clamp(at, vec2(0.0), vec2(1.0)));
	float inside = step(0.0, at.x) * step(at.x, 1.0) * step(0.0, at.y) * step(at.y, 1.0);
	COLOR = vec4(tex.rgb * sprite_tint.rgb, tex.a * sprite_tint.a * flicker * inside);
}
