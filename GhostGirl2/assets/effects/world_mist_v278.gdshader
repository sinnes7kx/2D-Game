shader_type canvas_item;
render_mode unshaded;
uniform vec4 fog_ink : source_color = vec4(0.47,0.45,0.59,1.0);
uniform float density : hint_range(0.0,0.22) = 0.06;
uniform float layer_phase = 0.0;
uniform float drift = 5.0;
uniform float spatial_scale = 1.0;
uniform bool economical = false;
// Foreground only: preserve the silhouette and nearby enemy telegraphs.
uniform vec2 clear_center = vec2(0.0);
uniform float clear_radius = 0.0;
uniform float clear_strength : hint_range(0.0,1.0) = 0.0;
varying vec2 world_at;

void vertex() {
	world_at = (MODEL_MATRIX * vec4(VERTEX,0.0,1.0)).xy;
}

void fragment() {
	// Slow continuous world-space fields. Camera motion never drags fog
	// with the screen, and there is no screen copy or texture noise sample.
	vec2 p = world_at * spatial_scale;
	float t = TIME * drift;
	float a = sin(p.x*0.006 + p.y*0.010 + t*0.012 + layer_phase);
	float field = 0.5 + 0.30*a;
	if (!economical) {
		float b = sin(p.x*0.012 - p.y*0.006 - t*0.018 + a*1.1 + layer_phase*1.6);
		float c = sin(p.x*0.0025 + p.y*0.020 + t*0.008 + b*0.8);
		field = 0.5 + 0.24*a + 0.17*b + 0.09*c;
	}
	float veil = smoothstep(0.22,0.87,field);
	float readability = 1.0;
	if (clear_strength > 0.0) {
		float distance_to_actor = length((world_at-clear_center)*vec2(1.0,1.22));
		float outside = smoothstep(clear_radius*0.42, max(clear_radius,1.0), distance_to_actor);
		readability = mix(1.0-clear_strength,1.0,outside);
	}
	COLOR = vec4(fog_ink.rgb, density*veil*veil*readability);
}
