shader_type spatial;
render_mode unshaded, fog_disabled;
uniform bool winter = false;
varying vec3 pos;
varying vec3 normal;
varying vec3 tint;
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	tint=COLOR.rgb;
}
void fragment(){
	vec2 coord=vec2(pos.x+pos.z,pos.y)/vec2(1.06,1.91);
	vec2 id=floor(coord);
	float seed=fract(sin(dot(id,vec2(26.79,14.157)))*876.93);
	float glass=step(.28,fract(coord.x))*step(.35,fract(coord.y));
	float edge=pow(abs(dot(normal,vec3(.87,0.,-.49))),4.);
	vec3 building=tint*vec3(.41,.147,.128)+vec3(.143,.05,.015)*edge;
	building*=1.-glass*(.09+.17*seed);
	building+=vec3(.18,.09,.04)*glass*smoothstep(.895,1.,seed);
	float mist=clamp((distance(CAMERA_POSITION_WORLD,pos)-262.)*.002,0.,.72);
	if(winter){
		building = tint*vec3(.049,.081,.17)+vec3(.012,.022,.04)*edge;
		building += glass*smoothstep(.64,.97,seed)*mix(vec3(.18,.32,.51),vec3(1.,.51,.16),step(.4,fract(seed*36.)));
	}
	ALBEDO=winter ? mix(building,vec3(.17,.26,.41),mist*.48) : mix(building,vec3(.85,.35,.24),mist*.56);
}
