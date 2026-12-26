shader_type canvas_item;
render_mode unshaded;
uniform sampler2D background : hint_screen_texture, filter_linear;
uniform float travel;
uniform float strength;
uniform vec2 source;
void fragment(){
	vec2 delta = (UV-source-vec2(travel,0.))*vec2(SCREEN_PIXEL_SIZE.y/SCREEN_PIXEL_SIZE.x,1.);
	float d = length(delta);
	vec3 c=texture(background,SCREEN_UV).rgb;
	float luma=dot(c,vec3(.26,.63,.11));
	float glow=exp(-4.3*d);
	float air=1.-smoothstep(.18,.76,UV.y);
	vec3 dusk=mix(vec3(.08,.037,.054),vec3(1.29,1.05,.81),smoothstep(.16,.88,luma));
	vec3 warm=mix(c*vec3(1.08,.9,.77),dusk,.36+.23*air);
	float corona=.83*exp(-17.*d)+.4*glow;
	float shaft=exp(-55.*abs(delta.y+delta.x*.19)-6.*d);
	vec3 light=vec3(1.,.73,.46)*corona+vec3(1.,.89,.74)*(.17*shaft+.32*exp(-68.*d));
	COLOR=vec4(warm+light,strength);
}
