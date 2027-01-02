shader_type canvas_item;
render_mode unshaded;
uniform sampler2D blocks : filter_nearest, repeat_disable;
uniform sampler2D inland : filter_nearest, repeat_disable;
uniform vec2 center; uniform vec2 field_origin; uniform vec2 ahead; uniform vec2 facing; uniform vec2 half_extent; uniform vec2 skew;
uniform bool shadows=false;
void fragment(){
	vec2 px=(UV-.5)*vec2(248.,164.);
	vec2 p=px/half_extent;
	vec2 right=vec2(-ahead.y,ahead.x);
	vec2 world=center+152.*(right*p.x-ahead*p.y);
	vec2 uv=(world-field_origin+.5)/512.;
	float h=texture(blocks,uv).r;
	vec3 color;
	float edge;
	if(shadows){
		edge=length(p);
		float inner=texture(blocks,uv-p*.012).r;
		color=vec3(.008)+step(.6,h)*vec3(.27,.27,.29)*(.76+smoothstep(6.,160.,h)*.7);
		color+=vec3(.15)*step(2.,h-inner);
		color*=1.-.43*edge;
	}else{
		edge=max(abs(p.x),abs(p.y));
		ivec2 cell=clamp(ivec2(floor(world/8.))+ivec2(4096),ivec2(0),ivec2(8191));
		int bits=int(round(texelFetch(inland,ivec2((cell.x>>3)+1024*(cell.y&1),cell.y>>1),0).r*255.));
		bool land=(bits & (1<<(cell.x&7)))!=0;
		color=land?mix(vec3(.98,.97,.95),vec3(.69,.78,.83),smoothstep(.5,30.,h)):vec3(.026,.39,.52);
		if(h>85.)color=vec3(.86,.66,.52);
	}
	vec2 dir=vec2(dot(right,facing),-dot(ahead,facing));
	vec2 v=vec2(abs(dot(px,vec2(-dir.y,dir.x))),dot(px,dir));
	float arrow=max(v.x+.57*v.y-4.,max(-v.y-6.,-v.y+v.x*.53-3.));
	color=mix(color,vec3(.02,.08,.18),1.-smoothstep(1.,2.,arrow));
	color=mix(color,shadows?vec3(.2,.55,1.):vec3(.03,.88,.94),1.-smoothstep(-.5,.6,arrow));
	COLOR=vec4(color,1.-smoothstep(.99,1.01,edge));
}
