shader_type canvas_item;
render_mode unshaded, blend_add;
uniform vec4 ink : source_color=vec4(0.8,0.8,1.0,1.0);
uniform float strength=0.1;
uniform float phase_offset=0.0;
uniform float moonbeam=0.0;
uniform float dust_amount=1.0;

float rand_cell(vec2 p) {
	return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);
}
void fragment(){
	vec2 uv=UV;
	vec2 p=(uv-vec2(0.5))*2.0;
	float radial=1.0-smoothstep(0.05,1.0,length(p));
	float t=TIME+phase_offset;
	float air=0.65+0.35*sin(p.x*6.0+p.y*4.0+t*0.35+sin(p.y*8.0-t*0.18));
	float center=0.38+0.16*uv.y;
	float width=0.045+uv.y*0.22;
	float ray=1.0-smoothstep(width*0.25,width,abs(uv.x-center));
	float taper=smoothstep(0.0,0.12,uv.y)*(1.0-smoothstep(0.68,1.0,uv.y));
	float filaments=0.72+0.28*sin((uv.x-center)*110.0+sin(t*0.24));
	float shaft=ray*taper*filaments*(0.88+0.12*sin(t*0.6));
	float haze=mix(radial*radial*air*0.48,shaft*0.68,moonbeam);
	vec2 grid=uv*vec2(8.0,11.0)+vec2(t*0.14,t*0.32);
	vec2 cell=floor(grid);
	vec2 f=fract(grid);
	float seed=rand_cell(cell);
	vec2 mote=vec2(0.24+seed*0.48,0.25+rand_cell(cell+vec2(7.0,3.0))*0.5);
	mote.x+=0.12*sin(t*0.65+seed*6.28);
	float dot_shape=1.0-smoothstep(0.018,0.08,length(f-mote));
	float glimmer=dot_shape*step(0.65,seed)*radial*(0.55+0.45*sin(t+seed*6.28))*dust_amount;
	COLOR=vec4(ink.rgb,strength*(haze+glimmer*0.8));
}
