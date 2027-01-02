shader_type canvas_item;
render_mode unshaded;
uniform sampler2D blocks : filter_nearest,repeat_disable;
uniform sampler2D soil : filter_linear,repeat_disable;
uniform sampler2D park_lakes : filter_linear,repeat_disable;
uniform sampler2D inland : filter_nearest,repeat_disable;
uniform bool terrain_ready = false;
uniform vec2 field_origin;
uniform vec2 center;
uniform vec2 facing;
uniform vec2 ahead;
uniform vec2 map_size;

void fragment(){
	vec2 px=(UV-.5)*map_size;
	vec2 right=vec2(-ahead.y,ahead.x);
	vec2 world=center+1.42*(px.x*right-px.y*ahead);
	vec2 uv=(world-field_origin+.5)/512.;
	float h=texture(blocks,uv).r;
	vec3 paper=vec3(.59,.58,.59);
	if(terrain_ready){
		vec2 land=(world+vec2(26734.99724,22438.90275))/vec2(47372.720407,47916.789496);
		float park=texture(soil,land).r;
		paper=mix(paper,vec3(.37,.45,.19),smoothstep(.36,.6,park));
		// Same packed coastline mask as the city's water surface.
		ivec2 cell=ivec2(floor(world/8.))+ivec2(4096);
		int col=(cell.x>>3)+1024*(cell.y&1);
		int bits=int(round(texelFetch(inland,ivec2(col,cell.y>>1),0).r*255.));
		if((bits & (1<<(cell.x&7)))==0 || texture(park_lakes,land).r>.48)
			paper=vec3(.29,.30,.36);
	}
	vec3 roof=mix(vec3(.70,.69,.70),vec3(.79,.78,.78),smoothstep(2.,135.,h));
	float footprint=smoothstep(1.,3.,h);
	for(int i=0;i<4;i++){
		vec2 d=vec2(i==0?1.:(i==1?-1.:0.),i==2?1.:(i==3?-1.:0.));
		footprint+=smoothstep(1.,3.,texture(blocks,uv+d/512.).r);
	}
	vec3 color=mix(paper,roof,footprint*.2);
	color+=.035*(.5-UV.y)-.065*pow(length(UV-.5)*1.42,4.);
	// Two-tone needle aligned to controller facing, independent of camera yaw.
	vec2 dir=vec2(dot(facing,right),-dot(facing,ahead));
	dir=length(dir)>.001?normalize(dir):vec2(0.,-1.);
	vec2 q=vec2(dot(px,vec2(-dir.y,dir.x)),dot(px,dir));
	float needle=max(abs(q.x)+.36*q.y-3.8,-q.y-3.8-.7*abs(q.x));
	color=mix(color,vec3(.16,.13,.14),1.-smoothstep(.2,1.3,needle));
	color=mix(color,mix(vec3(.32,.28,.29),vec3(1.),smoothstep(-.55,.55,q.x)),1.-smoothstep(-.75,.1,needle));
	COLOR=vec4(color,1.);
}
