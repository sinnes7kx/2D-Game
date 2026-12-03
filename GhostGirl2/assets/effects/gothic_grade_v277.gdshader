shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform float strength : hint_range(0.0,1.0) = 0.58;
uniform float vignette : hint_range(0.0,0.5) = 0.17;
uniform float atmosphere : hint_range(0.0,0.2) = 0.042;
uniform float bloom_amount : hint_range(0.0,0.15) = 0.0;
uniform float lens_amount : hint_range(0.0,0.15) = 0.05;
uniform vec3 room_tint=vec3(1.0);
uniform vec3 room_overlay = vec3(0.0);
uniform vec2 ripple_center=vec2(-2.0);
uniform float ripple_radius=100.0;
uniform float ripple_phase=0.0;
uniform float ripple_strength=0.0;

vec3 highlight_at(vec2 uv) {
	vec3 c = texture(scene_tex, clamp(uv,vec2(0.0),vec2(1.0))).rgb;
	float l = max(c.r,max(c.g,c.b));
	return c * smoothstep(0.72,1.0,l);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	if (ripple_strength>0.001) {
		vec2 delta_px=(uv-ripple_center)/SCREEN_PIXEL_SIZE;
		float dist=length(delta_px);
		float radius=max(1.0,ripple_radius);
		float ring=exp(-pow((dist/radius-(0.22+0.65*ripple_phase))*5.0,2.0));
		float edge_fade=1.0-smoothstep(radius*0.86,radius,dist);
		vec2 heading=delta_px/max(dist,1.0);
		float wave=sin(dist*0.105-ripple_phase*15.0);
		uv=clamp(uv+heading*SCREEN_PIXEL_SIZE*wave*ring*edge_fade*ripple_strength,vec2(0.0),vec2(1.0));
	}
	vec3 src = texture(scene_tex, uv).rgb;
	float lum = dot(src, vec3(0.2126,0.7152,0.0722));
	vec3 graded = mix(vec3(lum),src,0.94);
	// Soft contrast with raised violet-black shadows, not crushed blacks.
	graded = graded + (graded-0.42)*0.09;
	float shadow = 1.0-smoothstep(0.08,0.56,lum);
	float light = smoothstep(0.38,0.92,lum);
	graded += vec3(0.012,0.018,0.034)*shadow;
	graded += vec3(0.037,0.025,0.009)*light;
	graded *= mix(room_tint,vec3(1.0),smoothstep(0.45,0.95,lum)*0.55);
	float haze = (1.0-smoothstep(0.0,0.85,lum))*atmosphere;
	graded = mix(graded,vec3(0.24,0.26,0.34),haze);
	// Screen-space light diffusion, using the same existing backbuffer copy.
	// Only High quality enables the four additional samples.
	if (bloom_amount > 0.001) {
		vec2 step_px = SCREEN_PIXEL_SIZE * 5.0;
		vec3 spread = highlight_at(uv+step_px*vec2(1.0,0.0));
		spread += highlight_at(uv+step_px*vec2(-1.0,0.0));
		spread += highlight_at(uv+step_px*vec2(0.0,1.0));
		spread += highlight_at(uv+step_px*vec2(0.0,-1.0));
		graded += spread * (bloom_amount*0.25) * (1.0-lum*0.55);
	}
	vec2 edge = (uv-vec2(0.5))*2.0;
	float aspect = SCREEN_PIXEL_SIZE.y / max(SCREEN_PIXEL_SIZE.x,0.00001);
	edge.x *= clamp(aspect/1.77778,0.85,1.35);
	float rim = smoothstep(0.62,1.48,length(edge));
	graded *= 1.0-vignette*rim;
	// Very gentle peripheral coolness, not a blur or chromatic aberration.
	graded = mix(graded,graded*vec3(0.94,0.98,1.055),rim*lens_amount*5.0);
	// Wide, slow-moving fog bands along the lower periphery. Keep warm
	// sources, telegraphs and the center of the playfield clear.
	if (dot(room_overlay, room_overlay) > 0.000001) {
		float warm = smoothstep(0.07, 0.29, src.r - src.b) * smoothstep(0.12, 0.55, lum);
		// Tint only mid-shadows. Preserve black depth, faces and attack highlights.
		float shade = smoothstep(0.012, 0.19, lum) * (1.0 - smoothstep(0.30, 0.62, lum));
		float climate = room_overlay.z;
		vec3 hue = vec3(max(climate, 0.0) * 0.10, max(0.0, room_overlay.y - abs(climate) * 0.10) * 0.29, max(-climate, 0.0) * 0.12);
		graded += hue * src * shade;
		if (room_overlay.x > 0.001) {
			vec2 overlay_uv = SCREEN_UV;
			float banks = sin(overlay_uv.x * 8.0 + overlay_uv.y * 5.0 + TIME * 0.14);
			banks += 0.5 * sin(overlay_uv.x * 16.0 - overlay_uv.y * 8.0 - TIME * 0.21);
			float drift = 0.68 + banks * 0.16;
			float periphery = smoothstep(0.59, 1.22, length(edge));
			float lower = smoothstep(0.40, 0.91, overlay_uv.y);
			float bright = smoothstep(0.18, 0.56, max(src.r, max(src.g, src.b)));
			float fog = room_overlay.x * drift * periphery * lower * (1.0 - bright) * (1.0 - warm);
			vec3 mist_color = mix(vec3(0.22, 0.30, 0.40), vec3(0.39, 0.31, 0.23), climate * 0.5 + 0.5);
			graded = mix(graded, mist_color, fog);
		}
		// Flame color survives the cool grade without lifting neutral shadows.
		graded += warm * room_overlay.y * (1.0 - lum) * vec3(0.38, 0.19, 0.025);
	}
	// Protect highlights and readability, no blur, no flashing/noise.
	COLOR = vec4(clamp(mix(src,graded,strength),0.0,1.0),1.0);
}
