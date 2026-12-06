shader_type canvas_item;
#include "res://assets/effects/tree_sway.gdshaderinc"

uniform float sway_pixels : hint_range(0.0, 24.0, 0.1) = 0.0;
uniform float wind_speed : hint_range(0.0, 4.0, 0.05) = 0.8;

uniform float radius = 0.7;
uniform float edge_softness : hint_range(0.0, 0.5) = 0.09;
uniform float color_strength : hint_range(0.0, 1.0) = 0.16;
uniform float contrast : hint_range(0.0, 1.0) = 0.95;
uniform vec3 shadow_tint : source_color = vec3(0.84, 0.82, 0.88);

varying vec4 sprite_tint;

void vertex() {
	sprite_tint = COLOR;
	if (sway_pixels > 0.0) {
		VERTEX.x += tree_sway_offset(UV, MODEL_MATRIX[3].xy, TIME, sway_pixels, wind_speed);
	}
}

void fragment() {
	vec4 center = texture(TEXTURE, UV);
	vec2 tap = TEXTURE_PIXEL_SIZE * radius;
	vec4 left = texture(TEXTURE, UV - vec2(tap.x, 0.0));
	vec4 right = texture(TEXTURE, UV + vec2(tap.x, 0.0));
	vec4 up = texture(TEXTURE, UV - vec2(0.0, tap.y));
	vec4 down = texture(TEXTURE, UV + vec2(0.0, tap.y));
	float weight = center.a * 4.0 + left.a + right.a + up.a + down.a;
	vec3 rgb = (center.rgb * center.a * 4.0 + left.rgb * left.a +
		right.rgb * right.a + up.rgb * up.a + down.rgb * down.a) / max(weight, 0.001);
	float value = dot(rgb, vec3(0.2126, 0.7152, 0.0722));
	rgb = mix(vec3(value), rgb, 1.0 - color_strength);
	rgb *= contrast * mix(shadow_tint, vec3(1.0), smoothstep(0.24, 0.74, value));
	float coverage = mix(center.a, weight * 0.125, edge_softness);
	COLOR = vec4(rgb, coverage) * sprite_tint;
}
