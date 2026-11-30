shader_type canvas_item;
render_mode unshaded, blend_mix;
// Impair peripheral vision, leave the central aim area and HUD readable.
uniform float strength : hint_range(0.0,0.62) = 0.0;
void fragment() {
	vec2 p = abs(UV * 2.0 - 1.0);
	float edge = smoothstep(0.28, 0.83, length(p * vec2(0.86, 0.92)));
	COLOR = vec4(vec3(1.0, 0.94, 0.80), edge * strength);
}
