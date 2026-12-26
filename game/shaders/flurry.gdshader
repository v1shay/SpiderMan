shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform float seconds;
uniform vec3 velocity;
varying float exposure;
varying float focus;
varying float trail;

void vertex() {
	float id = float(INSTANCE_ID)+.5;
	vec3 seed = fract(vec3(id)*vec3(.1031,.11369,.13787));
	seed += dot(seed,seed.yzx+19.19);
	seed = fract((seed.xxy+seed.yzz)*seed.zyx);
	float mass = fract(seed.x*153.83);
	float span = 13.+24.*step(.25,seed.z);
	vec3 wind = vec3(.47+mass*.31,-.52-mass*.97,.29);
	vec3 p = seed*span + wind*seconds;
	p.xz += .32*sin(vec2(.88,1.21)*seconds+seed.yx*31.);
	vec3 local = mod(p-CAMERA_POSITION_WORLD+span*.5,span)-span*.5;
	vec3 v = mat3(VIEW_MATRIX)*local;
	vec3 motion = mat3(VIEW_MATRIX)*(wind-velocity);
	float z = max(.05,-v.z);
	vec2 flow = motion.xy+motion.z*v.xy/z;
	float speed = length(flow);
	vec2 along = (flow+vec2(.00001,0.))/max(.0001,speed);
	focus = smoothstep(.45,2.7,z);
	float radius = (.009+.022*mass*mass+z*.00095)*(1.+2.3*(1.-focus));
	float len = min(speed*.0037,.17);
	trail = len/(len+radius);
	v.xy += along*VERTEX.y*(radius+len)+vec2(-along.y,along.x)*VERTEX.x*radius;
	exposure = (1.-smoothstep(.33,.50,length(local)/span))*smoothstep(.25,.76,z);
	exposure *= (.23+.74*mass)*(.21+.79*focus)*(1.-.61*trail);
	POSITION = PROJECTION_MATRIX*vec4(v,1.);
}
void fragment() {
	vec2 q = abs(UV*2.-1.);
	q.y = max(0.,q.y-trail)/max(1.-trail,.001);
	float a = 1.-smoothstep(.01,.99,dot(q,q));
	ALBEDO = vec3(.78,.88,1.);
	ALPHA = a*exposure;
}
