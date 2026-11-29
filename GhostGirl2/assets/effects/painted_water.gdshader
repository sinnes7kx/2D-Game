shader_type canvas_item;
// Deform the actual painted texels in place; no synthetic wave overlay,
// screen copy, additional water sprite, or displacement of dry stone.
uniform sampler2D water_mask : filter_linear, repeat_disable;
uniform float strength : hint_range(0.0,1.0)=1.0;
uniform float sheen : hint_range(0.0,1.0)=0.0;
uniform vec2 reflection_center=vec2(-2.0);
uniform vec4 reflection_ink : source_color=vec4(0.8,0.82,1.0,1.0);
uniform float reflection_energy=0.0;
varying vec4 sprite_tint;

void vertex() {
	sprite_tint=COLOR;
}

void fragment() {
	float m=smoothstep(0.35,0.98,texture(water_mask,UV).r);
	vec2 at=UV;
	if (m>0.001 && strength>0.0) {
		vec2 p=UV*vec2(1200.0,675.0);
		float t=TIME;
		vec2 shift=vec2(
			3.4*sin(p.y*0.115-t*2.15)+1.55*sin(p.x*0.052+p.y*0.065+t*1.35),
			1.25*sin(p.x*0.078-p.y*0.042+t*1.7)
		);
		at=clamp(UV+shift*m*strength/vec2(1200.0,675.0),vec2(0.0),vec2(1.0));
	}
	vec4 painted=texture(TEXTURE,at)*sprite_tint;
	if (m>0.001 && sheen>0.0 && strength>0.0) {
		vec2 p=UV*vec2(1200.0,675.0);
		float t=TIME;
		// Irregular intersecting fine ripple bands, not an opaque water layer.
		float wave_a=sin(p.x*0.048+p.y*0.092+t*0.8+sin(p.y*0.04-t*0.42)*1.6);
		float wave_b=sin(p.x*0.071-p.y*0.063-t*0.55);
		float caustic=pow(max(0.0,0.5+0.5*wave_a*wave_b),8.0);
		float luma=dot(painted.rgb,vec3(0.2126,0.7152,0.0722));
		float surface=smoothstep(0.05,0.48,luma)*(1.0-smoothstep(0.55,0.95,luma));
		vec2 reflected=(UV-reflection_center)*vec2(2.4,1.0);
		float pool=1.0-smoothstep(0.01,0.17,length(reflected));
		float streak=pow(0.5+0.5*sin(p.y*0.19+t*1.1+sin(p.x*0.04)),5.0);
		vec3 soft_light=vec3(0.45,0.58,0.78)*caustic*surface*0.11;
		soft_light+=reflection_ink.rgb*pool*streak*reflection_energy*0.19;
		painted.rgb=clamp(painted.rgb+soft_light*m*sheen*strength,0.0,1.0);
	}
	COLOR=painted;
}
