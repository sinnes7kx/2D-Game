shader_type canvas_item;

uniform float pooled = 0.0;
uniform float opacity = 1.0;
varying vec2 point;

void vertex() {
	point = VERTEX;
}

void fragment() {
	vec2 uv = point / 165.0 + vec2(0.5);
	float wave = sin(TIME * 3.0 - length(point * vec2(1.0, 1.24)) * 0.21);
	vec4 reflection = texture(TEXTURE, uv + vec2(wave, sin(point.x * 0.18 + TIME)) * 0.009);
	float edge = 1.0 - smoothstep(44.0, 72.0, length(point));
	float ripple = smoothstep(0.82, 1.0, wave);
	COLOR = vec4(vec3(0.29, 0.44, 0.54) + reflection.rgb * 0.31,
		edge * opacity * (0.055 + reflection.a * 0.15 + ripple * mix(0.054, 0.105, pooled)));
}
