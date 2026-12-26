shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform sampler2D paper:repeat_enable,filter_linear_mipmap;
uniform float strength;
uniform float clock;
uniform vec3 tint;
varying vec3 pos;
void vertex(){pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec2 p=pos.xz*.00064+vec2(clock*.0017,0.);
	float n=texture(paper,p).r*.67+texture(paper,p*2.31).r*.23+texture(paper,p*5.87).r*.1;
	float h=CAMERA_POSITION_WORLD.y-pos.y;
	float l=smoothstep(-24.,14.,h);
	ALBEDO=mix(vec3(.16,.23,.34),tint,l)*(.57+.29*smoothstep(.35,.51,n)+.16*smoothstep(.55,.59,n));
	ALPHA=strength*smoothstep(4.,27.,length(VERTEX))*smoothstep(0.,17.,abs(h))*smoothstep(.36,.67,n)*.32;
}
