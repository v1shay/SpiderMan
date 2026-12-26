shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D train : source_color,filter_linear;
uniform mat4 local_head;
uniform vec3 center;
uniform float alert;
uniform float reveal;
varying vec3 offset;
void vertex(){
	vec3 p=(local_head*MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	offset=vec3(abs(p.x),p.yz)-center;
}
void fragment(){
	vec2 xy=vec2(offset.x-.41*offset.z,-offset.y)*vec2(10.,12.);
	vec2 uv=vec2(.5)+xy*(.88+.48*dot(xy,xy));
	vec3 scene=texture(train,clamp(uv,vec2(.001),vec2(.999))).rgb;
	float lid=smoothstep(-.012,.012,xy.y+.51*xy.x+.34-.39*alert);
	float rim=pow(1.-abs(dot(normalize(NORMAL),VIEW)),2.);
	float shine=exp(-210.*pow(abs(xy.y+.43*xy.x+.19),2.));
	vec3 glass=mix(vec3(.94,.97,1.),scene*.97+vec3(.04,.032,.028),reveal);
	ALBEDO=mix(vec3(.011,.008,.014),glass,lid)+vec3(.96,.71,.46)*(.51*rim+.26*shine);
}
