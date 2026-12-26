shader_type spatial;
render_mode unshaded;
varying vec3 point;
varying vec3 face;
varying float style;
void vertex(){
	point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	face=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	style=COLOR.r;
}
float hash(vec2 p){
	vec3 a=fract(p.xyx*vec3(.1031,.11369,.13787));
	a+=dot(a,a.yzx+19.19);
	return fract((a.x+a.y)*a.z);
}
void fragment(){
	float u=point.x+point.z;
	vec2 p=vec2(u/(1.33+style*.52),point.y/3.23);
	vec2 g=fract(p);
	vec2 id=floor(p);
	float r=hash(id), room=hash(floor(p*vec2(.25,1.)));
	vec2 f=abs(g-.5);
	vec2 border=smoothstep(vec2(.35,.24),vec2(.39,.28),f);
	float glass=(1.-border.x)*(1.-border.y);
	float s=step(.48,style);
	vec3 wall=mix(vec3(.04,.047,.067),vec3(.075,.057,.061),s);
	wall*=.29+.34*style+.38*abs(face.x);
	wall+=.046*step(.92,g.y)*step(.15,style);
	wall+=.029*step(.95,g.x);
	wall*=1.-.51*step(.86,fract(p.x*.2));
	vec3 tint=mix(vec3(.43,.66,1.),vec3(1.,.55,.21),step(.3,hash(floor(p*.25))));
	float lit=smoothstep(.53,.77,r*.47+room*.53);
	vec3 window=vec3(.007,.013,.03)+tint*lit*(.34+.66*room);
	window*=.54+.46*smoothstep(.15,.64,g.y);
	window*=.4+.6*step(.018,f.x);
	window+=vec3(.014,.027,.06)*pow(abs(sin(p.x*.121+style*10.)),4.);
	vec3 c=mix(wall*.63,window*.68,glass);
	float cold=step(.62,face.y);
	c=mix(c,vec3(.33,.46,.65),cold);
	float dist=length(CAMERA_POSITION_WORLD-point);
	ALBEDO=mix(c,vec3(.049,.072,.13),1.-exp(-dist*.0037));
}
