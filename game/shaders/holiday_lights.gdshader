shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
varying vec3 bulb;
void vertex(){
	bulb=pow(COLOR.rgb,vec3(2.2))*vec3(1.24,.61,.38);
	vec3 p=(MODELVIEW_MATRIX*vec4(0.,0.,0.,1.)).xyz;
	float size=length(MODEL_MATRIX[0].xyz);
	float blur=1.-smoothstep(.5,5.,-p.z);
	p.xy+=VERTEX.xy*(max(size,-p.z*.008)+blur*.13);
	bulb*=1.-.85*blur;
	POSITION=PROJECTION_MATRIX*vec4(p,1.);
}
void fragment(){
	vec2 q=UV*2.-1.;
	float d=dot(q,q);
	float heat=exp(-d*93.)*2.7+exp(-d*18.)*.42+.048*exp(-d*3.);
	ALBEDO=bulb*heat;
	ALPHA=1.-smoothstep(.59,1.,d);
}
