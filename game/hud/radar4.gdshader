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
	// Anchor both the map sample and the directional ray at the raised lens.
	vec2 player=vec2(-.024,-.18);
	vec2 local=p-player;
	vec2 world=center+154.*(right*local.x-ahead*local.y);
	vec2 uv=(world-field_origin+.5)/512.;
	float h=texture(blocks,uv).r;
	float edge=texture(blocks,uv-vec2(.004)).r;
	// Muted blue glass with the live roof silhouettes beneath it.
	vec3 road=vec3(.266,.305,.405);
	vec3 roof=mix(vec3(.365,.404,.514),vec3(.46,.5,.61),smoothstep(0.,130.,h));
	roof+=.038*step(5.,h-edge);
	vec3 color=mix(road,roof,smoothstep(.5,2.,h));
	color+=vec3(-.018,.012,.076)*smoothstep(.15,.98,length(p));
	color+=.045*smoothstep(.25,.95,-p.y);
	// Project the controller's facing vector into the same camera basis as the streets.
	vec2 dir=vec2(dot(right,facing),-dot(ahead,facing));
	dir/=max(.001,length(dir));
	float along=dot(player,dir);
	float reach=sqrt(.83*.83-dot(player,player)+along*along)-along;
	vec2 mark=(local-reach*dir)*vec2(86.,64.);
	color=mix(color,vec3(.06,.045,.02),1.-smoothstep(3.6,5.6,length(mark)));
	color=mix(color,vec3(.92,.72,.17),1.-smoothstep(2.3,3.6,length(mark)));
	vec2 lens=local*vec2(6.25,4.7);
	float r=length(lens);
	color=mix(color,vec3(.014,.044,.09),1.-smoothstep(.94,1.13,r));
	color=mix(color,vec3(.03,.16,.31)+vec3(.12,.29,.37)*exp(-2.2*length(lens-vec2(.24,.06))),1.-smoothstep(.55,.82,r));
	COLOR=vec4(color,(1.-smoothstep(.97,1.,length(p)))*.98);
}
