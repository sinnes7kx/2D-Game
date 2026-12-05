shader_type canvas_item;

uniform sampler2D roads : filter_linear, repeat_disable;
uniform sampler2D materials : source_color, filter_linear_mipmap, repeat_disable;

vec3 ground_sample(vec2 point, vec2 cell, vec2 period) {
	vec2 mirrored = 1.0 - abs(mod(point / period, 2.0) - 1.0);
	return texture(materials, cell * 0.5 + mix(vec2(0.007), vec2(0.493), mirrored)).rgb;
}

void fragment() {
	vec2 point = UV * vec2(7200.0, 4800.0);
	vec3 soil = ground_sample(point, vec2(0.0), vec2(490.0, 515.0));
	vec3 stone = ground_sample(point, vec2(1.0), vec2(430.0, 385.0));
	float roughness = ground_sample(point.yx + vec2(800.0, 625.0), vec2(0.0), vec2(780.0)).r;
	float road = texture(roads, UV).r;
	float town = 1.0 - smoothstep(0.62, 1.12, length((point - vec2(3600.0, 2320.0)) / vec2(2900.0, 2000.0)));
	float edge = smoothstep(0.1, 0.93, road + (roughness - 0.34) * 0.47 * (1.0 - road));
	vec3 wood_floor = soil * mix(vec3(0.46, 0.60, 0.60), vec3(0.77, 0.74, 0.72), town);
	vec3 road_surface = mix(soil * vec3(1.18, 1.09, 0.94), stone * 0.93, town * 0.80);
	COLOR = vec4(mix(wood_floor, road_surface, edge), 1.0);
}
