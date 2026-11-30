shader_type canvas_item;
// World-anchored microrelief, no screen copy, no extra render target or pass.
// Preserve original painting, collision coordinates, alpha and light response.
uniform sampler2D microrelief : repeat_enable, filter_linear;
uniform float detail_strength : hint_range(0.0,1.0) = 0.0;
uniform float woodland_grade : hint_range(0.0,1.0) = 0.0;
varying vec2 world_at;
void vertex() {
	world_at = (MODEL_MATRIX * vec4(VERTEX,0.0,1.0)).xy;
}
void fragment() {
	vec3 base = COLOR.rgb;
	float luminance = dot(base,vec3(0.2126,0.7152,0.0722));
	// Restrained deep blue-green shadows; preserve moonlit paths and water.
	float shade = (1.0-smoothstep(0.16,0.70,luminance))*woodland_grade;
	base *= mix(vec3(1.0),vec3(0.80,0.91,0.99),shade*0.55);
	if (detail_strength > 0.0) {
		float relief = texture(microrelief,world_at/512.0).r-0.5;
		float mask = smoothstep(0.025,0.12,luminance)*(1.0-smoothstep(0.60,0.85,luminance));
		base *= 1.0+relief*detail_strength*mask*2.0;
	}
	COLOR.rgb=clamp(base,vec3(0.0),vec3(1.0));
}
