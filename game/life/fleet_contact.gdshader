shader_type spatial;
render_mode cull_disabled,unshaded,depth_draw_never,shadows_disabled;
void fragment(){
	vec2 q=abs(UV*2.-1.);
	float edge=pow(pow(q.x,3.4)+pow(q.y,3.4),.2941);
	ALBEDO=vec3(.008,.012,.021);
	ALPHA=(1.-smoothstep(.48,1.,edge))*.54*smoothstep(.4,1.6,length(VERTEX));
}
