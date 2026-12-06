shader_type canvas_item;
#include "res://assets/effects/tree_sway.gdshaderinc"

uniform float sway_pixels : hint_range(0.0, 24.0, 0.1) = 6.0;
uniform float wind_speed : hint_range(0.0, 4.0, 0.05) = 0.8;

void vertex() {
	if (sway_pixels > 0.0) {
		VERTEX.x += tree_sway_offset(UV, MODEL_MATRIX[3].xy, TIME, sway_pixels, wind_speed);
	}
}
