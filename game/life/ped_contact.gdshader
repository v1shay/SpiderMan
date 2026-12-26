shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;
void fragment(){
	vec2 p=UV*2.-1.;
	float weight=1.-smoothstep(.06,1.,dot(p,p));
	ALBEDO=vec3(.01,.013,.021);
	ALPHA=.31*weight*weight*smoothstep(.4,1.35,length(VERTEX))*(1.-smoothstep(28.,60.,length(VERTEX)));
}
