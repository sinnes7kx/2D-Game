shader_type canvas_item;

uniform float charge : hint_range(0.0, 1.0) = 0.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
varying vec2 basin;

void vertex() {
	basin = VERTEX;
}

void fragment() {
	vec2 p = basin;
	float current = sin(p.x * 0.105 + p.y * 0.33 - TIME * 1.8);
	float ripple = sin(p.y * 0.66 - TIME * 2.4 + sin(p.x * 0.045 + TIME) * 2.3);
	vec3 stone = texture(TEXTURE, UV * 2.0 + vec2(current, ripple) * 0.003).rgb;
	vec3 wet = stone * vec3(0.41, 0.59, 0.62) + vec3(0.022, 0.043, 0.045);
	wet += vec3(0.026, 0.036, 0.035) * pow(max(ripple, 0.0), 9.0);
	float edge = 1.0 - max(abs(p.y) / 39.0, abs(p.x) / 174.0);
	float front = 160.0 - charge * 340.0;
	float glint = charge * smoothstep(front - 20.0, front + 26.0, p.x + 14.0 * current);
	glint *= 0.27 + 0.73 * smoothstep(0.7, 1.66, current + ripple);
	float trunk = 8.0 * sin(p.x * 0.055) + 3.0 * sin(p.x * 0.36) + 2.0 * current;
	float branch = trunk + (13.0 + 8.0 * sin(p.x * 0.031)) * sign(p.x);
	float arc = exp(-0.49 * abs(p.y - trunk));
	arc += 0.58 * exp(-0.61 * abs(p.y - branch)) * smoothstep(23.0, 60.0, abs(p.x));
	vec3 light = vec3(0.35, 0.77, 0.83) * (glint * 0.73 + flash * (arc * 1.3 + 0.20));
	COLOR = vec4(wet, smoothstep(0.0, 0.16, edge) * 0.8);
	COLOR.rgb += light;
}
