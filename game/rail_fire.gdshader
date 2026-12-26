shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float clock;
uniform float smoke;
uniform float seed;
float hash(vec2 p){
	vec3 v=fract(p.xyx*vec3(.1031,.11369,.13787));
	v+=dot(v,v.yzx+19.19);
	return fract((v.x+v.y)*v.z);
}
float noise(vec2 p){
	vec2 i=floor(p);
	vec2 f=fract(p); f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
float cloud(vec2 p){
	float a=0.; float w=.52;
	for(int i=0;i<5;i++){
		a+=noise(p)*w;
		p=mat2(vec2(1.7,1.24),vec2(-1.24,1.7))*p+vec2(3.5,1.5);
		w*=.52;
	}
	return a;
}
void vertex(){
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(INV_VIEW_MATRIX[0].xyz*length(MODEL_MATRIX[0].xyz),0.),vec4(INV_VIEW_MATRIX[1].xyz*length(MODEL_MATRIX[1].xyz),0.),INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
	vec2 p=2.*UV-1.;
	float t=clock*mix(1.6,.38,smoke)+seed;
	vec2 uv=vec2(p.x,p.y+t)*vec2(2.9,1.85);
	float n=cloud(uv+vec2(.76*cloud(uv*.7+vec2(0.,t)),0.));
	float w=1.-length(p*vec2(1.+.31*max(-p.y,0.),1.))+(n-.55)*1.32;
	float heat=clamp((w+.17*p.y)*1.32,0.,1.);
	vec3 flame=mix(vec3(.62,.028,.002),vec3(2.,.36,.012),smoothstep(.13,.45,heat));
	flame=mix(flame,vec3(2.5,1.76,.55),smoothstep(.45,.94,heat));
	vec3 ash=mix(vec3(.055,.042,.058),vec3(.91,.78,.69),n*n+.31*max(0.,p.y));
	ALBEDO=mix(flame,ash,smoke);
	ALPHA=smoothstep(.0,.43,w)*(1.-smoothstep(.69,1.,length(p)))*mix(.94,.73,smoke);
}
