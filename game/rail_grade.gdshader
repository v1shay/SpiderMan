shader_type canvas_item;
render_mode unshaded;
uniform sampler2D image : hint_screen_texture, filter_linear_mipmap;
uniform vec2 source;
uniform float rush;
uniform float settle;
uniform float travel;
uniform float strength;
void fragment(){
	vec2 v=SCREEN_UV-.5;
	float edge=smoothstep(.19,.71,length(v));
	vec2 dir=v*(.006+.023*rush)*edge;
	vec3 sharp=textureLod(image,SCREEN_UV,0.).rgb;
	vec3 smear=vec3(0.);
	for(int i=0;i<5;i++){
		smear+=textureLod(image,SCREEN_UV-dir*float(i)*.25,.6*edge).rgb*.2;
	}
	vec3 c=mix(sharp,smear,edge);
	vec3 near_glow=textureLod(image,SCREEN_UV,2.4).rgb;
	vec3 glow=textureLod(image,SCREEN_UV,4.6).rgb;
	vec2 off=(SCREEN_UV-source)*vec2(SCREEN_PIXEL_SIZE.y/SCREEN_PIXEL_SIZE.x,1.);
	float d=length(off);
	vec3 sunlight=vec3(1.,.69,.38)*(.56*exp(-11.*d)+.19*exp(-3.5*d)+.25*exp(-44.*abs(off.y+.21*off.x)-5.*d));
	c=c*vec3(.986,.91,.872);
	c+=(near_glow*near_glow*.095+glow*glow*.177)*vec3(1.,.93,.86);
	c+=(vec3(.039,.046,.076)-c*.1)*max(0.,1.-c.r*2.);
	c=mix(c,glow,.23*edge*edge);
	c*=1.-.35*edge;
	float luma=dot(sharp,vec3(.26,.63,.11));
	float halo=exp(-4.3*d);
	float air=1.-smoothstep(.18,.76,UV.y);
	vec3 dusk=mix(vec3(.08,.037,.054),vec3(1.29,1.05,.81),smoothstep(.16,.88,luma));
	vec3 warm=mix(sharp*vec3(1.08,.9,.77),dusk,.36+.23*air);
	float corona=.83*exp(-17.*d)+.4*halo;
	float shaft=exp(-55.*abs(off.y+off.x*.19)-6.*d);
	vec3 light=vec3(1.,.73,.46)*corona+vec3(1.,.89,.74)*(.17*shaft+.32*exp(-68.*d));
	COLOR=vec4(mix(c+sunlight*strength,warm+light,settle),1.);
}
