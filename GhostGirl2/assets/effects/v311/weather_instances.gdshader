shader_type canvas_item;
render_mode unshaded;
uniform int effect_mode=0;
uniform vec2 view_extent=vec2(2900.0,1850.0);
uniform float wind=42.0;
uniform float strength=0.4;
uniform vec4 ink : source_color=vec4(0.72,0.78,0.94,1.0);
varying float opacity;

void vertex(){
	vec4 seed=INSTANCE_CUSTOM;
	float t=TIME;
	if(effect_mode==0){
		float depth=mix(0.55,1.2,seed.a);
		float speed=mix(430.0,780.0,seed.b);
		vec2 streak=vec2(-3.0-wind*0.045,13.0+depth*10.0);
		vec2 axis=normalize(streak);
		vec2 side=vec2(axis.y,-axis.x);
		vec2 quad=VERTEX;
		VERTEX=side*quad.x*3.0+axis*quad.y*length(streak);
		VERTEX+=mod(seed.rg*view_extent+vec2(t*wind*depth,t*speed),view_extent)-view_extent*0.5;
		opacity=(0.17+0.15*depth)*strength;
	}else if(effect_mode==1){
		float cycle=fract(t*mix(0.095,0.135,seed.g)+seed.r);
		float radius=min(mix(9.0,30.0,cycle),seed.b*40.0);
		VERTEX*=vec2(radius*2.0,radius*1.12);
		opacity=sin(cycle*3.14159265)*strength*0.32;
	}else{
		float cycle=fract(t*mix(0.045,0.085,seed.g)+seed.r);
		float angle=t*0.35+seed.r*6.2831853;
		vec2 offset=vec2(sin(angle)*mix(12.0,35.0,seed.b),-cycle*90.0);
		float size=mix(5.0,10.0,seed.a);
		VERTEX*=size;
		if(effect_mode==3){
			float a=angle*1.3;
			VERTEX=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*VERTEX;
			offset.x+=sin(t*0.23+seed.r*12.0)*18.0;
		}
		VERTEX+=offset;
		opacity=sin(cycle*3.14159265)*strength*(0.38+0.22*sin(t*1.2+seed.r*6.2831853));
	}
}
void fragment(){
	COLOR*=vec4(ink.rgb,ink.a*opacity);
}
