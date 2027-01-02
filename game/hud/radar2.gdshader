shader_type canvas_item;
render_mode unshaded;
uniform sampler2D blocks : filter_nearest, repeat_disable;
uniform vec2 center;
uniform vec2 field_origin;
uniform vec2 ahead;
uniform vec2 facing;
uniform vec2 half_extent;
uniform vec2 skew;

void fragment(){
	vec2 px=(UV-.5)*vec2(248.,164.);
	vec2 p=px/half_extent;
	vec2 right=vec2(-ahead.y,ahead.x);
	vec2 world=center+154.*(right*p.x-ahead*p.y);
	vec2 uv=(world-field_origin+.5)/512.;
	float h=texture(blocks,uv).r;
	float east=texture(blocks,uv+vec2(.004,0.)).r;
	float north=texture(blocks,uv-vec2(0.,.004)).r;
	vec3 road=vec3(.095,.083,.106);
	vec3 block=mix(vec3(.39,.39,.42),vec3(.89,.85,.78),smoothstep(2.,145.,h));
	block+=vec3(.11)*step(4.,h-min(north,east));
	vec3 color=mix(road,block,smoothstep(.45,2.,h));
	color*=1.-.24*dot(p,p);
	vec2 dir=vec2(dot(right,facing),-dot(ahead,facing));
	vec2 a=vec2(abs(dot(px,vec2(-dir.y,dir.x))),dot(px,dir));
	float arrow=max(max(a.x+.68*a.y-8.,a.x-3.5),-a.y-10.);
	if(a.y>-.8)arrow=max(a.x+.68*a.y-8.,-a.y-.8);
	color=mix(color,vec3(.12,.07,.04),1.-smoothstep(1.,2.4,arrow));
	color=mix(color,vec3(.84,.69,.29),1.-smoothstep(-.6,.5,arrow));
	COLOR=vec4(color,(1.-smoothstep(.985,1.,length(p)))*.98);
}
