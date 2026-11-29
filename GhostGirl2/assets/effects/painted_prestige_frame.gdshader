shader_type canvas_item;
// Only the PanelContainer's own painted nine-slice is shaded, not its children.
// No screen read, added particles, rectangular strokes or extra viewport.
uniform vec2 panel_size=vec2(272.0,500.0);
uniform vec4 margins=vec4(15.0,40.0,15.0,17.0); // left, top, right, bottom
uniform vec4 palette_0 : source_color=vec4(1.0);
uniform vec4 palette_1 : source_color=vec4(1.0);
uniform vec4 palette_2 : source_color=vec4(1.0);
uniform vec4 palette_3 : source_color=vec4(1.0);
uniform vec4 palette_4 : source_color=vec4(1.0);
uniform vec4 palette_5 : source_color=vec4(1.0);
uniform float seed_offset=0.0;
uniform float power=0.55;
uniform float motion=1.0;
varying vec2 panel_at;

void vertex() {
	panel_at=VERTEX;
}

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

// Project from the centre onto the perimeter. The coordinate is continuous
// around corners and follows physical edge lengths, not a rainbow rectangle.
float perimeter(vec2 p,vec2 dimensions) {
	vec2 q=clamp(p/dimensions,vec2(0.0),vec2(1.0))-vec2(0.5);
	vec2 r=q/max(max(abs(q.x),abs(q.y)),0.00001)*0.5+vec2(0.5);
	float w=dimensions.x;
	float h=dimensions.y;
	float d;
	if (r.y<0.0001) d=r.x*w;
	else if (r.x>0.9999) d=w+r.y*h;
	else if (r.y>0.9999) d=w+h+(1.0-r.x)*w;
	else d=2.0*w+h+(1.0-r.y)*h;
	return d/(2.0*(w+h));
}

void fragment() {
	vec4 original=COLOR;
	vec2 dimensions=max(panel_size,vec2(1.0));
	vec2 p=clamp(panel_at,vec2(0.0),dimensions);
	vec4 d=vec4(p.x,p.y,dimensions.x-p.x,dimensions.y-p.y)/max(margins,vec4(1.0));
	float edge=1.0-smoothstep(0.65,1.0,min(min(d.x,d.y),min(d.z,d.w)));
	if (edge>0.0 && power>0.0) {
		float u=perimeter(p,dimensions);
		// Ten-second circulation; TIME is sampled at render rate.
		float t=TIME/10.0*motion+seed_offset;
		vec3 hue=palette_at(u-t);
		float sweep=pow(0.5+0.5*cos(6.2831853*(u-t*2.0)),6.0);
		float second=pow(0.5+0.5*cos(6.2831853*(u-t*2.0+0.46)),9.0);
		float highlight=max(sweep,second*0.72);
		float cell=floor(u*23.0);
		float spark_phase=TIME*0.48+seed_offset*7.0+cell*0.618;
		float flash=pow(max(0.0,sin(spark_phase*6.2831853)),16.0);
		float glitter=(1.0-smoothstep(0.025,0.18,abs(fract(u*23.0)-0.5)))*flash*motion;
		highlight *= 0.85+0.15*sin(TIME*1.6+seed_offset*6.2831853);
		float luma=dot(original.rgb,vec3(0.2126,0.7152,0.0722));
		// Light the actual engraved metal. Dark recesses retain their detail;
		// alpha and black interior are never replaced by a flat border.
		float relief=smoothstep(0.025,0.20,luma);
		vec3 lit=hue*(0.24+0.95*relief+0.72*highlight*relief);
		lit=mix(lit,vec3(1.0),clamp((highlight*0.38+glitter*0.72)*relief,0.0,0.85));
		vec3 colored=mix(original.rgb,lit,edge*power*relief);
		colored+=hue*(edge*power*relief*(highlight*0.28+glitter*0.35));
		COLOR=vec4(clamp(colored,vec3(0.0),vec3(1.0)),original.a);
	} else {
		COLOR=original;
	}
}
