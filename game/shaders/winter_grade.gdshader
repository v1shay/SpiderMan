shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene : hint_screen_texture, filter_linear_mipmap;
uniform float rush;
uniform float strength;
uniform vec2 source;
uniform float travel;
void fragment(){
	vec2 v=SCREEN_UV-.5;
	float edge=smoothstep(.11,.72,length(v));
	vec3 c=textureLod(scene,SCREEN_UV,0.).rgb;
	vec3 glow=textureLod(scene,SCREEN_UV,3.25).rgb;
	vec3 mist=textureLod(scene,SCREEN_UV,5.1).rgb;
	vec3 streak=vec3(0.);
	for(int i=0;i<6;i++)streak+=textureLod(scene,SCREEN_UV-v*edge*rush*.006*float(i),.5*edge).rgb/6.;
	c=mix(c,streak,edge);
	c+=.19*min(glow,vec3(1.))+.19*min(mist*mist,vec3(1.));
	c=pow(max(c,vec3(0.)),vec3(1.13))*vec3(.87,.85,.94);
	c*=1.-.37*edge;
	COLOR=vec4(c,strength);
}
