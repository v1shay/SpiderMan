shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
uniform float clock;
uniform float amount;
uniform float frost;
uniform vec3 tint;
varying float fade;
void vertex(){
	vec3 pos=MODEL_MATRIX[3].xyz;
	vec3 relative=pos-CAMERA_POSITION_WORLD;
	vec3 delta=mix(vec3(3.,-28.,1.),vec3(1.5,-2.2,.6),frost)*clock;
	delta.x+=frost*sin(clock*1.4+pos.z);
	vec3 point=mod(relative+delta+vec3(21.,14.,21.),vec3(42.,28.,42.))-vec3(21.,14.,21.);
	vec3 local=VERTEX;
	vec3 streak=mix(vec3(.05,-.46,.02),vec3(0.,-.053,0.),frost);
	vec3 off=INV_VIEW_MATRIX[0].xyz*local.x*mix(.018,.053,frost)+streak*local.y;
	// atlas.gd gives every instance and its parent translation only.
	VERTEX=point-relative+off;
	float radius=length(point);
	fade=smoothstep(1.8,4.,radius)*(1.-smoothstep(14.,21.,radius))*smoothstep(0.,.5,point.y+CAMERA_POSITION_WORLD.y);
	// All four vertices share fade. Collapse only fully transparent quads.
	if(fade==0.) VERTEX=point-relative;
}
void fragment(){
	float shape=1.-smoothstep(.22,.5,length(UV-.5));
	ALBEDO=tint;
	ALPHA=amount*shape*fade*mix(.52,.92,frost);
}
