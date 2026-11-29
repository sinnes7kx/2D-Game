shader_type canvas_item;
// Deform the actual painted texels in place; no synthetic wave overlay,
// screen copy, additional water sprite, or displacement of dry stone.
uniform sampler2D water_mask : filter_linear, repeat_disable;
uniform float strength : hint_range(0.0,1.0)=1.0;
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
	COLOR=texture(TEXTURE,at)*sprite_tint;
}
