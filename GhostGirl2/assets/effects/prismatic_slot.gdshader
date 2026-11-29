shader_type canvas_item;
render_mode unshaded;
uniform vec2 slot_size=vec2(46.0);
uniform vec4 palette_0: source_color=vec4(1.0);
uniform vec4 palette_1: source_color=vec4(1.0);
uniform vec4 palette_2: source_color=vec4(1.0);
uniform vec4 palette_3: source_color=vec4(1.0);
uniform vec4 palette_4: source_color=vec4(1.0);
uniform vec4 palette_5: source_color=vec4(1.0);
uniform float phase=0.0;
vec3 palette_at(float t) {
	float x=fract(t)*6.0;
	float i=floor(x);
	float f=smoothstep(0.0,1.0,fract(x));
	if (i<1.0) return mix(palette_0.rgb,palette_1.rgb,f);
	if (i<2.0) return mix(palette_1.rgb,palette_2.rgb,f);
	if (i<3.0) return mix(palette_2.rgb,palette_3.rgb,f);
	if (i<4.0) return mix(palette_3.rgb,palette_4.rgb,f);
	if (i<5.0) return mix(palette_4.rgb,palette_5.rgb,f);
	return mix(palette_5.rgb,palette_0.rgb,f);
}
void fragment() {
	vec2 dims=max(slot_size,vec2(1.0));
	vec2 edge=min(UV,vec2(1.0)-UV)*dims;
	float d=min(edge.x,edge.y);
	vec2 q=UV-vec2(0.5);
	vec2 r=q/max(max(abs(q.x),abs(q.y)),0.00001)*0.5+vec2(0.5);
	float p;
	if (r.y<0.0001) p=r.x*dims.x;
	else if (r.x>0.9999) p=dims.x+r.y*dims.y;
	else if (r.y>0.9999) p=dims.x+dims.y+(1.0-r.x)*dims.x;
	else p=2.0*dims.x+dims.y+(1.0-r.y)*dims.y;
	float u=p/(2.0*(dims.x+dims.y));
	float t=TIME/8.0+phase;
	vec3 ink=palette_at(u-t);
	float shine=pow(0.5+0.5*cos(6.2831853*(u-t*1.6)),7.0);
	float core=1.0-smoothstep(0.6,1.9,d);
	float halo=(1.0-smoothstep(1.0,4.0,d))*0.22;
	vec3 tint=mix(ink,vec3(1.0),0.17+shine*0.26);
	COLOR=vec4(tint,clamp(core*(0.62+0.34*shine)+halo,0.0,1.0));
}
