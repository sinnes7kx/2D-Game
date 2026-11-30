shader_type canvas_item;

uniform sampler2D surface_mask : filter_linear, repeat_disable;
uniform sampler2D materials : source_color, filter_linear, repeat_disable;
uniform vec2 world_extent = vec2(3600.0, 2400.0);
uniform float surface_strength : hint_range(0.0, 1.0) = 0.72;
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

vec3 tile(vec2 point, vec2 cell, vec2 period) {
	// Mirror each repeated tile for continuity. Inset to stay inside its atlas cell.
	vec2 repeat_uv = 1.0 - abs(mod(point / period, 2.0) - 1.0);
	return texture(materials, cell * 0.5 + mix(vec2(0.005), vec2(0.495), repeat_uv)).rgb;
}

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	vec3 mask = texture(surface_mask, UV).rgb;
	float road = min(mask.r, mask.g);
	float earth = mask.r - road;
	float wall = mask.g - road;
	float roof = mask.b;
	vec2 point = UV * world_extent;
	vec3 rgb = base.rgb;
	vec3 material_rgb = vec3(0.0);
	float coverage = 0.0;
	if (earth > 0.002) {
		material_rgb += earth * tile(point, vec2(0.0, 0.0), vec2(480.0));
		coverage += earth;
	}
	if (roof > 0.002) {
		material_rgb += roof * tile(point, vec2(1.0, 0.0), vec2(510.0, 255.0));
		coverage += roof;
	}
	if (wall > 0.002) {
		material_rgb += wall * tile(point, vec2(0.0, 1.0), vec2(420.0, 290.0));
		coverage += wall;
	}
	if (road > 0.002) {
		material_rgb += road * tile(point, vec2(1.0, 1.0), vec2(430.0));
		coverage += road;
	}
	if (coverage > 0.002) {
		float light = dot(base.rgb, vec3(0.299, 0.587, 0.114));
		rgb = mix(rgb, material_rgb / coverage * (0.66 + 1.20 * light), min(1.0, coverage) * surface_strength);
	}
	COLOR = vec4(rgb, base.a) * tint;
}
