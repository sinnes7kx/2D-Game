shader_type canvas_item;
render_mode unshaded, blend_mix;
// Edge-only overlay. No screen texture, blur, backbuffer or texture reads.
uniform float strength : hint_range(0.0,0.2) = 0.0;
void fragment() {
	vec2 p = abs(UV * 2.0 - 1.0);
	float edge = smoothstep(0.60, 1.0, length(p * vec2(0.86, 0.92)));
	COLOR = vec4(vec3(1.0, 0.94, 0.76), edge * edge * strength);
}
