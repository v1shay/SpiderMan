shader_type canvas_item;
render_mode unshaded;
uniform sampler2D blocks : filter_nearest, repeat_disable;
uniform sampler2D inland : filter_nearest, repeat_disable;
uniform vec2 center;
uniform vec2 field_origin;
uniform vec2 ahead;
uniform vec2 facing;
uniform vec2 half_extent;
uniform vec2 skew;

uniform vec3 metal0 = vec3(.26,.68,.56);
uniform vec3 metal1 = vec3(.46,.88,.76);
uniform vec3 metal2 = vec3(.022,.033,.039);
uniform vec3 metal3 = vec3(.02,.065,.08);

void fragment(){
	vec2 px=(UV-.5)*vec2(248.,164.);
	vec2 p=px/half_extent;
	vec2 right=vec2(-ahead.y,ahead.x);
	// Tilt around the player's world position. Keep the corners inside the roof field.
	vec2 local=p*vec2(137.,97.)/(1.+.16*p.y);
	vec2 world=center+right*local.x-ahead*local.y;
	vec2 uv=(world-field_origin+.5)/512.;
	ivec2 cell=clamp(ivec2(floor(world/8.))+ivec2(4096),ivec2(0),ivec2(8191));
	int packed_x=(cell.x>>3)+1024*(cell.y&1);
	int bits=int(round(texelFetch(inland,ivec2(packed_x,cell.y>>1),0).r*255.));
	bool land=(bits & (1<<(cell.x&7)))!=0;
	float h=texture(blocks,uv).r;
	float wall=step(1.,h);
	float rim=step(1.,max(max(texture(blocks,uv+vec2(.004,0.)).r,texture(blocks,uv-vec2(.004,0.)).r),max(texture(blocks,uv+vec2(0.,.004)).r,texture(blocks,uv-vec2(0.,.004)).r)));
	vec3 road=mix(metal0,metal1,rim);
	vec3 color=mix(land?road:metal3,metal2,wall);
	color*=.94+.13*p.y;
	// The inner dot marks the player. The white segment is the controller's facing.
	vec2 dir=vec2(dot(right,facing),-dot(ahead,facing));
	float d=length(px);
	color=mix(color,vec3(.025,.04,.11),1.-smoothstep(11.,12.,d));
	color=mix(color,vec3(.39,.59,1.),1.-smoothstep(8.6,9.6,d));
	color=mix(color,vec3(.035,.10,.25),1.-smoothstep(3.4,4.4,d));
	float sector=smoothstep(.73,.83,dot(px/max(d,.01),dir));
	color=mix(color,vec3(.95,.99,1.),sector*smoothstep(5.,6.,d)*(1.-smoothstep(13.,14.,d)));
	COLOR=vec4(color,1.-smoothstep(1.012,1.018,max(abs(p.x),abs(p.y))));
}
