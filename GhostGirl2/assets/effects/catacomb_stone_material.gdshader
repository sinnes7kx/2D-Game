shader_type canvas_item;
// Sample an opaque stone-only crop of the installed textured plaza raster.
// Preserve each room's authored silhouette, lighting, alpha and geometry.
// No screen copy, extra draw pass or per-frame CPU work.
uniform sampler2D stone_raster : filter_linear;
uniform float detail_strength : hint_range(0.0,1.0) = 0.0;
uniform float material_scale = 190.0;
varying vec2 world_at;
void vertex() {
	world_at = (MODEL_MATRIX * vec4(VERTEX,0.0,1.0)).xy;
}
void fragment() {
	vec3 base = COLOR.rgb;
	if (detail_strength > 0.001) {
		vec2 repeat_at=world_at/max(1.0,material_scale);
		vec2 folded=abs(fract(repeat_at*0.5)*2.0-1.0);
		vec3 stone=texture(stone_raster,mix(vec2(0.19,0.30),vec2(0.33,0.58),folded)).rgb;
		float grain=dot(stone,vec3(0.2126,0.7152,0.0722))-0.32;
		float lum=dot(base,vec3(0.2126,0.7152,0.0722));
		float mask=smoothstep(0.08,0.24,lum)*(1.0-smoothstep(0.75,0.95,lum));
		base *= 1.0+grain*detail_strength*mask*2.7;
	}
	COLOR.rgb=clamp(base,vec3(0.0),vec3(1.0));
}
